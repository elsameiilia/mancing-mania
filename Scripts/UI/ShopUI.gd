extends Control
class_name ShopUI
## Toko (game_guide.md §7): jual ikan, beli umpan/pancingan, buka peta.

var _list: VBoxContainer
var _coins_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = -230
	panel.offset_bottom = 230
	add_child(panel)

	var title := Label.new()
	title.text = "TOKO BLATER  (F tutup)"
	title.position = Vector2(14, 8)
	title.add_theme_font_size_override("font_size", 15)
	panel.add_child(title)

	_coins_label = Label.new()
	_coins_label.position = Vector2(14, 32)
	_coins_label.add_theme_font_size_override("font_size", 13)
	panel.add_child(_coins_label)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 58)
	scroll.custom_minimum_size = Vector2(382, 390)
	panel.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	SignalBus.coins_updated.connect(func(c: int): _coins_label.text = "Koin: %d" % c)

func open() -> void:
	visible = true
	_rebuild()

func close() -> void:
	visible = false

func _rebuild() -> void:
	_coins_label.text = "Koin: %d" % GameManager.coins
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()

	_header("JUAL IKAN")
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

	_header("BELI UMUM")
	for id in DataManager.BAITS:
		var bonus := int(round(float(DataManager.BAITS[id]["bonus"]) * 100.0))
		_row("%s  (+%d%% rarity)" % [DataManager.BAITS[id]["name"], bonus],
			"%d koin" % int(DataManager.BAITS[id]["price"]), "Beli", _buy.bind(id))

	_header("PANCINGAN")
	for id in DataManager.RODS:
		if GameManager.bag_find(id) >= 0:
			continue
		_row(str(DataManager.RODS[id]["name"]),
			"%d koin" % int(DataManager.RODS[id]["price"]), "Beli", _buy.bind(id))

	_header("BUKA PETA")
	var any_locked := false
	for map_id in DataManager.MAPS:
		if GameManager.is_map_unlocked(map_id):
			continue
		any_locked = true
		var cost := int(DataManager.MAPS[map_id]["unlock_cost"])
		_row(str(DataManager.MAPS[map_id]["name"]),
			"%d koin" % cost, "Buka", _unlock.bind(map_id))
	if not any_locked:
		_label("( semua peta terbuka )")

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
	_rebuild()

func _unlock(map_id: String) -> void:
	if GameManager.try_unlock_map(map_id):
		SFX.play("coin")
		GameManager.notify("Terbuka: " + str(DataManager.MAPS[map_id]["name"]))
	else:
		GameManager.notify("Koin kurang")
	_rebuild()
