extends Area2D
class_name UnlockBooth
## Loket/buka peta berbayar. F = bayar unlock_cost (game_guide.md §5).

@export var map_id := "map_2"

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	add_to_group("unlock_booth")
	queue_redraw()

## Placeholder visual: kotak ungu transparan.
func _draw() -> void:
	var s := Vector2(48, 40)
	var cs := get_node_or_null("CollisionShape2D")
	if cs is CollisionShape2D and (cs as CollisionShape2D).shape is RectangleShape2D:
		s = (cs as CollisionShape2D).shape.size
	var r := Rect2(-s * 0.5, s)
	draw_rect(r, Color(0.7, 0.4, 0.9, 0.25), true)
	draw_rect(r, Color(0.7, 0.4, 0.9, 0.9), false, 2.0)

func is_unlocked() -> bool:
	return GameManager.is_map_unlocked(map_id)

func cost() -> int:
	return int(DataManager.MAPS[map_id]["unlock_cost"])
