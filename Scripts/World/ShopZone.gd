extends Area2D
class_name ShopZone
## Zona pintu toko. F = buka/tutup UI Toko.

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	add_to_group("shop_zone")
	queue_redraw()

## Placeholder visual: kotak cokelat transparan.
func _draw() -> void:
	var s := Vector2(48, 40)
	var cs := get_node_or_null("CollisionShape2D")
	if cs is CollisionShape2D and (cs as CollisionShape2D).shape is RectangleShape2D:
		s = (cs as CollisionShape2D).shape.size
	var r := Rect2(-s * 0.5, s)
	draw_rect(r, Color(0.85, 0.6, 0.2, 0.25), true)
	draw_rect(r, Color(0.85, 0.6, 0.2, 0.9), false, 2.0)
