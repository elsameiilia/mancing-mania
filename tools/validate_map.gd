extends Node
## Validasi map utama. Jalan:
##   godot --headless --path . res://tools/validate_map.tscn
## Print "MAP VALID" + exit 0 kalau semua cek lolos, atau daftar error + exit 1.

const MAP_PATH := "res://Scene/Map/map_main.tscn"
const MIN_SHORE_MARGIN := 16.0

var _errors: Array[String] = []

func _ready() -> void:
	_run.call_deferred()

func _err(msg: String) -> void:
	_errors.append(msg)

func _run() -> void:
	var packed: PackedScene = load(MAP_PATH)
	if packed == null:
		_err("tidak bisa load " + MAP_PATH)
		_finish()
		return
	var map: Node = packed.instantiate()
	add_child(map)
	await get_tree().physics_frame
	await get_tree().physics_frame

	if not (map.has_method("get_world_rect") and map.has_method("is_water_at")):
		_err("root map tidak pakai script MapMain.gd")
		_finish()
		return
	var mm: Node = map
	var ground := map.get_node_or_null("GroundLayer") as TileMapLayer
	var decor := map.get_node_or_null("DecorLayer") as TileMapLayer
	if ground == null or decor == null:
		_err("GroundLayer / DecorLayer hilang")
		_finish()
		return

	var map_rect: Rect2 = mm.get_world_rect()
	if map_rect.size.x <= 0.0 or map_rect.size.y <= 0.0:
		_err("bounds map kosong (GroundLayer tanpa tile?)")

	var space: PhysicsDirectSpaceState2D = (map as Node2D).get_world_2d().direct_space_state
	var players := map.get_tree().get_nodes_in_group("player")
	var player: Node2D = null
	if players.size() != 1:
		_err("harus ada tepat 1 Player, ketemu %d" % players.size())
	else:
		player = players[0] as Node2D
	var exclude: Array[RID] = []
	if player != null and player is CollisionObject2D:
		exclude.append((player as CollisionObject2D).get_rid())

	# --- 1. Tile air punya collision & spawn di darat ---
	_check_water_collision(ground)
	if player != null:
		var spawn := player.global_position
		if not map_rect.grow(1.0).has_point(spawn):
			_err("spawn Player di luar bounds map: %s" % str(spawn))
		if mm.is_water_at(spawn):
			_err("spawn Player kena tile air: %s" % str(spawn))
		if _point_blocked(space, spawn, exclude):
			_err("spawn Player kena collision: %s" % str(spawn))
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam == null:
			_err("Player tidak punya Camera2D")
		else:
			if absf(cam.zoom.x - 2.0) > 0.01:
				_err("zoom default kamera harus 2.0, dapat %.2f" % cam.zoom.x)
			if cam.limit_left != int(floor(map_rect.position.x)) \
					or cam.limit_top != int(floor(map_rect.position.y)) \
					or cam.limit_right != int(ceil(map_rect.end.x)) \
					or cam.limit_bottom != int(ceil(map_rect.end.y)):
				_err("limit kamera tidak mengikuti bounds map: %d,%d,%d,%d vs %s" % [
					cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom, str(map_rect)])

	# --- 2. Kumpulkan semua zona ---
	var fishing_zones: Array = []
	for z in map.get_tree().get_nodes_in_group("fishing_zone"):
		fishing_zones.append(z)
	var shop_zones: Array = []
	for z in map.get_tree().get_nodes_in_group("shop_zone"):
		shop_zones.append(z)
	var booths: Array = []
	for z in map.get_tree().get_nodes_in_group("unlock_booth"):
		booths.append(z)

	if shop_zones.size() != 1:
		_err("harus ada tepat 1 ShopZone, ketemu %d" % shop_zones.size())
	if fishing_zones.size() != DataManager.MAPS.size():
		_err("jumlah FishingZone (%d) != jumlah MAPS (%d)" % [fishing_zones.size(), DataManager.MAPS.size()])

	# --- 3. Tiap map_id punya tepat 1 FishingZone & booth untuk map berbayar ---
	var zone_by_map := {}
	for z in fishing_zones:
		var mid := str(z.get("map_id"))
		if not DataManager.MAPS.has(mid):
			_err("FishingZone %s pakai map_id tak dikenal: '%s'" % [z.name, mid])
			continue
		if zone_by_map.has(mid):
			_err("map_id '%s' punya lebih dari 1 FishingZone" % mid)
		zone_by_map[mid] = z
	for mid in DataManager.MAPS:
		if not zone_by_map.has(mid):
			_err("map_id '%s' belum punya FishingZone" % mid)
	var booth_by_map := {}
	for b in booths:
		var mid := str(b.get("map_id"))
		if not DataManager.MAPS.has(mid):
			_err("UnlockBooth %s pakai map_id tak dikenal: '%s'" % [b.name, mid])
			continue
		if booth_by_map.has(mid):
			_err("map_id '%s' punya lebih dari 1 UnlockBooth" % mid)
		booth_by_map[mid] = b
	for mid in DataManager.MAPS:
		var cost := int(DataManager.MAPS[mid]["unlock_cost"])
		if cost > 0 and not booth_by_map.has(mid):
			_err("map '%s' (harga %d) belum punya UnlockBooth" % [mid, cost])
		if cost <= 0 and booth_by_map.has(mid):
			_err("map gratis '%s' tidak perlu UnlockBooth" % mid)

	# --- 4. Rect semua zona, cek non-overlap ---
	var all_rects: Array = []  # [nama, Rect2, node]
	for z in shop_zones:
		all_rects.append([str(z.name), _zone_rect(z), z])
	for z in fishing_zones:
		all_rects.append([str(z.name), _zone_rect(z), z])
	for b in booths:
		all_rects.append([str(b.name), _zone_rect(b), b])
	for i in all_rects.size():
		for j in range(i + 1, all_rects.size()):
			var a: Array = all_rects[i]
			var b: Array = all_rects[j]
			if (a[1] as Rect2).intersects(b[1] as Rect2):
				_err("zona tumpang tindih: %s & %s" % [a[0], b[0]])

	# --- 5. Cek tiap FishingZone ---
	for z in fishing_zones:
		var zname := str(z.name)
		var r := _zone_rect(z)
		if not _rect_inside(r, map_rect, 1.0):
			_err("%s keluar dari bounds map" % zname)
		_check_fishing_zone(mm, ground, decor, z, r)

	# --- 6. Cek ShopZone + bangunan toko ---
	if shop_zones.size() == 1:
		var sz: Node2D = shop_zones[0] as Node2D
		var sr := _zone_rect(sz)
		if not _rect_inside(sr, map_rect, 1.0):
			_err("ShopZone keluar dari bounds map")
		if mm.is_water_at(sr.get_center()):
			_err("ShopZone berada di air")
		if _point_blocked(space, sr.get_center(), exclude):
			_err("ShopZone center kena collision")
		if _count_land_cells(mm, ground, decor, sr) < 1:
			_err("ShopZone tidak punya daratan bebas collision")
		# toko harus terpisah dari zona mancing
		var sr_grow := sr.grow(16.0)
		for z in fishing_zones:
			if sr_grow.intersects(_zone_rect(z)):
				_err("ShopZone terlalu dekat dengan %s" % z.name)
		var building := map.get_node_or_null("ShopBuilding")
		if building == null or not (building is Node2D):
			_err("ShopBuilding (bangunan toko terlihat) tidak ada")
		else:
			var spr := building.get_node_or_null("Sprite") as Sprite2D
			if spr == null or spr.texture == null:
				_err("ShopBuilding/Sprite tidak punya tekstur")
		if map.get_node_or_null("ShopKeeper") == null:
			_err("ShopKeeper (NPC toko) tidak ada")

	# --- 7. Cek UnlockBooth ---
	for b in booths:
		var br := _zone_rect(b as Node2D)
		var bname := str(b.name)
		if not _rect_inside(br, map_rect, 1.0):
			_err("%s keluar dari bounds map" % bname)
		if mm.is_water_at(br.get_center()):
			_err("%s berada di air" % bname)
		if _point_blocked(space, br.get_center(), exclude):
			_err("%s center kena collision" % bname)
		if _count_land_cells(mm, ground, decor, br) < 1:
			_err("%s tidak punya daratan bebas collision" % bname)

	map.queue_free()
	_finish()

