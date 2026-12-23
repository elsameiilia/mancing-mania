extends Control
class_name ShopUI
## Toko gaya tutorial: header TOKO BLATER + koin, tab Beli [Q] / Jual [R],
## daftar item + panel detail dengan stepper jumlah & tombol aksi [Enter].
## Box dialog keeper tetap ada di kolom kiri (default "Selamat datang!", sama dengan
## dialog ShopZone di map, berubah saat beli/jual lalu balik default). F / Esc menutup toko,
## tombol X kanan-atas panel / klik area kosong di luar panel juga menutup.

const DEFAULT_HELLO := "Selamat datang!"
const DEFAULT_BUY := "Mantap, mampir lagi mas!"
const DEFAULT_SELL := "Loh ya boleh lah wong ditawarin."
const LINE_HOLD_TIME := 3.5      # detik sebelum dialog transien balik ke default
const PANEL_W := 880.0
const PANEL_H := 400.0
const ROW_H := 40.0
const CLOSE_BTN_SIZE := 26.0
const CLOSE_BTN_POS := Vector2(PANEL_W - CLOSE_BTN_SIZE - 10.0, 10.0)
const PORTRAIT_TEX := "res://Assets/Sprites/World/shopkeeper.png"
const HINT_TEXT := "Panah pilih · Enter aksi · klik luar/[×] · [F]/[Esc] tutup"

const COL_BG := Color(0.13, 0.11, 0.09, 0.98)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_CARD_BG := Color(0.19, 0.16, 0.13, 0.98)
const COL_CARD_BORDER := Color(0.42, 0.33, 0.22, 1.0)
const COL_ROW_BG := Color(0.17, 0.15, 0.12, 0.98)
const COL_ROW_BORDER := Color(0.32, 0.26, 0.19, 1.0)
const COL_ROW_SEL := Color(0.27, 0.22, 0.14, 0.98)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)
const COL_TEXT := Color(0.95, 0.95, 0.95, 1.0)
const COL_DIM := Color(1.0, 1.0, 1.0, 0.55)

var _zone: Node = null
var _tab := "buy"
var _group := ButtonGroup.new()
var _row_group := ButtonGroup.new()
var _dim: ColorRect
var _panel: Panel
var _close_btn: Button
var _tab_buy: Button
var _tab_sell: Button
var _hint_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _coins_label: Label
var _keeper_label: Label
var _dialogue_label: Label
var _rows: Array = []          # [{ "kind": "buy"/"sell", "id": String, "btn": Button }]
var _sel_kind := ""
var _sel_id := ""
var _qty := 1
var _revert_timer := 0.0
var _last_vo := ""

var _d_icon: TextureRect
var _d_name: Label
var _d_meta: Label
var _d_owned: Label
var _qty_label: Label
var _minus_btn: Button
var _plus_btn: Button
var _max_btn: Button
var _total_label: Label
var _action_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_backdrop_gui_input)
	add_child(_dim)

	_panel = Panel.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -PANEL_W * 0.5
	_panel.offset_right = PANEL_W * 0.5
	_panel.offset_top = -PANEL_H * 0.5
	_panel.offset_bottom = PANEL_H * 0.5
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_BORDER, 3, 4))
	add_child(_panel)

	_build_left_column(_panel)
	_build_right_column(_panel)
	_build_close_button()

	SignalBus.coins_updated.connect(_on_coins_updated)

# --- kolom kiri: potret keeper + nama + box dialog ---

func _build_left_column(panel: Panel) -> void:
	var portrait_frame := Panel.new()
	portrait_frame.position = Vector2(16, 14)
	portrait_frame.size = Vector2(156, 156)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_theme_stylebox_override("panel", _sb(Color(0.16, 0.13, 0.11, 1.0), COL_BORDER, 3, 4))
	panel.add_child(portrait_frame)

	var portrait := TextureRect.new()
	portrait.texture = load(PORTRAIT_TEX)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(8, 8)
	portrait.size = Vector2(140, 140)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)

	_keeper_label = _label("Pak Toko", 13)
	_keeper_label.position = Vector2(16, 176)
	_keeper_label.size = Vector2(156, 20)
	_keeper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keeper_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	panel.add_child(_keeper_label)

	var dialog_panel := Panel.new()
	dialog_panel.position = Vector2(16, 200)
	dialog_panel.size = Vector2(156, 186)
	dialog_panel.add_theme_stylebox_override("panel", _sb(Color(0.95, 0.9, 0.78, 1.0), Color(0.45, 0.32, 0.2, 1.0), 3, 4))
	panel.add_child(dialog_panel)

	_dialogue_label = _label("", 12)
	_dialogue_label.position = Vector2(10, 8)
	_dialogue_label.size = Vector2(136, 170)
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.add_theme_color_override("font_color", Color(0.2, 0.14, 0.1))
	dialog_panel.add_child(_dialogue_label)

