extends Node
## SaveManager — 3 slot save (Revisi 31).
##
## Tiap slot punya file sendiri: `user://save_slot_1.json` .. `save_slot_3.json`.
## `user://profile.cfg` menyimpan slot terakhir yang dipakai (`last_slot`), dipakai Home
## untuk menandai slot aktif saat layar utama dibuka.
##
## Yang disimpan hanya state milik GameManager: koin, isi tas, umpan aktif, unlock peta.
## Posisi pemain, peta terakhir, state mancing/minigame, dan dialog toko TIDAK disimpan.
## Logic mancing/gerak/toko/tas tidak disentuh: node ini cuma baca/tulis state + dengar sinyal.
##
## Alur:
## - Home     : tombol `Lanjut` / `Mulai Baru` membuka pop-up pilih slot (`SlotPicker`);
##              slot dipilih -> `continue_game(slot)` atau `new_game(slot)`. Hanya slot itu
##              yang dibaca/ditimpa; slot lain tidak disentuh. Pop-up menampilkan ringkasan
##              slot termasuk waktu terakhir dimainkan (`saved_at`).
## - Autosave : tiap SignalBus state berubah (koin/tas/equip/map) ditandai dirty lalu
##              ditulis sekali per frame (deferred) ke slot aktif saja.
## - Keluar   : NOTIFICATION_WM_CLOSE_REQUEST + _exit_tree (kalau masih ada perubahan).
## - Migrasi  : `user://save.json` era Revisi 14 dipindah sekali ke slot 1.

const VERSION := 1
const SLOT_COUNT := 3
const SLOT_PREFIX := "user://save_slot_"
const PROFILE_PATH := "user://profile.cfg"
const LEGACY_SAVE_PATH := "user://save.json"
const BACKUP_SUFFIX := ".bak"
## Panjang maksimal nama kustom slot (lihat `rename_slot`).
const SLOT_NAME_MAX := 16
## Scene gameplay; waktu main cuma dihitung saat scene ini aktif (bukan di Home).
const GAME_SCENE := "res://Scene/Map/map_main.tscn"
## Tiap sekian detik main, save ditulis ulang supaya `play_seconds` tidak hilang kalau game mati paksa.
const PLAY_FLUSH_SECONDS := 20.0

## Path khusus tes; dipakai smoke.gd supaya save/profile pemain asli tidak pernah dibaca/ditulis.
const TEST_SLOT_PREFIX := "user://save_smoke_test_slot_"
const TEST_PROFILE_PATH := "user://profile_smoke_test.cfg"
const TEST_LEGACY_PATH := "user://save_smoke_test_legacy.json"
## Run headless, argumen user `-- --smoke-save`, atau scene apa pun di `res://tools/`
## = mode tes (save pemain asli tidak disentuh).
const TEST_FLAG := "--smoke-save"

## Rod bawaan start kit (sama dengan GameManager._ready()).
const START_ROD := "rod_basic"

const MSG_SAVED := "Game tersimpan"
const MSG_LOADED := "Game dimuat"
const MSG_NO_SAVE := "Belum ada save di slot ini"
const MSG_NO_SLOT := "Belum ada slot aktif"
const MSG_BROKEN := "Save rusak — mulai dari awal"
const MSG_SAVE_FAILED := "Gagal menyimpan game"

## Prefix file slot. Bisa diganti tes (mis. user://save_smoke_test_slot_).
var slot_prefix := SLOT_PREFIX
## File profile penyimpan slot terakhir.
var profile_path := PROFILE_PATH
## Save lama yang dimigrasikan sekali ke slot 1 (bisa diganti tes).
var legacy_path := LEGACY_SAVE_PATH
## Slot yang sedang dipakai (0 = belum ada; Home tidak menulis save).
var active_slot := 0
## Autosave tiap state berubah (sekali per frame).
var autosave_enabled := true
## Simpan saat game ditutup / tree dibongkar (tes mematikannya).
var save_on_exit := true

var _dirty := false
var _loading := false
## Nama kustom slot aktif ("" = tampil sebagai "Slot N").
var _active_slot_name := ""
## Total detik bermain slot aktif (dibaca dari save + sesi yang sedang jalan).
var _play_seconds := 0.0
## Timer internal kapan `play_seconds` perlu ditulis ulang.
var _play_idle := 0.0

