extends TutorialDemoBase
class_name UnlockTutorialDemo
## Demo tutorial loket: kumpulkan koin, cari loket ungu, tekan [F] untuk membuka area.
## Harga & area hanya ilustrasi visual; tidak menyentuh GameManager/map.

const STEP_TEXTS_HEAD := [
	"1. Kumpulkan koin dengan menjual ikan di toko.",
	"2. Cari loket ungu di peta, lalu dekati sampai muncul prompt.",
	"3. Tekan [F] di loket untuk membuka area berbayar.",
	"4. Koin dipotong sesuai harga; area baru langsung terbuka.",
]
const STEP_TEXTS_TAIL := [
	"6. Koin kurang? Jual ikan dulu, lalu kembali ke loket.",
]
const PHASE_LABELS := ["KOIN", "CARI LOKET", "TEKAN [F]", "TERBUKA", "HARGA", "KOIN KURANG"]
const PHASE_SECONDS := [1.8, 2.0, 1.9, 2.2, 2.2, 2.0]

const TEX_COIN := preload("res://Assets/Sprites/Tools/coin.png")
const TEX_FISH := preload("res://Assets/Sprites/Fish/common_carp.png")

## Sisa koin setelah membayar Map 2 (ilustrasi demo; harga diambil dari DataManager).
const AFTER_COINS := 240
const UNLOCK_AT := 0.62
const ARRIVE_AT := 0.85

func map2_price() -> int:
	return int(DataManager.MAPS["map_2"]["unlock_cost"])

func map3_price() -> int:
	return int(DataManager.MAPS["map_3"]["unlock_cost"])

func start_coins() -> int:
	return map2_price() + AFTER_COINS

func step_texts() -> Array:
	var texts: Array = STEP_TEXTS_HEAD.duplicate()
	texts.append("5. Harga: Map 2 = %s koin, Map 3 = %s koin." % [_fmt(map2_price()), _fmt(map3_price())])
	texts.append_array(STEP_TEXTS_TAIL)
	return texts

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
	_sprite.visible = _phase <= 3
	_sprite.position = _player_pos()
	if _phase == 1 and phase_progress() < ARRIVE_AT:
		if _act != "walk" or not _sprite.is_playing():
			_act = "walk"
			_play_anim("walk_right")
	elif _act != "idle":
		_act = "idle"
		_play_anim("idle_right", true)

func _booth_center(w: float, h: float) -> Vector2:
	return Vector2(w * 0.62, h * 0.57)

func _player_pos() -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2(100, 190)
	var w := size.x
	var h := size.y
	if _phase == 0:
		return Vector2(w * 0.23, h * 0.73)
	var target := _booth_center(w, h) + Vector2(-68, 27)
	if _phase == 1:
		var start := Vector2(w * 0.25, h * 0.72)
		return start.lerp(target, clampf(phase_progress() / ARRIVE_AT, 0.0, 1.0))
	return target

func _coins_now() -> int:
	if _phase == 3:
		var t := clampf(phase_progress() / UNLOCK_AT, 0.0, 1.0)
		return int(round(lerpf(float(start_coins()), float(AFTER_COINS), t)))
	if _phase >= 4:
		return AFTER_COINS
	return start_coins()

func _is_unlocked() -> bool:
	return _phase >= 4 or (_phase == 3 and phase_progress() >= UNLOCK_AT)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	_draw_world(w, h)
	var c := _booth_center(w, h)
	var unlocked := _is_unlocked()
	var highlight := _phase == 1 or _phase == 2
	_draw_shop(w, h)
	_draw_booth(c, unlocked, highlight)
	var player := _player_pos()
	if _phase <= 3:
		draw_circle(Vector2(player.x, player.y + 24), 19.0, Color(0.1, 0.1, 0.08, 0.35))

	_draw_overlay(w, h, c, unlocked)
	_draw_coin_pill(w, _coins_now(), _phase == 3)
	_draw_phase_tag(phase_label())

func _draw_world(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), COL_GRASS)
	# Sungai di atas.
	var river := Rect2(0, 0, w, h * 0.17)
	draw_rect(river, COL_WATER)
	draw_rect(river, Color(0.4, 0.7, 0.8), false, 2.0)
	for i in 3:
		var wy := h * (0.045 + 0.04 * i)
		draw_line(Vector2(20 + i * 14, wy), Vector2(w - 20 - i * 10, wy),
			Color(0.35, 0.6, 0.72, 0.45), 1.0)
	# Jalan tanah dari toko ke loket.
	var path_a := Vector2(w * 0.14, h * 0.80)
	var path_b := Vector2(w * 0.40, h * 0.78)
	var path_c := _booth_center(w, h) + Vector2(-36, 28)
	draw_line(path_a, path_b, Color(0.32, 0.24, 0.15), 20.0)
	draw_line(path_b, path_c, Color(0.32, 0.24, 0.15), 20.0)
	draw_line(path_a, path_b, Color(0.45, 0.35, 0.22), 14.0)
	draw_line(path_b, path_c, Color(0.45, 0.35, 0.22), 14.0)
	# Semak / rumput.
	for i in 14:
		var gx := fmod(float(i) * 73.0 + 31.0, w)
		var gy := h * 0.32 + fmod(float(i) * 37.0 + 11.0, h * 0.48)
		draw_circle(Vector2(gx, gy), 4.0, Color(0.21, 0.4, 0.22, 0.8))

func _draw_shop(w: float, h: float) -> void:
	var shop := Rect2(w * 0.05, h * 0.50, w * 0.20, h * 0.27)
	var glow := _phase == 0
	if glow:
		var p := 0.5 + 0.4 * sin(_clock * 5.0)
		draw_rect(shop.grow(5), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.25 + 0.35 * p), false, 2.0)
	draw_rect(shop, Color(0.52, 0.38, 0.24))
	draw_rect(shop, Color(0.32, 0.22, 0.14), false, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(shop.position.x - 8, shop.position.y),
		Vector2(shop.end.x + 8, shop.position.y),
		Vector2(shop.position.x + shop.size.x * 0.5, shop.position.y - 20),
	]), Color(0.62, 0.25, 0.2))
	draw_rect(Rect2(shop.position.x + shop.size.x * 0.42, shop.position.y + shop.size.y * 0.42,
		shop.size.x * 0.18, shop.size.y * 0.58), Color(0.24, 0.16, 0.1))
	draw_string(ThemeDB.fallback_font, Vector2(shop.position.x + 6, shop.position.y + 15),
		"TOKO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_GOLD)

func _draw_booth(c: Vector2, unlocked: bool, highlight: bool) -> void:
	var font := ThemeDB.fallback_font
	var body := Rect2(c.x - 34, c.y - 22, 68, 62)
	if highlight:
		var p := 0.45 + 0.4 * sin(_clock * 7.5)
		draw_rect(body.grow(6), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35 + 0.45 * p), false, 2.5)
	# Atap + badan loket ungu.
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 44, c.y - 22),
		Vector2(c.x + 44, c.y - 22),
		Vector2(c.x + 28, c.y - 42),
		Vector2(c.x - 28, c.y - 42),
	]), Color(0.56, 0.36, 0.74))
	draw_rect(body, Color(0.38, 0.24, 0.5))
	draw_rect(body, Color(0.75, 0.6, 0.9) if not unlocked else Color(0.45, 0.9, 0.5), false, 2.0)
	# Papan nama.
	var sign := Rect2(c.x - 26, c.y - 12, 52, 20)
	draw_rect(sign, Color(0.12, 0.1, 0.14, 0.95), true)
	draw_rect(sign, COL_GOLD, false, 1.0)
	var tw := font.get_string_size("LOKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(sign.position.x + (sign.size.x - tw) * 0.5, sign.position.y + 14),
		"LOKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_GOLD)
	if unlocked:
		var check_c := Vector2(c.x, c.y + 21)
		draw_circle(check_c, 12.0, Color(0.2, 0.65, 0.3, 0.95))
		draw_line(check_c + Vector2(-6, 0), check_c + Vector2(-1, 5), Color.WHITE, 2.5)
		draw_line(check_c + Vector2(-1, 5), check_c + Vector2(7, -5), Color.WHITE, 2.5)
	else:
		# Gembok.
		var lock_center := Vector2(c.x, c.y + 20)
		draw_arc(lock_center + Vector2(0, -3), 6.0, PI, TAU, 12, Color(0.85, 0.75, 0.45), 2.0)
		draw_rect(Rect2(lock_center.x - 8, lock_center.y - 3, 16, 14), Color(0.85, 0.75, 0.45))
		draw_rect(Rect2(lock_center.x - 8, lock_center.y - 3, 16, 14), Color(0.3, 0.22, 0.1), false, 1.0)

func _draw_overlay(w: float, h: float, c: Vector2, unlocked: bool) -> void:
	match _phase:
		0:
			_draw_sell_card(w, h)
		1:
			_draw_booth_arrow(c, "Dekati loket ungu")
		2:
			_draw_prompt(c, "[F] Buka Map 2 · %s koin" % _fmt(map2_price()), COL_GOLD)
		3:
			if unlocked:
				_draw_prompt(c, "Map 2 terbuka!", Color(0.55, 0.95, 0.6))
				for i in 6:
					var ang := _clock * 2.2 + float(i) * TAU / 6.0
					var p := c + Vector2(cos(ang), sin(ang)) * (46.0 + 4.0 * sin(_clock * 5.0))
					draw_circle(p, 2.5, Color(1.0, 0.9, 0.45, 0.8))
				var price := "-" + _fmt(map2_price()) + " koin"
				var price_w := ThemeDB.fallback_font.get_string_size(price,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var chip := Rect2(w - price_w - 26, 42, price_w + 16, 20)
				draw_rect(chip, Color(0.08, 0.08, 0.08, 0.88), true)
				draw_rect(chip, Color(1.0, 0.55, 0.4, 0.9), false, 1.0)
				draw_string(ThemeDB.fallback_font, Vector2(chip.position.x + 8, chip.position.y + 14),
					price, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.65, 0.5))
			else:
				_draw_prompt(c, "Membayar %s koin..." % _fmt(map2_price()), COL_GOLD)
		4:
			_draw_price_cards(w, h)
		5:
			_draw_short_card(w, h)

func _draw_sell_card(w: float, h: float) -> void:
	var font := ThemeDB.fallback_font
	var card := Rect2(w * 0.29, h * 0.16, 206, 60)
	_draw_panel(card, Color(0.13, 0.11, 0.09, 0.96), COL_GOLD)
	draw_string(font, Vector2(card.position.x + 10, card.position.y + 16),
		"Jual ikan di toko → dapat koin", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_GOLD)
	_draw_tex(TEX_FISH, Rect2(card.position.x + 14, card.position.y + 27, 24, 24))
	draw_line(Vector2(card.position.x + 48, card.position.y + 39),
		Vector2(card.position.x + 78, card.position.y + 39), COL_TEXT, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(card.position.x + 84, card.position.y + 39),
		Vector2(card.position.x + 78, card.position.y + 35),
		Vector2(card.position.x + 78, card.position.y + 43),
	]), COL_TEXT)
	_draw_tex(TEX_COIN, Rect2(card.position.x + 96, card.position.y + 27, 24, 24))
	draw_string(font, Vector2(card.position.x + 128, card.position.y + 44),
		"+100 koin", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_GOLD)