# --- kanan: header, tab, list, detail (gaya demo tutorial) ---

func _build_right_column(panel: Panel) -> void:
	var header_icon := TextureRect.new()
	header_icon.texture = load(PORTRAIT_TEX)
	header_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_icon.position = Vector2(192, 12)
	header_icon.size = Vector2(28, 28)
	header_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(header_icon)

	var title := _label("TOKO BLATER", 18)
	title.position = Vector2(228, 10)
	title.size = Vector2(240, 32)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_GOLD)
	panel.add_child(title)

	# Pill koin kanan-atas (ikon coin.png + angka, sama seperti HUD), digeser sedikit
	# ke kiri supaya tidak menumpuk tombol tutup [×] di pojok panel.
	var coin_panel := Panel.new()
	coin_panel.position = Vector2(CLOSE_BTN_POS.x - 12.0 - 160.0, 10)
	coin_panel.size = Vector2(160, 34)
	coin_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_panel.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.10, 0.08, 0.98), COL_GOLD, 1, 4))
	panel.add_child(coin_panel)

	var coin_icon := TextureRect.new()
	coin_icon.texture = DataManager.coin_icon()
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.position = Vector2(8, 5)
	coin_icon.size = Vector2(24, 24)
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_panel.add_child(coin_icon)

	_coins_label = _label("0", 17)
	_coins_label.position = Vector2(40, 3)
	_coins_label.size = Vector2(112, 28)
	_coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	coin_panel.add_child(_coins_label)

	_tab_buy = _tab_button("Beli [Q]")
	_tab_buy.position = Vector2(192, 54)
	_tab_buy.size = Vector2(132, 32)
	_tab_buy.pressed.connect(_switch_tab.bind("buy"))
	panel.add_child(_tab_buy)

	_tab_sell = _tab_button("Jual [R]")
	_tab_sell.position = Vector2(332, 54)
	_tab_sell.size = Vector2(132, 32)
	_tab_sell.pressed.connect(_switch_tab.bind("sell"))
	panel.add_child(_tab_sell)

	_hint_label = _label(HINT_TEXT, 11)
	_hint_label.position = Vector2(476, 56)
	_hint_label.size = Vector2(388, 28)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_color_override("font_color", COL_DIM)
	panel.add_child(_hint_label)

	# List scroll di tengah.
	var list_panel := Panel.new()
	list_panel.position = Vector2(192, 94)
	list_panel.size = Vector2(372, 292)
	list_panel.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 4))
	panel.add_child(list_panel)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(8, 8)
	_scroll.size = Vector2(356, 276)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)

	# Panel detail di kanan.
	var detail := Panel.new()
	detail.position = Vector2(576, 94)
	detail.size = Vector2(288, 292)
	detail.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 4))
	panel.add_child(detail)

	_d_icon = TextureRect.new()
	_d_icon.position = Vector2(14, 14)
	_d_icon.size = Vector2(52, 52)
	_d_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_d_icon)

	_d_name = _label("", 15)
	_d_name.position = Vector2(78, 14)
	_d_name.size = Vector2(196, 44)
	_d_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_d_name)

	_d_meta = _label("", 12)
	_d_meta.position = Vector2(14, 76)
	_d_meta.size = Vector2(260, 38)
	_d_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_meta.modulate = Color(1, 1, 1, 0.82)
	detail.add_child(_d_meta)

	_d_owned = _label("", 12)
	_d_owned.position = Vector2(14, 118)
	_d_owned.size = Vector2(260, 20)
	_d_owned.modulate = Color(1, 1, 1, 0.7)
	detail.add_child(_d_owned)

	_minus_btn = _btn("-", Vector2(14, 146), Vector2(40, 32), 16)
	_minus_btn.pressed.connect(_on_minus)
	detail.add_child(_minus_btn)

	var qty_box := Panel.new()
	qty_box.position = Vector2(58, 146)
	qty_box.size = Vector2(76, 32)
	qty_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qty_box.add_theme_stylebox_override("panel", _sb(Color(0.11, 0.10, 0.09, 0.98), COL_CARD_BORDER, 1, 3))
	detail.add_child(qty_box)

	_qty_label = _label("1", 16)
	_qty_label.position = Vector2(58, 146)
	_qty_label.size = Vector2(76, 32)
	_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.add_child(_qty_label)

	_plus_btn = _btn("+", Vector2(138, 146), Vector2(40, 32), 16)
	_plus_btn.pressed.connect(_on_plus)
	detail.add_child(_plus_btn)

	_max_btn = _btn("Maks", Vector2(184, 146), Vector2(90, 32), 13)
	_max_btn.pressed.connect(_on_max_qty)
	detail.add_child(_max_btn)

	_total_label = _label("", 13)
	_total_label.position = Vector2(14, 192)
	_total_label.size = Vector2(260, 20)
	_total_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	detail.add_child(_total_label)

	_action_btn = _btn("Beli [Enter]", Vector2(14, 222), Vector2(260, 46), 15)
	_action_btn.pressed.connect(_on_action)
	detail.add_child(_action_btn)

