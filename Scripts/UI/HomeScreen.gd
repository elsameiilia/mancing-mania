extends Node2D
## HomeScreen — layar utama: judul, tombol menu, background map auto-pan (Revisi 16).
##
## UI-nya (judul, panel, 5 tombol, dialog konfirmasi) adalah node biasa di
## `Scenes/UI/HomeScreen.tscn` — posisi/ukuran bisa diatur langsung di editor.
## Warna, stylebox, dan ukuran font ada di `Assets/UI/ui_theme.tres`:
## `HomeTitle`, `HomeSubtitle`, `Caption`, `Hint`, `PrimaryButton`, `Button`, `PanelContainer`.
## Script ini cuma mengurus logic; angka layout & perilakunya sama seperti sebelumnya.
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

const GAME_SCENE := "res://Scene/Map/map_main.tscn"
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
## Urutan tombol untuk navigasi panah (tombol disabled dilewati).
var _nav_buttons: Array[Button] = []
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
	_buttons = {
		"Lanjut": %ContinueButton,
		"Mulai Baru": %NewGameButton,
		"Pengaturan": %SettingsButton,
		"Bantuan": %HelpButton,
		"Keluar": %QuitButton,
	}
	for key in ["Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar"]:
		var b: Button = _buttons[key]
		b.focus_mode = Control.FOCUS_ALL
		_nav_buttons.append(b)
	_refresh_save_info()
	_confirm_dialog.canceled.connect(_on_new_game_canceled)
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
	return enabled[0]

func _focus_default() -> void:
	if not is_inside_tree() or MenuUI.is_open() or _confirm_dialog.visible:
		return
	var b := _default_button()
	if b != null:
		b.grab_focus()

## Kembalikan fokus ke tombol yang membuka overlay (Pengaturan/Bantuan/Mulai Baru),
## bukan selalu ke Lanjut. Kalau tombol itu tidak valid/disabled, baru pakai default.
func _restore_focus() -> void:
	if not is_inside_tree() or MenuUI.is_open() or _confirm_dialog.visible:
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

func _on_new_game_canceled() -> void:
	_restore_focus()

func _on_confirm_dialog_visibility_changed() -> void:
	if not _confirm_dialog.visible:
		_restore_focus()

func _on_menu_visibility_changed() -> void:
	if not MenuUI.visible:
		_restore_focus()

# --- API publik ---

## Masuk ke map. new_game=true -> hapus save lama lalu reset ke start kit dulu.
func start_game(new_game := false) -> void:
	if new_game:
		SaveManager.delete_save()
		SaveManager.reset_to_new_game()
		SaveManager.save_game(false)
	SaveManager.mark_started()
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
	if lanjut != null:
		lanjut.disabled = not SaveManager.has_progress
	if SaveManager.has_progress:
		_save_info.text = "Progress tersimpan: %d koin · %d item di tas" % [GameManager.coins, GameManager.bag.size()]
	else:
		_save_info.text = "Belum ada progress — pilih Mulai Baru"

# --- tombol ---

func _on_continue() -> void:
	start_game(false)

func _on_new_game_pressed() -> void:
	_focus_return = _buttons.get("Mulai Baru")
	_confirm_dialog.popup_centered()

func _on_new_game_confirmed() -> void:
	start_game(true)

func _on_settings() -> void:
	_focus_return = _buttons.get("Pengaturan")
	MenuUI.open_settings(false)

func _on_help() -> void:
	_focus_return = _buttons.get("Bantuan")
	MenuUI.open_help(false)
