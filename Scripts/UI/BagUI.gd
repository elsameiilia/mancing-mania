extends Control
class_name BagUI
## Tas gaya tutorial: panel ramping 684x339 dengan kartu profil kiri (TAS, koin,
## pemancing, baris Pancingan & Umpan aktif) + grid 5x3 di kanan + strip detail.
## B = buka/tutup, Esc = tutup, tombol X kanan-atas / klik area luar panel = tutup,
## Panah/WASD = pindah pilihan, E = pasang/lepas umpan,
## X = buang 1 item terpilih. Equip hanya untuk umpan; pancingan otomatis.
## Tanpa baris hint tombol di panel (hanya label shortcut di tombol aksi).

const MAX_SLOTS := 15
const PANEL_W := 684.0
const PANEL_H := 339.0
const SLOT_SIZE := 72.0
const SLOT_GAP := 6.0
const GRID_COLS := 5
const CARD_POS := Vector2(12, 12)
const CARD_SIZE := Vector2(198, 315)
const GRID_POS := Vector2(258, 15)
const DETAIL_POS := Vector2(231, 258)
const DETAIL_SIZE := Vector2(438, 69)
const EQUIP_ROW_1_POS := Vector2(9, 231)
const EQUIP_ROW_2_POS := Vector2(9, 273)
const EQUIP_ROW_SIZE := Vector2(180, 36)
const CLOSE_BTN_SIZE := 26.0
const CLOSE_BTN_POS := Vector2(PANEL_W - CLOSE_BTN_SIZE - 10.0, 10.0)
const PORTRAIT_TEX := "res://Assets/Sprites/Chara/MC/Walk front (1).png"
const DISCARD_KEY := KEY_X

const COL_BG := Color(0.13, 0.11, 0.09, 0.97)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_CARD_BG := Color(0.19, 0.16, 0.13, 0.98)
const COL_CARD_BORDER := Color(0.42, 0.33, 0.22, 1.0)
const COL_EMPTY_BG := Color(0.11, 0.10, 0.09, 0.9)
const COL_SLOT_BG := Color(0.17, 0.15, 0.12, 0.98)
const COL_SLOT_BORDER := Color(0.30, 0.25, 0.19, 1.0)
const COL_SELECTED := Color(1.0, 0.85, 0.4, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)
const COL_TEXT := Color(0.95, 0.95, 0.95, 1.0)

var _selected := -1
var _slots: Array[Button] = []
var _slot_styles: Array[StyleBoxFlat] = []
var _slot_icons: Array[TextureRect] = []
var _slot_qtys: Array[Label] = []
var _group := ButtonGroup.new()
var _panel: Panel
var _card: Panel
var _grid: GridContainer
var _portrait: TextureRect
var _coin_icon: TextureRect
var _profile_coins: Label
var _slot_count: Label
var _rod_row: Panel
var _rod_icon: TextureRect
var _rod_label: Label
var _bait_row: Panel
var _bait_icon: TextureRect
var _bait_empty: Label
var _bait_label: Label
var _detail_panel: Panel
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_meta: Label
var _discard_btn: Button
var _bait_btn: Button
var _dim: ColorRect
var _close_btn: Button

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

	_build_profile()
	_build_grid()
	_build_detail()
	_build_close_button()

	SignalBus.bag_updated.connect(_refresh)
	SignalBus.equipped_slots_updated.connect(_refresh)
	SignalBus.coins_updated.connect(func(_c: int): _refresh())
	_refresh()