## Tombol [×] di sudut kanan-atas panel: tutup toko (sama dengan [Esc]/[F]).
func _build_close_button() -> void:
	_close_btn = _btn("×", CLOSE_BTN_POS, Vector2(CLOSE_BTN_SIZE, CLOSE_BTN_SIZE), 14)
	_close_btn.tooltip_text = "Tutup toko [Esc]"
	_close_btn.add_theme_color_override("font_color", COL_TEXT)
	_close_btn.add_theme_color_override("font_hover_color", COL_GOLD)
	_close_btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	_close_btn.pressed.connect(_on_close_pressed)
	_panel.add_child(_close_btn)
	# Ukuran di-set setelah masuk tree supaya tombol persis kotak 26x26
	# (tidak ikut minimum size margin tema default), sama seperti tombol X tas.
	_close_btn.size = Vector2(CLOSE_BTN_SIZE, CLOSE_BTN_SIZE)

# --- lifecycle ---

## Klik area kosong (di luar panel toko) = tutup toko.
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_on_close_pressed()

## Tutup toko + SFX/VO; dipakai tombol [×] dan klik area luar panel.
func _on_close_pressed() -> void:
	if not visible:
		return
	close()

func open(zone: Node = null) -> void:
	_zone = zone
	_tab = "buy"
	_sel_kind = ""
	_sel_id = ""
	_qty = 1
	visible = true
	SFX.bgm_overlay("bgm_shop")
	_sync_zone_info()
	_set_line("hello")
	_refresh_tabs()
	_rebuild()

