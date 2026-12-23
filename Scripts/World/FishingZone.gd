extends Area2D
class_name FishingZone
## Zona air. Taruh sebagai anak Node2D di map, tambah CollisionPolygon2D.
## Player yang berdiri di sini bisa mancing pakai F.
##
## `cast_point_from` menentukan arah hadap karakter + titik jatuh bobber.
## Bentuk collision zona air itu pita panjang mengikuti pesisir, jadi "tepi terdekat"
## bisa jatuh ke sisi darat: hasil bentuk zona dicek dulu ke air yang tergambar di map
## (tile air). Kalau arahnya menghadap darat, dibalik ke sisi yang ada airnya.

const AIM_MARGIN := 22.0        ## dorongan dari tepi bentuk collision
const AIM_TARGET := 26.0        ## jarak titik lempar ke arah air yang dibalik
const WATER_SEARCH_RADIUS := 96.0
const WATER_STEP := 8.0

@export var map_id := "map_1"

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	add_to_group("fishing_zone")

## Titik air untuk arah hadap + titik lempar pancing dari posisi pemain.
## - Pemain di luar air (tepi/pesisir): titik di dalam air yang paling dekat.
## - Pemain sudah di dalam air: titik yang lebih dalam (menjauhi tepi terdekat).
## Lalu arah itu dikoreksi pakai tile air: kalau menghadap darat, dibalik.
## Zona tanpa bentuk collision -> pakai posisi node (perilaku lama).
func cast_point_from(from_global: Vector2) -> Vector2:
	var shapes := _outlines()
	if shapes.is_empty():
		return global_position
	var target := _shape_cast_point(from_global, shapes)
	var map := _map_node()
	if map != null:
		var fixed := _water_corrected(from_global, target, shapes, map)
		if fixed != Vector2.INF:
			return fixed
	return target

## Titik lempar dari bentuk collision saja (perilaku lama, tanpa info air).
func _shape_cast_point(from_global: Vector2, shapes: Array) -> Vector2:
	for pts in shapes:
		if _point_in_poly(pts, from_global):
			var shore := _nearest_on_outline(pts, from_global)
			var inward := from_global - shore
			if inward.length() < 0.5:
				inward = Vector2.DOWN
			var deep := minf(AIM_MARGIN, maxf(6.0, inward.length()))
			return _step_inside(shapes, from_global, inward.normalized(), deep, from_global)
	var best := Vector2.INF
	var best_d := INF
	for pts in shapes:
		var q := _nearest_on_outline(pts, from_global)
		var d := from_global.distance_squared_to(q)
		if d < best_d:
			best_d = d
			best = q
	if best == Vector2.INF:
		return global_position
	var dir := best - from_global
	if dir.length() < 0.5:
		return best
	return _step_inside(shapes, best, dir.normalized(), AIM_MARGIN, best)

# --- koreksi pakai air tergambar ---

## Vector2.INF kalau arah bentuk zona sudah benar (atau tak ada info air).
func _water_corrected(from_global: Vector2, target: Vector2, shapes: Array, map: Node) -> Vector2:
	var delta := target - from_global
	if delta.length() < 0.5:
		return Vector2.INF
	var axis := Vector2(signf(delta.x), 0.0)
	if absf(delta.y) > absf(delta.x):
		axis = Vector2(0.0, signf(delta.y))
	if axis == Vector2.ZERO:
		return Vector2.INF
	var ahead := _water_run(from_global, axis, map)
	var behind := _water_run(from_global, -axis, map)
	if behind <= ahead:
		return Vector2.INF
	# seri tipis jangan dibalik: cuma kalau arah lama menghadap darat, atau sisi
	# sebaliknya jelas lebih banyak airnya (>= 3 sample = 24 px lebih panjang)
	if ahead > 0 and behind < ahead + 3:
		return Vector2.INF
	# arah bentuk zona menghadap darat, sisi sebaliknya justru air -> balik
	return _water_point(from_global, -axis, shapes, map)

