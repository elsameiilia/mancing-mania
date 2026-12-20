extends Camera2D
## Zoom kamera: scroll mouse / "=" zoom-in, "-" zoom-out, halus (lerp).
## Zoom lebih besar = lebih dekat. Batas kamera mengikuti bounds map otomatis.

const MIN_ZOOM := 1.5   # paling jauh
const MAX_ZOOM := 3.0   # paling dekat
const DEFAULT_ZOOM := 2.0
const SPEED := 8.0

var _target_zoom := DEFAULT_ZOOM

func _ready() -> void:
	add_to_group("player_camera")
	zoom = Vector2.ONE * DEFAULT_ZOOM
	# MapMain (parent) baru masuk group "map_bounds" setelah anak-anaknya _ready.
	_apply_map_limits.call_deferred()

func _apply_map_limits() -> void:
	var maps := get_tree().get_nodes_in_group("map_bounds")
	if maps.is_empty():
		return
	var map_node = maps[0]
	if not map_node.has_method("get_world_rect"):
		return
	var rect: Rect2 = map_node.get_world_rect()
	limit_left = int(floor(rect.position.x))
	limit_top = int(floor(rect.position.y))
	limit_right = int(ceil(rect.end.x))
	limit_bottom = int(ceil(rect.end.y))
	limit_smoothed = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		_target_zoom = clampf(_target_zoom * 1.25, MIN_ZOOM, MAX_ZOOM)
	elif event.is_action_pressed("zoom_out"):
		_target_zoom = clampf(_target_zoom / 1.25, MIN_ZOOM, MAX_ZOOM)

func _process(delta: float) -> void:
	var t := 1.0 - exp(-SPEED * delta)
	zoom = zoom.lerp(Vector2.ONE * _target_zoom, t)