func _build_profile() -> void:
	_card = Panel.new()
	_card.position = CARD_POS
	_card.size = CARD_SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 4))
	_panel.add_child(_card)

	var title := _label("TAS", 19)
	title.position = Vector2(15, 12)
	title.size = Vector2(110, 28)
	title.add_theme_color_override("font_color", COL_GOLD)
	_card.add_child(title)

	_slot_count = _label("", 11)
	_slot_count.position = Vector2(108, 16)
	_slot_count.size = Vector2(78, 20)
	_slot_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slot_count.modulate = Color(1, 1, 1, 0.65)
	_card.add_child(_slot_count)

	# Koin ringkas gaya tutorial (skala 1.5x): ikon 24x24 + total koin di sampingnya.
	_coin_icon = TextureRect.new()
	_coin_icon.texture = DataManager.coin_icon()
	_coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coin_icon.position = Vector2(15, 42)
	_coin_icon.size = Vector2(24, 24)
	_coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_coin_icon)

	_profile_coins = _label(str(GameManager.coins), 17)
	_profile_coins.position = Vector2(47, 40)
	_profile_coins.size = Vector2(140, 28)
	_profile_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_profile_coins.add_theme_color_override("font_color", COL_TEXT)
	_card.add_child(_profile_coins)

	# Pemancing berdiri di tengah kartu + bayangan pijakan (seperti demo tutorial).
	var shadow := Panel.new()
	shadow.position = Vector2(67, 186)
	shadow.size = Vector2(64, 14)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.08, 0.06, 0.55), Color(0, 0, 0, 0), 0, 7))
	_card.add_child(shadow)

	_portrait = TextureRect.new()
	var portrait_tex = load(PORTRAIT_TEX)
	if portrait_tex != null:
		_portrait.texture = portrait_tex
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.position = Vector2(59, 106)
	_portrait.size = Vector2(80, 80)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_portrait)

	# Dua baris equip di bawah kartu: Pancingan (auto) & Umpan aktif.
	_rod_row = Panel.new()
	_rod_row.position = EQUIP_ROW_1_POS
	_rod_row.size = EQUIP_ROW_SIZE
	_rod_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rod_row.add_theme_stylebox_override("panel",
		_sb(Color(0.15, 0.13, 0.11, 0.96), Color(0.42, 0.33, 0.22, 1.0), 1, 3))
	_card.add_child(_rod_row)

	_rod_icon = TextureRect.new()
	_rod_icon.position = Vector2(6, 3)
	_rod_icon.size = Vector2(30, 30)
	_rod_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rod_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rod_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rod_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rod_row.add_child(_rod_icon)

	_rod_label = _label("Pancingan (auto)", 13)
	_rod_label.position = Vector2(42, 0)
	_rod_label.size = Vector2(134, 36)
	_rod_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rod_label.add_theme_color_override("font_color", COL_TEXT)
	_rod_row.add_child(_rod_label)

	_bait_row = Panel.new()
	_bait_row.position = EQUIP_ROW_2_POS
	_bait_row.size = EQUIP_ROW_SIZE
	_bait_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bait_row.add_theme_stylebox_override("panel",
		_sb(Color(0.15, 0.13, 0.11, 0.96), Color(0.42, 0.33, 0.22, 1.0), 1, 3))
	_card.add_child(_bait_row)

	_bait_icon = TextureRect.new()
	_bait_icon.position = Vector2(6, 3)
	_bait_icon.size = Vector2(30, 30)
	_bait_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bait_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bait_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bait_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bait_icon.visible = false
	_bait_row.add_child(_bait_icon)

	_bait_empty = _label("—", 16)
	_bait_empty.position = Vector2(6, 0)
	_bait_empty.size = Vector2(30, 36)
	_bait_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bait_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bait_empty.modulate = Color(1, 1, 1, 0.55)
	_bait_row.add_child(_bait_empty)

	_bait_label = _label("Umpan: —", 13)
	_bait_label.position = Vector2(42, 0)
	_bait_label.size = Vector2(134, 36)
	_bait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bait_label.add_theme_color_override("font_color", COL_TEXT)
	_bait_row.add_child(_bait_label)

func _build_grid() -> void:
	_grid = GridContainer.new()
	_grid.columns = GRID_COLS
	_grid.position = GRID_POS
	_grid.add_theme_constant_override("h_separation", int(SLOT_GAP))
	_grid.add_theme_constant_override("v_separation", int(SLOT_GAP))
	_panel.add_child(_grid)

	for i in MAX_SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
		b.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		b.toggle_mode = true
		b.button_group = _group
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sb := _sb(COL_EMPTY_BG, COL_SLOT_BORDER, 1, 3)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_on_slot_pressed.bind(i))
		_grid.add_child(b)

		var icon := TextureRect.new()
		icon.position = Vector2(13, 11)
		icon.size = Vector2(46, 46)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)

		var qty := Label.new()
		qty.anchor_left = 1.0
		qty.anchor_right = 1.0
		qty.anchor_top = 1.0
		qty.anchor_bottom = 1.0
		qty.offset_left = -44.0
		qty.offset_right = -6.0
		qty.offset_top = -24.0
		qty.offset_bottom = -4.0
		qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty.add_theme_font_size_override("font_size", 12)
		qty.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		qty.add_theme_constant_override("outline_size", 3)
		qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(qty)

		_slots.append(b)
		_slot_styles.append(sb)
		_slot_icons.append(icon)
		_slot_qtys.append(qty)

