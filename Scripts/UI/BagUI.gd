extends Control
class_name BagUI
## Tas gaya Stardew: kartu profil kiri (portrait, koin, ringkasan umpan, slot)
## + grid 5x3 di kanan + strip detail item terpilih (game_guide.md §4.A).
## B = buka/tutup, Esc = tutup, Panah = pindah pilihan, E = pasang/lepas umpan.
## Equip hanya untuk umpan (E / klik baris umpan / tombol Pakai-Lepas); pancingan otomatis.

const MAX_SLOTS := 15
const PANEL_W := 640.0
const PANEL_H := 404.0
const SLOT_SIZE := 72.0
const GRID_COLS := 5

const COL_BG := Color(0.14, 0.12, 0.10, 0.98)
const COL_BORDER := Color(0.55, 0.40, 0.25, 1.0)
const COL_CARD_BG := Color(0.19, 0.16, 0.13, 1.0)
const COL_CARD_BORDER := Color(0.42, 0.33, 0.22, 1.0)
const COL_EMPTY_BG := Color(0.11, 0.10, 0.09, 1.0)
const COL_EMPTY_BORDER := Color(0.25, 0.22, 0.18, 1.0)
const COL_SLOT_BG := Color(0.17, 0.15, 0.12, 1.0)
const COL_SELECTED := Color(1.0, 0.9, 0.6, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)

var _selected := -1
var _slots: Array[Button] = []
var _slot_styles: Array[StyleBoxFlat] = []
var _slot_icons: Array[TextureRect] = []
var _slot_qtys: Array[Label] = []
var _slot_badges: Array[Label] = []
var _group := ButtonGroup.new()
var _panel: Panel
var _grid: GridContainer
var _coin_icon: TextureRect
var _profile_coins: Label
var _bait_rows: Array[Button] = []
var _bait_ids: Array[String] = []
var _bait_row_icons: Array[TextureRect] = []
var _bait_row_labels: Array[Label] = []
var _slot_count: Label
var _detail_name: Label
var _detail_meta: Label
var _detail_hint: Label
var _discard_btn: Button
var _bait_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_panel = Panel.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -PANEL_W * 0.5
	_panel.offset_right = PANEL_W * 0.5
	_panel.offset_top = -PANEL_H * 0.5
	_panel.offset_bottom = PANEL_H * 0.5
	_panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_BORDER, 3, 10))
	add_child(_panel)

	var title := _label("TAS", 16)
	title.position = Vector2(16, 8)
	_panel.add_child(title)

	var hint := _label("[B/Esc] tutup  |  [E] pakai umpan  |  [Panah] pilih", 11)
	hint.position = Vector2(210, 12)
	hint.size = Vector2(414, 18)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(1, 1, 1, 0.65)
	_panel.add_child(hint)

	_build_profile()
	_build_grid()
	_build_detail()

	SignalBus.bag_updated.connect(_refresh)
	SignalBus.equipped_slots_updated.connect(_refresh)
	SignalBus.coins_updated.connect(func(_c: int): _refresh())
	_refresh()

func _build_profile() -> void:
	var card := Panel.new()
	card.position = Vector2(14, 40)
	card.size = Vector2(168, 350)
	card.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 8))
	_panel.add_child(card)

	var frame := Panel.new()
	frame.position = Vector2(36, 12)
	frame.size = Vector2(96, 96)
	frame.add_theme_stylebox_override("panel", _sb(Color(0.16, 0.13, 0.11, 1.0), Color(0.85, 0.68, 0.30, 1.0), 3, 6))
	card.add_child(frame)

	var portrait := TextureRect.new()
	var portrait_tex = load("res://Assets/Sprites/Chara/Walk front (1).png")
	if portrait_tex != null:
		portrait.texture = portrait_tex
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(8, 8)
	portrait.size = Vector2(80, 80)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)

	var name_lbl := _label("Pemancing", 13)
	name_lbl.position = Vector2(0, 112)
	name_lbl.size = Vector2(168, 18)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	card.add_child(name_lbl)

	# Koin: ikon coin 48x48 + total koin (font 20), ikon sejajar kiri dengan baris umpan.
	_coin_icon = TextureRect.new()
	_coin_icon.texture = DataManager.coin_icon()
	_coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coin_icon.position = Vector2(14, 136)
	_coin_icon.size = Vector2(48, 48)
	card.add_child(_coin_icon)

	_profile_coins = _label(str(GameManager.coins), 20)
	_profile_coins.position = Vector2(70, 136)
	_profile_coins.size = Vector2(88, 48)
	_profile_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_profile_coins.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	card.add_child(_profile_coins)

	# Ringkasan umpan yang dimiliki: tiap baris = 1 jenis umpan (klik = pasang/lepas).
	var row_y := 194.0
	for id in DataManager.BAITS:
		var row := Button.new()
		row.position = Vector2(14, row_y)
		row.size = Vector2(140, 26)
		row.focus_mode = Control.FOCUS_NONE
		row.add_theme_stylebox_override("normal", _sb(Color(0.15, 0.13, 0.11, 1.0), Color(0.42, 0.33, 0.22, 1.0), 1, 5))
		row.add_theme_stylebox_override("hover", _sb(Color(0.21, 0.18, 0.14, 1.0), Color(0.62, 0.50, 0.32, 1.0), 1, 5))
		row.add_theme_stylebox_override("pressed", _sb(Color(0.27, 0.22, 0.14, 1.0), COL_GOLD, 2, 5))
		row.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		row.pressed.connect(_on_bait_row.bind(id))
		row.visible = false
		card.add_child(row)

		var ic := TextureRect.new()
		ic.position = Vector2(5, 4)
		ic.size = Vector2(18, 18)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)

		var lb := _label("", 11)
		lb.position = Vector2(28, 3)
		lb.size = Vector2(108, 20)
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(lb)

		_bait_rows.append(row)
		_bait_ids.append(id)
		_bait_row_icons.append(ic)
		_bait_row_labels.append(lb)
		row_y += 29.0

	_slot_count = _label("", 11)
	_slot_count.position = Vector2(14, 322)
	_slot_count.size = Vector2(140, 18)
	_slot_count.modulate = Color(1, 1, 1, 0.7)
	card.add_child(_slot_count)

