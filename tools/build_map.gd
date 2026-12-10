extends SceneTree
# Jalanin: godot --headless --path . -s tools/build_map.gd

const MAP := "res://Scene/Map/map_main.tscn"

func _init() -> void:
	var packed: PackedScene = load(MAP)
	if packed == null:
		push_error("gagal load " + MAP)
		quit(1)
		return
	var map_root: Node = packed.instantiate()
	var ground: TileMapLayer = map_root.get_node("GroundLayer")
	var decor: TileMapLayer = map_root.get_node("DecorLayer")

	# idempoten: buang trigger lama kalau script dijalankan ulang
	for n in ["FishingSpot", "ShopTrigger"]:
		var old := map_root.get_node_or_null(n)
		if old != null:
			map_root.remove_child(old)
			old.free()

	_setup_physics(ground.tile_set)
	_setup_physics(decor.tile_set)

	# 1. Kolam -> GroundLayer, collision FULL di semua ubin air
	var w1 := _add_source(ground.tile_set, "res://Assets/Tilemaps/farm/tile_0100.png")
	var w2 := _add_source(ground.tile_set, "res://Assets/Tilemaps/farm/tile_0101.png")
	_full_collision(_src(ground.tile_set, w1))
	_full_collision(_src(ground.tile_set, w2))
	for y in range(16, 23):
		for x in range(44, 56):
			ground.set_cell(Vector2i(x, y), w1 if (x + y) % 2 == 0 else w2, Vector2i.ZERO)

	# 2. Rumah/Toko -> DecorLayer, collision cuma dinding (atap bebas)
	var h_left := 1    # Slice 105
	var h_door := 3    # Slice 107 (pintu)
	var h_right := 2   # Slice 106
	_wall_collision(_src(decor.tile_set, h_left))
	_wall_collision(_src(decor.tile_set, h_door))
	_wall_collision(_src(decor.tile_set, h_right))
	decor.set_cell(Vector2i(57, 15), h_left, Vector2i.ZERO)
	decor.set_cell(Vector2i(58, 15), h_door, Vector2i.ZERO)
	decor.set_cell(Vector2i(59, 15), h_right, Vector2i.ZERO)

	# 3. Pohon -> DecorLayer, collision HANYA ubin bawah (batang)
	var t_top := _add_source(decor.tile_set, "res://Assets/Tilemaps/farm/tile_0129.png")
	var t_bot := _add_source(decor.tile_set, "res://Assets/Tilemaps/farm/tile_0017.png")
	_full_collision(_src(decor.tile_set, t_bot))
	for tx in [42, 58, 62, 66]:
		decor.set_cell(Vector2i(tx, 24), t_top, Vector2i.ZERO)
		decor.set_cell(Vector2i(tx, 25), t_bot, Vector2i.ZERO)

	# 4. Pagar -> DecorLayer, collision FULL tiap ubin
	var fence := _add_source(decor.tile_set, "res://Assets/Tilemaps/farm2/Slice 114.png")
	_full_collision(_src(decor.tile_set, fence))
	for x in range(42, 57):
		decor.set_cell(Vector2i(x, 14), fence, Vector2i.ZERO)

	# Area2D: tombol mancing di tepi selatan kolam (GroundLayer offset y+8)
	var fish := _trigger("FishingSpot", Vector2(800, 384), Vector2(192, 16))
	map_root.add_child(fish)
	fish.owner = map_root
	fish.get_child(0).owner = map_root

	# Area2D: UI Toko tepat di depan pintu (DecorLayer y=16)
	var shop := _trigger("ShopTrigger", Vector2(936, 264), Vector2(16, 16))
	map_root.add_child(shop)
	shop.owner = map_root
	shop.get_child(0).owner = map_root

	var out := PackedScene.new()
	var err := out.pack(map_root)
	if err != OK:
		push_error("pack gagal: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(out, MAP)
	map_root.free()
	if err != OK:
		push_error("save gagal: %d" % err)
		quit(1)
		return

	var chk: PackedScene = ResourceLoader.load(MAP, "", ResourceLoader.CACHE_MODE_REPLACE)
	var c: Node = chk.instantiate()
	var g2: TileMapLayer = c.get_node("GroundLayer")
	var d2: TileMapLayer = c.get_node("DecorLayer")
	print("OK ground=", g2.get_used_cells().size(),
		" decor=", d2.get_used_cells().size(),
		" fish=", c.get_node_or_null("FishingSpot") != null,
		" shop=", c.get_node_or_null("ShopTrigger") != null,
		" gphys=", g2.tile_set.get_physics_layers_count(),
		" dphys=", d2.tile_set.get_physics_layers_count())
	c.free()
	quit(0)

func _setup_physics(ts: TileSet) -> void:
	if ts.get_physics_layers_count() == 0:
		ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 1)

func _src(ts: TileSet, idx: int) -> TileSetAtlasSource:
	if idx < 0 or not ts.has_source(idx):
		push_error("source %d tidak ada" % idx)
		return null
	return ts.get_source(idx) as TileSetAtlasSource

# ponytail: loop 0..127, cukup buat jumlah source sekarang.
# upgrade: pakai enum/lookup kalau source ID > 127.
func _add_source(ts: TileSet, path: String) -> int:
	for i in range(128):
		if not ts.has_source(i):
			continue
		var s := ts.get_source(i)
		if s is TileSetAtlasSource and (s as TileSetAtlasSource).texture != null:
			if (s as TileSetAtlasSource).texture.resource_path == path:
				return i
	var src := TileSetAtlasSource.new()
	src.texture = load(path)
	src.texture_region_size = Vector2i(16, 16)
	src.create_tile(Vector2i.ZERO)
	return ts.add_source(src)

func _full_collision(src: TileSetAtlasSource) -> void:
	if src == null:
		return
	_set_poly(src, PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))

func _wall_collision(src: TileSetAtlasSource) -> void:
	if src == null:
		return
	_set_poly(src, PackedVector2Array([
		Vector2(-8, 0), Vector2(8, 0), Vector2(8, 8), Vector2(-8, 8)]))

func _set_poly(src: TileSetAtlasSource, pts: PackedVector2Array) -> void:
	var td := src.get_tile_data(Vector2i.ZERO, 0)
	if td == null:
		push_error("tile (0,0) tidak ada di " + String(src.texture.resource_path))
		return
	if td.get_collision_polygons_count(0) == 0:
		td.add_collision_polygon(0)
	td.set_collision_polygon_points(0, 0, pts)

func _trigger(n: String, pos: Vector2, size: Vector2) -> Area2D:
	var a := Area2D.new()
	a.name = n
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	a.add_child(cs)
	a.position = pos
	return a
