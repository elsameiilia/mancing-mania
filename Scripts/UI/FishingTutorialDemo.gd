extends TutorialDemoBase
class_name FishingTutorialDemo
## Demo animasi tutorial mancing (tanpa file video).
##
## Fase berulang: SIAP -> LEMPAR -> TUNGGU -> GIGIT! -> MINIGAME -> DAPAT -> SIAP.
## `advance(delta)` publik (warisan base) supaya tes smoke bisa memajukan animasi
## tanpa frame.

const STEP_TEXTS := [
	"1. Berdiri di zona air (tepi kolam).",
	"2. Tekan [F] untuk melempar pancing.",
	"3. Tunggu sampai muncul tanda \"!\".",
	"4. Tekan [F] lagi tepat saat tanda \"!\" muncul.",
	"5. Tahan [F] / [Space] supaya ikan masuk bar hijau.",
	"6. Ikan masuk tas — jual di toko kalau sudah penuh.",
]
const PHASE_LABELS := ["SIAP", "LEMPAR", "TUNGGU", "GIGIT!", "MINIGAME", "DAPAT!"]
const PHASE_SECONDS := [1.2, 0.9, 2.2, 1.2, 3.4, 1.4]

func step_texts() -> Array:
	return STEP_TEXTS

func phase_seconds() -> Array:
	return PHASE_SECONDS

func phase_labels() -> Array:
	return PHASE_LABELS

func _apply_anim() -> void:
	if _sprite == null:
		return
	var anim := "idle_right"
	if _phase >= 1 and _phase <= 4:
		anim = "fishing_right"
	_play_anim(anim, _phase == 0 or _phase == 5)

func _bobber_pos() -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2(320, 150)
	var bob := sin(_clock * 2.4) * 2.0
	return Vector2(size.x * 0.66, size.y * 0.54 + bob)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Latar rumput + bintik pixel.
	draw_rect(Rect2(Vector2.ZERO, size), COL_GRASS)
	for i in 22:
		var gx := fmod(float(i) * 97.0 + 13.0, w)
		var gy := fmod(float(i) * 53.0 + 31.0, h * 0.36)
		draw_rect(Rect2(gx, gy, 3, 3), Color(0.24, 0.4, 0.22))

	# Kolam.
	var pond := Rect2(w * 0.42, h * 0.32, w * 0.54, h * 0.54)
	draw_rect(pond, COL_WATER)
	draw_rect(pond, Color(0.4, 0.7, 0.8), false, 2.0)
	for i in 4:
		var wy := pond.position.y + pond.size.y * (0.2 + 0.2 * i)
		draw_line(Vector2(pond.position.x + 14, wy), Vector2(pond.end.x - 14, wy),
			Color(0.35, 0.6, 0.72, 0.5), 1.0)

	# Dermaga/tepi tempat pemain berdiri.
	var dock := Rect2(w * 0.16, h * 0.63, w * 0.28, h * 0.1)
	draw_rect(dock, COL_WOOD)
	draw_rect(dock, Color(0.6, 0.43, 0.25), false, 2.0)

	var player := _player_pos()
	if _sprite != null:
		_sprite.position = player
	var hand := player + Vector2(18, -6)
	var bobber := _bobber_pos()

	# Garis pancing + pelampung.
	if _phase >= 1:
		draw_line(hand, bobber, Color(0.9, 0.9, 0.85, 0.85), 1.5)
		draw_circle(bobber, 4.5, Color(0.95, 0.95, 0.95))
		draw_circle(bobber + Vector2(0, -2), 2.2, Color(0.85, 0.2, 0.2))

	# Tanda "!" saat ikan menggigit.
	if _phase == 3:
		var alpha := 0.6 + 0.4 * sin(_clock * 18.0)
		var mark := bobber + Vector2(-7, -30)
		draw_string_outline(ThemeDB.fallback_font, mark, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, 4, Color(0, 0, 0, 0.85))
		draw_string(ThemeDB.fallback_font, mark, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, Color(1.0, 0.85, 0.2, alpha))

	# Bar minigame sederhana.
	if _phase == 4:
		_draw_minigame(w, h)

	# Ikan tertangkap.
	if _phase == 5:
		var center := Vector2(w * 0.62, h * 0.55)
		draw_circle(center, 9, Color(0.85, 0.75, 0.45))
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-9, 0),
			center + Vector2(-18, -7),
			center + Vector2(-18, 7),
		]), Color(0.7, 0.6, 0.35))
		draw_circle(center + Vector2(3, -2), 1.6, Color(0.1, 0.1, 0.1))
		draw_string(ThemeDB.fallback_font, center + Vector2(-24, -18), "DAPAT!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.3))

	# Tombol [F] di dekat pemain saat siap/melempar.
	if _phase == 0 or _phase == 1:
		_draw_key(player + Vector2(-34, -42), "F")

	# Label fase di kiri atas.
	_draw_phase_tag(phase_label(), 132.0)

func _draw_minigame(w: float, h: float) -> void:
	var track := Rect2(w * 0.80, h * 0.16, 34, h * 0.64)
	draw_rect(track.grow(3), Color(0.05, 0.05, 0.05, 0.7))
	draw_rect(track, Color(0.12, 0.12, 0.12, 0.85))
	draw_rect(track, Color(0.6, 0.5, 0.3), false, 2.0)
	var zone_h := 46.0
	var travel := track.size.y - zone_h
	var zone_y := track.position.y + travel * (0.5 + 0.35 * sin(_clock * 1.7))
	draw_rect(Rect2(track.position.x + 3, zone_y, track.size.x - 6, zone_h),
		Color(0.2, 0.75, 0.3, 0.85))
	var fish_y := track.position.y + travel * (0.5 + 0.35 * sin(_clock * 2.4 + 1.2))
	var fish := Vector2(track.position.x + track.size.x * 0.5, fish_y)
	draw_circle(fish, 7, Color(0.9, 0.9, 0.95))
	draw_circle(fish, 4, Color(0.55, 0.65, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(track.position.x - 10, track.end.y + 20),
		"F / SPACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85))
