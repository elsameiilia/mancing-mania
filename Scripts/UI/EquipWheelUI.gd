extends Control
class_name EquipWheelUI
## Roda equip HUD — klik slot pancingan / slot umpan di HUD membuka menu
## berbentuk lingkaran yang terbagi per item: satu roda hanya berisi pancingan,
## satu roda lain hanya berisi umpan (tidak pernah campur).
##
## Aturan:
## - Segmen item yang dimiliki = bisa dipakai. Klik = pakai item itu lalu roda
##   tertutup (pancingan: `GameManager.set_active_rod`, umpan: `toggle_bait`).
##   Klik pancingan yang sedang dipakai (pilihan manual) = balik ke otomatis.
## - Segmen yang belum dimiliki = digambar redup + ikon gembok. Klik segmen itu
##   TIDAK menutup roda: panel info bawah menampilkan harga & cara mendapatkannya.
## - Klik area di luar roda, [Esc], atau [B] = tutup.
##
## Seluruh gambar roda ada di `draw_wheel()` (dipanggil WheelCanvas._draw), jadi
## geometri segmen / ikon / gembok bisa dites tanpa tekstur atau scene tambahan.

const OUTER_R := 190.0
const INNER_R := 88.0
const ICON_SIZE := 46.0
const ICON_R := (INNER_R + OUTER_R) * 0.5
const NAME_R := 172.0
const SEG_GAP_DEG := 1.6
const ARC_STEPS := 20
const INFO_W := 560.0
const INFO_H := 122.0

const COL_SEG := Color(0.20, 0.17, 0.13, 0.97)
const COL_SEG_HOT := Color(0.31, 0.25, 0.15, 0.99)
const COL_SEG_LOCKED := Color(0.13, 0.12, 0.10, 0.90)
const COL_SEG_LOCKED_HOT := Color(0.21, 0.17, 0.12, 0.97)
const COL_BORDER := Color(0.42, 0.33, 0.22, 1.0)
const COL_BORDER_HOT := Color(1.0, 0.86, 0.45, 1.0)
const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)
const COL_TEXT := Color(0.95, 0.95, 0.95, 1.0)
const COL_DIM := Color(1.0, 1.0, 1.0, 0.45)
const COL_LOCK := Color(0.88, 0.72, 0.34, 1.0)
const COL_HUB := Color(0.13, 0.11, 0.09, 0.98)

## Kanvas roda: node terpisah supaya `_draw()` roda tidak tertutup latar redup.
class WheelCanvas extends Control:
	var ui: Node

	func _draw() -> void:
		if ui != null:
			ui.call("draw_wheel", self)

## "rod" (pancingan) atau "bait" (umpan) — roda aktif.
var kind := ""
## Item di roda, urut sesuai DataManager (pancingan: RODS, umpan: BAITS).
var items: Array[String] = []
## Segmen yang sedang di bawah kursor (-1 = tidak ada).
var hover := -1
## Segmen terkunci yang terakhir diklik (info-nya yang ditampilkan).
var picked := -1

var _dim: ColorRect
var _canvas: WheelCanvas
var _info: Panel
var _info_icon: TextureRect
var _info_name: Label
var _info_price: Label
var _info_meta: Label
var _info_obtain: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_gui_input)
	add_child(_dim)

	_canvas = WheelCanvas.new()
	_canvas.ui = self
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	_build_info()

# --- panel info (harga + cara dapat) ---

func _build_info() -> void:
	_info = Panel.new()
	_info.anchor_left = 0.5
	_info.anchor_right = 0.5
	_info.anchor_top = 1.0
	_info.anchor_bottom = 1.0
	_info.offset_left = -INFO_W * 0.5
	_info.offset_right = INFO_W * 0.5
	_info.offset_top = -INFO_H - 14.0
	_info.offset_bottom = -14.0
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_stylebox_override("panel", _sb(COL_HUB, COL_BORDER, 2, 6))
	add_child(_info)

	_info_icon = TextureRect.new()
	_info_icon.position = Vector2(14, 14)
	_info_icon.size = Vector2(48, 48)
	_info_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_info_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(_info_icon)

	var inner_w := INFO_W - 84.0
	_info_name = _label("", 17)
	_info_name.position = Vector2(74, 8)
	_info_name.size = Vector2(inner_w, 24)
	_info_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info.add_child(_info_name)

	_info_price = _label("", 13)
	_info_price.position = Vector2(74, 34)
	_info_price.size = Vector2(inner_w, 20)
	_info.add_child(_info_price)

	_info_meta = _label("", 12)
	_info_meta.position = Vector2(74, 56)
	_info_meta.size = Vector2(inner_w, 20)
	_info_meta.modulate = Color(1, 1, 1, 0.75)
	_info.add_child(_info_meta)

	_info_obtain = _label("", 13)
	_info_obtain.position = Vector2(74, 80)
	_info_obtain.size = Vector2(inner_w, 22)
	_info.add_child(_info_obtain)

