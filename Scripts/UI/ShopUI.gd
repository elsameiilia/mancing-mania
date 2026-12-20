extends Control
class_name ShopUI
## Toko gaya Stardew: 1 bangunan, portrait + kotak dialog di kiri, tab Beli/Jual di kanan.
## Buka peta lewat UnlockBooth di map (bukan di toko). F tutup, E khusus equip di tas.

const DEFAULT_HELLO := [
	"Ada yang bisa dibantu?",
	"Mau beli atau jual?",
]
const DEFAULT_BUY := [
	"Tangkep ikan banyak banyak ye!",
	"Umpan seger nih, borong aja!",
	"Pancingan pro bikin bar mancing lebih panjang lho!",
]
const DEFAULT_SELL := [
	"Mantep nih ikan!",
	"Wih, ikannya gede-gede! Sini aku beli.",
	"Lumayan nih buat lauk keluarga.",
]

const PORTRAIT_TEX := "res://Assets/Sprites/World/shopkeeper.png"

var _zone: Node = null
var _tab := "buy"
var _group := ButtonGroup.new()
var _tab_buy: Button
var _tab_sell: Button
var _list: VBoxContainer
var _coins_label: Label
var _keeper_label: Label
var _dialogue_label: Label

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
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -190
	panel.offset_bottom = 190
	add_child(panel)

	var title := Label.new()
	title.text = "TOKO BLATER"
	title.position = Vector2(16, 10)
	title.add_theme_font_size_override("font_size", 16)
	panel.add_child(title)

	_coins_label = Label.new()
	_coins_label.position = Vector2(430, 12)
	_coins_label.size = Vector2(154, 20)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coins_label.add_theme_font_size_override("font_size", 13)
	panel.add_child(_coins_label)

	# --- Kolom kiri: portrait + dialog ---
	var portrait_frame := Panel.new()
	portrait_frame.position = Vector2(16, 44)
	portrait_frame.size = Vector2(148, 148)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.16, 0.13, 0.11, 1.0)
	frame_sb.border_color = Color(0.55, 0.4, 0.25, 1.0)
	frame_sb.set_border_width_all(3)
	portrait_frame.add_theme_stylebox_override("panel", frame_sb)
	panel.add_child(portrait_frame)

	var portrait := TextureRect.new()
	portrait.texture = load(PORTRAIT_TEX)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(12, 12)
	portrait.size = Vector2(124, 124)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)

	_keeper_label = Label.new()
	_keeper_label.position = Vector2(16, 198)
	_keeper_label.size = Vector2(148, 20)
	_keeper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keeper_label.add_theme_font_size_override("font_size", 13)
	_keeper_label.modulate = Color(1.0, 0.9, 0.7)
	panel.add_child(_keeper_label)

	var dialog_panel := Panel.new()
	dialog_panel.position = Vector2(16, 224)
	dialog_panel.size = Vector2(148, 150)
	var dialog_sb := StyleBoxFlat.new()
	dialog_sb.bg_color = Color(0.95, 0.9, 0.78, 1.0)
	dialog_sb.border_color = Color(0.45, 0.32, 0.2, 1.0)
	dialog_sb.set_border_width_all(3)
	dialog_sb.set_corner_radius_all(6)
	dialog_panel.add_theme_stylebox_override("panel", dialog_sb)
	panel.add_child(dialog_panel)

	_dialogue_label = Label.new()
	_dialogue_label.position = Vector2(10, 8)
	_dialogue_label.size = Vector2(128, 134)
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.add_theme_font_size_override("font_size", 13)
	_dialogue_label.add_theme_color_override("font_color", Color(0.2, 0.14, 0.1))
	dialog_panel.add_child(_dialogue_label)

	# --- Kolom kanan: tab + daftar ---
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(180, 44)
	tabs.size = Vector2(404, 30)
	tabs.add_theme_constant_override("separation", 8)
	panel.add_child(tabs)

	_tab_buy = Button.new()
	_tab_buy.text = "Beli"
	_tab_buy.custom_minimum_size = Vector2(96, 30)
	_tab_buy.toggle_mode = true
	_tab_buy.button_group = _group
	_tab_buy.pressed.connect(_switch_tab.bind("buy"))
	tabs.add_child(_tab_buy)

	_tab_sell = Button.new()
	_tab_sell.text = "Jual"
	_tab_sell.custom_minimum_size = Vector2(96, 30)
	_tab_sell.toggle_mode = true
	_tab_sell.button_group = _group
	_tab_sell.pressed.connect(_switch_tab.bind("sell"))
	tabs.add_child(_tab_sell)

	var hint := Label.new()
	hint.text = "F tutup"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	tabs.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(180, 84)
	scroll.size = Vector2(404, 290)
	panel.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	SignalBus.coins_updated.connect(func(c: int): _coins_label.text = "Koin: %d" % c)

