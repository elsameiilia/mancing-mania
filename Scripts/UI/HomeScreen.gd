extends Node2D
## HomeScreen — layar utama: judul, tombol menu, background map auto-pan (Revisi 16).
##
## Background memakai `Scene/Map/map_main.tscn` APA ADANYA sebagai dekorasi:
## node `Player` dibuang SEBELUM masuk tree, jadi tidak ada script/gerak/input/fisika
## pemain di Home. Kamera `HomeCamera` menyusuri `MapMain.get_world_rect()`.
## Tidak ada file map, `Scripts/World/*`, `Player.gd/.tscn`, `HUD.gd`, `GameUI.gd`,
## `GameManager.gd`, maupun logic mancing yang diedit.
##
## HUD (milik autoload `GameUI`) disembunyikan di `_ready()` dan dipulihkan di
## `_exit_tree()`, jadi masuk map tetap memakai HUD yang sama tanpa mengubah HUD.
##
## Tes (`tools/smoke.gd`) mematikan `build_background` / `change_scene_allowed` /
## `quit_allowed` supaya tidak mengubah scene global atau keluar dari proses.

const GAME_SCENE := "res://Scene/Map/map_main.tscn"
const HOME_CAMERA := preload("res://Scripts/UI/HomeCamera.gd")
const LAYER := 1

const COL_BG := Color(0.14, 0.12, 0.10, 0.96)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)

## Tes: jangan instantiate map (lebih ringan, tidak menyentuh map/kamera player).
var build_background := true
## Tes: jangan benar-benar pindah ke map.
var change_scene_allowed := true
## Tes: jangan benar-benar quit.
var quit_allowed := true

var _world: Node2D
var _camera: Camera2D
var _ui: CanvasLayer
var _buttons: Dictionary = {}
var _save_info: Label
var _confirm_dialog: ConfirmationDialog

func _ready() -> void:
	MenuUI.home_mode = true
	GameUI.hud.visible = false
	if build_background:
		_build_background()
	_build_ui()
	_refresh_save_info()

func _exit_tree() -> void:
	# HUD & menu flag milik autoload: selalu dipulihkan, termasuk kalau Home ditutup paksa.
	GameUI.hud.visible = true
	MenuUI.home_mode = false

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

# --- background ---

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

# --- UI ---

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = LAYER
	add_child(_ui)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)

	_build_title(root)
	_build_menu(root)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = "Mulai Baru"
	_confirm_dialog.dialog_text = "Hapus progress sekarang dan mulai dari awal?"
	_confirm_dialog.ok_button_text = "Mulai Baru"
	_confirm_dialog.cancel_button_text = "Batal"
	_confirm_dialog.confirmed.connect(_on_new_game_confirmed)
	add_child(_confirm_dialog)

func _build_title(root: Control) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 54
	box.offset_bottom = 150
	box.offset_left = 0
	box.offset_right = 0
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)

	var title := _label("MANCING MANIA", 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.04, 1.0))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("outline_size", 8)
	box.add_child(title)

	var subtitle := _label("Blater Fishing Simulator", 15)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(1, 1, 1, 0.78))
	subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	subtitle.add_theme_constant_override("shadow_offset_x", 2)
	subtitle.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(subtitle)

func _build_menu(root: Control) -> void:
	var area := CenterContainer.new()
	area.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	area.offset_left = -240
	area.offset_right = 240
	area.offset_top = -398
	area.offset_bottom = -44
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(area)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_BORDER, 3, 10))
	area.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)

	_save_info = _label("", 12)
	_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_info.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_save_info.custom_minimum_size = Vector2(0, 20)
	content.add_child(_save_info)

	_buttons["Lanjut"] = _button("Lanjut", _on_continue, true)
	_buttons["Mulai Baru"] = _button("Mulai Baru", _on_new_game_pressed)
	_buttons["Pengaturan"] = _button("Pengaturan", _on_settings)
	_buttons["Bantuan"] = _button("Bantuan", _on_help)
	_buttons["Keluar"] = _button("Keluar", quit_game)
	for key in _buttons:
		content.add_child(_buttons[key])

	var hint := _label("[Enter] pilih · [Esc] tutup panel", 11)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	content.add_child(hint)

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
	_confirm_dialog.popup_centered()

func _on_new_game_confirmed() -> void:
	start_game(true)

func _on_settings() -> void:
	MenuUI.open_settings(false)

func _on_help() -> void:
	MenuUI.open_help(false)

# --- helper UI (gaya sama dengan MenuUI) ---

func _button(text: String, cb: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 42)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _sb(Color(0.15, 0.13, 0.11, 1.0), Color(0.42, 0.33, 0.22, 1.0), 1, 5))
	b.add_theme_stylebox_override("hover", _sb(Color(0.21, 0.18, 0.14, 1.0), Color(0.62, 0.50, 0.32, 1.0), 1, 5))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.27, 0.22, 0.14, 1.0), COL_GOLD, 2, 5))
	b.add_theme_stylebox_override("focus", _sb(Color(0.21, 0.18, 0.14, 1.0), COL_GOLD, 2, 5))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.12, 0.11, 0.10, 1.0), Color(0.28, 0.24, 0.19, 1.0), 1, 5))
	if primary:
		b.add_theme_stylebox_override("normal", _sb(Color(0.19, 0.16, 0.11, 1.0), COL_GOLD, 2, 5))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.32))
	b.pressed.connect(cb)
	return b

func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _sb(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb
