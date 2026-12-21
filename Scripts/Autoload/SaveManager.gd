extends Node
## SaveManager — simpan/muat progress pemain ke user://save.json (Revisi 14).
##
## Yang disimpan hanya state milik GameManager: koin, isi tas, umpan aktif, unlock peta.
## Posisi pemain, peta terakhir, state mancing/minigame, dan dialog toko TIDAK disimpan.
## Logic mancing/gerak/toko/tas tidak disentuh: node ini cuma baca/tulis state + dengar sinyal.
##
## Alur:
## - Startup  : GameManager._ready() kasih start kit -> SaveManager._ready() memuat save
##              (kalau ada & valid), kalau tidak ada / rusak -> mulai dari start kit lalu
##              tulis save awal.
## - Autosave : tiap SignalBus state berubah (koin/tas/equip/map) ditandai dirty lalu
##              ditulis sekali per frame (deferred), jadi satu aksi (beli/jual) = 1 kali tulis.
## - Manual   : [F5] simpan, [F9] muat. [F9] ditolak saat mancing / ada UI terbuka supaya
##              bobber & state FishingMachine tidak nyangkut (logic mancing tidak disentuh).
## - Keluar   : NOTIFICATION_WM_CLOSE_REQUEST + _exit_tree (kalau masih ada perubahan).

const VERSION := 1
const SAVE_PATH := "user://save.json"
## Path khusus tes; dipakai smoke.gd supaya save pemain asli tidak pernah dibaca/ditulis.
const TEST_SAVE_PATH := "user://save_smoke_test.json"
## Run headless atau argumen user `-- --smoke-save` = mode tes (save asli tidak disentuh).
const TEST_FLAG := "--smoke-save"
const BACKUP_SUFFIX := ".bak"
## Rod bawaan start kit (sama dengan GameManager._ready()).
const START_ROD := "rod_basic"

const MSG_SAVED := "Game tersimpan"
const MSG_LOADED := "Game dimuat"
const MSG_NO_SAVE := "Belum ada save"
const MSG_BROKEN := "Save rusak — mulai dari awal"
const MSG_BUSY := "Tutup tas/toko & selesaikan mancing dulu"
const MSG_SAVE_FAILED := "Gagal menyimpan game"

## Path save aktif. Bisa diganti tes (mis. user://save_smoke_test.json).
var save_path := SAVE_PATH
## Autosave tiap state berubah (sekali per frame).
var autosave_enabled := true
## Simpan saat game ditutup / tree dibongkar (tes mematikannya).
var save_on_exit := true
## True kalau sudah ada progress nyata (save sesi sebelumnya / pemain pernah masuk game /
## save manual). Save awal yang ditulis otomatis saat pertama kali boot TIDAK dihitung,
## supaya menu Home tahu kapan tombol "Lanjut" layak aktif.
var has_progress := false

var _booting := false
var _dirty := false
var _loading := false

func _ready() -> void:
	SignalBus.coins_updated.connect(_on_state_changed)
	SignalBus.bag_updated.connect(_on_state_changed)
	SignalBus.equipped_slots_updated.connect(_on_state_changed)
	SignalBus.map_unlocked.connect(_on_state_changed)
	if _is_test_run():
		# Headless / tes: jangan baca-tulis save pemain asli; state dibiarkan apa adanya
		# supaya tes yang mengatur kondisi awal sendiri.
		save_path = TEST_SAVE_PATH
		autosave_enabled = false
		return
	# Pemain lama: state ditimpa isi save. Pemain baru / save rusak: tulis save awal.
	_booting = true
	has_progress = FileAccess.file_exists(save_path)
	if not load_game(false):
		save_game(false)
	_booting = false

func _process(_delta: float) -> void:
	if _dirty and autosave_enabled:
		save_game(false)

func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("save_manual") and event.is_action_pressed("save_manual"):
		save_game(true)
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("load_manual") and event.is_action_pressed("load_manual"):
		load_game(true)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and save_on_exit:
		save_game(false)

func _exit_tree() -> void:
	# Jaring pengaman terakhir: perubahan yang belum sempat ditulis autosave.
	if save_on_exit and _dirty:
		save_game(false)

# --- API publik ---

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

