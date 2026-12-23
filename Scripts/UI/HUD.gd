extends Control
class_name HUD
## HUD — tombol menu (≡) kiri-atas, koin kanan-atas (klik = tas),
## 2 slot equip berikon di pinggir kanan (klik = roda pilih pancingan/umpan),
## prompt zona, notifikasi.

const COL_BG := Color(0.12, 0.10, 0.08, 0.85)
const COL_BORDER := Color(0.85, 0.68, 0.30, 1.0)
const COL_BORDER_HOVER := Color(1.0, 0.86, 0.45, 1.0)
const COL_TEXT := Color(1.0, 0.93, 0.72)

const MENU_BTN_SIZE := 36.0
const COIN_PANEL_W := 128.0
const COIN_PANEL_H := 36.0
const SLOT_SIZE := 56.0
const SLOT_GAP := 8.0
const SLOT_ICON_SIZE := 40.0
const PROMPT_SCENE := preload("res://Scenes/UI/PromptBackground.tscn")

var coins_label: Label
var coin_panel: Button
var menu_button: Button
var prompt_panel: PanelContainer
var prompt_label: Label
var notify_panel: PanelContainer
var notify_label: Label
var slot_buttons: Array[Button] = []
var slot_icons: Array[TextureRect] = []
var slot_counts: Array[Label] = []
var _notify_timer := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	menu_button = _build_menu_button()
	add_child(menu_button)

	coin_panel = _build_coin_button()
	add_child(coin_panel)

	prompt_panel = _spawn_prompt_panel(true)
	prompt_label = _panel_label(prompt_panel)

	notify_panel = _spawn_prompt_panel(false)
	notify_label = _panel_label(notify_panel)

	for i in 2:
		_build_slot(i)

	SignalBus.coins_updated.connect(_on_coins_updated)
	SignalBus.prompt_changed.connect(_on_prompt_changed)
	SignalBus.notify.connect(_on_notify)
	SignalBus.equipped_slots_updated.connect(_refresh_equip)
	SignalBus.bag_updated.connect(_refresh_equip)
	_refresh_equip()

func _process(delta: float) -> void:
	if _notify_timer > 0.0:
		_notify_timer -= delta
		if _notify_timer <= 0.0:
			notify_panel.visible = false

## Instance scene PromptBackground (background + label) di tengah atas/bawah layar.
## Ukuran diambil dari scene, jadi kalau scene diubah panel ikut menyesuaikan.
func _spawn_prompt_panel(at_bottom: bool) -> PanelContainer:
	var p := PROMPT_SCENE.instantiate() as PanelContainer
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz := Vector2(p.offset_right - p.offset_left, p.offset_bottom - p.offset_top)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -sz.x * 0.5
	p.offset_right = sz.x * 0.5
	if at_bottom:
		p.anchor_top = 1.0
		p.anchor_bottom = 1.0
		p.offset_top = -(sz.y + 8.0)
		p.offset_bottom = -8.0
	else:
		p.anchor_top = 0.0
		p.anchor_bottom = 0.0
		p.offset_top = 8.0
		p.offset_bottom = 8.0 + sz.y
	p.visible = false
	add_child(p)
	return p

func _panel_label(p: PanelContainer) -> Label:
	var l := p.get_node("PromptLabel") as Label
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _label(text: String, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else self).add_child(l)
	return l

func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	return sb

## Gaya tombol HUD: sama dengan pill koin (cokelat gelap + border emas).
func _style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _panel_style(COL_BG, COL_BORDER))
	b.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.15, 0.11, 0.92), COL_BORDER_HOVER))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.08, 0.07, 0.05, 0.95), COL_BORDER_HOVER))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

## Tombol ≡ kiri-atas: buka menu jeda (sama dengan [Esc]).
func _build_menu_button() -> Button:
	var b := Button.new()
	b.position = Vector2(8, 8)
	b.size = Vector2(MENU_BTN_SIZE, MENU_BTN_SIZE)
	b.tooltip_text = "Menu [Esc]"
	_style_button(b)
	for i in 3:
		var bar := ColorRect.new()
		bar.color = COL_TEXT
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position = Vector2(9, 10 + i * 6.5)
		bar.size = Vector2(18, 3)
		b.add_child(bar)
	b.pressed.connect(func() -> void: MenuUI.open())
	return b

