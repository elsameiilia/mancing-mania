extends Node
## GameManager — koin, tas 15 slot, pancingan otomatis + 1 umpan aktif, unlock peta.

const MAX_BAG_SLOTS := 15
const MAX_EQUIP_SLOTS := 2
## Kapasitas tumpukan per slot: ikan maks 10, umpan maks 99, pancingan 1 unit.
const MAX_FISH_STACK := 10
const MAX_STACK := 99
## Start kit pemain baru (belum ada sistem save — berlaku tiap game dibuka).
const START_COINS := 50
const START_BAIT := "bait_bobber"
const START_BAIT_QTY := 10

var coins: int = START_COINS
## Array of { "item_id": String, "quantity": int }
var bag: Array = []
## Umpan aktif (boleh kosong). Pancingan tidak wajib equip: default rod terbaik otomatis;
## `selected_rod` menyimpan pilihan manual dari roda equip HUD.
var active_bait: String = ""
## Pilihan pancingan manual ("" = otomatis pakai bar_bonus tertinggi yang dimiliki).
var selected_rod: String = ""
var unlocked_maps: Dictionary = {"map_1": true, "map_2": false, "map_3": false}
## True kalau ada UI (bag/shop/minigame) terbuka — Player blok gerak saat ini.
var ui_open := false
## True selama state machine mancing aktif (cast/nibble/minigame).
var fishing_active := false
## Peta tempat mancing sekarang (di-set oleh FishingZone saat player masuk).
var current_map_id := "map_1"

func notify(msg: String) -> void:
	SignalBus.notify.emit(msg)

func _ready() -> void:
	# Pancingan tidak di-equip manual: rod terbaik yang dimiliki otomatis aktif.
	add_item("rod_basic", 1)
	# Umpan awal tidak auto-dipakai: pemain memilih umpan di tas (klik baris umpan).
	add_item(START_BAIT, START_BAIT_QTY)

# --- koin ---

func add_coins(amount: int) -> void:
	coins += amount
	SignalBus.coins_updated.emit(coins)

func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	SignalBus.coins_updated.emit(coins)
	return true

# --- tas ---

func bag_find(item_id: String) -> int:
	for i in bag.size():
		if bag[i]["item_id"] == item_id:
			return i
	return -1

## Batas tumpukan per slot: pancingan 1, ikan 10, umpan 99.
func stack_limit(item_id: String) -> int:
	if DataManager.RODS.has(item_id):
		return 1
	if DataManager.FISH.has(item_id):
		return MAX_FISH_STACK
	return MAX_STACK

## Total quantity item di semua stack (satu item_id bisa lebih dari 1 slot kalau > 99).
func item_count(item_id: String) -> int:
	var n := 0
	for entry in bag:
		if entry["item_id"] == item_id:
			n += int(entry["quantity"])
	return n

## Tambah item: isi stack yang belum penuh dulu, sisanya buka slot baru.
## Return false kalau ada sisa yang tidak muat (stack penuh semua & 15 slot terpakai).
func add_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return true
	var limit := stack_limit(item_id)
	var remaining := qty
	for entry in bag:
		if remaining <= 0:
			break
		if entry["item_id"] == item_id and int(entry["quantity"]) < limit:
			var room := limit - int(entry["quantity"])
			var take := mini(room, remaining)
			entry["quantity"] = int(entry["quantity"]) + take
			remaining -= take
	while remaining > 0 and bag.size() < MAX_BAG_SLOTS:
		var put := mini(limit, remaining)
		bag.append({"item_id": item_id, "quantity": put})
		remaining -= put
	SignalBus.bag_updated.emit()
	return remaining <= 0

func remove_item(item_id: String, qty: int = 1) -> void:
	var remaining := qty
	var i := bag.size() - 1
	while remaining > 0 and i >= 0:
		if bag[i]["item_id"] == item_id:
			var take := mini(int(bag[i]["quantity"]), remaining)
			bag[i]["quantity"] = int(bag[i]["quantity"]) - take
			remaining -= take
			if int(bag[i]["quantity"]) <= 0:
				bag.remove_at(i)
		i -= 1
	# Umpan aktif habis -> otomatis kosong.
	if active_bait == item_id and item_count(item_id) <= 0:
		active_bait = ""
		SignalBus.equipped_slots_updated.emit()
	# Pilihan manual pancingan hilang -> balik ke otomatis.
	if selected_rod == item_id and item_count(item_id) <= 0:
		selected_rod = ""
		SignalBus.equipped_slots_updated.emit()
	SignalBus.bag_updated.emit()

