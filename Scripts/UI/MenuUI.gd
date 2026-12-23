extends CanvasLayer
## MenuUI — menu jeda [Esc] + panel Pengaturan & Bantuan (Revisi 15).
##
## Buka/tutup: [Esc] di map, termasuk saat mancing / minigame (state dibekukan selama pause).
## Saat tas/toko terbuka, [Esc] tetap menutup tas/toko itu dulu (ditangani GameUI).
## Saat menu terbuka SceneTree di-pause (gerak/mancing/minigame berhenti), tapi audio tetap
## jalan karena playback tidak ikut pause. [X] = batalkan mancing (dulu [Esc]).
##
## Semua UI dibuat dari kode (gaya sama dengan HUD/BagUI/ShopUI) supaya tidak perlu
## menyentuh scene/autoload lain. Volume & fullscreen disimpan oleh SettingsManager.

const LAYER := 10
const PANEL_W := 560.0
const HOME_SCENE := "res://Scenes/UI/HomeScreen.tscn"
const CANCEL_FISHING_KEY := KEY_X
const FISHING_TUTORIAL_SCRIPT := preload("res://Scripts/UI/FishingTutorialDemo.gd")
const BASICS_TUTORIAL_SCRIPT := preload("res://Scripts/UI/BasicsTutorialDemo.gd")
const BAG_TUTORIAL_SCRIPT := preload("res://Scripts/UI/BagTutorialDemo.gd")
const SHOP_TUTORIAL_SCRIPT := preload("res://Scripts/UI/ShopTutorialDemo.gd")
const UNLOCK_TUTORIAL_SCRIPT := preload("res://Scripts/UI/UnlockTutorialDemo.gd")

const VIEW_NONE := ""
const VIEW_PAUSE := "pause"
const VIEW_SETTINGS := "settings"
const VIEW_HELP := "help"

const HELP_TAB_TUTORIAL := "tutorial"
const HELP_TAB_BASICS := "basics"
const HELP_TAB_BAG := "bag"
const HELP_TAB_SHOP := "shop"
const HELP_TAB_UNLOCK := "unlock"
const HELP_TAB_CONTROLS := "controls"

const TUTORIAL_TAB_ORDER := [
	HELP_TAB_BASICS, HELP_TAB_BAG, HELP_TAB_SHOP, HELP_TAB_TUTORIAL, HELP_TAB_UNLOCK,
]

const COL_BG := Color(0.14, 0.12, 0.10, 0.98)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)

