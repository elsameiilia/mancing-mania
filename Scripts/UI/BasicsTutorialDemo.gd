extends TutorialDemoBase
class_name BasicsTutorialDemo
## Demo tutorial dasar: gerak [WASD], interaksi [F], tas [B], zoom, menu jeda [Esc], batal [X].

const STEP_TEXTS := [
	"1. Gerakkan pemain dengan [WASD] atau tombol panah.",
	"2. Dekati toko, kolam, atau loket sampai muncul prompt.",
	"3. Tekan [F] untuk mancing / membuka toko / membuka loket.",
	"4. Tekan [B] untuk membuka atau menutup tas.",
	"5. Scroll atau [=] / [-] untuk zoom kamera.",
	"6. [Esc] membuka menu jeda; [X] membatalkan mancing.",
]
const PHASE_LABELS := ["GERAK", "DEKATI", "TEKAN F", "TAS", "ZOOM", "JEDA"]
const PHASE_SECONDS := [2.2, 1.8, 1.8, 2.0, 1.8, 1.8]

const TEX_FISH := preload("res://Assets/Sprites/Fish/common_carp.png")
const TEX_WORM := preload("res://Assets/Sprites/Tools/worm.png")
const TEX_ROD := preload("res://Assets/Sprites/Tools/rod-wood.png")
const TEX_BOBBER := preload("res://Assets/Sprites/Tools/bobber-red.png")

func step_texts() -> Array:
	return STEP_TEXTS

func phase_seconds() -> Array:
	return PHASE_SECONDS

func phase_labels() -> Array:
	return PHASE_LABELS

func _apply_anim() -> void:
	if _sprite != null:
		_sprite.visible = _phase != 3 and _phase != 5
	if _phase == 0:
		_play_anim("walk_right")
	else:
		_play_anim("idle_right", true)