func _check_water_collision(ground: TileMapLayer) -> void:
	var ts := ground.tile_set
	if ts == null:
		_err("GroundLayer tanpa TileSet")
		return
	if ts.get_physics_layers_count() == 0 or ts.get_physics_layer_collision_layer(0) == 0:
		_err("TileSet GroundLayer tidak punya physics layer collision")
		return
	var missing := {}
	var water_cells := 0
	for c in ground.get_used_cells():
		var sid := ground.get_cell_source_id(c)
		if not _is_water_source(ts, sid):
			continue
		water_cells += 1
		var src = ts.get_source(sid)
		if not (src is TileSetAtlasSource):
			continue
		var ats := src as TileSetAtlasSource
		var ac := ground.get_cell_atlas_coords(c)
		var td: TileData = ats.get_tile_data(ac, 0)
		if td == null or td.get_collision_polygons_count(0) == 0:
			missing[sid] = str(ats.texture.resource_path) if ats.texture != null else str(sid)
	if water_cells == 0:
		_err("tidak ada tile air di GroundLayer")
	for sid in missing:
		_err("tile air tanpa collision: source %s (%s)" % [str(sid), missing[sid]])

func _check_fishing_zone(mm: Node, ground: TileMapLayer, decor: TileMapLayer, z: Node, r: Rect2) -> void:
	var zname := str(z.name)
	var cells := _cells_in_rect(ground, r)
	var water_min := Vector2i(99999, 99999)
	var water_max := Vector2i(-99999, -99999)
	var water_cells := {}
	var land_cells := []
	for c in cells:
		if _is_water_cell(mm, ground, c):
			water_cells[c] = true
			water_min = Vector2i(mini(water_min.x, c.x), mini(water_min.y, c.y))
			water_max = Vector2i(maxi(water_max.x, c.x), maxi(water_max.y, c.y))
		else:
			land_cells.append(c)
	if water_cells.is_empty():
		_err("%s tidak menyentuh air sama sekali" % zname)
		return
	if land_cells.is_empty():
		_err("%s tidak punya daratan (pemain tidak bisa mendekat)" % zname)
		return
	# tepi zona harus melebar ke daratan minimal MIN_SHORE_MARGIN di tiap sisi air
	var tile_sz := Vector2(ground.tile_set.tile_size)
	var water_rect := Rect2(Vector2(water_min) * tile_sz,
		Vector2(water_max - water_min + Vector2i.ONE) * tile_sz)
	var m_left := water_rect.position.x - r.position.x
	var m_right := r.end.x - water_rect.end.x
	var m_top := water_rect.position.y - r.position.y
	var m_bottom := r.end.y - water_rect.end.y
	if m_left < MIN_SHORE_MARGIN:
		_err("%s kurang melebar ke kiri (margin %.0fpx < %.0f)" % [zname, m_left, MIN_SHORE_MARGIN])
	if m_right < MIN_SHORE_MARGIN:
		_err("%s kurang melebar ke kanan (margin %.0fpx < %.0f)" % [zname, m_right, MIN_SHORE_MARGIN])
	if m_top < MIN_SHORE_MARGIN:
		_err("%s kurang melebar ke atas (margin %.0fpx < %.0f)" % [zname, m_top, MIN_SHORE_MARGIN])
	if m_bottom < MIN_SHORE_MARGIN:
		_err("%s kurang melebar ke bawah (margin %.0fpx < %.0f)" % [zname, m_bottom, MIN_SHORE_MARGIN])
	# harus ada daratan di dalam zona yang bersebelahan langsung dgn air & bebas collision
	var reachable := 0
	for c in land_cells:
		if _decor_blocks_cell(decor, c):
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if water_cells.has(c + d):
				reachable += 1
				break
	if reachable == 0:
		_err("%s tidak punya tepian daratan yang bisa dipijak (semua terhalang collision)" % zname)