const HELP_LINES := [
	"GERAK & INTERAKSI",
	"  [WASD] / Panah         : jalan",
	"  [F]                    : mancing / toko / loket",
	"  [B]                    : buka-tutup tas",
	"  [E]                    : pasang-lepas umpan (saat tas terbuka)",
	"  Klik slot kanan HUD    : roda pilih pancingan / umpan",
	"  Klik luar panel / [×]  : tutup tas",
	"  Scroll / [=] / [-]     : zoom kamera",
	"",
	"TOKO",
	"  [Q] / [R]              : tab Beli / Jual",
	"  Panah                  : pilih item",
	"  [Enter]                : beli / jual",
	"  [Esc] / [F]            : tutup toko",
	"  Klik luar panel / [×]  : tutup toko",
	"",
	"MANCING",
	"  1. Berdiri di zona air, tekan [F] untuk melempar.",
	"  2. Tunggu tanda '!', lalu tekan [F] tepat waktu.",
	"  3. Tahan [F] / [Space] supaya bar hijau naik.",
	"  4. Jaga ikan di dalam bar hijau sampai progress penuh.",
	"  [X]                    : batalkan mancing",
	"",
	"LAIN-LAIN",
	"  [Esc]                  : buka-tutup menu jeda",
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
var _buttons: Dictionary = {}
var _volume_values: Dictionary = {}
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_toggle: CheckButton
var _settings_back: Button
var _help_back: Button
var _help_tabs: HBoxContainer
var _help_tutorial: VBoxContainer
var _help_controls: VBoxContainer
var _help_tab_buttons: Dictionary = {}
var _help_tab_pages: Dictionary = {}
var _tutorial_demos: Dictionary = {}
var _tutorial_steps: Dictionary = {}
var _help_tab := HELP_TAB_BASICS
var _tutorial_demo: TutorialDemoBase
var _tutorial_step_labels: Array = []
## View tujuan saat [Esc] ditekan di sub-panel (VIEW_PAUSE atau VIEW_NONE = tutup).
var _back_view := VIEW_NONE
## Tombol panel jeda yang membuka Pengaturan/Bantuan; fokus dibalikkan ke sini saat kembali.
var _pause_focus_return: Control = null
## Tombol yang dibuat `_button()` (untuk menyembunyikan hover saat navigasi keyboard).
var _hover_buttons: Array = []
## True saat navigasi keyboard: hover mouse disembunyikan supaya tidak ada 2 tombol
## yang tampak ter-highlight (hover tombol lama + fokus tombol baru).
var _hover_suppressed := false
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
	# Buka baru dari map: fokus mulai dari Lanjut (bukan tombol panel sebelumnya).
	_pause_focus_return = null
	_set_paused(true)
	_show_view(VIEW_PAUSE)

func close() -> void:
	if view == VIEW_NONE:
		return
	_show_view(VIEW_NONE)
	_set_paused(false)

## Buka panel Pengaturan. back_to_pause=true -> [Esc]/Kembali balik ke panel jeda.
## opener = tombol panel jeda yang membukanya (fokus dibalikkan ke tombol ini).
func open_settings(back_to_pause := true, opener: Control = null) -> void:
	if back_to_pause and view == VIEW_PAUSE:
		if opener != null:
			_pause_focus_return = opener
		else:
			_remember_pause_focus()
	_back_view = VIEW_PAUSE if back_to_pause else VIEW_NONE
	_show_view(VIEW_SETTINGS)

## Buka panel Bantuan. back_to_pause=true -> [Esc]/Kembali balik ke panel jeda.
## opener = tombol panel jeda yang membukanya (fokus dibalikkan ke tombol ini).
func open_help(back_to_pause := true, opener: Control = null) -> void:
	if back_to_pause and view == VIEW_PAUSE:
		if opener != null:
			_pause_focus_return = opener
		else:
			_remember_pause_focus()
	_back_view = VIEW_PAUSE if back_to_pause else VIEW_NONE
	_show_view(VIEW_HELP)

## Simpan lalu keluar. quit_allowed=false (tes) -> berhenti setelah menyimpan.
func quit_game() -> void:
	SaveManager.save_game(false)
	if not quit_allowed:
		return
	get_tree().quit()

## Simpan lalu kembali ke Home. Batalkan mancing dulu supaya status mancing/minigame
## tidak tertinggal menutupi Home (MinigameUI ikut autoload, bukan bagian map).
func go_home() -> void:
	SaveManager.save_game(false)
	_cancel_fishing_for_leave()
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

## _input dipakai supaya [Esc] ditangkap sebelum Player/MinigameUI: saat mancing,
## [Esc] harus pause, bukan membatalkan mancing. [Esc] saat tas/toko terbuka
## sengaja diteruskan ke GameUI (yang menutup tas/toko).
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover_suppressed(false)
	elif event is InputEventKey and event.pressed and not event.echo:
		_set_hover_suppressed(true)
	_handle_menu_event(event)

## Fallback untuk pemanggilan manual/tes lama; perilakunya sama dengan _input.
func _unhandled_input(event: InputEvent) -> void:
	_handle_menu_event(event)

func _handle_menu_event(event: InputEvent) -> void:
	if _is_cancel_fishing_key(event):
		if _try_cancel_fishing():
			get_viewport().set_input_as_handled()
		return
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

func _is_cancel_fishing_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.keycode == CANCEL_FISHING_KEY or key.physical_keycode == CANCEL_FISHING_KEY

## [X] membatalkan mancing (termasuk minigame). Tas/toko tetap memakai [X] sendiri
## (buang item), jadi saat salah satunya terbuka [X] tidak dikonsumsi di sini.
func _try_cancel_fishing() -> bool:
	if is_open() or home_mode or _blocked() or not GameManager.fishing_active:
		return false
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return false
	var machine := player.get_node_or_null("FishingMachine")
	if machine == null or not machine.has_method("is_busy") or not machine.is_busy():
		return false
	machine.cancel_fishing()
	# Feedback sama dengan ikan lepas / kalah minigame: bunyi gagal.
	SFX.play("escape")
	return true

## Batalkan mancing sebelum pindah scene supaya minigame/flag tidak tertinggal.
func _cancel_fishing_for_leave() -> void:
	if not GameManager.fishing_active and not GameUI.minigame.visible:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var machine := player.get_node_or_null("FishingMachine")
		if machine != null and machine.has_method("is_busy") and machine.is_busy():
			machine.cancel_fishing()
			return
	# Jaga-jaga kalau state flag tertinggal tanpa player (mis. tes / scene aneh).
	if GameUI.minigame.visible:
		GameUI.cancel_minigame()
	GameManager.fishing_active = false

## True kalau tas/toko/roda equip terbuka: [Esc]/[X] diteruskan ke handler UI itu.
func _blocked() -> bool:
	return GameUI.bag.visible or GameUI.shop.visible or GameUI.wheel.visible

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
			_focus(_pause_return_button())
		VIEW_SETTINGS:
			_title.text = "PENGATURAN"
			_sync_settings_ui()
			_focus(_music_slider)
		VIEW_HELP:
			_title.text = "BANTUAN"
			_show_help_tab(HELP_TAB_BASICS)
			_focus(_help_back)
	_sync_tutorial_running()

## Tombol yang harus fokus saat panel jeda tampil: tombol pembuka Pengaturan/Bantuan,
## fallback ke Lanjut kalau tombol itu tidak valid.
func _pause_return_button() -> Control:
	if _pause_focus_return != null and is_instance_valid(_pause_focus_return) and _pause_focus_return.visible:
		return _pause_focus_return
	return _buttons.get("Lanjut")

## Ingat tombol panel jeda yang sedang fokus (dipakai saat open_settings/open_help
## dipanggil langsung, bukan lewat tombolnya). Fokus di luar panel jeda -> Lanjut.
func _remember_pause_focus() -> void:
	_pause_focus_return = null
	var owner := get_viewport().gui_get_focus_owner()
	for key in _buttons:
		if _buttons[key] == owner:
			_pause_focus_return = owner
			return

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
		c.grab_focus()

## Saat navigasi keyboard, style hover tiap tombol dibuat sama dengan normal
## (hanya fokus yang punya outline gold). Mouse motion mengembalikan hover aslinya.
func _set_hover_suppressed(on: bool) -> void:
	if on == _hover_suppressed:
		return
	_hover_suppressed = on
	for b in _hover_buttons:
		if not is_instance_valid(b):
			continue
		if on:
			b.add_theme_stylebox_override("hover", b.get_meta("_q_normal_sb") as StyleBox)
			b.add_theme_color_override("font_hover_color", b.get_theme_color("font_color"))
		else:
			b.add_theme_stylebox_override("hover", b.get_meta("_q_hover_sb") as StyleBox)
			b.add_theme_color_override("font_hover_color", b.get_meta("_q_hover_color"))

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

	_buttons["Lanjut"] = _button("Lanjut", close)
	_buttons["Pengaturan"] = _button("Pengaturan", _on_pause_settings)
	_buttons["Bantuan"] = _button("Bantuan", _on_pause_help)
	_buttons["Kembali ke Home"] = _button("Kembali ke Home", go_home)
	_buttons["Keluar"] = _button("Keluar Game", quit_game)
	for key in _buttons:
		_pause_box.add_child(_buttons[key])

## Tombol Pengaturan/Bantuan di panel jeda: ingat tombolnya supaya fokus balik ke
## tombol itu (bukan Lanjut) saat panel ditutup.
func _on_pause_settings() -> void:
	open_settings(true, _buttons.get("Pengaturan"))

func _on_pause_help() -> void:
	open_help(true, _buttons.get("Bantuan"))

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
	_help_box.add_theme_constant_override("separation", 8)
	content.add_child(_help_box)

	# Tab semua tutorial + tabel kontrol lama.
	_help_tabs = HBoxContainer.new()
	_help_tabs.add_theme_constant_override("separation", 4)
	_help_box.add_child(_help_tabs)
	for spec in _tutorial_specs():
		var tab := str(spec["id"])
		_help_tab_buttons[tab] = _tab_button(str(spec["tab"]), _on_help_tab.bind(tab))
	_help_tab_buttons[HELP_TAB_CONTROLS] = _tab_button("Kontrol", _on_help_tab.bind(HELP_TAB_CONTROLS))
	for tab in TUTORIAL_TAB_ORDER:
		_help_tabs.add_child(_help_tab_buttons[str(tab)] as Button)
	_help_tabs.add_child(_help_tab_buttons[HELP_TAB_CONTROLS] as Button)

	# Tiap tutorial: halaman sendiri (demo + langkah + tombol Putar ulang).
	_help_tutorial = VBoxContainer.new()
	_help_tutorial.add_theme_constant_override("separation", 6)
	_help_box.add_child(_help_tutorial)
	for spec in _tutorial_specs():
		var tab := str(spec["id"])
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 6)
		page.visible = false
		_help_tutorial.add_child(page)

		var demo := _new_tutorial_demo(tab)
		if demo == null:
			continue
		demo.name = str(spec["node"])
		demo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		demo.step_changed.connect(_on_tutorial_step.bind(tab))
		page.add_child(demo)

		var labels: Array = []
		var texts: Array = demo.step_texts()
		for i in texts.size():
			var step := _label(str(texts[i]), 12)
			step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			step.custom_minimum_size = Vector2(480, 0)
			page.add_child(step)
			labels.append(step)
		_paint_step_labels(labels, 0)

		var tutorial_row := HBoxContainer.new()
		tutorial_row.add_theme_constant_override("separation", 8)
		page.add_child(tutorial_row)
		var restart := _button("Putar ulang", _on_tutorial_restart.bind(tab))
		restart.custom_minimum_size = Vector2(160, 34)
		tutorial_row.add_child(restart)
		var tutorial_hint := _label("Animasi berulang otomatis.", 11)
		tutorial_hint.modulate = Color(1, 1, 1, 0.55)
		tutorial_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tutorial_row.add_child(tutorial_hint)

		_help_tab_pages[tab] = page
		_tutorial_demos[tab] = demo
		_tutorial_steps[tab] = labels

	# Tab kontrol: isi HELP_LINES yang lama (dipakai juga oleh help_text()).
	_help_controls = VBoxContainer.new()
	_help_controls.add_theme_constant_override("separation", 2)
	_help_box.add_child(_help_controls)
	for line in HELP_LINES:
		var text := str(line)
		var l := _label(text, 12)
		if text != "" and not text.begins_with(" "):
			l.add_theme_color_override("font_color", COL_GOLD)
		else:
			l.add_theme_color_override("font_color", Color(1, 1, 1, 0.82))
		_help_controls.add_child(l)

	_help_back = _button("Kembali", _back)
	_help_box.add_child(_help_back)
	_show_help_tab(HELP_TAB_BASICS)

