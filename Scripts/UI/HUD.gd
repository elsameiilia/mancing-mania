extends Control
class_name HUD
## HUD — koin, 2 slot equip, prompt zona, notifikasi.

var coins_label: Label
var prompt_label: Label
var notify_label: Label
var slot_labels: Array[Label] = []
var _notify_timer := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	coins_label = _label("Koin: 0")
	coins_label.position = Vector2(10, 8)
	coins_label.add_theme_font_size_override("font_size", 18)
	coins_label.text = "Koin: %d" % GameManager.coins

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

	SignalBus.coins_updated.connect(func(c: int): coins_label.text = "Koin: %d" % c)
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

func _on_notify(msg: String) -> void:
	notify_label.text = msg
	notify_label.visible = true
	_notify_timer = 2.0

func _refresh_equip() -> void:
	for i in 2:
		var id: String = GameManager.equipped[i]
		if id == "":
			slot_labels[i].text = "[ kosong ]"
			continue
		var qty := 0
		var idx := GameManager.bag_find(id)
		if idx >= 0:
			qty = int(GameManager.bag[idx]["quantity"])
		slot_labels[i].text = "%s\nx%d" % [DataManager.display_name(id), qty]
