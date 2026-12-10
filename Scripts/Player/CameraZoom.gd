extends Camera2D
## Zoom kamera: scroll mouse / "=" zoom-in, "-" zoom-out, halus (lerp).

const MIN_ZOOM := 0.5   # paling dekat (0.5x = 2x lebih besar)
const MAX_ZOOM := 2.0   # paling jauh
const SPEED := 8.0

var _target_zoom := 1.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		_target_zoom = clampf(_target_zoom * 0.8, MIN_ZOOM, MAX_ZOOM)
	elif event.is_action_pressed("zoom_out"):
		_target_zoom = clampf(_target_zoom * 1.25, MIN_ZOOM, MAX_ZOOM)

func _process(delta: float) -> void:
	var t := 1.0 - exp(-SPEED * delta)
	zoom = zoom.lerp(Vector2.ONE * _target_zoom, t)