func _tutorial_specs() -> Array:
	return [
		{"id": HELP_TAB_BASICS, "tab": "Dasar", "node": "BasicsTutorialDemo"},
		{"id": HELP_TAB_BAG, "tab": "Tas & Umpan", "node": "BagTutorialDemo"},
		{"id": HELP_TAB_SHOP, "tab": "Toko", "node": "ShopTutorialDemo"},
		{"id": HELP_TAB_TUTORIAL, "tab": "Tutorial Mancing", "node": "FishingTutorialDemo"},
		{"id": HELP_TAB_UNLOCK, "tab": "Loket", "node": "UnlockTutorialDemo"},
	]

func _new_tutorial_demo(tab: String) -> TutorialDemoBase:
	match tab:
		HELP_TAB_TUTORIAL:
			return FISHING_TUTORIAL_SCRIPT.new() as TutorialDemoBase
		HELP_TAB_BASICS:
			return BASICS_TUTORIAL_SCRIPT.new() as TutorialDemoBase
		HELP_TAB_BAG:
			return BAG_TUTORIAL_SCRIPT.new() as TutorialDemoBase
		HELP_TAB_SHOP:
			return SHOP_TUTORIAL_SCRIPT.new() as TutorialDemoBase
		HELP_TAB_UNLOCK:
			return UNLOCK_TUTORIAL_SCRIPT.new() as TutorialDemoBase
	return null

