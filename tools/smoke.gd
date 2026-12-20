extends Node
## Smoke test logika inti. Jalan: godot --headless --path . res://tools/smoke.tscn

var _fails: Array[String] = []

func _ready() -> void:
	var fails := _fails

	# start kit pemain baru (harus dicek sebelum tes lain mengubah state)
	if GameManager.coins != 50:
		fails.append("koin awal harus 50, dapat %d" % GameManager.coins)
	var si := GameManager.bag_find("bait_bobber")
	if si < 0 or int(GameManager.bag[si]["quantity"]) != 10:
		fails.append("umpan awal harus 10 Bobber")
	if not GameManager.has_rod_equipped():
		fails.append("rod_basic harus ter-equip di awal")
	if GameManager.equipped_bait() != "":
		fails.append("umpan awal tidak boleh auto-equip")
	for pair in [["bait_bobber", 5], ["bait_seaweed", 12], ["bait_worm", 20]]:
		if DataManager.price_of(pair[0]) != int(pair[1]):
			fails.append("harga %s harus %d, dapat %d" % [pair[0], pair[1], DataManager.price_of(pair[0])])

	# tas: stacking + cap 15
	GameManager.bag.clear()
	GameManager.equipped = ["", ""]
	for i in 20:
		GameManager.add_item("fish_waderes" if i == 0 else "fish_%d" % i)
	if GameManager.bag.size() != 15:
		fails.append("bag cap harus 15, dapat %d" % GameManager.bag.size())
	GameManager.bag.clear()
	GameManager.add_item("fish_waderes", 5)
	GameManager.add_item("fish_waderes", 3)
	if GameManager.bag.size() != 1 or int(GameManager.bag[0]["quantity"]) != 8:
		fails.append("stacking rusak")

	# equip: rod + bait di 2 slot, konsumsi umpan auto-unequip
	GameManager.add_item("rod_basic", 1)
	if not GameManager.equip_item("rod_basic"):
		fails.append("equip rod gagal")
	GameManager.add_item("bait_worm", 2)
	if not GameManager.equip_item("bait_worm"):
		fails.append("equip bait gagal")
	if not GameManager.has_rod_equipped() or GameManager.equipped_bait() != "bait_worm":
		fails.append("cek rod/bait gagal")
	GameManager.consume_equipped_bait()
	var wi := GameManager.bag_find("bait_worm")
	if wi < 0 or int(GameManager.bag[wi]["quantity"]) != 1:
		fails.append("konsumsi umpan salah")
	GameManager.consume_equipped_bait()
	if GameManager.equipped_bait() != "":
		fails.append("umpan habis harus auto-unequip")

	# roll ikan: satu pool (Can + 5 tier). Map 1 tanpa umpan: Can 55/140.001 = 39.3%
	var rolls := 20000
	var trash := 0
	var common := 0
	for i in rolls:
		var id := DataManager.roll_catch("map_1")
		if id == "trash_can":
			trash += 1
		elif DataManager.rarity_of(id) == "Common":
			common += 1
	var trash_ratio := float(trash) / float(rolls)
	var common_ratio := float(common) / float(rolls)
	if trash_ratio < 0.34 or trash_ratio > 0.44:
		fails.append("rasio Can map_1 tanpa umpan harus ~0.39, dapat %.3f" % trash_ratio)
	if common_ratio < 0.31 or common_ratio > 0.41:
		fails.append("rasio Common map_1 tanpa umpan harus ~0.357, dapat %.3f" % common_ratio)

	# umpan Worm: Can turun ke ~4.5%, Rare+SR naik ke ~24%, Legendary tetap langka
	var wrolls := 5000
	var worm_trash := 0
	var worm_rare := 0
	var worm_leg := 0
	for i in wrolls:
		var id := DataManager.roll_catch("map_1", "bait_worm")
		if id == "trash_can":
			worm_trash += 1
		else:
			var rar := DataManager.rarity_of(id)
			if rar == "Rare" or rar == "Super Rare":
				worm_rare += 1
			elif rar == "Legendary":
				worm_leg += 1
	var worm_trash_ratio := float(worm_trash) / float(wrolls)
	if worm_trash_ratio < 0.02 or worm_trash_ratio > 0.07:
		fails.append("Can map_1 + Worm harus ~0.045, dapat %.3f" % worm_trash_ratio)
	if float(worm_rare) / float(wrolls) < 0.18:
		fails.append("Rare+SR map_1 + Worm harus >= 0.18, dapat %.3f" % (float(worm_rare) / float(wrolls)))
	if worm_leg > 3:
		fails.append("Legendary + Worm tidak boleh meledak: %d dari %d" % [worm_leg, wrolls])

	# unlock peta
	GameManager.coins = 0
	if GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus gagal tanpa koin")
	GameManager.add_coins(2000)
	if not GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus berhasil dgn 2000 koin")
	if GameManager.coins != 0:
		fails.append("koin harus habis utk unlock, sisa %d" % GameManager.coins)

	# state machine mancing + aturan umpan
	_test_fishing_machine(fails)

	# input map sesuai game_guide.md + zoom + cancel_fishing
	for a in ["move_up", "move_down", "move_left", "move_right",
			"interact", "toggle_bag", "equip_toggle", "minigame_reel",
			"zoom_in", "zoom_out", "cancel_fishing"]:
		if not InputMap.has_action(a):
			fails.append("input action hilang: " + a)

	# --- bagian interaktif: butuh node masuk tree, jadi deferred ---
	_run_interactive.call_deferred()