func open(zone: Node = null) -> void:
	_zone = zone
	_tab = "buy"
	visible = true
	_sync_zone_info()
	_say("hello")
	_refresh_tabs()
	_rebuild()

func close() -> void:
	visible = false

func _sync_zone_info() -> void:
	var keeper := "Pak Toko"
	if _zone != null:
		var n = _zone.get("shopkeeper_name")
		if n is String and n != "":
			keeper = n
	_keeper_label.text = keeper
	_coins_label.text = "Koin: %d" % GameManager.coins

func _random_line(kind: String) -> String:
	var lines: Array = []
	if _zone != null and _zone.has_method("random_line"):
		lines = _lines_from_zone(kind)
	if lines.is_empty():
		match kind:
			"buy": lines = DEFAULT_BUY
			"sell": lines = DEFAULT_SELL
			_: lines = DEFAULT_HELLO
	if lines.is_empty():
		return ""
	return str(lines[randi() % lines.size()])

func _lines_from_zone(kind: String) -> Array:
	if _zone == null:
		return []
	var v = _zone.get(kind + "_lines")
	if v is Array:
		return v
	return []

func _say(kind: String) -> void:
	_dialogue_label.text = _random_line(kind)

func _switch_tab(tab: String) -> void:
	_tab = tab
	_say(tab)
	_refresh_tabs()
	_rebuild()

func _refresh_tabs() -> void:
	_tab_buy.button_pressed = _tab == "buy"
	_tab_sell.button_pressed = _tab == "sell"
	_coins_label.text = "Koin: %d" % GameManager.coins

func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _tab == "buy":
		_build_buy()
	else:
		_build_sell()
	_coins_label.text = "Koin: %d" % GameManager.coins

func _build_buy() -> void:
	_header("UMPAN")
	for id in DataManager.BAITS:
		_row("%s  (Can -%d%% | rare +%d%%)" % [DataManager.BAITS[id]["name"],
			DataManager.bait_trash_reduction(id), DataManager.bait_rare_bonus(id)],
			"%d koin" % int(DataManager.BAITS[id]["price"]), "Beli", _buy.bind(id))
	_header("PANCINGAN")
	var any_rod := false
	for id in DataManager.RODS:
		if GameManager.bag_find(id) >= 0:
			continue
		any_rod = true
		_row(str(DataManager.RODS[id]["name"]),
			"%d koin" % int(DataManager.RODS[id]["price"]), "Beli", _buy.bind(id))
	if not any_rod:
		_label("( sudah punya semua pancingan )")

func _build_sell() -> void:
	var any_fish := false
	for e in GameManager.bag:
		var id: String = e["item_id"]
		if not DataManager.FISH.has(id):
			continue
		var qty := int(e["quantity"])
		var value := qty * DataManager.sell_price(id)
		if value <= 0:
			continue
		any_fish = true
		_row("%s x%d" % [DataManager.display_name(id), qty],
			"%d koin" % value, "Jual", _sell.bind(id))
	if not any_fish:
		_label("( belum ada ikan )")

func _header(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.modulate = Color(1.0, 0.85, 0.4)
	_list.add_child(l)

func _label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	_list.add_child(l)

func _row(title: String, price: String, btn_text: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_lbl := Label.new()
	name_lbl.text = title
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(name_lbl)
	var price_lbl := Label.new()
	price_lbl.text = price
	price_lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(price_lbl)
	var btn := Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(56, 24)
	btn.pressed.connect(cb)
	row.add_child(btn)
	_list.add_child(row)

func _sell(id: String) -> void:
	var idx := GameManager.bag_find(id)
	if idx < 0:
		return
	var qty := int(GameManager.bag[idx]["quantity"])
	var value := qty * DataManager.sell_price(id)
	GameManager.remove_item(id, qty)
	GameManager.add_coins(value)
	SFX.play("coin")
	GameManager.notify("Jual %s +%d koin" % [DataManager.display_name(id), value])
	_say("sell")
	_rebuild()

func _buy(id: String) -> void:
	var price := DataManager.price_of(id)
	if price < 0:
		return
	if GameManager.bag_full_for(id):
		GameManager.notify("Tas penuh")
		return
	if not GameManager.spend_coins(price):
		GameManager.notify("Koin kurang")
		return
	GameManager.add_item(id, 1)
	SFX.play("coin")
	GameManager.notify("Beli %s" % DataManager.display_name(id))
	_say("buy")
	_rebuild()
