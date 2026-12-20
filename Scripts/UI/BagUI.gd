extends Control
class_name BagUI
## Bag 15 slot (game_guide.md §4.A). Klik slot pilih, E = equip/unequip, B = tutup.

const MAX_SLOTS := 15

var _selected := -1
var _slots: Array[Button] = []
var _info: Label
var _group := ButtonGroup.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190
	panel.offset_right = 190
	panel.offset_top = -170
	panel.offset_bottom = 170
	add_child(panel)

	var title := Label.new()
	title.text = "TAS  (B tutup / E equip)"
	title.position = Vector2(14, 8)
	title.add_theme_font_size_override("font_size", 15)
	panel.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(14, 40)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	panel.add_child(grid)

	for i in MAX_SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(112, 62)
		b.toggle_mode = true
		b.button_group = _group
		b.clip_text = true
		b.pressed.connect(_on_slot_pressed.bind(i))
		grid.add_child(b)
		_slots.append(b)

	_info = Label.new()
	_info.position = Vector2(14, 306)
	_info.add_theme_font_size_override("font_size", 12)
	panel.add_child(_info)

	SignalBus.bag_updated.connect(_refresh)
	SignalBus.equipped_slots_updated.connect(_refresh)
	_refresh()

func open() -> void:
	visible = true
	_refresh()

func close() -> void:
	visible = false

func _on_slot_pressed(i: int) -> void:
	_selected = i
	_refresh()

func equip_selected() -> void:
	if _selected < 0 or _selected >= GameManager.bag.size():
		GameManager.notify("Pilih item dulu (klik slot)")
		return
	var id: String = GameManager.bag[_selected]["item_id"]
	if GameManager.toggle_equip(id):
		SFX.play("ui")
	else:
		GameManager.notify("Tidak bisa di-equip")

func _refresh() -> void:
	if not visible:
		return
	for i in MAX_SLOTS:
		if i < GameManager.bag.size():
			var e = GameManager.bag[i]
			var id: String = e["item_id"]
			var txt := "%s\nx%d" % [DataManager.display_name(id), int(e["quantity"])]
			if e["is_equipped"]:
				txt = "[E] " + txt
			_slots[i].text = txt
			_slots[i].icon = DataManager.item_icon(id)
			_slots[i].icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_slots[i].expand_icon = false
			_slots[i].add_theme_color_override("font_color", _item_color(id))
			_slots[i].button_pressed = (i == _selected)
		else:
			_slots[i].text = ""
			_slots[i].icon = null
			_slots[i].button_pressed = false
	_info.text = "Slot terpilih: %d / %d" % [(_selected + 1) if _selected >= 0 else 0, GameManager.bag.size()]

## Warna placeholder per rarity (game_guide.md §9 — ganti dengan ikon asli).
func _item_color(id: String) -> Color:
	if DataManager.FISH.has(id):
		return DataManager.rarity_color(str(DataManager.FISH[id]["rarity"]))
	if id.begins_with("bait_"):
		return Color(0.55, 0.85, 0.55)
	if id.begins_with("rod_"):
		return Color(0.85, 0.7, 0.45)
	return Color.WHITE