## Jumlah sample air di satu arah (makin banyak = makin terbuka airnya).
func _water_run(from_global: Vector2, axis: Vector2, map: Node) -> int:
	var hits := 0
	var t := WATER_STEP
	while t <= WATER_SEARCH_RADIUS:
		if bool(map.call("is_water_at", from_global + axis * t)):
			hits += 1
		t += WATER_STEP
	return hits

## Titik air terjauh (<= AIM_TARGET) di satu arah; utamakan yang masih di zona.
func _water_point(from_global: Vector2, axis: Vector2, shapes: Array, map: Node) -> Vector2:
	var in_zone := Vector2.INF
	var anywhere := Vector2.INF
	var t := AIM_TARGET
	while t >= 6.0:
		var p := from_global + axis * t
		if bool(map.call("is_water_at", p)):
			if _in_any_shape(shapes, p):
				if in_zone == Vector2.INF:
					in_zone = p
			elif anywhere == Vector2.INF:
				anywhere = p
		t -= 2.0
	if in_zone != Vector2.INF:
		return in_zone
	return anywhere

## Node map (MapMain) yang punya `is_water_at`.
func _map_node() -> Node:
	var n := get_parent()
	while n != null:
		if n.has_method("is_water_at"):
			return n
		n = n.get_parent()
	return null

func _in_any_shape(shapes: Array, p: Vector2) -> bool:
	if shapes.is_empty():
		return true
	for pts in shapes:
		if _point_in_poly(pts, p):
			return true
	return false

## Titik terjauh dari `origin` searah `dir` (maks `dist`) yang masih di dalam zona.
func _step_inside(shapes: Array, origin: Vector2, dir: Vector2, dist: float, fallback: Vector2) -> Vector2:
	var d := dist
	while d >= 1.0:
		var cand := origin + dir * d
		if _in_any_shape(shapes, cand):
			return cand
		d -= 1.0
	return fallback

# --- geometri ---

func _outlines() -> Array:
	var shapes: Array = []
	for c in get_children():
		var pts := PackedVector2Array()
		if c is CollisionPolygon2D:
			var cp := c as CollisionPolygon2D
			if cp.polygon.size() >= 3:
				var xf: Transform2D = cp.get_global_transform()
				for p in cp.polygon:
					pts.append(xf * p)
		elif c is CollisionShape2D:
			var cs := c as CollisionShape2D
			var xf2: Transform2D = cs.get_global_transform()
			if cs.shape is RectangleShape2D:
				var half: Vector2 = (cs.shape as RectangleShape2D).size * 0.5
				pts.append(xf2 * Vector2(-half.x, -half.y))
				pts.append(xf2 * Vector2(half.x, -half.y))
				pts.append(xf2 * Vector2(half.x, half.y))
				pts.append(xf2 * Vector2(-half.x, half.y))
			elif cs.shape is CircleShape2D:
				var r: float = (cs.shape as CircleShape2D).radius
				for i in range(12):
					var a := TAU * float(i) / 12.0
					pts.append(xf2 * Vector2(cos(a), sin(a)) * r)
		if pts.size() >= 3:
			shapes.append(pts)
	return shapes

func _point_in_poly(pts: PackedVector2Array, p: Vector2) -> bool:
	var inside := false
	var n := pts.size()
	var j := n - 1
	for i in range(n):
		var a := pts[i]
		var b := pts[j]
		if ((a.y > p.y) != (b.y > p.y)) and (p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x):
			inside = not inside
		j = i
	return inside

func _nearest_on_outline(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	var best_d := INF
	var n := pts.size()
	for i in range(n):
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var ab := b - a
		var t := 0.0
		if ab.length_squared() > 0.0001:
			t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a + ab * t
		var d := p.distance_squared_to(q)
		if d < best_d:
			best_d = d
			best = q
	return best