func _build_grid() -> void:
	var hdr := _label("ISI TAS", 12)
	hdr.position = Vector2(196, 42)
	hdr.add_theme_color_override("font_color", COL_GOLD)
	_panel.add_child(hdr)

	_grid = GridContainer.new()
	_grid.columns = GRID_COLS
	_grid.position = Vector2(196, 62)
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	_panel.add_child(_grid)

	for i in MAX_SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
		b.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		b.toggle_mode = true
		b.button_group = _group
		b.focus_mode = Control.FOCUS_NONE
		var sb := _sb(COL_EMPTY_BG, COL_EMPTY_BORDER, 2, 6)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_on_slot_pressed.bind(i))
		_grid.add_child(b)

		var icon := TextureRect.new()
		icon.position = Vector2(14, 10)
		icon.size = Vector2(44, 44)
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
		qty.offset_left = -36.0
		qty.offset_right = -4.0
		qty.offset_top = -20.0
		qty.offset_bottom = -2.0
		qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty.add_theme_font_size_override("font_size", 11)
		qty.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		qty.add_theme_constant_override("outline_size", 3)
		qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(qty)

		# Penanda umpan aktif: huruf E emas (tombol cepat pasang/lepas).
		var badge := Label.new()
		badge.position = Vector2(4, 1)
		badge.size = Vector2(18, 16)
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", COL_GOLD)
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		badge.add_theme_constant_override("outline_size", 3)
		badge.text = "E"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)

		_slots.append(b)
		_slot_styles.append(sb)
		_slot_icons.append(icon)
		_slot_qtys.append(qty)
		_slot_badges.append(badge)

func _build_detail() -> void:
	var dp := Panel.new()
	dp.position = Vector2(196, 302)
	dp.size = Vector2(430, 88)
	dp.add_theme_stylebox_override("panel", _sb(COL_CARD_BG, COL_CARD_BORDER, 2, 8))
	_panel.add_child(dp)

	_detail_name = _label("", 14)
	_detail_name.position = Vector2(12, 8)
	_detail_name.size = Vector2(406, 20)
	dp.add_child(_detail_name)

	_detail_meta = _label("", 12)
	_detail_meta.position = Vector2(12, 30)
	_detail_meta.size = Vector2(406, 20)
	dp.add_child(_detail_meta)

	_detail_hint = _label("", 11)
	_detail_hint.position = Vector2(12, 54)
	_detail_hint.size = Vector2(310, 20)
	_detail_hint.modulate = Color(1, 1, 1, 0.7)
	dp.add_child(_detail_hint)

	_bait_btn = Button.new()
	_bait_btn.text = "Pakai"
	_bait_btn.position = Vector2(250, 50)
	_bait_btn.size = Vector2(82, 28)
	_bait_btn.focus_mode = Control.FOCUS_NONE
	_bait_btn.pressed.connect(_on_bait_action)
	_bait_btn.visible = false
	dp.add_child(_bait_btn)

	_discard_btn = Button.new()
	_discard_btn.text = "Buang 1"
	_discard_btn.position = Vector2(338, 50)
	_discard_btn.size = Vector2(80, 28)
	_discard_btn.focus_mode = Control.FOCUS_NONE
	_discard_btn.pressed.connect(_on_discard)
	dp.add_child(_discard_btn)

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