func _build_detail() -> void:
	_detail_panel = Panel.new()
	_detail_panel.position = DETAIL_POS
	_detail_panel.size = DETAIL_SIZE
	_detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_panel.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 4))
	_panel.add_child(_detail_panel)

	_detail_icon = TextureRect.new()
	_detail_icon.position = Vector2(8, 14)
	_detail_icon.size = Vector2(40, 40)
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.visible = false
	_detail_panel.add_child(_detail_icon)

	_detail_name = _label("Pilih slot", 15)
	_detail_name.position = Vector2(56, 7)
	_detail_name.size = Vector2(250, 22)
	_detail_name.clip_text = true
	_detail_panel.add_child(_detail_name)

	_detail_meta = _label("", 12)
	_detail_meta.position = Vector2(56, 29)
	_detail_meta.size = Vector2(264, 34)
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_meta.modulate = Color(1, 1, 1, 0.82)
	_detail_panel.add_child(_detail_meta)

	_bait_btn = _make_button("Pakai [E]", Vector2(DETAIL_SIZE.x - 105.0, 6), Vector2(96, 27))
	_bait_btn.pressed.connect(_on_bait_action)
	_bait_btn.visible = false
	_detail_panel.add_child(_bait_btn)

	_discard_btn = _make_button("Buang 1 [X]", Vector2(DETAIL_SIZE.x - 105.0, 37), Vector2(96, 27))
	_discard_btn.pressed.connect(_on_discard)
	_discard_btn.visible = false
	_detail_panel.add_child(_discard_btn)

## Tombol X di sudut kanan-atas panel: tutup tas (sama dengan [Esc]).
func _build_close_button() -> void:
	_close_btn = _make_button("×", CLOSE_BTN_POS, Vector2(CLOSE_BTN_SIZE, CLOSE_BTN_SIZE))
	_close_btn.tooltip_text = "Tutup tas [Esc]"
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.add_theme_color_override("font_color", COL_TEXT)
	_close_btn.add_theme_color_override("font_hover_color", COL_GOLD)
	_close_btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	_close_btn.pressed.connect(_on_close_pressed)
	_panel.add_child(_close_btn)
	# Ukuran di-set setelah masuk tree: cache minimum size tema baru valid,
	# jadi tombol bisa persis kotak 26x26 (bukan ikut margin tema default).
	_close_btn.size = Vector2(CLOSE_BTN_SIZE, CLOSE_BTN_SIZE)

func _make_button(text: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _sb(Color(0.17, 0.15, 0.12, 0.98), Color(0.42, 0.33, 0.22, 1.0), 1, 4))
	b.add_theme_stylebox_override("hover", _sb(Color(0.27, 0.22, 0.14, 0.98), COL_GOLD, 2, 4))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.32, 0.26, 0.16, 0.98), COL_GOLD, 2, 4))
	return b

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

func open() -> void:
	visible = true
	_refresh()

func close() -> void:
	visible = false

## Klik area kosong (di luar panel tas) = tutup tas.
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_on_close_pressed()

## Tutup tas + SFX; dipakai tombol X kanan-atas dan klik area luar panel.
func _on_close_pressed() -> void:
	if not visible:
		return
	close()
	SFX.play("ui")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode != DISCARD_KEY and key.keycode != DISCARD_KEY:
		return
	if _selected < 0 or _selected >= GameManager.bag.size():
		return
	_on_discard()
	get_viewport().set_input_as_handled()

func _on_slot_pressed(i: int) -> void:
	_selected = i if i < GameManager.bag.size() else -1
	_refresh()

## Navigasi pakai tombol panah / WASD saat tas terbuka (dx, dy = -1/0/1).
func move_selection(dx: int, dy: int) -> void:
	var n := GameManager.bag.size()
	if n <= 0:
		_selected = -1
		_refresh()
		return
	if _selected < 0 or _selected >= n:
		_selected = 0
		_refresh()
		return
	var col := _selected % GRID_COLS
	var row := _selected / GRID_COLS
	var nc := clampi(col + dx, 0, GRID_COLS - 1)
	var nr := clampi(row + dy, 0, (MAX_SLOTS / GRID_COLS) - 1)
	var idx := nr * GRID_COLS + nc
	if idx >= n:
		idx = n - 1
	_selected = idx
	_refresh()

## Tombol Pakai/Lepas di detail - hanya muncul untuk umpan.
func _on_bait_action() -> void:
	toggle_selected_bait()

## E saat tas terbuka: pasang/lepas umpan di slot terpilih (ikan & pancingan diabaikan).
func toggle_selected_bait() -> void:
	if _selected < 0 or _selected >= GameManager.bag.size():
		return
	var id: String = GameManager.bag[_selected]["item_id"]
	if not DataManager.BAITS.has(id):
		return
	GameManager.toggle_bait(id)
	SFX.play("ui")
	_refresh()