## Pill koin kanan-atas: klik = buka/tutup tas.
func _build_coin_button() -> Button:
	var b := Button.new()
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.offset_left = -8.0 - COIN_PANEL_W
	b.offset_right = -8.0
	b.offset_top = 8.0
	b.offset_bottom = 8.0 + COIN_PANEL_H
	b.tooltip_text = "Koin — klik untuk buka tas [B]"
	_style_button(b)

	var icon := TextureRect.new()
	icon.texture = DataManager.coin_icon()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(8, 7)
	icon.size = Vector2(22, 22)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)

	coins_label = _label(str(GameManager.coins), b)
	coins_label.position = Vector2(36, 0)
	coins_label.size = Vector2(84, COIN_PANEL_H)
	coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coins_label.add_theme_font_size_override("font_size", 19)
	coins_label.add_theme_color_override("font_color", COL_TEXT)

	b.pressed.connect(_on_inventory_pressed)
	return b

## Slot equip pinggir kanan: i=0 pancingan (atas), i=1 umpan (bawah).
func _build_slot(i: int) -> void:
	var b := Button.new()
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 0.5
	b.anchor_bottom = 0.5
	b.offset_left = -8.0 - SLOT_SIZE
	b.offset_right = -8.0
	if i == 0:
		b.offset_top = -(SLOT_SIZE + SLOT_GAP * 0.5)
		b.offset_bottom = -SLOT_GAP * 0.5
	else:
		b.offset_top = SLOT_GAP * 0.5
		b.offset_bottom = SLOT_SIZE + SLOT_GAP * 0.5
	b.tooltip_text = "Pancingan" if i == 0 else "Umpan"
	_style_button(b)
	b.pressed.connect(_on_equip_slot.bind(i))

	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2((SLOT_SIZE - SLOT_ICON_SIZE) * 0.5, (SLOT_SIZE - SLOT_ICON_SIZE) * 0.5)
	icon.size = Vector2(SLOT_ICON_SIZE, SLOT_ICON_SIZE)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.visible = false
	b.add_child(icon)

	var cnt := Label.new()
	cnt.position = Vector2(SLOT_SIZE - 28, SLOT_SIZE - 18)
	cnt.size = Vector2(24, 14)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cnt.add_theme_font_size_override("font_size", 10)
	cnt.add_theme_color_override("font_color", COL_TEXT)
	cnt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	cnt.add_theme_constant_override("shadow_offset_x", 1)
	cnt.add_theme_constant_override("shadow_offset_y", 1)
	cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cnt.visible = false
	b.add_child(cnt)

	add_child(b)
	slot_buttons.append(b)
	slot_icons.append(icon)
	slot_counts.append(cnt)

## Klik slot equip (0 = pancingan, 1 = umpan) membuka roda pilihan khusus jenis itu.
func _on_equip_slot(i: int) -> void:
	if GameManager.fishing_active or GameUI.shop.visible or GameUI.minigame.visible:
		return
	GameUI.open_equip_wheel("rod" if i == 0 else "bait")

## Pill koin: klik = buka/tutup tas.
func _on_inventory_pressed() -> void:
	if GameManager.fishing_active or GameUI.shop.visible or GameUI.minigame.visible:
		return
	GameUI.toggle_bag()

func _on_coins_updated(c: int) -> void:
	coins_label.text = str(c)
	if not is_inside_tree():
		return
	coin_panel.pivot_offset = coin_panel.size * 0.5
	coin_panel.scale = Vector2(1.15, 1.15)
	coins_label.modulate = Color(1.6, 1.4, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(coin_panel, "scale", Vector2.ONE, 0.2)
	tw.tween_property(coins_label, "modulate", Color.WHITE, 0.2)

func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text
	prompt_panel.visible = text != ""

func _on_notify(msg: String) -> void:
	notify_label.text = msg
	notify_panel.visible = true
	_notify_timer = 2.0

func _refresh_equip() -> void:
	var rod := GameManager.active_rod()
	_set_slot(0, rod, 1, false)
	var bait := GameManager.active_bait
	_set_slot(1, bait, GameManager.item_count(bait) if bait != "" else 0, true)

func _set_slot(i: int, item_id: String, count: int, show_count: bool) -> void:
	var filled := item_id != "" and count > 0
	var tex: Texture2D = DataManager.item_icon(item_id) if filled else null
	slot_icons[i].texture = tex
	slot_icons[i].visible = tex != null
	slot_counts[i].visible = filled and show_count
	slot_counts[i].text = "x%d" % count
	slot_buttons[i].modulate = Color.WHITE if filled else Color(1, 1, 1, 0.45)
	if filled:
		slot_buttons[i].tooltip_text = "%s: %s%s — klik: pilih %s" % [
			"Pancingan" if i == 0 else "Umpan",
			DataManager.display_name(item_id),
			(" x%d" % count) if show_count else "",
			"pancingan" if i == 0 else "umpan",
		]
	else:
		slot_buttons[i].tooltip_text = ("Belum punya pancingan — klik: pilih pancingan" if i == 0
			else "Umpan belum dipasang — klik: pilih umpan")