func _draw_booth_arrow(c: Vector2, label: String) -> void:
	var font := ThemeDB.fallback_font
	var bob := sin(_clock * 6.0) * 3.0
	var tip := c + Vector2(0, -48 + bob)
	draw_colored_polygon(PackedVector2Array([
		tip,
		tip + Vector2(-8, -12),
		tip + Vector2(8, -12),
	]), COL_GOLD)
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var box := Rect2(tip.x - tw * 0.5 - 8, tip.y - 36, tw + 16, 22)
	draw_rect(box, COL_DARK, true)
	draw_rect(box, COL_GOLD, false, 1.0)
	draw_string(font, Vector2(box.position.x + 8, box.position.y + 15), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD)

func _draw_prompt(c: Vector2, text: String, border: Color) -> void:
	var font := ThemeDB.fallback_font
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var box := Rect2(c.x - tw * 0.5 - 16, c.y - 82, tw + 32, 30)
	var pulse := 0.75 + 0.25 * sin(_clock * 8.0)
	draw_rect(box, Color(0.08, 0.08, 0.08, 0.9), true)
	draw_rect(box, Color(border.r, border.g, border.b, pulse), false, 2.0)
	draw_string(font, Vector2(box.position.x + 16, box.position.y + 20), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, border)
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 7, box.end.y),
		Vector2(c.x + 7, box.end.y),
		Vector2(c.x, box.end.y + 8),
	]), Color(border.r, border.g, border.b, pulse))

