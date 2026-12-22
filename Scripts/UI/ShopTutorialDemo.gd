extends TutorialDemoBase
class_name ShopTutorialDemo
## Demo tutorial toko: buka [F], tab Beli [Q] / Jual [R], pilih item, atur jumlah,
## aksi [Enter], lalu tutup [F]/[Esc]. Murni visual, tanpa menyentuh state game.

const STEP_TEXTS := [
	"1. Dekati bangunan toko, lalu tekan [F] untuk membukanya.",
	"2. [Q] untuk tab Beli, [R] untuk tab Jual.",
	"3. Pilih item dengan panah atas / bawah.",
	"4. Atur jumlah dengan [-] / [+], atau tombol Maks.",
	"5. Tekan [Enter] atau tombol aksi untuk membeli / menjual.",
	"6. [F] / [Esc] menutup toko. Koin untuk umpan, pancingan & loket.",
]
const PHASE_LABELS := ["BUKA [F]", "TAB [Q]/[R]", "PILIH", "JUMLAH", "AKSI [Enter]", "TUTUP"]
const PHASE_SECONDS := [1.7, 1.9, 2.1, 2.3, 2.1, 1.9]
const ARRIVE_AT := 0.68

const TEX_COIN := preload("res://Assets/Sprites/Tools/coin.png")
const TEX_KEEPER := preload("res://Assets/Sprites/World/shopkeeper.png")
const TEX_BOBBER := preload("res://Assets/Sprites/Tools/bobber-red.png")
const TEX_SEAWEED := preload("res://Assets/Sprites/Tools/seaweed.png")
const TEX_WORM := preload("res://Assets/Sprites/Tools/worm.png")
const TEX_HOOK := preload("res://Assets/Sprites/Tools/hook.png")
const TEX_CAN := preload("res://Assets/Sprites/Fish/can.png")
const TEX_WADERES := preload("res://Assets/Sprites/Fish/common_carp.png")
const TEX_NILOWOH := preload("res://Assets/Sprites/Fish/napoleon_fish.png")
const TEX_PATIL := preload("res://Assets/Sprites/Fish/mackerel.png")

## Harga baris Beli diambil dari DataManager lewat `id` (biar demo tidak pernah basi).
const BUY_ROWS := [
	{"id": "bait_bobber", "name": "Bobber", "tex": TEX_BOBBER, "owned": 2},
	{"id": "bait_seaweed", "name": "Seaweed", "tex": TEX_SEAWEED, "owned": 1},
	{"id": "bait_worm", "name": "Worm", "tex": TEX_WORM, "owned": 4},
	{"id": "rod_pro", "name": "Pancingan Pro", "tex": TEX_HOOK, "owned": 0},
]
const SELL_ROWS := [
	{"name": "Can", "tex": TEX_CAN, "price": 0, "owned": 1},
	{"name": "Waderes Fish", "tex": TEX_WADERES, "price": 10, "owned": 3},
	{"name": "Nilowoh Fish", "tex": TEX_NILOWOH, "price": 50, "owned": 1},
	{"name": "Patil Fish", "tex": TEX_PATIL, "price": 100, "owned": 1},
]

func row_price(row: Dictionary) -> int:
	var id := str(row.get("id", ""))
	var price := DataManager.price_of(id)
	if price >= 0:
		return price
	return int(row.get("price", 0))

func step_texts() -> Array:
	return STEP_TEXTS

func phase_seconds() -> Array:
	return PHASE_SECONDS

func phase_labels() -> Array:
	return PHASE_LABELS

var _act := ""

func _apply_anim() -> void:
	_refresh_actor()

func advance(delta: float) -> void:
	super.advance(delta)
	_refresh_actor()

func _refresh_actor() -> void:
	if _sprite == null:
		return
	_sprite.visible = _phase == 0
	_sprite.position = _player_pos()
	if _phase != 0:
		if _act != "idle":
			_act = "idle"
			_play_anim("idle_right", true)
		return
	if phase_progress() < ARRIVE_AT:
		if _act != "walk" or not _sprite.is_playing():
			_act = "walk"
			_play_anim("walk_right")
	elif _act != "idle":
		_act = "idle"
		_play_anim("idle_right", true)

func _player_pos() -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2(150, 180)
	var t := clampf(phase_progress() / ARRIVE_AT, 0.0, 1.0)
	return Vector2(lerpf(size.x * 0.20, size.x * 0.72, t), size.y * 0.69)