func _on_discard() -> void:
	if _selected < 0 or _selected >= GameManager.bag.size():
		return
	var id: String = GameManager.bag[_selected]["item_id"]
	GameManager.remove_item(id, 1)
	SFX.play("ui")
	GameManager.notify("Buang %s" % DataManager.display_name(id))
	if _selected >= GameManager.bag.size():
		_selected = GameManager.bag.size() - 1
	_refresh()

func _refresh() -> void:
	if not visible:
		return
	if _selected >= GameManager.bag.size():
		_selected = GameManager.bag.size() - 1

	for i in MAX_SLOTS:
		var sb := _slot_styles[i]
		if i < GameManager.bag.size():
			var e = GameManager.bag[i]
			var id: String = e["item_id"]
			_slot_icons[i].texture = DataManager.item_icon(id)
			_slot_qtys[i].text = "x%d" % int(e["quantity"])
			sb.bg_color = COL_SLOT_BG
			if i == _selected:
				sb.border_color = COL_SELECTED
				sb.set_border_width_all(3)
			else:
				sb.border_color = COL_SLOT_BORDER
				sb.set_border_width_all(1)
		else:
			_slot_icons[i].texture = null
			_slot_qtys[i].text = ""
			sb.bg_color = COL_EMPTY_BG
			sb.border_color = COL_SLOT_BORDER
			sb.set_border_width_all(1)
		_slots[i].button_pressed = (i == _selected)

	_refresh_profile()
	_refresh_detail()

func _refresh_profile() -> void:
	_profile_coins.text = str(GameManager.coins)
	_slot_count.text = "%d / %d" % [GameManager.bag.size(), GameManager.MAX_BAG_SLOTS]

	var rod_id: String = GameManager.active_rod()
	if rod_id == "" or DataManager.item_icon(rod_id) == null:
		rod_id = "rod_basic"
	_rod_icon.texture = DataManager.item_icon(rod_id)
	_rod_label.text = ("Pancingan (auto)" if GameManager.selected_rod == ""
		else "Pancingan: %s" % DataManager.display_name(rod_id))

	var bait_id: String = GameManager.equipped_bait()
	var active := bait_id != ""
	if active:
		_bait_icon.visible = true
		_bait_icon.texture = DataManager.item_icon(bait_id)
		_bait_empty.visible = false
		_bait_label.text = "Umpan: %s" % DataManager.display_name(bait_id)
		_bait_label.add_theme_color_override("font_color", COL_GOLD)
		_bait_row.add_theme_stylebox_override("panel",
			_sb(Color(0.20, 0.25, 0.15, 0.96), COL_GOLD, 2, 3))
	else:
		_bait_icon.visible = false
		_bait_icon.texture = null
		_bait_empty.visible = true
		_bait_label.text = "Umpan: —"
		_bait_label.add_theme_color_override("font_color", COL_TEXT)
		_bait_row.add_theme_stylebox_override("panel",
			_sb(Color(0.15, 0.13, 0.11, 0.96), Color(0.42, 0.33, 0.22, 1.0), 1, 3))

func _refresh_detail() -> void:
	if _selected < 0 or _selected >= GameManager.bag.size():
		_detail_icon.texture = null
		_detail_icon.visible = false
		_detail_name.text = "Pilih slot"
		_detail_name.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
		_detail_meta.text = ""
		_discard_btn.visible = false
		_bait_btn.visible = false
		return
	var e = GameManager.bag[_selected]
	var id: String = e["item_id"]
	var qty := int(e["quantity"])
	_detail_icon.texture = DataManager.item_icon(id)
	_detail_icon.visible = true
	_detail_name.text = DataManager.display_name(id)
	_detail_name.add_theme_color_override("font_color", COL_GOLD)
	_bait_btn.visible = false
	if DataManager.FISH.has(id):
		# Ikan: tidak ada logika equip.
		_detail_meta.text = "%s · Jual %d koin · x%d" % [
			DataManager.rarity_of(id), DataManager.sell_price(id), qty]
	elif DataManager.BAITS.has(id):
		# Umpan: satu-satunya yang punya logika pasang/lepas.
		_detail_meta.text = "Umpan · Can -%d%% · rare +%d%% · x%d" % [
			DataManager.bait_trash_reduction(id), DataManager.bait_rare_bonus(id), qty]
		_bait_btn.visible = true
		_bait_btn.text = "Lepas [E]" if GameManager.is_bait_active(id) else "Pakai [E]"
	elif DataManager.RODS.has(id):
		_detail_meta.text = "Pancingan · Bar +%d px · x%d · otomatis" % [
			int(DataManager.RODS[id]["bar_bonus"]), qty]
	else:
		_detail_meta.text = "x%d" % qty
	_discard_btn.visible = true
