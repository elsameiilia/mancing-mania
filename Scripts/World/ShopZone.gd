extends Area2D
class_name ShopZone
## Zona pintu toko. F = buka/tutup UI Toko.
## Dialog toko (acak per konteks) di-export supaya gampang diganti di Inspector.

@export var shopkeeper_name := "Pak Toko"
@export var hello_lines: Array[String] = [
	"Ada yang bisa dibantu?",
	"Mau beli atau jual?",
	"Silakan lihat-lihat dulu, hehe.",
]
@export var buy_lines: Array[String] = [
	"Tangkep ikan banyak banyak ye!",
	"Umpan seger nih, borong aja!",
	"Pancingan pro bikin bar mancing lebih panjang lho!",
	"Koinnya jangan ditabung mulu, beli umpan dong!",
]
@export var sell_lines: Array[String] = [
	"Mantep nih ikan!",
	"Wih, ikannya gede-gede! Sini aku beli.",
	"Lumayan nih buat lauk keluarga.",
	"Ikan segar langsung dihargai mahal!",
]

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

func random_line(kind: String) -> String:
	var lines: Array = []
	match kind:
		"hello": lines = hello_lines
		"buy": lines = buy_lines
		"sell": lines = sell_lines
	if lines.is_empty():
		return ""
	return str(lines[randi() % lines.size()])
