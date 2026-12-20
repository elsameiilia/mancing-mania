extends Node
## GameManager — koin, tas 15 slot, 2 slot equip, unlock peta.

const MAX_BAG_SLOTS := 15
const MAX_EQUIP_SLOTS := 2
## Start kit pemain baru (belum ada sistem save — berlaku tiap game dibuka).
const START_COINS := 50
const START_BAIT := "bait_bobber"
const START_BAIT_QTY := 10

var coins: int = START_COINS
## Array of { "item_id": String, "quantity": int, "is_equipped": bool }
var bag: Array = []
var equipped: Array = ["", ""]  # 2 slot: [rod, bait]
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
	add_item("rod_basic", 1)
	equip_item("rod_basic")
	# Umpan awal sengaja tidak auto-equip: pemain belajar B -> pilih umpan -> E.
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

func add_item(item_id: String, qty: int = 1) -> bool:
	var idx := bag_find(item_id)
	if idx >= 0:
		bag[idx]["quantity"] = int(bag[idx]["quantity"]) + qty
	else:
		if bag.size() >= MAX_BAG_SLOTS:
			return false
		bag.append({"item_id": item_id, "quantity": qty, "is_equipped": false})
	SignalBus.bag_updated.emit()
	return true

func remove_item(item_id: String, qty: int = 1) -> void:
	var idx := bag_find(item_id)
	if idx < 0:
		return
	bag[idx]["quantity"] = int(bag[idx]["quantity"]) - qty
	if int(bag[idx]["quantity"]) <= 0:
		if bag[idx]["is_equipped"]:
			unequip_item(item_id)
		bag.remove_at(idx)
	SignalBus.bag_updated.emit()

func bag_full_for(item_id: String) -> bool:
	return bag.size() >= MAX_BAG_SLOTS and bag_find(item_id) < 0

# --- equip 2 slot ---

func is_equipped(item_id: String) -> bool:
	return item_id in equipped

func equip_item(item_id: String) -> bool:
	if bag_find(item_id) < 0 or is_equipped(item_id):
		return false
	var slot := equipped.find("")
	if slot < 0:
		return false
	equipped[slot] = item_id
	_sync_equipped_flags()
	SignalBus.equipped_slots_updated.emit()
	return true

func unequip_item(item_id: String) -> void:
	var slot := equipped.find(item_id)
	if slot < 0:
		return
	equipped[slot] = ""
	_sync_equipped_flags()
	SignalBus.equipped_slots_updated.emit()

## Toggle dari Bag UI. Hanya dipanggil saat bag terbuka.
func toggle_equip(item_id: String) -> bool:
	if is_equipped(item_id):
		unequip_item(item_id)
		return false
	return equip_item(item_id)

func _sync_equipped_flags() -> void:
	for entry in bag:
		entry["is_equipped"] = entry["item_id"] in equipped

func equipped_bait() -> String:
	for id in equipped:
		if id.begins_with("bait_"):
			return id
	return ""

func has_rod_equipped() -> bool:
	for id in equipped:
		if id.begins_with("rod_"):
			return true
	return false

## Konsumsi 1 umpan saat STRIKE_MINIGAME mulai. Auto-unequip kalau stack habis.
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

## Tambahan ukuran green bar dari rod yang lagi di-equip (game_guide.md §7.B).
func rod_bar_bonus() -> float:
	var bonus := 0.0
	for id in equipped:
		if id.begins_with("rod_") and DataManager.RODS.has(id):
			bonus += float(DataManager.RODS[id]["bar_bonus"])
	return bonus
