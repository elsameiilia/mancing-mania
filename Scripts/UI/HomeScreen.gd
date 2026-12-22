extends Node2D
## HomeScreen — layar utama: judul, tombol menu, pop-up pilih slot, background map
## auto-pan (Revisi 16, slot save Revisi 31, pop-up slot Revisi 32).
##
## UI-nya (judul, panel, 5 tombol, pop-up pilih slot, dialog konfirmasi) adalah node
## biasa di `Scenes/UI/HomeScreen.tscn` — posisi/ukuran bisa diatur langsung di editor.
## Warna, stylebox, dan ukuran font ada di `Assets/UI/ui_theme.tres`:
## `HomeTitle`, `HomeSubtitle`, `Caption`, `Hint`, `PrimaryButton`, `Button`, `PanelContainer`.
## Script ini cuma mengurus logic; angka layout & perilakunya sama seperti sebelumnya.
##
## Slot save: tombol `Lanjut` / `Mulai Baru` membuka pop-up `SlotPicker` berisi 3 slot
## (Revisi 35: ikon alat pancing + badge abu, nama slot bisa diganti lewat klik nama / [R],
## baris "Terakhir kali akses", kanan: ikon koin + jumlah dan ikon jam + lama main,
## ikon tong sampah di pojok kanan atas untuk hapus slot lewat dialog konfirmasi).
## `Lanjut` -> pilih slot berisi lalu muat. `Mulai Baru` -> pilih slot; slot kosong
## langsung mulai, slot berisi minta konfirmasi timpa dulu. Slot lain tidak disentuh.
##
## Background memakai `Scene/Map/map_main.tscn` APA ADANYA sebagai dekorasi:
## node `Player` dibuang SEBELUM masuk tree, jadi tidak ada script/gerak/input/fisika
## pemain di Home. Kamera `HomeCamera` menyusuri `MapMain.get_world_rect()` sendiri
## (tidak mengikuti karakter). `HomePlayback` menambah diorama aktor dekorasi
## (jalan/mancing/diam) dari sprite `Player.tscn` tanpa menyentuh state game.
## Bagian background sengaja tetap di kode: map tidak boleh diubah dari Home.
##
## HUD (milik autoload `GameUI`) disembunyikan di `_ready()` dan dipulihkan di
## `_exit_tree()`, jadi masuk map tetap memakai HUD yang sama tanpa mengubah HUD.
##
## Tes (`tools/smoke.gd`) mematikan `build_background` / `change_scene_allowed` /
## `quit_allowed` supaya tidak mengubah scene global atau keluar dari proses.

const GAME_SCENE := "res://Scenes/Map/map_main.tscn"
const HOME_CAMERA := preload("res://Scripts/UI/HomeCamera.gd")
const HOME_PLAYBACK := preload("res://Scripts/UI/HomePlayback.gd")

## Tes: jangan instantiate map (lebih ringan, tidak menyentuh map/kamera player).
var build_background := true
## Tes: jangan benar-benar pindah ke map.
var change_scene_allowed := true
## Tes: jangan benar-benar quit.
var quit_allowed := true

var _world: Node2D
var _camera: Camera2D
var _playback: Node2D
## Tombol Home per label; dipakai tes: "Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar".
var _buttons: Dictionary = {}
## Urutan tombol menu untuk navigasi panah (tombol disabled dilewati).
var _nav_buttons: Array[Button] = []
## Pop-up pilih slot (dibuka dari Lanjut / Mulai Baru).
var _slot_picker: Control
var _slot_picker_title: Label
var _picker_subtitle: Label
var _slot_picker_buttons: Array[Button] = []
var _slot_picker_cancel: Button
## Isi tiap baris slot: nama (label + input rename), keterangan, koin, waktu main, tombol hapus.
var _slot_names: Array[Label] = []
var _slot_name_edits: Array[LineEdit] = []
var _slot_details: Array[Label] = []
var _slot_coins: Array[Label] = []
var _slot_playtimes: Array[Label] = []
var _slot_deletes: Array[Button] = []
## Index baris (0..2) yang sedang mode ganti nama; -1 = tidak ada.
var _slot_rename_index := -1
## Slot yang menunggu konfirmasi hapus (0 = tidak ada).
var _pending_delete_slot := 0
## Mode pop-up: "continue" (Lanjut) atau "new" (Mulai Baru).
var _picker_mode := "continue"
## Tombol yang membuka pop-up; fokus dibalikkan ke sini saat pop-up ditutup.
var _picker_return_focus: Button = null
## Slot yang menunggu konfirmasi timpa (Mulai Baru di slot berisi).
var _pending_new_slot := 0
## Tombol yang membuka overlay/dialog terakhir; fokus dibalikkan ke sini saat overlay ditutup.
var _focus_return: Button = null
## True saat navigasi keyboard: hover mouse disembunyikan supaya tidak ada 2 tombol
## yang tampak ter-highlight (hover tombol lama + fokus tombol baru).
var _hover_suppressed := false

