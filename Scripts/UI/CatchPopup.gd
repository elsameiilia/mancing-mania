extends Control
class_name CatchPopup
## Popup "you got:" saat ikan didapat. Ikan sudah auto masuk tas (FishingMachine),
## popup ini cuma menampilkan hasilnya.

const SHOW_TIME := 3.0

var _icon: TextureRect
var _label: Label
var _timer := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -130.0
	panel.offset_right = 130.0
	panel.offset_top = -110.0
	panel.offset_bottom = 110.0
	add_child(panel)

	var title := Label.new()
	title.text = "you got:"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 14)
	panel.add_child(title)

	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.position = Vector2(65, 36)
	_icon.size = Vector2(130, 100)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_icon)

	_label = Label.new()
	_label.position = Vector2(14, 146)
	_label.size = Vector2(232, 26)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 15)
	panel.add_child(_label)

	SignalBus.fish_caught.connect(show_catch)

func show_catch(item_id: String, _quantity: int) -> void:
	_icon.texture = DataManager.item_icon(item_id)
	var rarity := DataManager.rarity_of(item_id)
	_label.text = "%s | %s" % [DataManager.display_name(item_id), rarity]
	_label.add_theme_color_override("font_color", DataManager.rarity_color(rarity))
	visible = true
	_timer = SHOW_TIME

func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		visible = false