func _test_fishing_machine(fails: Array[String]) -> void:
	var fs := load("res://Scripts/Fishing/FishingMachine.gd")
	var m = fs.new()
	var ok_start: bool = m.start_fishing("map_1")
	if not ok_start or m.state != m.State.CAST_IDLE:
		fails.append("start_fishing harus CAST_IDLE")
	if not GameManager.fishing_active:
		fails.append("start_fishing harus set fishing_active")
	if m._timer < m.CAST_WAIT_MIN or m._timer > m.CAST_WAIT_MAX:
		fails.append("tunggu gigitan harus %.1f-%.1f detik, dapat %.2f" % [m.CAST_WAIT_MIN, m.CAST_WAIT_MAX, m._timer])
	if not m.on_interact():
		fails.append("F saat CAST harus dikonsumsi")
	if m.state != m.State.CAST_IDLE:
		fails.append("F kedua saat CAST tidak boleh hook manual (minigame muncul otomatis)")
	# Esc sebelum timer habis: batal tanpa memotong umpan
	m.cancel_fishing()
	if m.state != m.State.IDLE or GameManager.fishing_active:
		fails.append("cancel_fishing harus reset ke IDLE")
	# equip umpan utk cek aturan konsumsi
	GameManager.add_item("bait_worm", 3)
	GameManager.equip_item("bait_worm")
	if GameManager.equipped_bait() != "bait_worm":
		fails.append("gagal equip bait utk tes")
	# batal saat CAST_IDLE: umpan tetap
	m.start_fishing("map_1")
	m.cancel_fishing()
	if _bait_qty("bait_worm") != 3:
		fails.append("cancel saat CAST_IDLE tidak boleh memotong umpan")
	# timer habis -> minigame muncul otomatis: umpan -1 & tetap terpakai walau batal
	if not m.start_fishing("map_1"):
		fails.append("start_fishing ke-2 gagal")
	m._timer = 0.0
	m._process(0.1)
	if m.state != m.State.STRIKE_MINIGAME:
		fails.append("timer habis harus langsung STRIKE_MINIGAME (auto minigame)")
	if not GameUI.minigame.visible:
		fails.append("minigame UI harus otomatis muncul saat timer habis")
	if _bait_qty("bait_worm") != 2:
		fails.append("umpan harus dipotong 1 saat STRIKE_MINIGAME mulai, sisa %d" % _bait_qty("bait_worm"))
	m.cancel_fishing()
	if m.state != m.State.IDLE:
		fails.append("cancel saat minigame harus IDLE")
	if GameUI.minigame.visible:
		fails.append("cancel_fishing harus menutup minigame UI")
	if _bait_qty("bait_worm") != 2:
		fails.append("umpan yang sudah dipotong saat minigame tidak dikembalikan")
	# map terkunci tidak bisa dipakai mancing
	if m.start_fishing("map_3"):
		fails.append("start_fishing di map terkunci harus gagal")
		m.cancel_fishing()
	if m.state != m.State.IDLE:
		fails.append("start_fishing gagal harus tetap IDLE")
	# tanpa rod tidak bisa mancing
	GameManager.unequip_item("rod_basic")
	if m.start_fishing("map_1"):
		fails.append("start_fishing tanpa rod harus gagal")
	GameManager.equip_item("rod_basic")
	m.free()

func _bait_qty(id: String) -> int:
	var idx := GameManager.bag_find(id)
	if idx < 0:
		return 0
	return int(GameManager.bag[idx]["quantity"])