func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _sb(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb

# --- buka / tutup ---

func is_open() -> bool:
	return visible

## Buka roda untuk satu jenis item: "rod" (pancingan) atau "bait" (umpan).
func open(kind_name: String) -> void:
	if kind_name != "rod" and kind_name != "bait":
		return
	kind = kind_name
	items.clear()
	var src: Dictionary = DataManager.RODS if kind == "rod" else DataManager.BAITS
	for id in src:
		items.append(str(id))
	if items.is_empty():
		return
	picked = -1
	hover = active_index()
	visible = true
	_refresh_info()
	_canvas.queue_redraw()

func close() -> void:
	visible = false

## Klik slot HUD yang sama dua kali = tutup; slot lain = ganti jenis roda.
func toggle(kind_name: String) -> void:
	if visible and kind == kind_name:
		close()
	else:
		open(kind_name)

## Tutup + SFX; dipakai [Esc], [B], dan klik area luar roda.
func close_with_sfx() -> void:
	if not visible:
		return
	close()
	SFX.play("ui")

# --- status item ---

## Dimiliki = boleh dipakai (pancingan: ada di tas, umpan: stok > 0).
func is_unlocked(id: String) -> bool:
	if kind == "rod":
		return GameManager.bag_find(id) >= 0
	return GameManager.item_count(id) > 0

## Item yang sedang dipakai (pancingan aktif / umpan aktif).
func is_active(id: String) -> bool:
	if kind == "rod":
		return GameManager.active_rod() == id
	return GameManager.is_bait_active(id)

func active_index() -> int:
	for i in items.size():
		if is_active(items[i]):
			return i
	return 0

## Segmen yang informasinya ditampilkan: klik terkunci > hover > item aktif.
func focus_index() -> int:
	if picked >= 0 and picked < items.size():
		return picked
	if hover >= 0 and hover < items.size():
		return hover
	if items.is_empty():
		return -1
	return active_index()

# --- geometri segmen ---

func center() -> Vector2:
	return size * 0.5

func segment_step() -> float:
	if items.is_empty():
		return TAU
	return TAU / float(items.size())

## Sudut tengah segmen i (radian, 0 = kanan, -PI/2 = atas).
func segment_angle(i: int) -> float:
	return -PI * 0.5 + (float(i) + 0.5) * segment_step()

## Titik tengah ikon segmen i (posisi global roda = lokal karena root full rect).
func segment_center(i: int) -> Vector2:
	return center() + Vector2(cos(segment_angle(i)), sin(segment_angle(i))) * ICON_R

func icon_rect(i: int) -> Rect2:
	var half := ICON_SIZE * 0.5
	return Rect2(segment_center(i) - Vector2(half, half), Vector2(ICON_SIZE, ICON_SIZE))

## Hit-test roda: posisi (lokal root) -> indeks segmen, -1 kalau di luar ring.
func segment_at_point(p: Vector2) -> int:
	var n := items.size()
	if n <= 0:
		return -1
	var d := p - center()
	var r := d.length()
	if r < INNER_R or r > OUTER_R:
		return -1
	var rel := fposmod(d.angle() + PI * 0.5, TAU)
	return clampi(int(rel / segment_step()), 0, n - 1)

## Poligon satu segmen (busur luar + busur dalam) untuk draw_colored_polygon.
func arc_polygon(c: Vector2, r_in: float, r_out: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := maxi(2, ARC_STEPS)
	for k in steps + 1:
		var a := lerpf(a0, a1, float(k) / float(steps))
		pts.append(c + Vector2(cos(a), sin(a)) * r_out)
	for k in steps + 1:
		var a := lerpf(a1, a0, float(k) / float(steps))
		pts.append(c + Vector2(cos(a), sin(a)) * r_in)
	return pts

# --- input ---

func _on_dim_gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var idx := segment_at_point(motion.position)
		if idx != hover:
			hover = idx
			if idx >= 0:
				picked = -1
			_refresh_info()
			_canvas.queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var idx2 := segment_at_point(mb.position)
	if idx2 < 0:
		close_with_sfx()
		return
	activate(idx2)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("cancel_fishing") or event.is_action_pressed("toggle_bag"):
		close_with_sfx()
		get_viewport().set_input_as_handled()

## Klik satu segmen: milik -> pakai & tutup; terkunci -> tampilkan harga + cara dapat.
func activate(i: int) -> void:
	if i < 0 or i >= items.size():
		return
	var id := items[i]
	var item_name := DataManager.display_name(id)
	if not is_unlocked(id):
		picked = i
		hover = i
		_refresh_info()
		_canvas.queue_redraw()
		SFX.play("ui")
		GameManager.notify("%s belum terbuka — %s" % [item_name, obtain_text(id, false)])
		return
	if kind == "rod":
		if GameManager.selected_rod == id:
			GameManager.clear_selected_rod()
			GameManager.notify("Pancingan otomatis lagi")
		else:
			GameManager.set_active_rod(id)
			GameManager.notify("Pancingan: %s" % item_name)
	else:
		GameManager.toggle_bait(id)
		GameManager.notify(("Umpan: %s" % item_name) if GameManager.is_bait_active(id) else "Umpan dilepas")
	close()
	SFX.play("ui")

# --- panel info ---

func _refresh_info() -> void:
	var i := focus_index()
	if i < 0 or i >= items.size():
		_info_name.text = "Tidak ada item"
		_info_price.text = ""
		_info_meta.text = ""
		_info_obtain.text = ""
		_info_icon.texture = null
		return
	var id := items[i]
	var unlocked := is_unlocked(id)
	_info_icon.texture = DataManager.item_icon(id)
	_info_icon.modulate = Color(1, 1, 1, 1.0 if unlocked else 0.4)
	_info_name.text = DataManager.display_name(id)
	_info_name.add_theme_color_override("font_color",
		COL_GOLD if unlocked else Color(0.82, 0.77, 0.70, 1.0))
	_info_price.text = price_text(id)
	_info_price.add_theme_color_override("font_color",
		Color(1.0, 0.93, 0.72) if unlocked else Color(0.95, 0.72, 0.45, 1.0))
	_info_meta.text = meta_text(id)
	_info_obtain.text = obtain_text(id, unlocked)
	_info_obtain.add_theme_color_override("font_color",
		Color(0.7, 0.85, 0.6, 1.0) if unlocked else COL_GOLD)

## Baris harga + status singkat item terpilih.
func price_text(id: String) -> String:
	var price := DataManager.price_of(id)
	var money := "Gratis" if price <= 0 else "%d koin" % price
	var state := ""
	if kind == "rod":
		if GameManager.selected_rod == id:
			state = "dipakai (pilihan kamu)"
		elif is_active(id):
			state = "aktif (otomatis)"
		elif is_unlocked(id):
			state = "dimiliki — klik untuk pakai"
		else:
			state = "terkunci"
	else:
		var n := GameManager.item_count(id)
		if is_active(id):
			state = "dipakai · sisa x%d" % n
		elif n > 0:
			state = "dimiliki x%d — klik untuk pakai" % n
		else:
			state = "terkunci · stok 0"
	return "Harga: %s   ·   %s" % [money, state]

## Efek item (sama dengan angka di toko).
func meta_text(id: String) -> String:
	if DataManager.RODS.has(id):
		return "Pancingan  ·  bar hijau +%d px" % int(DataManager.RODS[id]["bar_bonus"])
	if DataManager.BAITS.has(id):
		return "Umpan  ·  Can -%d%%  ·  rare +%d%%" % [
			DataManager.bait_trash_reduction(id), DataManager.bait_rare_bonus(id)]
	return ""

## Cara mendapatkan item (harga & tempat belinya).
func obtain_text(id: String, unlocked: bool) -> String:
	if unlocked:
		return "Sudah di tas — klik untuk memakainya."
	var price := DataManager.price_of(id)
	if price <= 0:
		return "Cara dapat: sudah ada sejak awal (starter kit)."
	return "Cara dapat: beli di Toko Blater — %d koin (dekatkan diri lalu [F])." % price

# --- gambar roda ---

func draw_wheel(cv: Control) -> void:
	var n := items.size()
	if n <= 0:
		return
	var c := center()
	var step := segment_step()
	var gap := deg_to_rad(SEG_GAP_DEG)
	var font: Font = ThemeDB.fallback_font

	for i in n:
		var id := items[i]
		var unlocked := is_unlocked(id)
		var hot := i == hover or i == picked
		var active := is_active(id)
		var a0 := -PI * 0.5 + float(i) * step + gap
		var a1 := -PI * 0.5 + float(i + 1) * step - gap

		var fill := COL_SEG if unlocked else COL_SEG_LOCKED
		if hot:
			fill = COL_SEG_HOT if unlocked else COL_SEG_LOCKED_HOT
		var border := COL_BORDER
		var bw := 2.0
		if active:
			border = COL_GOLD
		if hot:
			border = COL_BORDER_HOT
			bw = 3.0

		var pts := arc_polygon(c, INNER_R, OUTER_R, a0, a1)
		cv.draw_colored_polygon(pts, fill)
		var outline := pts.duplicate()
		outline.append(pts[0])
		cv.draw_polyline(outline, border, bw, true)

		# ikon item: redup kalau belum dimiliki
		var ir := icon_rect(i)
		var tex := DataManager.item_icon(id)
		if tex != null:
			cv.draw_texture_rect(tex, ir, false, Color(1, 1, 1, 1.0 if unlocked else 0.35))

		if not unlocked:
			draw_lock(cv, ir)
		elif kind == "bait":
			var count := GameManager.item_count(id)
			if count > 0:
				draw_badge(cv, ir, "x%d" % count)

		if font != null:
			var dir := Vector2(cos(segment_angle(i)), sin(segment_angle(i)))
			var name_col := COL_TEXT
			if not unlocked:
				name_col = COL_DIM
			elif active:
				name_col = COL_GOLD
			cv.draw_string(font, c + dir * NAME_R + Vector2(-80.0, 5.0),
				DataManager.display_name(id), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 13, name_col)

	# cincin luar tipis + hub tengah (menutup tepi dalam segmen)
	cv.draw_arc(c, OUTER_R + 3.0, 0.0, TAU, 96, Color(0.85, 0.68, 0.30, 0.35), 2.0, true)
	cv.draw_circle(c, INNER_R - 4.0, COL_HUB)
	cv.draw_arc(c, INNER_R - 4.0, 0.0, TAU, 64, COL_GOLD, 2.0, true)
	if font == null:
		return
	var hub_w := (INNER_R - 8.0) * 2.0
	var hub_x := c.x - INNER_R + 8.0
	cv.draw_string(font, Vector2(hub_x, c.y - 12.0), "PANCINGAN" if kind == "rod" else "UMPAN",
		HORIZONTAL_ALIGNMENT_CENTER, hub_w, 16, COL_GOLD)
	cv.draw_string(font, Vector2(hub_x, c.y + 10.0), _hub_state(), HORIZONTAL_ALIGNMENT_CENTER, hub_w, 11, COL_TEXT)
	cv.draw_string(font, Vector2(hub_x, c.y + 30.0), "[Esc] tutup", HORIZONTAL_ALIGNMENT_CENTER, hub_w, 10, COL_DIM)

## Teks kecil di hub: item aktif, atau status kosong.
func _hub_state() -> String:
	var i := active_index()
	if i < 0 or i >= items.size():
		return "belum ada"
	if not is_active(items[i]):
		return "belum dipakai"
	return DataManager.display_name(items[i])

## Gembok kecil di pojok ikon segmen terkunci.
func draw_lock(cv: Control, ir: Rect2) -> void:
	var body := Rect2(ir.position + Vector2(ir.size.x - 22.0, ir.size.y - 17.0), Vector2(18.0, 13.0))
	cv.draw_rect(Rect2(body.position - Vector2(1, 1), body.size + Vector2(2, 2)), Color(0, 0, 0, 0.9), true)
	cv.draw_rect(body, COL_LOCK, true)
	cv.draw_arc(body.position + Vector2(body.size.x * 0.5, 1.0), 5.0, PI, TAU, 10, COL_LOCK, 2.0, true)

## Chip jumlah stok di pojok ikon.
func draw_badge(cv: Control, ir: Rect2, text: String) -> void:
	var chip := Rect2(ir.end - Vector2(30.0, 16.0), Vector2(28.0, 14.0))
	cv.draw_rect(chip, Color(0, 0, 0, 0.72), true)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		cv.draw_string(font, chip.position + Vector2(3.0, 11.0), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_TEXT)