## Hapus save (dipakai tes & nanti menu "Mulai Baru"). File .bak/.tmp ikut dibersihkan.
func delete_save() -> void:
	for p in [save_path, save_path + BACKUP_SUFFIX, save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_dirty = false
	has_progress = false

## Tandai pemain sudah masuk game (dipakai Home supaya "Lanjut" langsung aktif).
func mark_started() -> void:
	has_progress = true

## Reset ke start kit pemain baru (sama dengan GameManager._ready()).
func reset_to_new_game() -> void:
	_loading = true
	GameManager.coins = GameManager.START_COINS
	GameManager.bag.clear()
	GameManager.active_bait = ""
	var maps := {}
	for id in DataManager.MAPS:
		maps[id] = id == "map_1"
	GameManager.unlocked_maps = maps
	GameManager.add_item(START_ROD, 1)
	GameManager.add_item(GameManager.START_BAIT, GameManager.START_BAIT_QTY)
	_loading = false
	_emit_state()

## Tulis state sekarang ke save_path. manual = true -> toast di HUD.
func save_game(manual := false) -> bool:
	var text := JSON.stringify(_snapshot(), "\t")
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: tidak bisa menulis %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		if manual:
			GameManager.notify(MSG_SAVE_FAILED)
		return false
	f.store_string(text)
	f.close()
	# Tulis ke .tmp lalu rename: file lama tidak korup kalau proses mati di tengah tulis.
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		# Sebagian platform menolak rename kalau target masih ada/kunci; coba hapus dulu sekali.
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		push_warning("SaveManager: gagal menyimpan (%s)" % error_string(err))
		if manual:
			GameManager.notify(MSG_SAVE_FAILED)
		return false
	_dirty = false
	if not _booting:
		has_progress = true
	if manual:
		GameManager.notify(MSG_SAVED)
	return true

## Baca save_path lalu timpa state GameManager. manual = true -> toast + guard sibuk.
func load_game(manual := false) -> bool:
	if manual and _is_busy():
		GameManager.notify(MSG_BUSY)
		return false
	if not FileAccess.file_exists(save_path):
		if manual:
			GameManager.notify(MSG_NO_SAVE)
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		push_warning("SaveManager: tidak bisa membaca %s (%s)" % [save_path, error_string(FileAccess.get_open_error())])
		if manual:
			GameManager.notify(MSG_BROKEN)
		return false
	var text := f.get_as_text()
	f.close()
	# Pakai JSON.new().parse() supaya file rusak tidak mencetak error ke console.
	var json := JSON.new()
	if json.parse(text) != OK or not _apply(json.data):
		_backup_broken()
		if manual:
			GameManager.notify(MSG_BROKEN)
		return false
	# Segarkan HUD/tas, tapi jangan sampai load memicu autosave lagi.
	_loading = true
	_emit_state()
	_loading = false
	_dirty = false
	if not _booting:
		has_progress = true
	if manual:
		GameManager.notify(MSG_LOADED)
	return true

# --- internal ---

func _is_test_run() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has(TEST_FLAG)

func _is_busy() -> bool:
	return GameManager.fishing_active or GameManager.ui_open

func _on_state_changed(_a = null, _b = null) -> void:
	if _loading or not autosave_enabled:
		return
	_dirty = true

## Data yang ditulis ke JSON. Posisi pemain & state runtime sengaja tidak ada di sini.
func _snapshot() -> Dictionary:
	var bag_copy: Array = []
	for entry in GameManager.bag:
		bag_copy.append({"item_id": str(entry["item_id"]), "quantity": int(entry["quantity"])})
	return {
		"version": VERSION,
		"coins": GameManager.coins,
		"bag": bag_copy,
		"active_bait": GameManager.active_bait,
		"unlocked_maps": GameManager.unlocked_maps.duplicate(true),
	}

## Validasi isi save lalu apply ke GameManager. Return false kalau versi/struktur salah.
func _apply(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = data
	if not _is_number(d.get("version", null)) or int(d["version"]) != VERSION:
		return false
	var coins_v = d.get("coins", null)
	if not _is_number(coins_v) or int(coins_v) < 0:
		return false
	var bag_v = d.get("bag", null)
	if typeof(bag_v) != TYPE_ARRAY:
		return false
	var bait_v = d.get("active_bait", "")
	if typeof(bait_v) != TYPE_STRING:
		return false
	var maps_v = d.get("unlocked_maps", null)
	if typeof(maps_v) != TYPE_DICTIONARY:
		return false

	_loading = true
	GameManager.coins = int(coins_v)
	GameManager.bag.clear()
	# Lewat add_item() supaya stack (ikan 10 / umpan 99 / rod 1) dan 15 slot dirapikan otomatis.
	for entry in bag_v:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var id_v = entry.get("item_id", "")
		if typeof(id_v) != TYPE_STRING:
			continue
		var id := str(id_v)
		if not _is_known_item(id):
			continue
		var qty_v = entry.get("quantity", 0)
		if not _is_number(qty_v):
			continue
		var qty := int(qty_v)
		if qty <= 0:
			continue
		if not GameManager.add_item(id, mini(qty, 9999)):
			break
	var bait := str(bait_v)
	if not DataManager.BAITS.has(bait) or GameManager.item_count(bait) <= 0:
		bait = ""
	GameManager.active_bait = bait
	var maps := {}
	for id in DataManager.MAPS:
		var v = maps_v.get(id, false)
		maps[id] = typeof(v) == TYPE_BOOL and v
	maps["map_1"] = true
	GameManager.unlocked_maps = maps
	_loading = false
	return true

func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

func _is_known_item(id: String) -> bool:
	return DataManager.FISH.has(id) or DataManager.RODS.has(id) or DataManager.BAITS.has(id)

func _emit_state() -> void:
	SignalBus.coins_updated.emit(GameManager.coins)
	SignalBus.bag_updated.emit()
	SignalBus.equipped_slots_updated.emit()

## Simpan file rusak ke .bak sebelum ditimpa save baru, supaya masih bisa diperiksa.
func _backup_broken() -> void:
	if not FileAccess.file_exists(save_path):
		return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + BACKUP_SUFFIX))