func _tab_for_phase() -> String:
	if _phase == 1:
		return "buy" if phase_progress() < 0.5 else "sell"
	return "buy"

func _selected_for_phase() -> int:
	match _phase:
		1:
			return 0 if _tab_for_phase() == "buy" else 1
		2:
			return mini(3, int(phase_progress() * 4.0))
		3, 4, 5:
			return 2
	return 0

func _qty_for_phase() -> int:
	if _phase == 3:
		return clampi(1 + int(phase_progress() * 9.99), 1, 10)
	if _phase == 4:
		return 3
	return 1

func _coins_for_phase() -> int:
	if _phase == 4 and phase_progress() >= 0.45:
		return 1180
	if _phase == 5:
		return 1180
	return 1240

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	if _phase == 0:
		_draw_exterior(w, h)
	else:
		_draw_shop_panel(w, h)
	_draw_phase_tag(phase_label())

func _draw_exterior(w: float, h: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, w, h), COL_GRASS)
	draw_rect(Rect2(0, h * 0.70, w, h * 0.14), Color(0.38, 0.29, 0.17))
	draw_rect(Rect2(0, h * 0.70, w, 2), Color(0.5, 0.4, 0.24))
	for i in 18:
		var gx := fmod(float(i) * 89.0 + 23.0, w)
		var gy := fmod(float(i) * 43.0 + 19.0, h * 0.45)
		draw_rect(Rect2(gx, gy, 3, 3), Color(0.24, 0.4, 0.22))

	var shop := Rect2(w * 0.50, h * 0.24, w * 0.38, h * 0.46)
	draw_rect(shop, Color(0.52, 0.38, 0.24))
	draw_rect(shop, Color(0.32, 0.22, 0.14), false, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(shop.position.x - 12, shop.position.y),
		Vector2(shop.end.x + 12, shop.position.y),
		Vector2(shop.position.x + shop.size.x * 0.5, shop.position.y - 34),
	]), Color(0.62, 0.25, 0.2))
	draw_string(font, Vector2(shop.position.x + 12, shop.position.y + 22), "TOKO BLATER",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
	# Etalase + pintu.
	draw_rect(Rect2(shop.position.x + 12, shop.position.y + 32, 48, 34), Color(0.2, 0.32, 0.42))
	draw_rect(Rect2(shop.position.x + 12, shop.position.y + 32, 48, 34), Color(0.75, 0.6, 0.35), false, 1.5)
	var door := Rect2(shop.position.x + shop.size.x * 0.55, shop.position.y + shop.size.y * 0.45,
		shop.size.x * 0.26, shop.size.y * 0.55)
	draw_rect(door, Color(0.24, 0.16, 0.1))
	draw_rect(door, Color(0.6, 0.43, 0.25), false, 1.5)
	draw_circle(Vector2(door.end.x - 8, door.position.y + door.size.y * 0.5), 2.2, COL_GOLD)

	var player := _player_pos()
	draw_circle(Vector2(player.x, player.y + 24), 18.0, Color(0.1, 0.1, 0.08, 0.32))
	_draw_key(Vector2(20, h - 40), "W", Vector2(22, 22), 11)
	_draw_key(Vector2(46, h - 40), "A", Vector2(22, 22), 11)
	_draw_key(Vector2(72, h - 40), "S", Vector2(22, 22), 11)
	_draw_key(Vector2(98, h - 40), "D", Vector2(22, 22), 11)
	draw_string(font, Vector2(20, h - 6), "Jalan ke toko",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_DIM)

	if phase_progress() >= ARRIVE_AT:
		var prompt := Rect2(player.x - 58, player.y - 88, 116, 28)
		_draw_panel(prompt, Color(0.13, 0.11, 0.09, 0.95), COL_GOLD)
		draw_string(font, Vector2(prompt.position.x, prompt.position.y + 19),
			"[F] Toko", HORIZONTAL_ALIGNMENT_CENTER, prompt.size.x, 13, COL_GOLD)

func _draw_shop_panel(w: float, h: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, w, h), Color(0.10, 0.09, 0.07))
	var panel := Rect2(12, 36, w - 24, h - 44)
	_draw_panel(panel, Color(0.13, 0.11, 0.09, 0.98), COL_BORDER)

	_draw_tex(TEX_KEEPER, Rect2(panel.position.x + 12, panel.position.y + 8, 22, 22))
	draw_string(font, Vector2(panel.position.x + 40, panel.position.y + 23), "TOKO BLATER",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD)

	# Pill koin.
	var coins := _coins_for_phase()
	var pill := Rect2(panel.end.x - 108, panel.position.y + 7, 96, 24)
	draw_rect(pill, Color(0.12, 0.1, 0.08, 0.98), true)
	draw_rect(pill, COL_GOLD, false, 1.0)
	_draw_tex(TEX_COIN, Rect2(pill.position.x + 5, pill.position.y + 3, 18, 18))
	draw_string(font, Vector2(pill.position.x + 28, pill.position.y + 17), str(coins),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_GOLD)

	var tab := _tab_for_phase()
	var tabs_y := panel.position.y + 32.0
	var buy_btn := Rect2(panel.position.x + 12, tabs_y, 92, 24)
	var sell_btn := Rect2(panel.position.x + 110, tabs_y, 92, 24)
	_draw_button(buy_btn, "Beli [Q]", tab == "buy", _phase == 1 and tab == "buy")
	_draw_button(sell_btn, "Jual [R]", tab == "sell", _phase == 1 and tab == "sell")
	var hint := "Panah pilih · Enter aksi"
	var hint_w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, Vector2(panel.end.x - hint_w - 12, tabs_y + 16), hint,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, COL_DIM)

	var rows: Array = BUY_ROWS if tab == "buy" else SELL_ROWS
	var selected := _selected_for_phase()
	var qty := _qty_for_phase()
	var content_y := panel.position.y + 64.0
	var list := Rect2(panel.position.x + 12, content_y, 232, panel.end.y - content_y - 10.0)
	for i in rows.size():
		var row_rect := Rect2(list.position.x, list.position.y + i * 37.0, list.size.x, 32)
		_draw_list_row(row_rect, rows[i], tab, i == selected, qty)

	var detail := Rect2(list.end.x + 8, content_y, panel.end.x - 10 - (list.end.x + 8),
		panel.end.y - content_y - 10.0)
	_draw_detail(detail, rows[selected], tab, selected, qty)

	if _phase == 5:
		_draw_close_overlay(panel)