func _tab_button(text: String, cb: Callable) -> Button:
	var b := _button(text, cb)
	b.custom_minimum_size = Vector2(0, 30)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", 12)
	return b

func _on_help_tab(tab: String) -> void:
	_show_help_tab(tab)

func _show_help_tab(tab: String) -> void:
	if tab != HELP_TAB_CONTROLS and not _help_tab_pages.has(tab):
		tab = HELP_TAB_BASICS
	_help_tab = tab
	for key in _help_tab_buttons:
		var b := _help_tab_buttons[key] as Button
		if b != null:
			b.button_pressed = key == tab
	var show_tutorial := _help_tab_pages.has(tab)
	if _help_tutorial != null:
		_help_tutorial.visible = show_tutorial
	for key in _help_tab_pages:
		var page := _help_tab_pages[key] as Control
		if page != null:
			page.visible = key == tab
	if _help_controls != null:
		_help_controls.visible = tab == HELP_TAB_CONTROLS
	if show_tutorial:
		_tutorial_demo = _tutorial_demos.get(tab) as TutorialDemoBase
		_tutorial_step_labels = _tutorial_steps.get(tab, [])
		if _tutorial_demo != null:
			_tutorial_demo.restart()
	_sync_tutorial_running()

func _sync_tutorial_running() -> void:
	for tab in TUTORIAL_TAB_ORDER:
		var demo := _tutorial_demos.get(str(tab)) as TutorialDemoBase
		if demo == null:
			continue
		demo.set_running(view == VIEW_HELP and _help_tab == str(tab))

