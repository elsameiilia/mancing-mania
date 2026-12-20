extends CanvasLayer
## MenuUI — menu jeda [Esc] + panel Pengaturan & Bantuan (Revisi 15).
##
## Buka/tutup: [Esc] saat TIDAK mancing dan tidak ada tas/toko/minigame terbuka.
## Saat menu terbuka SceneTree di-pause (gerak/mancing/UI berhenti), tapi audio tetap
## jalan karena playback tidak ikut pause. Urutan [Esc] yang sudah ada TIDAK diubah:
##   mancing aktif  -> Player membatalkan mancing (seperti sebelumnya)
##   tas/toko buka  -> GameUI menutup tas/toko (seperti sebelumnya)
##   minigame buka  -> menu tidak bisa dibuka
##   selain itu     -> menu jeda; [Esc] lagi = Lanjut.
##
## Semua UI dibuat dari kode (gaya sama dengan HUD/BagUI/ShopUI) supaya tidak perlu
## menyentuh scene/autoload lain. Volume & fullscreen disimpan oleh SettingsManager.

const LAYER := 10
const PANEL_W := 560.0
const HOME_SCENE := "res://Scenes/UI/HomeScreen.tscn"

const VIEW_NONE := ""
const VIEW_PAUSE := "pause"
const VIEW_SETTINGS := "settings"
const VIEW_HELP := "help"

const COL_BG := Color(0.14, 0.12, 0.10, 0.98)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)

const HELP_LINES := [
	"GERAK & INTERAKSI",
	"  [WASD] / Panah         : jalan",
	"  [F]                    : mancing / toko / loket",
	"  [B]                    : buka-tutup tas",
	"  [E]                    : pasang-lepas umpan (saat tas terbuka)",
	"  Scroll / [=] / [-]     : zoom kamera",
	"",
	"TOKO",
	"  [Q] / [R]              : tab Beli / Jual",
	"  Panah                  : pilih item",
	"  [Enter]                : beli / jual",
	"  [Esc] / [F]            : tutup toko",
	"",
	"MANCING",
	"  1. Berdiri di zona air, tekan [F] untuk melempar.",
	"  2. Tunggu tanda '!', lalu tekan [F] tepat waktu.",
	"  3. Tahan [F] / [Space] supaya bar hijau naik.",
	"  4. Jaga ikan di dalam bar hijau sampai progress penuh.",
	"  [Esc]                  : batalkan mancing",
	"",
	"LAIN-LAIN",
	"  [F5] / [F9]            : simpan / muat",
	"  [Esc] saat senggang    : buka menu jeda ini",
]

## View aktif (VIEW_NONE = menu tertutup).
var view := VIEW_NONE
## Tes mematikannya supaya quit_game() hanya menyimpan, tidak benar-benar keluar.
var quit_allowed := true
## Tes mematikannya supaya go_home() hanya menyimpan + menutup menu, tidak ganti scene.
var change_scene_allowed := true
## True saat HomeScreen tampil: [Esc] tidak boleh membuka menu jeda (Home punya menu sendiri).
var home_mode := false

var _root: Control
var _center: CenterContainer
var _panel: PanelContainer
var _title: Label
var _pause_box: VBoxContainer
var _settings_box: VBoxContainer
var _help_box: VBoxContainer
var _status_label: Label
var _buttons: Dictionary = {}
var _volume_values: Dictionary = {}
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_toggle: CheckButton
var _settings_back: Button
var _help_back: Button
## View tujuan saat [Esc] ditekan di sub-panel (VIEW_PAUSE atau VIEW_NONE = tutup).
var _back_view := VIEW_NONE
## True kalau menu ini yang mem-pause tree (supaya close() tidak meng-unpause hal lain).
var _paused_by_me := false
var _syncing := false

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_show_view(VIEW_NONE)

# --- API publik ---

func is_open() -> bool:
	return view != VIEW_NONE

func open() -> void:
	if is_open() or home_mode or _blocked():
		return
	_set_paused(true)
	_show_view(VIEW_PAUSE)

func close() -> void:
	if view == VIEW_NONE:
		return
	_show_view(VIEW_NONE)
	_set_paused(false)