func _draw_button(rect: Rect2, text: String, active: bool, hot: bool) -> void:
	var font := ThemeDB.fallback_font
	var fill := Color(0.27, 0.22, 0.14, 0.98) if active else Color(0.15, 0.13, 0.11, 0.98)
	if hot:
		fill = Color(0.35, 0.28, 0.16, 0.98)
	draw_rect(rect, fill, true)
	draw_rect(rect, COL_GOLD if active else Color(0.42, 0.33, 0.22), false, 2.0 if active else 1.0)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, rect.position.y + 16),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE if active else COL_TEXT)
	if hot:
		var pulse := 0.45 + 0.35 * sin(_clock * 12.0)
		draw_rect(rect.grow(2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, pulse), false, 1.5)

func _draw_list_row(rect: Rect2, row: Dictionary, tab: String, selected: bool, _qty: int) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, Color(0.27, 0.22, 0.14, 0.98) if selected else Color(0.17, 0.15, 0.12, 0.98))
	draw_rect(rect, COL_GOLD if selected else Color(0.32, 0.26, 0.19), false, 2.0 if selected else 1.0)
	_draw_tex(row["tex"] as Texture2D, Rect2(rect.position.x + 5, rect.position.y + 4, 24, 24))
	draw_string(font, Vector2(rect.position.x + 36, rect.position.y + 20), str(row["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD if selected else COL_TEXT)
	var right_text := ""
	if tab == "buy":
		right_text = "%d koin" % row_price(row)
	else:
		right_text = "x%d" % int(row["owned"])
	draw_string(font, Vector2(rect.position.x + 100, rect.position.y + 20), right_text,
		HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 108, 9, Color(1, 1, 1, 0.72))

func _draw_detail(detail: Rect2, row: Dictionary, tab: String, selected: int, qty: int) -> void:
	var font := ThemeDB.fallback_font
	_draw_panel(detail, Color(0.19, 0.16, 0.13, 0.98), Color(0.42, 0.33, 0.22))
	_draw_tex(row["tex"] as Texture2D, Rect2(detail.position.x + 8, detail.position.y + 8, 36, 36))
	draw_string(font, Vector2(detail.position.x + 50, detail.position.y + 22), str(row["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_GOLD)
	var owned := int(row["owned"])
	var price := row_price(row)
	if _phase == 4 and tab == "buy" and selected == 2 and phase_progress() >= 0.45:
		owned += qty
	var meta := ""
	if tab == "buy":
		meta = "Dimiliki %d · %d koin" % [owned, price]
	else:
		meta = "Dimiliki %d · jual %d koin" % [owned, price]
	draw_string(font, Vector2(detail.position.x + 50, detail.position.y + 37), meta,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.72))

	var plus_hot := _phase == 3
	var maks_hot := _phase == 3 and phase_progress() > 0.82
	var minus_hot := false
	var sy := detail.position.y + 48.0
	var minus_rect := Rect2(detail.position.x + 10, sy, 26, 24)
	var qty_rect := Rect2(detail.position.x + 40, sy, 40, 24)
	var plus_rect := Rect2(detail.position.x + 84, sy, 26, 24)
	var maks_rect := Rect2(detail.position.x + 116, sy, 50, 24)
	_draw_button(minus_rect, "-", minus_hot, false)
	draw_rect(qty_rect, Color(0.11, 0.10, 0.09, 0.98), true)
	draw_rect(qty_rect, Color(0.42, 0.33, 0.22), false, 1.0)
	var qtxt := str(qty)
	var qtw := font.get_string_size(qtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(qty_rect.position.x + (qty_rect.size.x - qtw) * 0.5, sy + 17),
		qtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	_draw_button(plus_rect, "+", false, plus_hot)
	_draw_button(maks_rect, "Maks", false, maks_hot)
	if plus_hot:
		var pulse := 0.45 + 0.35 * sin(_clock * 12.0)
		draw_rect(plus_rect.grow(2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, pulse), false, 1.5)
	if maks_hot:
		var pulse_m := 0.45 + 0.35 * sin(_clock * 12.0)
		draw_rect(maks_rect.grow(2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, pulse_m), false, 1.5)

	draw_string(font, Vector2(detail.position.x + 10, detail.position.y + 92),
		"Total %d koin" % (price * qty), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_TEXT)

	var action_rect := Rect2(detail.position.x + 10, detail.position.y + 100, detail.size.x - 20, 34)
	var purchased := _phase == 4 and phase_progress() >= 0.45
	var action_text := "Beli [Enter]" if tab == "buy" else "Jual [Enter]"
	if purchased:
		action_text = "Berhasil! +%d %s" % [qty, str(row["name"])]
	_draw_action_button(action_rect, action_text, purchased, _phase == 4 and not purchased)

func _draw_action_button(rect: Rect2, text: String, success: bool, hot: bool) -> void:
	var font := ThemeDB.fallback_font
	var fill := Color(0.2, 0.45, 0.22, 0.98) if success else Color(0.27, 0.22, 0.14, 0.98)
	if hot:
		fill = Color(0.35, 0.28, 0.16, 0.98)
	draw_rect(rect, fill, true)
	draw_rect(rect, COL_GOLD if (hot or success) else Color(0.42, 0.33, 0.22), false,
		2.0 if (hot or success) else 1.0)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, rect.position.y + 22),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	if hot:
		var pulse := 0.45 + 0.35 * sin(_clock * 12.0)
		draw_rect(rect.grow(2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, pulse), false, 1.5)

func _draw_close_overlay(panel: Rect2) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(panel, Color(0, 0, 0, 0.42), true)
	var box := Rect2(panel.position.x + panel.size.x * 0.5 - 132, panel.position.y + panel.size.y * 0.5 - 38,
		264, 78)
	_draw_panel(box, Color(0.13, 0.11, 0.09, 0.98), COL_GOLD)
	draw_string(font, Vector2(box.position.x + 18, box.position.y + 28), "Tutup toko",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD)
	draw_string(font, Vector2(box.position.x + 18, box.position.y + 50), "Tekan salah satu tombol",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)
	_draw_key(Vector2(box.end.x - 96, box.position.y + 24), "F", Vector2(32, 32), 14)
	_draw_key(Vector2(box.end.x - 58, box.position.y + 24), "Esc", Vector2(44, 32), 11)