@onready var _save_info: Label = %SaveInfo
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog

func _ready() -> void:
	MenuUI.home_mode = true
	GameUI.hud.visible = false
	if build_background:
		_build_background()
	_slot_picker = %SlotPicker
	_slot_picker_title = %PickerTitle
	_picker_subtitle = %PickerSubtitle
	_slot_picker_buttons = [%SlotButton1 as Button, %SlotButton2 as Button, %SlotButton3 as Button]
	_slot_picker_cancel = %PickerCancel
	_slot_names.clear()
	_slot_name_edits.clear()
	_slot_details.clear()
	_slot_coins.clear()
	_slot_playtimes.clear()
	_slot_deletes.clear()
	for i in _slot_picker_buttons.size():
		var row := "RowMargin/Row/"
		var b: Button = _slot_picker_buttons[i]
		_slot_names.append(b.get_node(row + "NameCol/NameRow/Name") as Label)
		_slot_name_edits.append(b.get_node(row + "NameCol/NameRow/NameEdit") as LineEdit)
		_slot_details.append(b.get_node(row + "NameCol/Detail") as Label)
		_slot_coins.append(b.get_node(row + "Stats/CoinRow/Coins") as Label)
		_slot_playtimes.append(b.get_node(row + "Stats/TimeRow/Playtime") as Label)
		_slot_deletes.append(b.get_node(row + "DelCol/DeleteButton") as Button)
		b.pressed.connect(_on_slot_chosen.bind(i + 1))
		# Klik nama (atau [R] saat baris difokus) = mulai ganti nama.
		_slot_names[i].gui_input.connect(_on_slot_name_gui_input.bind(i))
		_slot_name_edits[i].text_submitted.connect(_on_slot_name_submitted.bind(i))
		_slot_name_edits[i].focus_exited.connect(_on_slot_name_focus_exited.bind(i))
		_slot_deletes[i].pressed.connect(_on_slot_delete_pressed.bind(i + 1))
	_slot_picker_cancel.pressed.connect(_close_slot_picker)
	_slot_picker.visible = false
	_buttons = {
		"Lanjut": %ContinueButton,
		"Mulai Baru": %NewGameButton,
		"Pengaturan": %SettingsButton,
		"Bantuan": %HelpButton,
		"Keluar": %QuitButton,
	}
	_nav_buttons.clear()
	for key in ["Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar"]:
		var b: Button = _buttons[key]
		b.focus_mode = Control.FOCUS_ALL
		_nav_buttons.append(b)
	_refresh_save_info()
	_confirm_dialog.visibility_changed.connect(_on_confirm_dialog_visibility_changed)
	if not MenuUI.visibility_changed.is_connected(_on_menu_visibility_changed):
		MenuUI.visibility_changed.connect(_on_menu_visibility_changed)
	_focus_default.call_deferred()

func _exit_tree() -> void:
	# HUD & menu flag milik autoload: selalu dipulihkan, termasuk kalau Home ditutup paksa.
	if _playback != null and is_instance_valid(_playback):
		_playback.stop()
	if MenuUI.visibility_changed.is_connected(_on_menu_visibility_changed):
		MenuUI.visibility_changed.disconnect(_on_menu_visibility_changed)
	GameUI.hud.visible = true
	MenuUI.home_mode = false

# --- navigasi keyboard: panah pindah tombol, Enter menjalankan tombol ---

