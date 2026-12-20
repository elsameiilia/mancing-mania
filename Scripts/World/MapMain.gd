extends Node2D
## MapMain — menyediakan bounds dunia untuk kamera & validasi map.
## Bounds dihitung dinamis dari GroundLayer, jadi map boleh diperluas kapan pun.

func _ready() -> void:
	add_to_group("map_bounds")

## Rect dunia (global) yang dicakup tile GroundLayer.
func get_world_rect() -> Rect2:
	var ground := get_node_or_null("GroundLayer") as TileMapLayer
	if ground == null:
		return Rect2()
	var used := ground.get_used_rect()
	if used.size == Vector2i.ZERO:
		return Rect2()
	var tile_size := Vector2(ground.tile_set.tile_size) if ground.tile_set != null else Vector2(16, 16)
	var top_left := ground.global_position + Vector2(used.position) * tile_size
	return Rect2(top_left, Vector2(used.size) * tile_size)

## True kalau posisi global berada di dalam tile air (source water di tileset).
func is_water_at(world_pos: Vector2) -> bool:
	var ground := get_node_or_null("GroundLayer") as TileMapLayer
	if ground == null:
		return false
	var cell := ground.local_to_map(ground.to_local(world_pos))
	var sid := ground.get_cell_source_id(cell)
	if sid < 0:
		return false
	return is_water_source(ground.tile_set, sid)

## Deteksi tile air dari nama tekstur tile (farm2: Slice 10-18 & 36-44).
static func is_water_source(ts: TileSet, sid: int) -> bool:
	if ts == null or not ts.has_source(sid):
		return false
	var src = ts.get_source(sid)
	if not (src is TileSetAtlasSource):
		return false
	var ats := src as TileSetAtlasSource
	if ats.texture == null:
		return false
	var fn := ats.texture.resource_path.get_file()
	if not fn.begins_with("Slice "):
		return false
	var num := int(fn.trim_prefix("Slice ").trim_suffix(".png"))
	return num in [10, 11, 12, 13, 15, 16, 17, 18, 36, 37, 38, 39, 40, 41, 42, 43, 44]