func _draw_price_cards(w: float, h: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 40, w, h - 40), Color(0, 0, 0, 0.58), true)
	var heading := "Harga loket"
	var hw := font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, Vector2((w - hw) * 0.5, 62), heading,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD)

	var cw := 196.0
	var ch := 112.0
	var gap := 12.0
	var x0 := (w - (cw * 2.0 + gap)) * 0.5
	var y0 := 72.0
	var left := Rect2(x0, y0, cw, ch)
	var right := Rect2(x0 + cw + gap, y0, cw, ch)
	var pulse := 0.5 + 0.4 * sin(_clock * 5.0)
	_draw_panel(left, Color(0.13, 0.11, 0.09, 0.97), Color(0.45, 0.9, 0.5))
	draw_rect(left.grow(3), Color(0.45, 0.9, 0.5, 0.35 * pulse), false, 1.5)
	_draw_panel(right, Color(0.13, 0.11, 0.09, 0.97), Color(0.75, 0.6, 0.9))
	draw_rect(right.grow(3), Color(0.75, 0.6, 0.9, 0.35 * pulse), false, 1.5)

	_draw_price_card(left, "Map 2 · Blater Pond", map2_price(), "Sudah terbuka", Color(0.55, 0.95, 0.6))
	_draw_price_card(right, "Map 3 · Blater Sea", map3_price(), "Terkunci", Color(0.78, 0.65, 0.95))

	var hint := "Kumpulkan koin dari menjual ikan di toko."
	var hw2 := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2((w - hw2) * 0.5, 204), hint,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)

func _draw_price_card(rect: Rect2, title: String, price: int, status: String, status_col: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(rect.position.x + 12, rect.position.y + 21), title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD)
	_draw_tex(TEX_COIN, Rect2(rect.position.x + 12, rect.position.y + 36, 26, 26))
	draw_string(font, Vector2(rect.position.x + 46, rect.position.y + 55),
		_fmt(price) + " koin", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	draw_string(font, Vector2(rect.position.x + 12, rect.position.y + 96), status,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, status_col)

func _draw_short_card(w: float, _h: float) -> void:
	var font := ThemeDB.fallback_font
	var card := Rect2(64, 70, w - 128, 122)
	_draw_panel(card, Color(0.13, 0.11, 0.09, 0.96), Color(0.9, 0.5, 0.4))
	draw_string(font, Vector2(card.position.x + 16, card.position.y + 25), "Koin kurang?",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.55, 0.4))
	draw_string(font, Vector2(card.position.x + 16, card.position.y + 46),
		"Koinmu %s · harga loket Map 3 = %s" % [_fmt(AFTER_COINS), _fmt(map3_price())],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)

	var y := card.position.y + 80.0
	var x := card.position.x + 16.0
	_draw_tex(TEX_FISH, Rect2(x, y - 18, 24, 24))
	x += 30
	draw_string(font, Vector2(x, y), "Jual ikan", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_TEXT)
	x += 56
	_draw_arrow(Vector2(x, y - 4), Vector2(x + 16, y - 4))
	x += 22
	_draw_tex(TEX_COIN, Rect2(x, y - 18, 24, 24))
	x += 30
	draw_string(font, Vector2(x, y), "+koin", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_GOLD)
	x += 42
	_draw_arrow(Vector2(x, y - 4), Vector2(x + 16, y - 4))
	x += 22
	draw_string(font, Vector2(x, y), "Kembali ke loket", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_TEXT)

func _draw_arrow(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, COL_TEXT, 1.5)
	draw_colored_polygon(PackedVector2Array([
		to + Vector2(4, 0),
		to + Vector2(-2, -4),
		to + Vector2(-2, 4),
	]), COL_TEXT)

func _draw_coin_pill(w: float, amount: int, pulse: bool) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(w - 128, 8, 114, 26)
	draw_rect(r, Color(0.12, 0.1, 0.08, 0.96), true)
	var border := COL_GOLD
	if pulse:
		var p := 0.55 + 0.35 * sin(_clock * 10.0)
		border = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, p)
	else:
		border = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.95)
	draw_rect(r, border, false, 2.0 if pulse else 1.0)
	_draw_tex(TEX_COIN, Rect2(r.position.x + 7, r.position.y + 4, 18, 18))
	draw_string(font, Vector2(r.position.x + 31, r.position.y + 18), _fmt(amount),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)

func _fmt(n: int) -> String:
	var s := str(maxi(n, 0))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