func _player_pos() -> Vector2:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return Vector2(130, 160)
	if _phase == 0:
		return Vector2(w * (0.16 + 0.39 * phase_progress()), h * 0.58)
	return Vector2(w * 0.55, h * 0.58)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Latar rumput + jalan tanah.
	draw_rect(Rect2(Vector2.ZERO, size), COL_GRASS)
	draw_rect(Rect2(0, h * 0.63, w, h * 0.11), Color(0.38, 0.29, 0.17))
	draw_rect(Rect2(0, h * 0.63, w, 2), Color(0.5, 0.4, 0.24))
	for i in 16:
		var gx := fmod(float(i) * 83.0 + 17.0, w)
		var gy := fmod(float(i) * 47.0 + 21.0, h * 0.34)
		draw_rect(Rect2(gx, gy, 3, 3), Color(0.24, 0.4, 0.22))

	# Kolam kecil kiri atas.
	var pond := Rect2(w * 0.04, h * 0.10, w * 0.24, h * 0.26)
	draw_rect(pond, COL_WATER)
	draw_rect(pond, Color(0.4, 0.7, 0.8), false, 2.0)
	draw_line(Vector2(pond.position.x + 10, pond.position.y + 18),
		Vector2(pond.end.x - 10, pond.position.y + 18), Color(0.35, 0.6, 0.72, 0.5), 1.0)

	# Toko di kanan.
	var shop := Rect2(w * 0.64, h * 0.32, w * 0.24, h * 0.31)
	draw_rect(shop, Color(0.52, 0.38, 0.24))
	draw_colored_polygon(PackedVector2Array([
		Vector2(shop.position.x - 6, shop.position.y),
		Vector2(shop.end.x + 6, shop.position.y),
		Vector2(shop.position.x + shop.size.x * 0.5, shop.position.y - 26),
	]), Color(0.62, 0.25, 0.2))
	draw_rect(Rect2(shop.position.x + shop.size.x * 0.38, shop.position.y + shop.size.y * 0.42,
		shop.size.x * 0.24, shop.size.y * 0.58), Color(0.24, 0.16, 0.1))
	draw_string(ThemeDB.fallback_font, Vector2(shop.position.x + 4, shop.position.y + 15),
		"TOKO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD)

	# Loket mungil di kanan bawah.
	var booth := Rect2(w * 0.76, h * 0.74, w * 0.12, h * 0.14)
	draw_rect(booth, Color(0.4, 0.26, 0.55))
	draw_rect(booth, Color(0.75, 0.6, 0.9), false, 1.5)

	var player := _player_pos()
	if _sprite != null:
		_sprite.position = player

	# Prompt [F] saat dekat toko.
	if _phase == 1 or _phase == 2:
		var prompt := Rect2(player.x - 60, player.y - 88, 120, 28)
		_draw_panel(prompt, Color(0.13, 0.11, 0.09, 0.95), COL_GOLD)
		draw_string(ThemeDB.fallback_font, prompt.position + Vector2(10, 19),
			"[F] Toko", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
		_draw_key(Vector2(shop.position.x + shop.size.x * 0.5 - 12, shop.position.y - 40), "F")
		if _phase == 2:
			draw_circle(player + Vector2(0, 8), 18.0 + phase_progress() * 14.0,
				Color(1.0, 0.85, 0.4, 0.5 * (1.0 - phase_progress())))

	# Overlay tas 5x3.
	if _phase == 3:
		var bag := Rect2(w * 0.55, h * 0.14, w * 0.41, h * 0.64)
		_draw_panel(bag)
		draw_string(ThemeDB.fallback_font, bag.position + Vector2(10, 18), "TAS [B]",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
		var icons: Array = [TEX_FISH, TEX_WORM, TEX_ROD, TEX_BOBBER, null, TEX_FISH, null, null, null]
		for i in 15:
			var col := i % 5
			var row := i / 5
			var slot := Rect2(bag.position.x + 10 + col * 35, bag.position.y + 28 + row * 35, 30, 30)
			draw_rect(slot, Color(0.2, 0.17, 0.13, 0.95))
			draw_rect(slot, COL_GOLD if i == 1 else Color(0.42, 0.33, 0.22), false,
				2.0 if i == 1 else 1.0)
			if i < icons.size() and icons[i] != null:
				_draw_tex(icons[i], slot.grow(-4))
		_draw_key(Vector2(bag.end.x - 38, 18), "B")

	# Overlay zoom kamera.
	if _phase == 4:
		var inset := 16.0 * (0.5 + 0.5 * sin(_clock * 2.6))
		var frame := Rect2(w * 0.14 + inset, h * 0.14 + inset, w * 0.72 - inset * 2.0, h * 0.68 - inset * 2.0)
		draw_rect(frame, COL_GOLD, false, 2.0)
		var c := 14.0
		for corner in [frame.position, Vector2(frame.end.x, frame.position.y),
				Vector2(frame.position.x, frame.end.y), frame.end]:
			var dir := Vector2(1 if corner.x == frame.position.x else -1,
				1 if corner.y == frame.position.y else -1)
			draw_line(corner, corner + Vector2(c * dir.x, 0), Color.WHITE, 2.0)
			draw_line(corner, corner + Vector2(0, c * dir.y), Color.WHITE, 2.0)
		_draw_key(Vector2(w * 0.36, h * 0.76), "=")
		_draw_key(Vector2(w * 0.36 + 30, h * 0.76), "-")
		draw_string(ThemeDB.fallback_font, Vector2(w * 0.36 + 64, h * 0.76 + 17),
			"Zoom / Scroll", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_TEXT)

	# Overlay menu jeda.
	if _phase == 5:
		var panel := Rect2(w * 0.56, h * 0.10, w * 0.40, h * 0.74)
		_draw_panel(panel)
		draw_string(ThemeDB.fallback_font, panel.position + Vector2(14, 22), "JEDA",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COL_GOLD)
		var labels := ["Lanjut", "Pengaturan", "Bantuan", "Kembali ke Home", "Keluar Game"]
		for i in labels.size():
			var row := Rect2(panel.position.x + 12, panel.position.y + 32 + i * 28, panel.size.x - 24, 24)
			draw_rect(row, Color(0.2, 0.17, 0.13, 0.95))
			draw_rect(row, COL_GOLD if i == 0 else Color(0.42, 0.33, 0.22), false, 1.0)
			draw_string(ThemeDB.fallback_font, row.position + Vector2(10, 17),
				labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)
		_draw_key(Vector2(panel.position.x - 32, panel.position.y + 8), "Esc", Vector2(34, 24), 11)

	# Tombol WASD di kiri bawah.
	var key_origin := Vector2(42, h * 0.70)
	var keys := {"W": Vector2(28, 0), "A": Vector2(2, 26), "S": Vector2(28, 26), "D": Vector2(54, 26)}
	for label in keys:
		var pos: Vector2 = key_origin + keys[label]
		_draw_key(pos, label, Vector2(22, 22), 11)
		if _phase == 0 and label == "D":
			draw_rect(Rect2(pos, Vector2(22, 22)), Color.WHITE, false, 2.5)
	draw_string(ThemeDB.fallback_font, Vector2(key_origin.x - 8, h * 0.99),
		"WASD / Panah", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_DIM)

	_draw_phase_tag(phase_label())