func _input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	# Gerakan mouse = pemain kembali pakai mouse: hover tombol aktif lagi.
	if event is InputEventMouseMotion:
		_set_hover_suppressed(false)
		return
	# Pop-up pilih slot punya navigasi & fokusnya sendiri.
	if _slot_picker != null and _slot_picker.visible:
		_handle_slot_picker_input(event)
		return
	# Dialog konfirmasi & panel MenuUI (Pengaturan/Bantuan) punya fokusnya sendiri.
	if _confirm_dialog.visible or MenuUI.is_open():
		return
	var vp := get_viewport()
	if vp == null:
		return
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_right", true):
		_set_hover_suppressed(true)
		_move_focus(1)
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_left", true):
		_set_hover_suppressed(true)
		_move_focus(-1)
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_set_hover_suppressed(true)
		# Fokuskan tombol default kalau belum ada, lalu jalankan tombol yang fokus.
		var owner := vp.gui_get_focus_owner()
		if owner == null or not _nav_buttons.has(owner):
			owner = _default_button()
			if owner != null:
				owner.grab_focus()
		if owner != null and _nav_buttons.has(owner) and not owner.disabled:
			# Tandai event sudah ditangani SEBELUM memicu aksi: aksi seperti "Lanjut"
			# bisa mengganti scene sehingga node ini keluar dari tree (viewport jadi null).
			vp.set_input_as_handled()
			owner.pressed.emit()

func _enabled_nav_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for b in _nav_buttons:
		if is_instance_valid(b) and not b.disabled and b.visible:
			out.append(b)
	return out

func _default_button() -> Button:
	var enabled := _enabled_nav_buttons()
	if enabled.is_empty():
		return null
	# Utamakan tombol aksi (Lanjut / Mulai Baru / ...), bukan tombol slot.
	for key in ["Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar"]:
		var b: Button = _buttons.get(key)
		if b != null and enabled.has(b):
			return b
	return enabled[0]

func _focus_default() -> void:
	if not is_inside_tree() or MenuUI.is_open() or _confirm_dialog.visible:
		return
	if _slot_picker != null and _slot_picker.visible:
		return
	var b := _default_button()
	if b != null:
		b.grab_focus()

## Kembalikan fokus ke tombol yang membuka overlay (Pengaturan/Bantuan/Mulai Baru),
## bukan selalu ke Lanjut. Kalau tombol itu tidak valid/disabled, baru pakai default.
func _restore_focus() -> void:
	if not is_inside_tree() or MenuUI.is_open() or _confirm_dialog.visible:
		return
	if _slot_picker != null and _slot_picker.visible:
		return
	var b: Button = _focus_return if is_instance_valid(_focus_return) else null
	if b == null or b.disabled or not b.visible or not _nav_buttons.has(b):
		b = _default_button()
	if b != null:
		b.grab_focus()

func _move_focus(dir: int) -> void:
	var enabled := _enabled_nav_buttons()
	if enabled.is_empty():
		return
	var cur := -1
	var owner := get_viewport().gui_get_focus_owner()
	for i in enabled.size():
		if enabled[i] == owner:
			cur = i
			break
	var nxt := 0 if cur < 0 else clampi(cur + dir, 0, enabled.size() - 1)
	if nxt == cur:
		return
	enabled[nxt].grab_focus()
	SFX.play("ui", -6.0)

## Saat navigasi keyboard, style hover tiap tombol dibuat sama dengan style normal
## (hanya fokus yang punya outline gold). Mouse motion mengembalikan hover aslinya.
func _set_hover_suppressed(on: bool) -> void:
	if on == _hover_suppressed:
		return
	_hover_suppressed = on
	for b in _nav_buttons:
		if not is_instance_valid(b):
			continue
		if on:
			if not b.has_meta("_q_hover_sb"):
				b.set_meta("_q_hover_sb", b.get_theme_stylebox("hover"))
			b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
			b.add_theme_color_override("font_hover_color", b.get_theme_color("font_color"))
		else:
			if b.has_meta("_q_hover_sb"):
				b.add_theme_stylebox_override("hover", b.get_meta("_q_hover_sb") as StyleBox)
			b.remove_theme_color_override("font_hover_color")

