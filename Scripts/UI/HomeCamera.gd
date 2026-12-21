extends Camera2D
## HomeCamera — kamera background Home (Revisi 16).
##
## Menyusuri map bolak-balik secara diagonal di dalam `MapMain.get_world_rect()`
## (node grup "map_bounds"). Kamera ini cuma MEMBACA rect map dan menggerakkan dirinya
## sendiri — tidak mengubah map, tile, player, atau logic apa pun.
##
## Nilai yang gampang diubah: ZOOM_LEVEL, TRAVEL_SECONDS (detik sekali jalan), MARGIN
## (jarak aman dari tepi map). Kalau map diperluas/diganti, tidak perlu ubah kode.

const ZOOM_LEVEL := 2.0
const TRAVEL_SECONDS := 32.0
const MARGIN := 56.0

## Rect dunia map. Boleh di-set manual (tes) sebelum update_bounds().
var bounds := Rect2()

var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _t := 0.0

func _ready() -> void:
	zoom = Vector2.ONE * ZOOM_LEVEL
	update_bounds()
	position = clamp_inside(sample_position(0.0))

func _process(delta: float) -> void:
	_t += delta
	position = clamp_inside(sample_position(_t))

## Titik tengah kamera pada detik ke-t. Ping-pong: t=0 -> A, t=TRAVEL_SECONDS -> B,
## t=2*TRAVEL_SECONDS -> A lagi. Fungsi murni supaya bisa dites tanpa menunggu frame.
func sample_position(t: float) -> Vector2:
	if TRAVEL_SECONDS <= 0.0:
		return _a
	var cycle := TRAVEL_SECONDS * 2.0
	var phase := fposmod(t, cycle) / TRAVEL_SECONDS
	if phase > 1.0:
		phase = 2.0 - phase
	return _a.lerp(_b, clampf(phase, 0.0, 1.0))

## Jaga tampilan kamera tetap di dalam map. Kalau map lebih kecil dari layar, taruh di tengah.
func clamp_inside(p: Vector2) -> Vector2:
	var half := _view_half()
	return Vector2(
		_clamp_axis(p.x, bounds.position.x + half.x, bounds.end.x - half.x),
		_clamp_axis(p.y, bounds.position.y + half.y, bounds.end.y - half.y)
	)

## Ambil bounds dari map (kalau belum di-set) lalu hitung dua titik pan.
func update_bounds() -> void:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		bounds = _map_rect()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		if not is_inside_tree():
			return
		bounds = Rect2(Vector2.ZERO, get_viewport_rect().size)
	var inset := Vector2(MARGIN, MARGIN)
	_a = bounds.position + inset
	_b = bounds.end - inset
	if _b.x <= _a.x:
		_a.x = bounds.get_center().x
		_b.x = _a.x
	if _b.y <= _a.y:
		_a.y = bounds.get_center().y
		_b.y = _a.y

func _map_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	var map := get_tree().get_first_node_in_group("map_bounds")
	if map == null or not map.has_method("get_world_rect"):
		return Rect2()
	return map.get_world_rect()

func _view_half() -> Vector2:
	if not is_inside_tree():
		return Vector2.ZERO
	return get_viewport_rect().size * 0.5 / maxf(zoom.x, 0.001)

static func _clamp_axis(v: float, lo: float, hi: float) -> float:
	if lo > hi:
		return (lo + hi) * 0.5
	return clampf(v, lo, hi)