func close() -> void:
	if not visible:
		return
	visible = false
	SFX.clear_bgm_overlay()
	# Tutup toko: potong VO jual/beli/sapa yang mungkin masih jalan, lalu tick + salam penutup.
	for k in ["vo_shop_hello", "vo_shop_buy", "vo_shop_sell"]:
		SFX.stop(k)
	SFX.play("ui", -6.0)
	SFX.play("vo_shop_bye")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("shop_tab_buy"):
		_switch_tab("buy")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("shop_tab_sell"):
		_switch_tab("sell")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_up"):
		_move_selection(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down"):
		_move_selection(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("shop_action"):
		if _sel_id != "" and not _action_btn.disabled:
			_on_action()
		get_viewport().set_input_as_handled()

## Pindah baris terpilih pakai panah atas/bawah (clamp di ujung, list ikut scroll).
func _move_selection(dir: int) -> void:
	if _rows.is_empty():
		return
	var cur := -1
	for i in _rows.size():
		if _rows[i]["kind"] == _sel_kind and _rows[i]["id"] == _sel_id:
			cur = i
			break
	var nxt := 0 if cur < 0 else clampi(cur + dir, 0, _rows.size() - 1)
	if nxt == cur:
		return
	var r: Dictionary = _rows[nxt]
	_sel_kind = str(r["kind"])
	_sel_id = str(r["id"])
	_qty = 1
	_refresh_selection()
	_refresh_detail()
	var b = r["btn"]
	if b is Control:
		_scroll.ensure_control_visible(b)
	SFX.play("ui", -6.0)

func _process(delta: float) -> void:
	if not visible:
		return
	if _revert_timer > 0.0:
		_revert_timer -= delta
		if _revert_timer <= 0.0:
			_revert_timer = 0.0
			_last_vo = ""
			_dialogue_label.text = _random_line("hello")

func _sync_zone_info() -> void:
	var keeper := "Pak Toko"
	if _zone != null and is_instance_valid(_zone):
		var n = _zone.get("shopkeeper_name")
		if n is String and n != "":
			keeper = n
	_keeper_label.text = keeper
	_coins_label.text = str(GameManager.coins)

func _on_coins_updated(c: int) -> void:
	_coins_label.text = str(c)
	if visible:
		_refresh_detail()

# --- dialog ---

func _random_line(kind: String) -> String:
	if _zone != null and is_instance_valid(_zone) and _zone.has_method("random_line"):
		var s := str(_zone.random_line(kind))
		if s != "":
			return s
	match kind:
		"buy":
			return DEFAULT_BUY
		"sell":
			return DEFAULT_SELL
	return DEFAULT_HELLO

## Set dialog + VO. VO hanya diputar kalau jenis dialog berubah (anti spam).
func _set_line(kind: String) -> void:
	if kind == "hello":
		_dialogue_label.text = _random_line("hello")
		_revert_timer = 0.0
		_last_vo = ""
		SFX.play("vo_shop_hello")
		return
	_dialogue_label.text = _random_line(kind)
	_revert_timer = LINE_HOLD_TIME
	if _last_vo != kind:
		SFX.play("vo_shop_" + kind)
		_last_vo = kind

func line_kind() -> String:
	if _dialogue_label.text == _random_line("hello"):
		return "hello"
	if _dialogue_label.text == _random_line("sell"):
		return "sell"
	return "buy"

# --- tabs ---

func _switch_tab(tab: String) -> void:
	if _tab == tab:
		return
	_tab = tab
	_sel_kind = ""
	_sel_id = ""
	_qty = 1
	SFX.play("ui")
	_refresh_tabs()
	_rebuild()

func _refresh_tabs() -> void:
	_tab_buy.button_pressed = _tab == "buy"
	_tab_sell.button_pressed = _tab == "sell"
	_coins_label.text = str(GameManager.coins)

# --- list ---

func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	if _tab == "buy":
		_build_buy()
	else:
		_build_sell()
	_coins_label.text = str(GameManager.coins)
	_restore_selection()

func _build_buy() -> void:
	_header("UMPAN")
	for id in DataManager.BAITS:
		_add_row("buy", id)
	_header("PANCINGAN")
	var any_rod := false
	for id in DataManager.RODS:
		if GameManager.bag_find(id) >= 0:
			continue
		_add_row("buy", id)
		any_rod = true
	if not any_rod:
		_placeholder_row("( sudah punya semua pancingan )")

func _build_sell() -> void:
	var any_fish := false
	var seen := {}
	for e in GameManager.bag:
		var id: String = e["item_id"]
		if seen.has(id) or not DataManager.FISH.has(id):
			continue
		seen[id] = true
		if DataManager.sell_price(id) <= 0 or GameManager.item_count(id) <= 0:
			continue
		_add_row("sell", id)
		any_fish = true
	if not any_fish:
		_placeholder_row("( belum ada ikan )")

func _header(text: String) -> void:
	var l := _label(text, 12)
	l.add_theme_color_override("font_color", COL_GOLD)
	l.custom_minimum_size = Vector2(0, 20)
	_list.add_child(l)

func _placeholder_row(text: String) -> void:
	var l := _label(text, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate = Color(1, 1, 1, 0.6)
	_list.add_child(l)

func _add_row(kind: String, id: String) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _row_group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := _sb(COL_ROW_BG, COL_ROW_BORDER, 1, 3)
	var hover := _sb(Color(0.21, 0.18, 0.14, 0.98), COL_GOLD, 1, 3)
	var sel := _sb(COL_ROW_SEL, COL_GOLD, 2, 3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_select.bind(kind, id))
	b.mouse_entered.connect(_select.bind(kind, id))
	_list.add_child(b)

	var icon := TextureRect.new()
	icon.texture = DataManager.item_icon(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(8, 6)
	icon.size = Vector2(28, 28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)

	var name_lbl := _label(DataManager.display_name(id), 13)
	name_lbl.anchor_right = 1.0
	name_lbl.offset_left = 44.0
	name_lbl.offset_right = -128.0
	name_lbl.offset_top = 10.0
	name_lbl.offset_bottom = 30.0
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	b.add_child(name_lbl)

	var qty_lbl := _label("", 12)
	qty_lbl.anchor_left = 1.0
	qty_lbl.anchor_right = 1.0
	qty_lbl.offset_left = -126.0
	qty_lbl.offset_right = -72.0
	qty_lbl.offset_top = 10.0
	qty_lbl.offset_bottom = 30.0
	qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty_lbl.modulate = Color(1, 1, 1, 0.7)
	b.add_child(qty_lbl)

	var price_lbl := _label("", 13)
	price_lbl.anchor_left = 1.0
	price_lbl.anchor_right = 1.0
	price_lbl.offset_left = -68.0
	price_lbl.offset_right = -10.0
	price_lbl.offset_top = 10.0
	price_lbl.offset_bottom = 30.0
	price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	b.add_child(price_lbl)

	if kind == "buy":
		var price := DataManager.price_of(id)
		price_lbl.text = "%d" % price
		qty_lbl.text = "x%d" % GameManager.item_count(id) if GameManager.item_count(id) > 0 else ""
	else:
		var count := GameManager.item_count(id)
		qty_lbl.text = "x%d" % count
		price_lbl.text = "%d" % (count * DataManager.sell_price(id))

	_rows.append({"kind": kind, "id": id, "btn": b})

func _is_listed(kind: String, id: String) -> bool:
	for r in _rows:
		if r["kind"] == kind and r["id"] == id:
			return true
	return false

func _restore_selection() -> void:
	if _sel_id != "" and not _is_listed(_sel_kind, _sel_id):
		_sel_kind = ""
		_sel_id = ""
		_qty = 1
	if _sel_id == "" and _rows.size() > 0:
		_sel_kind = _rows[0]["kind"]
		_sel_id = _rows[0]["id"]
		_qty = 1
	_refresh_selection()
	_refresh_detail()

func _refresh_selection() -> void:
	for r in _rows:
		var b: Button = r["btn"]
		b.set_pressed_no_signal(r["kind"] == _sel_kind and r["id"] == _sel_id)

func _select(kind: String, id: String) -> void:
	if kind == _sel_kind and id == _sel_id:
		return
	_sel_kind = kind
	_sel_id = id
	_qty = 1
	_refresh_selection()
	_refresh_detail()

# --- detail + quantity stepper ---

func _refresh_detail() -> void:
	if _sel_id == "":
		_d_icon.texture = null
		_d_name.text = "( pilih item )"
		_d_name.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
		_d_meta.text = ""
		_d_owned.text = ""
		_qty_label.text = "-"
		_total_label.text = ""
		_minus_btn.disabled = true
		_plus_btn.disabled = true
		_max_btn.disabled = true
		_action_btn.disabled = true
		_action_btn.text = "Beli [Enter]" if _tab == "buy" else "Jual [Enter]"
		return

	var id := _sel_id
	var buy := _sel_kind == "buy"
	var maxq := _max_qty()
	_qty = int(clampf(float(_qty), 1.0, float(maxi(maxq, 1))))
	var unit := DataManager.price_of(id) if buy else DataManager.sell_price(id)
	if unit < 0:
		unit = 0

	_d_icon.texture = DataManager.item_icon(id)
	_d_name.text = DataManager.display_name(id)
	if DataManager.FISH.has(id):
		_d_name.add_theme_color_override("font_color", DataManager.rarity_color(str(DataManager.FISH[id]["rarity"])))
	elif DataManager.BAITS.has(id):
		_d_name.add_theme_color_override("font_color", Color(0.55, 0.85, 0.55))
	else:
		_d_name.add_theme_color_override("font_color", Color(0.85, 0.7, 0.45))

	if DataManager.FISH.has(id):
		_d_meta.text = "%s  ·  jual %d/ekor" % [DataManager.rarity_of(id), DataManager.sell_price(id)]
	elif DataManager.BAITS.has(id):
		_d_meta.text = "Umpan  ·  Can -%d%%  ·  rare +%d%%" % [
			DataManager.bait_trash_reduction(id), DataManager.bait_rare_bonus(id)]
	else:
		_d_meta.text = "Pancingan  ·  Bar +%d px" % int(DataManager.RODS[id]["bar_bonus"])

	if buy:
		var owned := GameManager.item_count(id)
		_d_owned.text = "Punya: %d  ·  harga %d" % [owned, unit]
	else:
		_d_owned.text = "Di tas: %d  ·  total %d koin" % [GameManager.item_count(id), GameManager.item_count(id) * unit]

	_qty_label.text = str(_qty)
	_minus_btn.disabled = _qty <= 1
	_plus_btn.disabled = _qty >= maxq
	_max_btn.disabled = maxq <= 1
	_action_btn.disabled = maxq <= 0
	_action_btn.text = "Beli [Enter]" if buy else "Jual [Enter]"
	if maxq <= 0:
		if buy:
			_total_label.text = "Tas penuh" if GameManager.bag_room_for(id) <= 0 else "Koin kurang"
		else:
			_total_label.text = "Tidak ada stok"
	else:
		_total_label.text = "Total: %d koin" % (_qty * unit)

func _max_qty() -> int:
	if _sel_id == "":
		return 0
	if _sel_kind == "buy":
		var price := DataManager.price_of(_sel_id)
		if price < 0:
			return 0
		if DataManager.RODS.has(_sel_id) and GameManager.bag_find(_sel_id) >= 0:
			return 0
		var affordable := 999
		if price > 0:
			affordable = GameManager.coins / price
		return maxi(0, mini(GameManager.bag_room_for(_sel_id), affordable))
	var unit := DataManager.sell_price(_sel_id)
	if unit <= 0:
		return 0
	return maxi(0, GameManager.item_count(_sel_id))

func _on_minus() -> void:
	_qty = maxi(1, _qty - 1)
	_refresh_detail()

func _on_plus() -> void:
	var maxq := _max_qty()
	if maxq <= 0:
		return
	_qty = mini(maxq, _qty + 1)
	_refresh_detail()

func _on_max_qty() -> void:
	var maxq := _max_qty()
	if maxq <= 0:
		return
	_qty = maxq
	_refresh_detail()

func _on_action() -> void:
	if _sel_id == "":
		return
	if _sel_kind == "buy":
		_buy(_sel_id, _qty)
	else:
		_sell(_sel_id, _qty)

# --- transaksi ---

func _buy(id: String, qty: int) -> void:
	var price := DataManager.price_of(id)
	if price < 0:
		return
	if DataManager.RODS.has(id) and GameManager.bag_find(id) >= 0:
		GameManager.notify("Sudah punya %s" % DataManager.display_name(id))
		return
	var n := mini(qty, _max_qty())
	if n <= 0:
		if GameManager.bag_room_for(id) <= 0:
			GameManager.notify("Tas penuh")
		else:
			GameManager.notify("Koin kurang")
		return
	GameManager.spend_coins(n * price)
	GameManager.add_item(id, n)
	SFX.play("coin")
	GameManager.notify("Beli %s x%d" % [DataManager.display_name(id), n])
	_set_line("buy")
	_qty = 1
	_rebuild()

func _sell(id: String, qty: int) -> void:
	var unit := DataManager.sell_price(id)
	var have := GameManager.item_count(id)
	if unit <= 0 or have <= 0:
		return
	var n := mini(qty, have)
	if n <= 0:
		return
	GameManager.remove_item(id, n)
	GameManager.add_coins(n * unit)
	SFX.play("coin")
	GameManager.notify("Jual %s x%d +%d koin" % [DataManager.display_name(id), n, n * unit])
	_set_line("sell")
	_qty = 1
	_rebuild()

# --- helpers ---

func _sb(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb

func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _tab_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = _group
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _sb(Color(0.15, 0.13, 0.11, 0.98), COL_CARD_BORDER, 1, 3))
	b.add_theme_stylebox_override("hover", _sb(Color(0.21, 0.18, 0.14, 0.98), Color(0.62, 0.50, 0.32, 1.0), 1, 3))
	b.add_theme_stylebox_override("pressed", _sb(COL_ROW_SEL, COL_GOLD, 2, 3))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _btn(text: String, pos: Vector2, size: Vector2, font_size: int = 13) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("normal", _sb(Color(0.17, 0.15, 0.12, 0.98), COL_CARD_BORDER, 1, 3))
	b.add_theme_stylebox_override("hover", _sb(Color(0.27, 0.22, 0.14, 0.98), COL_GOLD, 2, 3))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.32, 0.26, 0.16, 0.98), COL_GOLD, 2, 3))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.11, 0.10, 0.09, 0.9), Color(0.28, 0.23, 0.17, 1.0), 1, 3))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b