## Dialog konfirmasi ditutup tanpa OK (Batal / Esc): bersihkan state tunggu.
func _on_new_game_canceled() -> void:
	var delete_slot := _pending_delete_slot
	_pending_new_slot = 0
	_pending_delete_slot = 0
	# Batal hapus: pop-up slot masih terbuka -> fokus balik ke baris slot itu.
	if delete_slot > 0 and _slot_picker != null and _slot_picker.visible:
		var idx := delete_slot - 1
		if idx >= 0 and idx < _slot_picker_buttons.size() and not _slot_picker_buttons[idx].disabled:
			_slot_picker_buttons[idx].grab_focus()
		else:
			_focus_picker_default()
		return
	_restore_focus()

## OK di dialog konfirmasi: hapus slot (dari ikon hapus) atau Mulai Baru timpa slot.
func _on_confirm_dialog_confirmed() -> void:
	if _pending_delete_slot > 0:
		var slot := _pending_delete_slot
		_pending_delete_slot = 0
		_do_delete_slot(slot)
		return
	_on_new_game_confirmed()

## Fokuskan slot default pop-up (slot terakhir dipakai kalau bisa, lalu Batal).
func _focus_picker_default() -> void:
	var idx := _picker_default_index()
	if idx >= 0:
		_slot_picker_buttons[idx].grab_focus()
	elif _slot_picker_cancel != null:
		_slot_picker_cancel.grab_focus()

func _on_confirm_dialog_visibility_changed() -> void:
	if not _confirm_dialog.visible:
		_restore_focus()

func _on_menu_visibility_changed() -> void:
	if not MenuUI.visible:
		_restore_focus()

# --- API publik ---

## Masuk ke map. new_game=true -> reset ke start kit lalu tulis ke slot itu;
## new_game=false -> muat slot itu. slot<=0 -> pakai slot terakhir di profile.
## Alur normal Home memanggil ini lewat pop-up pilih slot. Slot lain tidak disentuh.
func start_game(new_game := false, slot := 0) -> void:
	if slot <= 0:
		slot = SaveManager.last_slot()
	if new_game:
		if not SaveManager.new_game(slot):
			return
	elif not SaveManager.continue_game(slot):
		return
	_go_to_game()

func _go_to_game() -> void:
	if change_scene_allowed:
		get_tree().change_scene_to_file(GAME_SCENE)

func quit_game() -> void:
	SaveManager.save_game(false)
	if quit_allowed:
		get_tree().quit()

func has_button(text: String) -> bool:
	return _buttons.has(text)

# --- background (tetap dari kode: map dipakai apa adanya, tanpa Player) ---

func _build_background() -> void:
	var packed := load(GAME_SCENE) as PackedScene
	if packed == null:
		push_warning("HomeScreen: gagal memuat " + GAME_SCENE)
		return
	_world = packed.instantiate() as Node2D
	if _world == null:
		return
	# Buang Player sebelum masuk tree: tanpa _ready, grup "player", input, dan fisika.
	var player := _world.get_node_or_null("Player")
	if player != null:
		player.free()
	add_child(_world)

	_camera = HOME_CAMERA.new()
	_camera.name = "HomeCamera"
	add_child(_camera)

	# Diorama kolam: aktor dekorasi dari sprite Player (tanpa Player asli / state game).
	_playback = HOME_PLAYBACK.new()
	_playback.name = "HomePlayback"
	add_child(_playback)
	_playback.setup()

# --- status tombol & info save ---

func _refresh_save_info() -> void:
	var lanjut: Button = _buttons.get("Lanjut")
	var slot := _display_slot()
	if lanjut != null:
		lanjut.disabled = slot <= 0
	if slot > 0:
		var s := SaveManager.slot_summary(slot)
		_save_info.text = "%s · %s koin · terakhir %s" % [
			_slot_display_name(slot, s), _format_number(int(s.get("coins", 0))),
			_format_played_at(int(s.get("saved_at", 0)))]
	else:
		_save_info.text = "Belum ada save — pilih Mulai Baru"

## Nama tampilan slot: nama kustom pemain, atau "Slot N" kalau belum dinamai.
func _slot_display_name(slot: int, summary: Dictionary) -> String:
	var custom := str(summary.get("name", ""))
	return custom if not custom.is_empty() else "Slot %d" % slot

## Slot yang ditampilkan di SaveInfo: slot terakhir kalau valid, kalau tidak slot valid pertama.
func _display_slot() -> int:
	var last := SaveManager.last_slot()
	if bool(SaveManager.slot_summary(last).get("valid", false)):
		return last
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		if bool(SaveManager.slot_summary(i).get("valid", false)):
			return i
	return 0