func _run_interactive() -> void:
	var fails := _fails
	var tree := get_tree()
	var gui = tree.root.get_node_or_null("GameUI")
	if gui == null:
		fails.append("autoload GameUI hilang")
		_finish(fails)
		return
	for fn in ["shop_visible", "open_shop", "close_shop", "toggle_bag", "open_minigame", "cancel_minigame"]:
		if not gui.has_method(fn):
			fails.append("GameUI." + fn + " tidak ada")
	if gui.get("catch_popup") == null:
		fails.append("GameUI.catch_popup hilang")
	else:
		gui.catch_popup.show_catch("fish_waderes", 1)
		if not gui.catch_popup.visible:
			fails.append("CatchPopup tidak muncul saat fish_caught")
	gui.catch_popup.visible = false

	# Root UI di CanvasLayer harus seluas viewport (bug lama: size 0x0)
	var vp_size := get_viewport().get_visible_rect().size
	for nm in ["hud", "bag", "shop", "minigame", "catch_popup"]:
		var c = gui.get(nm)
		if c is Control and (c as Control).size != vp_size:
			fails.append("%s harus seluas viewport (%s vs %s)" % [nm, str((c as Control).size), str(vp_size)])

	# pastikan rod+bait siap
	if GameManager.bag_find("rod_basic") < 0:
		GameManager.add_item("rod_basic", 1)
	if not GameManager.is_equipped("rod_basic"):
		GameManager.equip_item("rod_basic")
	if GameManager.bag_find("bait_worm") < 0:
		GameManager.add_item("bait_worm", 2)
	if GameManager.equipped_bait() == "":
		GameManager.equip_item("bait_worm")
	var bait_before := _bait_qty("bait_worm")

	var player_scn = load("res://Scenes/Entities/Player.tscn")
	var pl = player_scn.instantiate()
	tree.root.add_child(pl)
	if pl.get_node_or_null("FishingMachine") == null:
		fails.append("FishingMachine anak Player hilang")
	if pl.get_node_or_null("InteractArea") == null:
		fails.append("InteractArea anak Player hilang")

	# kamera: default zoom 2.0, zoom_in mendekat, zoom_out menjauh
	var cam = pl.get_node_or_null("Camera2D")
	if cam == null:
		fails.append("Camera2D anak Player hilang")
	else:
		if absf(float(cam.get("_target_zoom")) - 2.0) > 0.001:
			fails.append("default zoom kamera harus 2.0")
		cam._unhandled_input(_press("zoom_in"))
		if float(cam.get("_target_zoom")) <= 2.0:
			fails.append("zoom_in harus memperbesar zoom (lebih dekat)")
		cam._unhandled_input(_press("zoom_out"))
		if absf(float(cam.get("_target_zoom")) - 2.0) > 0.001:
			fails.append("zoom_out harus mengembalikan zoom")

	# prioritas _pick_zone: Shop > NPC > UnlockBooth > FishingZone
	var z_fish := Area2D.new()
	z_fish.add_to_group("fishing_zone")
	var z_booth := Area2D.new()
	z_booth.add_to_group("unlock_booth")
	var z_npc := Area2D.new()
	z_npc.add_to_group("npc_dialog")
	var z_shop := Area2D.new()
	z_shop.add_to_group("shop_zone")
	pl._zones = [z_fish, z_booth, z_npc, z_shop]
	if pl._pick_zone() != z_shop:
		fails.append("prioritas zona: shop harus menang")
	pl._zones = [z_fish, z_booth, z_npc]
	if pl._pick_zone() != z_npc:
		fails.append("prioritas zona: npc harus menang dari booth/fishing")
	pl._zones = [z_fish, z_booth]
	if pl._pick_zone() != z_booth:
		fails.append("prioritas zona: booth harus menang dari fishing")
	pl._zones = [z_fish]
	if pl._pick_zone() != z_fish:
		fails.append("prioritas zona: fishing harus kepilih kalau sendirian")
	z_fish.free()
	z_booth.free()
	z_npc.free()
	z_shop.free()
	pl._zones = []

	# zona mancing asli: F mulai CAST_IDLE, gerak terkunci, B diblok, Esc batal tanpa potong umpan
	var zone_scn = load("res://Scripts/World/FishingZone.gd")
	var zone = zone_scn.new()
	zone.map_id = "map_1"
	tree.root.add_child(zone)
	pl.global_position = zone.global_position
	pl._on_zone_enter(zone)
	gui._process(0.0)
	pl._unhandled_input(_press("interact"))
	if pl._machine == null or pl._machine.state != pl._machine.State.CAST_IDLE:
		fails.append("F di zona mancing harus mulai CAST_IDLE")
	if not GameManager.fishing_active:
		fails.append("fishing_active harus true saat mancing")
	Input.action_press("move_right")
	pl._physics_process(0.016)
	Input.action_release("move_right")
	if pl.velocity.length() > 0.01:
		fails.append("player harus terkunci saat mancing")
	gui._process(0.0)
	gui._unhandled_input(_press("toggle_bag"))
	if gui.bag.visible:
		fails.append("tas tidak boleh dibuka saat mancing")
	pl._unhandled_input(_press("cancel_fishing"))
	if pl._machine.state != pl._machine.State.IDLE:
		fails.append("Esc harus membatalkan mancing")
	if _bait_qty("bait_worm") != bait_before:
		fails.append("Esc saat CAST_IDLE tidak boleh memotong umpan")
	gui._process(0.0)
	gui._unhandled_input(_press("toggle_bag"))
	if not gui.bag.visible:
		fails.append("tas harus bisa dibuka setelah batal mancing")
	else:
		gui.bag.close()

	# toko: buka/tutup + dialog dari ShopZone + tidak ada unlock peta di toko
	var shop_zone_scn = load("res://Scripts/World/ShopZone.gd")
	var sz = shop_zone_scn.new()
	tree.root.add_child(sz)
	gui.open_shop(sz)
	if not gui.shop_visible():
		fails.append("open_shop harus menampilkan ShopUI")
	if gui.shop._tab != "buy":
		fails.append("ShopUI harus mulai di tab Beli")
	gui.shop._switch_tab("sell")
	if gui.shop._tab != "sell":
		fails.append("ShopUI harus bisa pindah ke tab Jual")
	if gui.shop._dialogue_label.text == "":
		fails.append("ShopUI dialog tidak boleh kosong")
	if sz.random_line("buy") == "" or sz.random_line("sell") == "":
		fails.append("ShopZone harus punya dialog beli/jual")
	if not sz.has_method("random_line"):
		fails.append("ShopZone.random_line hilang")
	gui.shop.close()
	sz.free()

	# minigame cancel (Esc saat STRIKE) menutup UI & reset state
	gui._process(0.0)
	pl._on_zone_enter(zone)
	gui._process(0.0)
	pl._unhandled_input(_press("interact"))
	pl._machine._timer = 0.0
	pl._machine._process(0.1)
	if pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("interactive: timer habis harus masuk STRIKE_MINIGAME")
	if not gui.minigame.visible:
		fails.append("minigame UI harus terbuka saat STRIKE_MINIGAME")
	var mg = gui.minigame
	if mg._panel.size != Vector2(mg.PANEL_W, mg.PANEL_H):
		fails.append("panel minigame harus punya size %s, dapat %s" % [str(Vector2(mg.PANEL_W, mg.PANEL_H)), str(mg._panel.size)])
	var panel_rect: Rect2 = mg._panel.get_global_rect()
	var view_rect := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	if not view_rect.encloses(panel_rect):
		fails.append("panel minigame keluar layar: %s (layar %s)" % [str(panel_rect), str(view_rect)])
	if mg._panel.position == Vector2.ZERO:
		fails.append("panel minigame belum diposisikan")
	pl._unhandled_input(_press("cancel_fishing"))
	if gui.minigame.visible:
		fails.append("Esc harus menutup minigame UI")
	if pl._machine.state != pl._machine.State.IDLE:
		fails.append("Esc saat minigame harus reset state")
	gui._process(0.0)
	if GameManager.ui_open:
		fails.append("ui_open harus false setelah minigame dibatalkan")

	# minigame menang: item masuk tas, state reset, gerak hidup lagi
	pl._on_zone_enter(zone)
	gui._process(0.0)
	pl._unhandled_input(_press("interact"))
	pl._machine._timer = 0.0
	pl._machine._process(0.1)
	if pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("interactive: minigame otomatis kedua harus masuk STRIKE_MINIGAME")
	var pending := str(pl._machine._pending)
	gui.minigame._end(true)
	await tree.process_frame
	if pl._machine.state != pl._machine.State.IDLE or GameManager.fishing_active:
		fails.append("menang minigame harus reset state mancing")
	if GameManager.bag_find(pending) < 0:
		fails.append("menang minigame harus menambah %s ke tas" % pending)

	pl.free()
	zone.queue_free()
	await tree.process_frame
	_finish(fails)

func _finish(fails: Array) -> void:
	if fails.is_empty():
		print("SMOKE PASS")
		get_tree().quit(0)
	else:
		for f in fails:
			print("SMOKE FAIL: ", f)
		get_tree().quit(1)

func _press(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e
