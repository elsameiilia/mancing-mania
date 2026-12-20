extends Control
class_name HUD
## HUD — koin, 2 slot equip, prompt zona, notifikasi.

var coins_label: Label
var coin_panel: Panel
var prompt_label: Label
var notify_label: Label
var slot_labels: Array[Label] = []
var _notify_timer := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Pill koin: panel rounded + ikon coin.png + angka.
	coin_panel = Panel.new()
	coin_panel.position = Vector2(8, 8)
	coin_panel.size = Vector2(128, 38)
	coin_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin_sb := StyleBoxFlat.new()
	coin_sb.bg_color = Color(0.12, 0.10, 0.08, 0.85)
	coin_sb.border_color = Color(0.85, 0.68, 0.30, 1.0)
	coin_sb.set_border_width_all(2)
	coin_sb.set_corner_radius_all(8)
	coin_panel.add_theme_stylebox_override("panel", coin_sb)
	add_child(coin_panel)

	var coin_icon := TextureRect.new()
	coin_icon.texture = DataManager.coin_icon()
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.position = Vector2(8, 8)
	coin_icon.size = Vector2(22, 22)
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_panel.add_child(coin_icon)

	coins_label = _label("0")
	coins_label.reparent(coin_panel)
	coins_label.position = Vector2(36, 5)
	coins_label.size = Vector2(84, 28)
	coins_label.add_theme_font_size_override("font_size", 19)
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	coins_label.text = str(GameManager.coins)

	prompt_label = _label("")
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_bottom = 1.0
	prompt_label.offset_left = -240
	prompt_label.offset_right = 240
	prompt_label.offset_top = -44
	prompt_label.offset_bottom = -16
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 16)

	notify_label = _label("")
	notify_label.anchor_left = 0.5
	notify_label.anchor_right = 0.5
	notify_label.offset_left = -260
	notify_label.offset_right = 260
	notify_label.offset_top = 8
	notify_label.offset_bottom = 34
	notify_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notify_label.add_theme_font_size_override("font_size", 15)
	notify_label.visible = false

	for i in 2:
		slot_labels.append(_slot_panel(i))

	SignalBus.coins_updated.connect(_on_coins_updated)
	SignalBus.prompt_changed.connect(func(t: String): prompt_label.text = t)
	SignalBus.notify.connect(_on_notify)
	SignalBus.equipped_slots_updated.connect(_refresh_equip)
	SignalBus.bag_updated.connect(_refresh_equip)
	_refresh_equip()

func _process(delta: float) -> void:
	if _notify_timer > 0.0:
		_notify_timer -= delta
		if _notify_timer <= 0.0:
			notify_label.visible = false

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

## Placeholder slot equip kanan-atas. Ganti dengan ikon asli (game_guide.md §9).
func _slot_panel(i: int) -> Label:
	var p := Panel.new()
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.offset_right = -8.0 - i * 136.0
	p.offset_left = p.offset_right - 128.0
	p.offset_top = 8.0
	p.offset_bottom = 60.0
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 11)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	add_child(p)
	return l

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

func _on_notify(msg: String) -> void:
	notify_label.text = msg
	notify_label.visible = true
	_notify_timer = 2.0

func _refresh_equip() -> void:
	var rod := GameManager.active_rod()
	if rod == "":
		slot_labels[0].text = "[ kosong ]"
	else:
		slot_labels[0].text = "%s\nx1" % DataManager.display_name(rod)
	var bait := GameManager.active_bait
	if bait == "":
		slot_labels[1].text = "[ kosong ]"
	else:
		slot_labels[1].text = "%s\nx%d" % [DataManager.display_name(bait), GameManager.item_count(bait)]