## Format unix time ke waktu lokal "dd-mm-yyyy hh:mm" (buat keterangan slot di pop-up).
func _format_played_at(unix: int) -> String:
	if unix <= 0:
		return "-"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var dt := Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	return "%02d-%02d-%04d %02d:%02d" % [
		int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 1970)),
		int(dt.get("hour", 0)), int(dt.get("minute", 0))]

## Format total waktu main ke teks pendek: "45 dtk", "12 mnt", "3 jam 7 mnt".
func _format_playtime(seconds: int) -> String:
	if seconds <= 0:
		return "0 mnt"
	if seconds < 60:
		return "%d dtk" % seconds
	var minutes := seconds / 60
	if minutes < 60:
		return "%d mnt" % minutes
	return "%d jam %d mnt" % [minutes / 60, minutes % 60]

# --- pop-up pilih slot (Lanjut / Mulai Baru) ---

func _open_slot_picker(mode: String) -> void:
	_picker_mode = mode
	_picker_return_focus = _buttons.get("Lanjut" if mode == "continue" else "Mulai Baru")
	_focus_return = _picker_return_focus
	_slot_picker_title.text = "Lanjut" if mode == "continue" else "Mulai Baru"
	_picker_subtitle.text = "Pilih save yang mau dilanjutkan" if mode == "continue" else "Pilih slot untuk game baru"
	_refresh_slot_picker()
	_slot_picker.visible = true
	var idx := _picker_default_index()
	if idx >= 0:
		_slot_picker_buttons[idx].grab_focus()
	else:
		_slot_picker_cancel.grab_focus()

func _close_slot_picker() -> void:
	if _slot_picker == null or not _slot_picker.visible:
		return
	_cancel_slot_rename(_slot_rename_index)
	_slot_picker.visible = false
	_picker_mode = "continue"
	_focus_return = _picker_return_focus
	_restore_focus()

## Isi tiap baris slot: nama (bisa diganti), "Terakhir kali akses", kanan: koin + waktu
## main, dan tombol hapus untuk slot yang berisi file. Mode Lanjut menonaktifkan slot
## kosong/rusak (baris diredupkan, nama tidak bisa diklik).
func _refresh_slot_picker() -> void:
	var mode_new := _picker_mode == "new"
	for i in _slot_picker_buttons.size():
		var slot := i + 1
		var s := SaveManager.slot_summary(slot)
		var valid := bool(s.get("valid", false))
		var exists := bool(s.get("exists", false))
		var usable := mode_new or valid
		if _slot_rename_index != i:
			_slot_names[i].text = _slot_display_name(slot, s)
		_slot_names[i].visible = _slot_rename_index != i
		_slot_name_edits[i].visible = _slot_rename_index == i
		_slot_names[i].mouse_filter = Control.MOUSE_FILTER_STOP if valid else Control.MOUSE_FILTER_IGNORE
		_slot_names[i].tooltip_text = "Klik untuk ganti nama" if valid else ""
		if valid:
			_slot_details[i].text = "Terakhir kali akses: %s" % _format_played_at(int(s.get("saved_at", 0)))
			_slot_coins[i].text = _format_number(int(s.get("coins", 0)))
			_slot_playtimes[i].text = _format_playtime(int(s.get("play_seconds", 0)))
		elif exists:
			_slot_details[i].text = "Save rusak"
			_slot_coins[i].text = "-"
			_slot_playtimes[i].text = "-"
		else:
			_slot_details[i].text = "Kosong"
			_slot_coins[i].text = "-"
			_slot_playtimes[i].text = "-"
		var b := _slot_picker_buttons[i]
		b.disabled = not usable
		b.modulate = Color(1, 1, 1, 1) if usable else Color(1, 1, 1, 0.45)
		# Hapus cuma masuk akal kalau ada file save (valid atau rusak).
		_slot_deletes[i].visible = exists
		b.tooltip_text = _slot_row_text(i)

