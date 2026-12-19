extends SceneTree
# Tambah node gameplay ke map_main.tscn TANPA menghapus editan user.
# Jalan: godot --headless --path . -s tools/add_gameplay_nodes.gd
# Idempoten: node lama dengan nama sama dibuang dulu sebelum ditambah.

const MAP := "res://Scene/Map/map_main.tscn"

func _init() -> void:
	var packed: PackedScene = load(MAP)
	if packed == null:
		push_error("gagal load " + MAP)
		quit(1)
		return
	var root: Node = packed.instantiate()
	var ground: TileMapLayer = root.get_node("GroundLayer")

	# --- cari kolam: cell dengan texture tile_0100.png (opsional) ---
	var water: Array[Vector2i] = []
	for cell in ground.get_used_cells():
		var sid := ground.get_cell_source_id(cell)
		var src = ground.tile_set.get_source(sid)
		if src is TileSetAtlasSource and (src as TileSetAtlasSource).texture != null \
				and (src as TileSetAtlasSource).texture.resource_path.ends_with("tile_0100.png"):
			water.append(cell)

	# --- posisi default: tengah ground (dipakai kalau kolam belum ada) ---
	var used := ground.get_used_cells()
	var minc := used[0]
	var maxc := used[0]
	for c in used:
		minc = Vector2i(mini(minc.x, c.x), mini(minc.y, c.y))
		maxc = Vector2i(maxi(maxc.x, c.x), maxi(maxc.y, c.y))
	var center_local := (ground.map_to_local(minc) + ground.map_to_local(maxc)) * 0.5 + ground.position
	var pond_size := Vector2(224, 128)

	if not water.is_empty():
		minc = water[0]
		maxc = water[0]
		for c in water:
			minc = Vector2i(mini(minc.x, c.x), mini(minc.y, c.y))
			maxc = Vector2i(maxi(maxc.x, c.x), maxi(maxc.y, c.y))
		center_local = (ground.map_to_local(minc) + ground.map_to_local(maxc)) * 0.5 + ground.position
		pond_size = Vector2(maxc.x - minc.x + 1, maxc.y - minc.y + 1) * 16.0

	# --- idempoten: buang node lama ---
	for n in ["Player", "FishingZone", "ShopZone"]:
		var old := root.get_node_or_null(n)
		if old != null:
			root.remove_child(old)
			old.free()

	# --- Player, spawn kiri zona ---
	# instance scene: cukup owner root di node induknya saja,
	# jangan _own() anak-anaknya atau Player.tscn ke-serialize ulang di sini.
	var player: Node2D = load("res://Scenes/Entities/Player.tscn").instantiate()
	root.add_child(player)
	player.owner = root
	player.position = center_local + Vector2(-pond_size.x * 0.5 - 32, pond_size.y * 0.5 + 32)

	# --- FishingZone: selimuti kolam ---
	var fz := _zone("FishingZone", "res://Scripts/World/FishingZone.gd", center_local, pond_size)
	root.add_child(fz)
	_own(fz, root)

	# --- ShopZone: dekat spawn, nanti digeser di editor ---
	var sz := _zone("ShopZone", "res://Scripts/World/ShopZone.gd",
		player.position + Vector2(56, 0), Vector2(64, 48))
	root.add_child(sz)
	_own(sz, root)

	var out := PackedScene.new()
	var err := out.pack(root)
	if err != OK:
		push_error("pack gagal: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(out, MAP)
	if err != OK:
		push_error("save gagal: %d" % err)
		quit(1)
		return

	var chk: PackedScene = ResourceLoader.load(MAP, "", ResourceLoader.CACHE_MODE_REPLACE)
	var c: Node = chk.instantiate()
	print("OK player=", c.get_node_or_null("Player") != null,
		" fishzone=", c.get_node_or_null("FishingZone") != null,
		" shopzone=", c.get_node_or_null("ShopZone") != null,
		" pond_cells=", water.size(),
		" pond_px=", pond_size)
	c.free()
	quit(0)

func _zone(n: String, script_path: String, pos: Vector2, size: Vector2) -> Area2D:
	var a := Area2D.new()
	a.name = n
	a.set_script(load(script_path))
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	a.add_child(cs)
	a.position = pos
	return a

func _own(n: Node, owner_node: Node) -> void:
	for ch in n.get_children():
		ch.owner = owner_node
		_own(ch, owner_node)
	n.owner = owner_node