func _on_bait_row(id: String) -> void:
	GameManager.toggle_bait(id)
	SFX.play("ui")
	_refresh()

## Tombol Pakai/Lepas di detail — hanya muncul untuk umpan.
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
			var active := GameManager.is_bait_active(id)
			_slot_badges[i].visible = active
			var border := _item_color(id)
			if i == _selected:
				sb.bg_color = Color(0.26, 0.22, 0.16, 1.0)
				sb.border_color = COL_SELECTED
				sb.set_border_width_all(3)
			else:
				sb.bg_color = COL_SLOT_BG
				sb.border_color = border
				sb.set_border_width_all(2 if active else 1)
		else:
			_slot_icons[i].texture = null
			_slot_qtys[i].text = ""
			_slot_badges[i].visible = false
			sb.bg_color = COL_EMPTY_BG
			sb.border_color = COL_EMPTY_BORDER
			sb.set_border_width_all(2)
		_slots[i].button_pressed = (i == _selected)

	_refresh_profile()
	_refresh_detail()

func _refresh_profile() -> void:
	_profile_coins.text = str(GameManager.coins)
	_slot_count.text = "Slot: %d / %d" % [GameManager.bag.size(), GameManager.MAX_BAG_SLOTS]
	for i in _bait_ids.size():
		var id: String = _bait_ids[i]
		var qty := GameManager.item_count(id)
		var row := _bait_rows[i]
		if qty <= 0:
			row.visible = false
			continue
		row.visible = true
		var active := GameManager.is_bait_active(id)
		_bait_row_icons[i].texture = DataManager.item_icon(id)
		_bait_row_labels[i].text = "%s x%d%s" % [DataManager.display_name(id), qty, " (aktif)" if active else ""]
		row.add_theme_stylebox_override("normal", _sb(
			Color(0.27, 0.22, 0.14, 1.0) if active else Color(0.15, 0.13, 0.11, 1.0),
			COL_GOLD if active else Color(0.42, 0.33, 0.22, 1.0),
			2 if active else 1, 5))

func _refresh_detail() -> void:
	if _selected < 0 or _selected >= GameManager.bag.size():
		_detail_name.text = "Pilih slot untuk lihat detail"
		_detail_name.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
		_detail_meta.text = ""
		_detail_hint.text = ""
		_discard_btn.visible = false
		_bait_btn.visible = false
		return
	var e = GameManager.bag[_selected]
	var id: String = e["item_id"]
	_detail_name.text = DataManager.display_name(id)
	_bait_btn.visible = false
	_detail_hint.text = ""
	if DataManager.FISH.has(id):
		# Ikan: tidak ada logika equip.
		var rarity := DataManager.rarity_of(id)
		_detail_name.add_theme_color_override("font_color", DataManager.rarity_color(rarity))
		_detail_meta.text = "%s  |  Jual: %d koin  |  x%d" % [rarity, DataManager.sell_price(id), int(e["quantity"])]
	elif DataManager.BAITS.has(id):
		# Umpan: satu-satunya yang punya logika pasang/lepas.
		_detail_name.add_theme_color_override("font_color", Color(0.55, 0.85, 0.55))
		_detail_meta.text = "Umpan  |  Can -%d%%  |  rare +%d%%  |  x%d" % [
			DataManager.bait_trash_reduction(id), DataManager.bait_rare_bonus(id), int(e["quantity"])]
		_bait_btn.visible = true
		_bait_btn.text = "Lepas" if GameManager.is_bait_active(id) else "Pakai"
		_detail_hint.text = "[E] pasang / lepas"
	elif DataManager.RODS.has(id):
		_detail_name.add_theme_color_override("font_color", Color(0.85, 0.7, 0.45))
		_detail_meta.text = "Pancingan  |  Bar +%d px  |  x%d" % [int(DataManager.RODS[id]["bar_bonus"]), int(e["quantity"])]
		_detail_hint.text = "Pancingan terbaik aktif otomatis" if id == GameManager.active_rod() else "Pancingan (yang terbaik otomatis dipakai)"
	else:
		_detail_name.add_theme_color_override("font_color", Color.WHITE)
		_detail_meta.text = "x%d" % int(e["quantity"])
	_discard_btn.visible = true

## Warna placeholder per rarity (game_guide.md §9 — ganti dengan ikon asli).
func _item_color(id: String) -> Color:
	if DataManager.FISH.has(id):
		return DataManager.rarity_color(str(DataManager.FISH[id]["rarity"]))
	if id.begins_with("bait_"):
		return Color(0.55, 0.85, 0.55)
	if id.begins_with("rod_"):
		return Color(0.85, 0.7, 0.45)
	return Color.WHITE