func _count_land_cells(mm: Node, ground: TileMapLayer, decor: TileMapLayer, rect: Rect2) -> int:
	var n := 0
	for c in _cells_in_rect(ground, rect):
		if _is_water_cell(mm, ground, c):
			continue
		if _decor_blocks_cell(decor, c):
			continue
		n += 1
	return n

## Sama dengan MapMain.is_water_source (slice farm2 yang berisi air).
func _is_water_source(ts: TileSet, sid: int) -> bool:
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

func _is_water_cell(mm: Node, ground: TileMapLayer, cell: Vector2i) -> bool:
	var sid := ground.get_cell_source_id(cell)
	if sid < 0:
		return false
	return _is_water_source(ground.tile_set, sid)

func _decor_blocks_cell(decor: TileMapLayer, cell: Vector2i) -> bool:
	var sid := decor.get_cell_source_id(cell)
	if sid < 0:
		return false
	var ts := decor.tile_set
	if ts == null or not ts.has_source(sid):
		return false
	var src = ts.get_source(sid)
	if not (src is TileSetAtlasSource):
		return false
	var ats := src as TileSetAtlasSource
	var ac := decor.get_cell_atlas_coords(cell)
	if not ats.has_tile(ac):
		return false
	var td: TileData = ats.get_tile_data(ac, 0)
	return td != null and td.get_collision_polygons_count(0) > 0

func _cells_in_rect(ground: TileMapLayer, rect: Rect2) -> Array:
	var ts := float(ground.tile_set.tile_size.x)
	var x0 := int(floor(rect.position.x / ts))
	var x1 := int(floor((rect.end.x - 0.01) / ts))
	var y0 := int(floor(rect.position.y / ts))
	var y1 := int(floor((rect.end.y - 0.01) / ts))
	var out := []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			out.append(Vector2i(x, y))
	return out

func _zone_rect(area: Node2D) -> Rect2:
	var cs := area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or not (cs.shape is RectangleShape2D):
		_err("%s tidak punya CollisionShape2D Rectangle" % area.name)
		return Rect2(area.global_position, Vector2.ZERO)
	var size := (cs.shape as RectangleShape2D).size
	return Rect2(area.global_position - size * 0.5, size)

func _point_blocked(space: PhysicsDirectSpaceState2D, pos: Vector2, exclude: Array[RID]) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = pos
	q.collision_mask = 1
	q.collide_with_areas = false
	q.collide_with_bodies = true
	q.exclude = exclude
	return not space.intersect_point(q, 8).is_empty()

func _rect_inside(inner: Rect2, outer: Rect2, eps: float) -> bool:
	return inner.position.x >= outer.position.x - eps and inner.position.y >= outer.position.y - eps \
		and inner.end.x <= outer.end.x + eps and inner.end.y <= outer.end.y + eps

func _finish() -> void:
	if _errors.is_empty():
		print("MAP VALID")
		get_tree().quit(0)
	else:
		for e in _errors:
			print("MAP ERROR: ", e)
		print("MAP INVALID (%d error)" % _errors.size())
		get_tree().quit(1)