## Teks satu baris slot (nama · keterangan · koin · waktu main); dipakai tes & tooltip.
func _slot_row_text(i: int) -> String:
	if i < 0 or i >= _slot_names.size():
		return ""
	var parts: Array[String] = []
	for lbl in [_slot_names[i], _slot_details[i], _slot_coins[i], _slot_playtimes[i]]:
		if lbl != null and not lbl.text.is_empty():
			parts.append(lbl.text)
	return " · ".join(parts)

## 1234 -> "1.234" (pemisah ribuan titik, gaya Indonesia).
func _format_number(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

func _picker_default_index() -> int:
	var pref := SaveManager.last_slot() - 1
	if pref >= 0 and pref < _slot_picker_buttons.size() and not _slot_picker_buttons[pref].disabled:
		return pref
	for i in _slot_picker_buttons.size():
		if not _slot_picker_buttons[i].disabled:
			return i
	return -1

func _slot_picker_nav() -> Array[Button]:
	var list: Array[Button] = []
	for b in _slot_picker_buttons:
		if not b.disabled:
			list.append(b)
	list.append(_slot_picker_cancel)
	return list

## Navigasi keyboard pop-up: panah pindah fokus (slot enabled lalu Batal), Enter jalan,
## [R] ganti nama slot yang difokus, Esc menutup pop-up tanpa memilih slot.
## Saat mode ganti nama, semua tombol (termasuk panah & huruf) milik LineEdit; Esc batal.
func _handle_slot_picker_input(event: InputEvent) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	if _slot_rename_index >= 0:
		if event.is_action_pressed("cancel_fishing"):
			vp.set_input_as_handled()
			_cancel_slot_rename(_slot_rename_index)
		return
	if event.is_action_pressed("cancel_fishing"):
		vp.set_input_as_handled()
		_close_slot_picker()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		var idx := _slot_picker_buttons.find(vp.gui_get_focus_owner())
		if idx >= 0 and bool(SaveManager.slot_summary(idx + 1).get("valid", false)):
			vp.set_input_as_handled()
			_begin_slot_rename(idx)
		return
	var down := event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_right", true)
	var up := event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_left", true)
	if down or up:
		var list := _slot_picker_nav()
		var cur := list.find(vp.gui_get_focus_owner())
		var dir := 1 if down else -1
		var nxt := 0 if cur < 0 else clampi(cur + dir, 0, list.size() - 1)
		if nxt != cur:
			list[nxt].grab_focus()
			SFX.play("ui", -6.0)
		vp.set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		var owner := vp.gui_get_focus_owner()
		var list := _slot_picker_nav()
		if owner != null and list.has(owner):
			vp.set_input_as_handled()
			owner.pressed.emit()

# --- ganti nama slot (klik nama / [R] saat baris difokus) ---

func _on_slot_name_gui_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if bool(SaveManager.slot_summary(i + 1).get("valid", false)):
			_begin_slot_rename(i)

## Tampilkan LineEdit di baris slot (menggantikan label nama) lalu fokus + select all.
func _begin_slot_rename(i: int) -> void:
	if i < 0 or i >= _slot_name_edits.size():
		return
	if _slot_rename_index >= 0 and _slot_rename_index != i:
		_submit_slot_rename(_slot_rename_index)
	if not bool(SaveManager.slot_summary(i + 1).get("valid", false)):
		return
	_slot_rename_index = i
	var edit := _slot_name_edits[i]
	var summary := SaveManager.slot_summary(i + 1)
	edit.text = str(summary.get("name", ""))
	edit.placeholder_text = "Slot %d" % (i + 1)
	_slot_names[i].visible = false
	edit.visible = true
	edit.grab_focus()
	edit.select_all()

func _on_slot_name_submitted(raw: String, i: int) -> void:
	_submit_slot_rename(i, raw)

## Klik di luar LineEdit = simpan nama (sama seperti Enter).
func _on_slot_name_focus_exited(i: int) -> void:
	if _slot_rename_index == i:
		_submit_slot_rename(i)

## Simpan nama slot: "" = kembali ke "Slot N". Fokus balik ke baris slot.
func _submit_slot_rename(i: int, raw := "") -> void:
	if _slot_rename_index != i:
		return
	var edit := _slot_name_edits[i]
	var value := raw
	if value.is_empty() and edit != null:
		value = edit.text
	_slot_rename_index = -1
	if edit != null:
		edit.visible = false
	_slot_names[i].visible = true
	SaveManager.rename_slot(i + 1, value)
	_refresh_slot_picker()
	_refresh_save_info()
	if _slot_picker.visible:
		_slot_picker_buttons[i].grab_focus()

## Batalkan mode ganti nama tanpa menyimpan (Esc / pop-up ditutup).
func _cancel_slot_rename(i: int) -> void:
	if i < 0 or i >= _slot_name_edits.size():
		return
	if _slot_rename_index == i:
		_slot_rename_index = -1
	_slot_name_edits[i].visible = false
	_slot_names[i].visible = true
	if _slot_picker != null and _slot_picker.visible:
		_slot_picker_buttons[i].grab_focus()

# --- hapus slot (ikon tong sampah di pojok kanan atas baris) ---

## Minta konfirmasi hapus slot; slot kosong diabaikan.
func _on_slot_delete_pressed(slot: int) -> void:
	if not SaveManager.slot_exists(slot):
		return
	SFX.play("ui", -6.0)
	_pending_new_slot = 0
	_pending_delete_slot = slot
	var s := SaveManager.slot_summary(slot)
	_confirm_dialog.title = "Hapus Slot %d" % slot
	_confirm_dialog.ok_button_text = "Hapus"
	if bool(s.get("valid", false)):
		_confirm_dialog.dialog_text = "Hapus save \"%s\" (%s koin)? Tindakan ini tidak bisa dibatalkan." % [
			_slot_display_name(slot, s), _format_number(int(s.get("coins", 0)))]
	else:
		_confirm_dialog.dialog_text = "Slot %d berisi save rusak. Hapus file save-nya?" % slot
	_confirm_dialog.popup_centered()

func _do_delete_slot(slot: int) -> void:
	if _slot_rename_index == slot - 1:
		_cancel_slot_rename(_slot_rename_index)
	SaveManager.delete_slot(slot)
	_refresh_save_info()
	_refresh_slot_picker()
	if _slot_picker.visible:
		var idx := slot - 1
		if idx < _slot_picker_buttons.size() and not _slot_picker_buttons[idx].disabled:
			_slot_picker_buttons[idx].grab_focus()
		elif _picker_default_index() >= 0:
			_slot_picker_buttons[_picker_default_index()].grab_focus()
		else:
			_slot_picker_cancel.grab_focus()

## Slot dipilih dari pop-up. Lanjut -> muat slot. Mulai Baru -> slot kosong langsung mulai,
## slot berisi/rusak minta konfirmasi timpa dulu.
func _on_slot_chosen(slot: int) -> void:
	SFX.play("ui", -6.0)
	if _picker_mode == "continue":
		_close_slot_picker()
		start_game(false, slot)
		return
	if SaveManager.slot_exists(slot):
		var summary := SaveManager.slot_summary(slot)
		_close_slot_picker()
		_pending_new_slot = slot
		_pending_delete_slot = 0
		_focus_return = _buttons.get("Mulai Baru")
		_confirm_dialog.title = "Mulai Baru · Slot %d" % slot
		_confirm_dialog.ok_button_text = "Mulai Baru"
		if bool(summary.get("valid", false)):
			_confirm_dialog.dialog_text = "Slot \"%s\" sudah berisi progress (%s koin, dimainkan %s). Hapus dan mulai dari awal?" % [
				_slot_display_name(slot, summary), _format_number(int(summary.get("coins", 0))),
				_format_played_at(int(summary.get("saved_at", 0)))]
		else:
			_confirm_dialog.dialog_text = "Slot %d berisi save rusak. Timpa dengan game baru?" % slot
		_confirm_dialog.popup_centered()
		return
	_close_slot_picker()
	start_game(true, slot)

# --- tombol ---

func _on_continue() -> void:
	_open_slot_picker("continue")

func _on_new_game_pressed() -> void:
	_open_slot_picker("new")

func _on_new_game_confirmed() -> void:
	if _pending_new_slot <= 0:
		return
	var slot := _pending_new_slot
	_pending_new_slot = 0
	start_game(true, slot)

func _on_settings() -> void:
	_focus_return = _buttons.get("Pengaturan")
	MenuUI.open_settings(false)

func _on_help() -> void:
	_focus_return = _buttons.get("Bantuan")
	MenuUI.open_help(false)
