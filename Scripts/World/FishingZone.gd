extends Area2D
class_name FishingZone
## Zona air. Taruh sebagai anak Node2D di map, tambah CollisionPolygon2D.
## Player yang berdiri di sini bisa mancing pakai F.

@export var map_id := "map_1"

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	add_to_group("fishing_zone")
