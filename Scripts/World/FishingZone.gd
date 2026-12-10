extends Area2D
class_name FishingZone
## Zona air. Taruh sebagai anak Node2D di map, tambah CollisionShape2D (Rectangle).
## Player yang berdiri di sini bisa mancing pakai F.

@export var map_id := "map_1"

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	add_to_group("fishing_zone")
	queue_redraw()

## Placeholder visual: kotak biru transparan. Hapus _draw ini ganti sprite asli.
func _draw() -> void:
	var s := Vector2(64, 48)
	var cs := get_node_or_null("CollisionShape2D")
	if cs is CollisionShape2D and (cs as CollisionShape2D).shape is RectangleShape2D:
		s = (cs as CollisionShape2D).shape.size
	var r := Rect2(-s * 0.5, s)
	draw_rect(r, Color(0.25, 0.55, 1.0, 0.22), true)
	draw_rect(r, Color(0.25, 0.55, 1.0, 0.85), false, 2.0)