## Buka panel Pengaturan. back_to_pause=true -> [Esc]/Kembali balik ke panel jeda.
func open_settings(back_to_pause := true) -> void:
	_back_view = VIEW_PAUSE if back_to_pause else VIEW_NONE
	_show_view(VIEW_SETTINGS)

## Buka panel Bantuan. back_to_pause=true -> [Esc]/Kembali balik ke panel jeda.
func open_help(back_to_pause := true) -> void:
	_back_view = VIEW_PAUSE if back_to_pause else VIEW_NONE
	_show_view(VIEW_HELP)

## Simpan lalu keluar. quit_allowed=false (tes) -> berhenti setelah menyimpan.
func quit_game() -> void:
	SaveManager.save_game(false)
	if not quit_allowed:
		return
	get_tree().quit()

## Simpan lalu kembali ke Home. change_scene_allowed=false (tes) -> berhenti setelah menutup menu.
func go_home() -> void:
	SaveManager.save_game(false)
	close()
	if not change_scene_allowed:
		return
	get_tree().change_scene_to_file(HOME_SCENE)

## True kalau panel jeda punya tombol dengan teks ini (dipakai tes).
func has_button(text: String) -> bool:
	for child in _pause_box.get_children():
		if child is Button and (child as Button).text == text:
			return true
	return false

func help_text() -> String:
	var out := ""
	for line in HELP_LINES:
		out += str(line) + "\n"
	return out

# --- input ---

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("cancel_fishing"):
		return
	if view != VIEW_NONE:
		get_viewport().set_input_as_handled()
		if view == VIEW_PAUSE:
			close()
		else:
			_back()
		return
	if _blocked() or home_mode:
		return
	open()
	get_viewport().set_input_as_handled()

## True kalau UI lain / mancing sedang aktif: [Esc] harus diteruskan ke handler lama.
func _blocked() -> bool:
	if GameManager.fishing_active or GameManager.ui_open:
		return true
	if GameUI.bag.visible or GameUI.shop.visible or GameUI.minigame.visible:
		return true
	return false

# --- view ---

func _show_view(v: String) -> void:
	var changed := v != view
	view = v
	visible = v != VIEW_NONE
	_pause_box.visible = v == VIEW_PAUSE
	_settings_box.visible = v == VIEW_SETTINGS
	_help_box.visible = v == VIEW_HELP
	if changed and v != VIEW_NONE:
		SFX.play("ui")
	match v:
		VIEW_PAUSE:
			_title.text = "JEDA"
			_status_label.text = ""
			_focus(_buttons.get("Lanjut"))
		VIEW_SETTINGS:
			_title.text = "PENGATURAN"
			_sync_settings_ui()
			_focus(_music_slider)
		VIEW_HELP:
			_title.text = "BANTUAN"
			_focus(_help_back)

func _back() -> void:
	if _back_view == VIEW_PAUSE:
		_show_view(VIEW_PAUSE)
	else:
		close()

func _set_paused(on: bool) -> void:
	if on:
		if not get_tree().paused:
			get_tree().paused = true
			_paused_by_me = true
	elif _paused_by_me:
		_paused_by_me = false
		get_tree().paused = false

func _focus(c: Control) -> void:
	if c != null:
		c.call_deferred("grab_focus")

# --- pengaturan ---

func _sync_settings_ui() -> void:
	_syncing = true
	_music_slider.set_value_no_signal(roundf(SettingsManager.get_volume(SettingsManager.BUS_MUSIC) * 100.0))
	_sfx_slider.set_value_no_signal(roundf(SettingsManager.get_volume(SettingsManager.BUS_SFX) * 100.0))
	_fullscreen_toggle.set_pressed_no_signal(SettingsManager.is_fullscreen())
	_syncing = false
	_update_volume_labels()

func _on_volume_changed(value: float, bus_name: String) -> void:
	if _syncing:
		return
	SettingsManager.set_volume(bus_name, value / 100.0)
	_update_volume_labels()

func _on_fullscreen_toggled(on: bool) -> void:
	if _syncing:
		return
	SettingsManager.set_fullscreen(on)

