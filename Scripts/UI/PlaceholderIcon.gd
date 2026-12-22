extends Control
class_name PlaceholderIcon
## Ikon placeholder yang digambar langsung (jam & tempat sampah) sampai aset final dipilih.
## Ganti node ini dengan TextureRect berisi PNG kalau asetnya sudah ada.
## Ukuran ikon mengikuti `size` node; tebal garis ikut skala supaya tetap jelas di 24 px.

enum Kind { CLOCK, TRASH }

@export var kind: Kind = Kind.CLOCK:
	set(value):
		kind = value
		queue_redraw()
@export var line_color := Color(0.29, 0.14, 0.04):
	set(value):
		line_color = value
		queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	if kind == Kind.TRASH:
		_draw_trash(center, radius)
	else:
		_draw_clock(center, radius)

func _draw_clock(center: Vector2, radius: float) -> void:
	var w := maxf(1.8, radius * 0.16)
	var r := maxf(2.0, radius - w * 0.5)
	draw_arc(center, r, 0.0, TAU, 28, line_color, w, true)
	draw_line(center, center + Vector2(0.0, -r * 0.55), line_color, w, true)
	draw_line(center, center + Vector2(r * 0.45, 0.0), line_color, w, true)

func _draw_trash(center: Vector2, radius: float) -> void:
	var w := maxf(1.8, radius * 0.16)
	var half := radius * 0.78
	var body := Rect2(center.x - half * 0.72, center.y - radius * 0.3, half * 1.44, radius * 1.28)
	draw_rect(body, line_color, false, w)
	draw_line(Vector2(center.x - half * 1.08, center.y - radius * 0.58),
		Vector2(center.x + half * 1.08, center.y - radius * 0.58), line_color, w, true)
	draw_line(Vector2(center.x - half * 0.36, center.y - radius * 0.88),
		Vector2(center.x + half * 0.36, center.y - radius * 0.88), line_color, w, true)