func _ready() -> void:
	SignalBus.coins_updated.connect(_on_state_changed)
	SignalBus.bag_updated.connect(_on_state_changed)
	SignalBus.equipped_slots_updated.connect(_on_state_changed)
	SignalBus.map_unlocked.connect(_on_state_changed)
	if _is_test_run():
		# Headless / tes: jangan baca-tulis save pemain asli; state dibiarkan apa adanya
		# supaya tes yang mengatur kondisi awal sendiri.
		slot_prefix = TEST_SLOT_PREFIX
		profile_path = TEST_PROFILE_PATH
		legacy_path = TEST_LEGACY_PATH
		autosave_enabled = false
		return
	_migrate_legacy_save()
	# Pemain lama: muat slot terakhir. Kalau belum ada, mulai dari start kit GameManager.
	active_slot = last_slot()
	if not load_game(false):
		active_slot = 0

func _process(delta: float) -> void:
	if _dirty and autosave_enabled and active_slot > 0:
		if _tools_scene_active() and slot_prefix == SLOT_PREFIX:
			# Scene tes (`res://tools/...`) tidak boleh menulis save pemain asli.
			_dirty = false
		else:
			save_game(false)
	if active_slot <= 0 or not _is_playing():
		return
	# Waktu main hanya dihitung saat benar-benar di map (bukan di Home / saat jeda).
	add_play_time(delta)
	_play_idle += delta
	if _play_idle >= PLAY_FLUSH_SECONDS:
		_play_idle = 0.0
		if autosave_enabled:
			_dirty = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and save_on_exit and active_slot > 0:
		save_game(false)

func _exit_tree() -> void:
	# Jaring pengaman terakhir: perubahan yang belum sempat ditulis autosave.
	if save_on_exit and _dirty and active_slot > 0:
		save_game(false)

# --- path & slot ---

## `user://save_slot_N.json` (N di-clamp 1..SLOT_COUNT).
func slot_path(slot: int) -> String:
	return "%s%d.json" % [slot_prefix, clampi(slot, 1, SLOT_COUNT)]

func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))

## True kalau slot aktif punya file save.
func has_save() -> bool:
	return active_slot > 0 and slot_exists(active_slot)

## Pilih slot aktif (0 = tidak ada). Tidak membaca/menulis file.
func set_active_slot(slot: int) -> void:
	active_slot = clampi(slot, 0, SLOT_COUNT)

## Slot terakhir dari profile (default 1 kalau profile belum ada / nilainya aneh).
func last_slot() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(profile_path) != OK:
		return 1
	return clampi(int(cfg.get_value("profile", "last_slot", 1)), 1, SLOT_COUNT)

func _store_last_slot(slot: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(profile_path)
	cfg.set_value("profile", "last_slot", clampi(slot, 1, SLOT_COUNT))
	cfg.save(profile_path)

## True kalau ada minimal satu slot berisi save valid (untuk tombol `Lanjut` di Home).
func has_any_save() -> bool:
	for i in range(1, SLOT_COUNT + 1):
		if bool(slot_summary(i).get("valid", false)):
			return true
	return false

## Ringkasan isi slot untuk Home (tanpa mengubah state game).
## Hasil: { exists, valid, coins, items, saved_at, name, play_seconds }.
## `saved_at` = unix time terakhir slot ditulis (fallback: mtime file untuk save lama).
## `name` = nama kustom slot ("" = pakai "Slot N"), `play_seconds` = total waktu main.
func slot_summary(slot: int) -> Dictionary:
	var out := {
		"exists": false, "valid": false, "coins": 0, "items": 0,
		"saved_at": 0, "name": "", "play_seconds": 0,
	}
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return out
	out["exists"] = true
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = json.data
	if not _is_number(d.get("version", null)) or int(d["version"]) != VERSION:
		return out
	if not _is_number(d.get("coins", null)) or int(d["coins"]) < 0:
		return out
	out["valid"] = true
	out["coins"] = int(d["coins"])
	var bag_v = d.get("bag", [])
	out["items"] = (bag_v as Array).size() if typeof(bag_v) == TYPE_ARRAY else 0
	var saved_v = d.get("saved_at", 0)
	if _is_number(saved_v) and int(saved_v) > 0:
		out["saved_at"] = int(saved_v)
	else:
		# Save lama (sebelum Revisi 32) tidak punya saved_at: pakai waktu file diubah.
		out["saved_at"] = int(FileAccess.get_modified_time(path))
	var name_v = d.get("slot_name", "")
	if typeof(name_v) == TYPE_STRING:
		out["name"] = _clean_slot_name(str(name_v))
	var play_v = d.get("play_seconds", 0)
	if _is_number(play_v) and float(play_v) > 0.0:
		out["play_seconds"] = int(play_v)
	return out

# --- API publik ---

## Hapus satu slot (tombol hapus di pop-up Home, "Mulai Baru" & tes).
## File .bak/.tmp ikut dibersihkan. Kalau yang dihapus slot aktif, slot dinonaktifkan
## supaya autosave/`quit_game()` tidak menulis ulang file yang baru dihapus.
func delete_slot(slot: int) -> void:
	var path := slot_path(slot)
	for p in [path, path + BACKUP_SUFFIX, path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if slot == active_slot:
		_dirty = false
		active_slot = 0
		_active_slot_name = ""
		_play_seconds = 0.0
		_play_idle = 0.0

## Ganti nama tampilan slot ("" = kembali tampil sebagai "Slot N").
## Slot aktif: nama disimpan lewat `save_game`; slot lain: key `slot_name` di JSON-nya
## ditulis ulang tanpa mengubah field lain. False kalau slot kosong/rusak.
func rename_slot(slot: int, name: String) -> bool:
	slot = clampi(slot, 1, SLOT_COUNT)
	var clean := _clean_slot_name(name)
	if slot == active_slot:
		_active_slot_name = clean
		if not slot_exists(slot):
			return false
		return save_game(false)
	return _write_slot_key(slot, "slot_name", clean)

## Tambah waktu main slot aktif (detik). Dipakai `_process` saat di map dan oleh tes.
func add_play_time(seconds: float) -> void:
	if active_slot <= 0 or seconds <= 0.0:
		return
	_play_seconds += seconds

## Total waktu main slot aktif (detik), termasuk sesi yang sedang berjalan.
func play_seconds() -> float:
	return _play_seconds

## Reset ke start kit pemain baru (sama dengan GameManager._ready()).
## Nama & waktu main slot ikut direset karena ini game baru.
func reset_to_new_game() -> void:
	_loading = true
	GameManager.coins = GameManager.START_COINS
	GameManager.bag.clear()
	GameManager.active_bait = ""
	GameManager.selected_rod = ""
	var maps := {}
	for id in DataManager.MAPS:
		maps[id] = id == "map_1"
	GameManager.unlocked_maps = maps
	GameManager.add_item(START_ROD, 1)
	GameManager.add_item(GameManager.START_BAIT, GameManager.START_BAIT_QTY)
	_loading = false
	_active_slot_name = ""
	_play_seconds = 0.0
	_play_idle = 0.0
	_emit_state()

## "Lanjut": muat slot ke GameManager lalu jadikan slot aktif. False kalau slot kosong/rusak.
func continue_game(slot: int) -> bool:
	if not slot_exists(slot):
		return false
	var prev := active_slot
	set_active_slot(slot)
	if not load_game(false):
		active_slot = prev
		return false
	_store_last_slot(active_slot)
	return true

## "Mulai Baru": reset ke start kit lalu tulis ke slot itu (slot lain tidak disentuh).
func new_game(slot: int) -> bool:
	set_active_slot(slot)
	reset_to_new_game()
	if not save_game(false):
		return false
	_store_last_slot(active_slot)
	return true

## Tulis state sekarang ke slot aktif. manual = true -> toast di HUD.
func save_game(manual := false) -> bool:
	if active_slot <= 0:
		if manual:
			GameManager.notify(MSG_NO_SLOT)
		return false
	# Jaring pengaman: scene tes tidak pernah boleh menulis ke file save pemain asli.
	if _tools_scene_active() and slot_prefix == SLOT_PREFIX:
		return false
	var path := slot_path(active_slot)
	var text := JSON.stringify(_snapshot(), "\t")
	if not _write_atomic(path, text):
		if manual:
			GameManager.notify(MSG_SAVE_FAILED)
		return false
	_dirty = false
	if manual:
		GameManager.notify(MSG_SAVED)
	return true

## Baca slot aktif lalu timpa state GameManager. manual = true -> toast.
func load_game(manual := false) -> bool:
	if active_slot <= 0:
		if manual:
			GameManager.notify(MSG_NO_SLOT)
		return false
	var path := slot_path(active_slot)
	if not FileAccess.file_exists(path):
		if manual:
			GameManager.notify(MSG_NO_SAVE)
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("SaveManager: tidak bisa membaca %s (%s)" % [path, error_string(FileAccess.get_open_error())])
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
	if manual:
		GameManager.notify(MSG_LOADED)
	return true

# --- internal ---

func _is_test_run() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has(TEST_FLAG) \
		or _tools_scene_launched()

## True kalau scene utama yang dijalankan ada di `res://tools/` (smoke, screenshot, demo).
## Scene tes boleh dibuka dengan jendela biasa, tapi tetap tidak boleh menyentuh save asli.
func _tools_scene_launched() -> bool:
	for arg in OS.get_cmdline_args():
		var a := str(arg).replace("\\", "/")
		if a.begins_with("res://tools/") or a.begins_with("tools/"):
			return true
	return false

## True kalau scene yang sedang aktif sekarang ada di `res://tools/`.
func _tools_scene_active() -> bool:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var path := tree.current_scene.scene_file_path.replace("\\", "/")
	return path.begins_with("res://tools/")

func _on_state_changed(_a = null, _b = null) -> void:
	if _loading or not autosave_enabled or active_slot <= 0:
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
		"selected_rod": GameManager.selected_rod,
		"unlocked_maps": GameManager.unlocked_maps.duplicate(true),
		"saved_at": int(Time.get_unix_time_from_system()),
		"slot_name": _active_slot_name,
		"play_seconds": int(round(_play_seconds)),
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
	var rod_v = d.get("selected_rod", "")
	GameManager.selected_rod = ""
	if typeof(rod_v) == TYPE_STRING and DataManager.RODS.has(str(rod_v)) \
			and GameManager.item_count(str(rod_v)) > 0:
		GameManager.selected_rod = str(rod_v)
	var maps := {}
	for id in DataManager.MAPS:
		var v = maps_v.get(id, false)
		maps[id] = typeof(v) == TYPE_BOOL and v
	maps["map_1"] = true
	GameManager.unlocked_maps = maps
	var name_v = d.get("slot_name", "")
	_active_slot_name = _clean_slot_name(str(name_v)) if typeof(name_v) == TYPE_STRING else ""
	var play_v = d.get("play_seconds", 0)
	_play_seconds = maxf(0.0, float(play_v)) if _is_number(play_v) else 0.0
	_play_idle = 0.0
	_loading = false
	return true

func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

func _is_known_item(id: String) -> bool:
	return DataManager.FISH.has(id) or DataManager.RODS.has(id) or DataManager.BAITS.has(id)

## True kalau pemain sedang di map (bukan Home) dan game tidak di-pause.
func _is_playing() -> bool:
	var tree := get_tree()
	if tree == null or tree.paused:
		return false
	var scene := tree.current_scene
	return scene != null and scene.scene_file_path == GAME_SCENE

## Rapikan nama slot: buang karakter kontrol & spasi pinggir, potong `SLOT_NAME_MAX`.
func _clean_slot_name(name: String) -> String:
	var out := ""
	for ch in name:
		if ch.unicode_at(0) < 32:
			continue
		out += ch
	return out.strip_edges().substr(0, SLOT_NAME_MAX)

## Baca satu file slot lalu ganti satu key (dipakai `rename_slot` slot non-aktif).
func _write_slot_key(slot: int, key: String, value: Variant) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = json.data
	if not _is_number(d.get("version", null)) or int(d["version"]) != VERSION:
		return false
	d[key] = value
	return _write_atomic(path, JSON.stringify(d, "\t"))

## Tulis file lewat `.tmp` lalu rename: file lama tidak korup kalau proses mati di tengah tulis.
func _write_atomic(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: tidak bisa menulis %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(text)
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		# Sebagian platform menolak rename kalau target masih ada/kunci; coba hapus dulu sekali.
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		push_warning("SaveManager: gagal menyimpan (%s)" % error_string(err))
		return false
	return true

func _emit_state() -> void:
	SignalBus.coins_updated.emit(GameManager.coins)
	SignalBus.bag_updated.emit()
	SignalBus.equipped_slots_updated.emit()

## Simpan file slot aktif yang rusak ke .bak sebelum ditimpa save baru.
func _backup_broken() -> void:
	if active_slot <= 0:
		return
	var path := slot_path(active_slot)
	if not FileAccess.file_exists(path):
		return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + BACKUP_SUFFIX))

## Pindahkan save lama (`user://save.json`) sekali ke slot 1. Tidak menimpa slot 1 yang
## sudah berisi supaya progress baru tidak hilang.
func _migrate_legacy_save() -> void:
	if not FileAccess.file_exists(legacy_path):
		return
	var target := slot_path(1)
	if FileAccess.file_exists(target):
		return
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(legacy_path), ProjectSettings.globalize_path(target))
	if err != OK:
		push_warning("SaveManager: gagal migrasi save lama ke slot 1 (%s)" % error_string(err))
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))
	if not FileAccess.file_exists(profile_path):
		_store_last_slot(1)