func _update_volume_labels() -> void:
	for bus_name in _volume_values:
		var label: Label = _volume_values[bus_name]
		label.text = "%d%%" % int(round(SettingsManager.get_volume(bus_name) * 100.0))

func _on_save_pressed() -> void:
	var ok := SaveManager.save_game(true)
	_status_label.text = SaveManager.MSG_SAVED if ok else SaveManager.MSG_SAVE_FAILED

# --- build UI (gaya sama dengan HUD/BagUI/ShopUI) ---

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(PANEL_W, 0)
	_panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_BORDER, 3, 10))
	_center.add_child(_panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	_title = _label("JEDA", 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", COL_GOLD)
	content.add_child(_title)

	_build_pause(content)
	_build_settings(content)
	_build_help(content)

func _build_pause(content: VBoxContainer) -> void:
	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 8)
	content.add_child(_pause_box)

	_status_label = _label("", 13)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
	_status_label.custom_minimum_size = Vector2(0, 20)
	_pause_box.add_child(_status_label)

	_buttons["Lanjut"] = _button("Lanjut", close)
	_buttons["Pengaturan"] = _button("Pengaturan", open_settings)
	_buttons["Bantuan"] = _button("Bantuan", open_help)
	_buttons["Simpan"] = _button("Simpan [F5]", _on_save_pressed)
	_buttons["Kembali ke Home"] = _button("Kembali ke Home", go_home)
	_buttons["Keluar"] = _button("Keluar Game", quit_game)
	for key in _buttons:
		_pause_box.add_child(_buttons[key])

	var hint := _label("[Esc] lanjut bermain", 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.55)
	_pause_box.add_child(hint)

func _build_settings(content: VBoxContainer) -> void:
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 10)
	content.add_child(_settings_box)

	# Master sengaja tidak ada: cukup Musik & SFX (biar volume tidak dobel).
	_music_slider = _volume_row(SettingsManager.BUS_MUSIC, "Volume Musik")
	_sfx_slider = _volume_row(SettingsManager.BUS_SFX, "Volume SFX")

	_fullscreen_toggle = CheckButton.new()
	_fullscreen_toggle.text = "Layar penuh (fullscreen)"
	_fullscreen_toggle.add_theme_font_size_override("font_size", 14)
	_fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	_settings_box.add_child(_fullscreen_toggle)

	var hint := _label("Perubahan langsung diterapkan & disimpan.", 12)
	hint.modulate = Color(1, 1, 1, 0.55)
	_settings_box.add_child(hint)

	_settings_back = _button("Kembali", _back)
	_settings_box.add_child(_settings_back)

func _build_help(content: VBoxContainer) -> void:
	_help_box = VBoxContainer.new()
	_help_box.add_theme_constant_override("separation", 2)
	content.add_child(_help_box)

	for line in HELP_LINES:
		var text := str(line)
		var l := _label(text, 12)
		if text != "" and not text.begins_with(" "):
			l.add_theme_color_override("font_color", COL_GOLD)
		else:
			l.add_theme_color_override("font_color", Color(1, 1, 1, 0.82))
		_help_box.add_child(l)

	_help_back = _button("Kembali", _back)
	_help_box.add_child(_help_back)

func _volume_row(bus_name: String, label_text: String) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_settings_box.add_child(row)

	var l := _label(label_text, 14)
	l.custom_minimum_size = Vector2(160, 24)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = roundf(SettingsManager.get_volume(bus_name) * 100.0)
	slider.custom_minimum_size = Vector2(220, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_volume_changed.bind(bus_name))
	row.add_child(slider)

	var value := _label("100%", 14)
	value.custom_minimum_size = Vector2(56, 24)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	_volume_values[bus_name] = value
	return slider

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("normal", _sb(Color(0.15, 0.13, 0.11, 1.0), Color(0.42, 0.33, 0.22, 1.0), 1, 5))
	b.add_theme_stylebox_override("hover", _sb(Color(0.21, 0.18, 0.14, 1.0), Color(0.62, 0.50, 0.32, 1.0), 1, 5))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.27, 0.22, 0.14, 1.0), COL_GOLD, 2, 5))
	b.add_theme_stylebox_override("focus", _sb(Color(0.21, 0.18, 0.14, 1.0), COL_GOLD, 2, 5))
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