func _on_tutorial_restart(tab: String) -> void:
	_show_help_tab(tab)

func _on_tutorial_step(step: int, tab: String) -> void:
	_paint_step_labels(_tutorial_steps.get(tab, []), step)

func _paint_step_labels(labels: Array, step: int) -> void:
	for i in labels.size():
		var l := labels[i] as Label
		if l != null:
			l.add_theme_color_override("font_color", COL_GOLD if i == step else Color(1, 1, 1, 0.82))

## Tab yang sedang aktif ("tutorial"/"basics"/"bag"/"shop"/"unlock"/"controls").
func help_tab() -> String:
	return _help_tab

## Daftar id tab tutorial (tanpa tab Kontrol).
func tutorial_tabs() -> Array:
	return TUTORIAL_TAB_ORDER.duplicate()

## Demo tutorial untuk tab tertentu (dipakai tes).
func tutorial_demo(tab: String) -> TutorialDemoBase:
	return _tutorial_demos.get(tab) as TutorialDemoBase

## Teks semua langkah tutorial yang sedang aktif (dipakai tes).
func tutorial_text() -> String:
	return _tutorial_text_for_demo(_tutorial_demo)

## Teks semua langkah tutorial untuk tab tertentu (dipakai tes).
func tutorial_text_for(tab: String) -> String:
	return _tutorial_text_for_demo(_tutorial_demos.get(tab) as TutorialDemoBase)

func _tutorial_text_for_demo(demo: TutorialDemoBase) -> String:
	if demo == null:
		return ""
	var out := ""
	for line in demo.step_texts():
		out += str(line) + "\n"
	return out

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
	var normal_sb := _sb(Color(0.15, 0.13, 0.11, 1.0), Color(0.42, 0.33, 0.22, 1.0), 1, 5)
	# Hover hanya menaikkan latar sedikit (border tetap muted) supaya tidak terbaca
	# sebagai tombol terpilih kedua saat fokus keyboard ada di tombol lain.
	var hover_sb := _sb(Color(0.18, 0.16, 0.13, 1.0), Color(0.42, 0.33, 0.22, 1.0), 1, 5)
	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("pressed", _sb(Color(0.27, 0.22, 0.14, 1.0), COL_GOLD, 2, 5))
	b.add_theme_stylebox_override("focus", _sb(Color(0.21, 0.18, 0.14, 1.0), COL_GOLD, 2, 5))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.62, 1.0))
	b.set_meta("_q_normal_sb", normal_sb)
	b.set_meta("_q_hover_sb", hover_sb)
	b.set_meta("_q_hover_color", Color(1.0, 0.9, 0.62, 1.0))
	_hover_buttons.append(b)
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