func bag_full_for(item_id: String) -> bool:
	var limit := stack_limit(item_id)
	for entry in bag:
		if entry["item_id"] == item_id and int(entry["quantity"]) < limit:
			return false
	return bag.size() >= MAX_BAG_SLOTS

## Sisa ruang tas untuk item (stack yang belum penuh + slot kosong × batas tumpukan).
## Dipakai toko untuk clamp jumlah beli (Beli 5/Beli maks).
func bag_room_for(item_id: String) -> int:
	var limit := stack_limit(item_id)
	var room := 0
	for entry in bag:
		if entry["item_id"] == item_id and int(entry["quantity"]) < limit:
			room += limit - int(entry["quantity"])
	room += (MAX_BAG_SLOTS - bag.size()) * limit
	return maxi(0, room)

# --- pancingan otomatis & umpan aktif ---

## Pancingan aktif: pilihan manual (`selected_rod`) kalau masih dimiliki, kalau tidak
## rod dengan `bar_bonus` tertinggi. "" kalau belum punya pancingan sama sekali.
func active_rod() -> String:
	if selected_rod != "" and bag_find(selected_rod) >= 0:
		return selected_rod
	var best := ""
	var best_bonus := -INF
	for id in DataManager.RODS:
		if bag_find(id) < 0:
			continue
		var bonus := float(DataManager.RODS[id]["bar_bonus"])
		if bonus > best_bonus:
			best_bonus = bonus
			best = id
	return best

## Pilih pancingan aktif manual (roda equip HUD). False kalau tidak dimiliki.
func set_active_rod(id: String) -> bool:
	if not DataManager.RODS.has(id) or bag_find(id) < 0:
		return false
	if selected_rod == id:
		return true
	selected_rod = id
	SignalBus.equipped_slots_updated.emit()
	return true

## Lepas pilihan manual -> pancingan terbaik yang dimiliki dipakai lagi (otomatis).
func clear_selected_rod() -> void:
	if selected_rod == "":
		return
	selected_rod = ""
	SignalBus.equipped_slots_updated.emit()

func has_rod_equipped() -> bool:
	return active_rod() != ""

func equipped_bait() -> String:
	return active_bait

func is_bait_active(id: String) -> bool:
	return active_bait != "" and active_bait == id

## Pasang/lepas umpan aktif. Hanya umpan yang punya stok. Return true kalau sekarang aktif.
func toggle_bait(id: String) -> bool:
	if not DataManager.BAITS.has(id):
		return false
	if active_bait == id:
		active_bait = ""
		SignalBus.equipped_slots_updated.emit()
		return false
	if item_count(id) <= 0:
		return false
	active_bait = id
	SignalBus.equipped_slots_updated.emit()
	return true

## Konsumsi 1 umpan saat STRIKE_MINIGAME mulai. Auto-kosong kalau stok habis (lihat remove_item).
func consume_equipped_bait() -> void:
	var bait := equipped_bait()
	if bait == "":
		return
	remove_item(bait, 1)
	SignalBus.bait_consumed.emit(bait, 1)

# --- unlock peta ---

func is_map_unlocked(map_id: String) -> bool:
	return unlocked_maps.get(map_id, false)

func try_unlock_map(map_id: String) -> bool:
	if is_map_unlocked(map_id):
		return false
	var cost: int = DataManager.MAPS[map_id]["unlock_cost"]
	if not spend_coins(cost):
		return false
	unlocked_maps[map_id] = true
	SignalBus.map_unlocked.emit(map_id)
	return true

## Tambahan ukuran green bar dari rod aktif (otomatis rod terbaik; game_guide.md §7.B).
func rod_bar_bonus() -> float:
	var id := active_rod()
	if id == "":
		return 0.0
	return float(DataManager.RODS[id]["bar_bonus"])
