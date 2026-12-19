extends Node
## Smoke test logika inti. Jalan: godot --headless --path . res://tools/smoke.tscn

var _fails: Array[String] = []

func _ready() -> void:
	var fails := _fails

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

	# roll ikan: 80% trash
	var trash := 0
	for i in 2000:
		if DataManager.roll_catch("map_1", 0.0) == "trash_can":
			trash += 1
	var ratio := float(trash) / 2000.0
	if ratio < 0.7 or ratio > 0.9:
		fails.append("rasio trash aneh: %.2f" % ratio)

	# bonus umpan (+5 poin bobot per tier) -> tier langka mendapat dorongan besar
	var leg := 0
	var fish := 0
	for i in 2000:
		var id := DataManager.roll_catch("map_1", 0.05)
		if id == "trash_can":
			continue
		fish += 1
		if str(DataManager.FISH[id]["rarity"]) == "Legendary":
			leg += 1
	if fish < 100:
		fails.append("terlalu sedikit ikan ter-roll: %d" % fish)
	elif leg == 0:
		fails.append("bonus umpan tidak ngaruh, legendary 0 dari %d" % fish)

	# unlock peta
	GameManager.coins = 0
	if GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus gagal tanpa koin")
	GameManager.add_coins(2000)
	if not GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus berhasil dgn 2000 koin")
	if GameManager.coins != 0:
		fails.append("koin harus habis utk unlock, sisa %d" % GameManager.coins)

	# state machine mancing
	var fs := load("res://Scripts/Fishing/FishingMachine.gd")
	var m = fs.new()
	m.start_fishing("map_1")
	if m.state != m.State.CAST_IDLE:
		fails.append("start_fishing harus CAST_IDLE")
	if not m.on_interact():
		fails.append("F saat CAST harus dikonsumsi")
	m._timer = 0.0
	m._process(0.1)
	if m.state != m.State.NIBBLE_WARNING:
		fails.append("timer habis harus NIBBLE_WARNING")
	if not m.on_interact():
		fails.append("hook di NIBBLE harus sukses")
	if m.state != m.State.STRIKE_MINIGAME:
		fails.append("hook harus masuk STRIKE_MINIGAME")
	m.free()

	# input map sesuai game_guide.md §2 + zoom
	for a in ["move_up", "move_down", "move_left", "move_right",
			"interact", "toggle_bag", "equip_toggle", "minigame_reel",
			"zoom_in", "zoom_out"]:
		if not InputMap.has_action(a):
			fails.append("input action hilang: " + a)

	# --- bagian interaktif: butuh node masuk tree, jadi deferred ---
	_run_interactive.call_deferred()

func _run_interactive() -> void:
	var fails := _fails
	var tree := get_tree()
	var gui = tree.root.get_node_or_null("GameUI")
	if gui == null:
		fails.append("autoload GameUI hilang")
	else:
		for fn in ["shop_visible", "open_shop", "close_shop", "toggle_bag", "open_minigame"]:
			if not gui.has_method(fn):
				fails.append("GameUI." + fn + " tidak ada")
		if gui.get("catch_popup") == null:
			fails.append("GameUI.catch_popup hilang")
		else:
			gui.catch_popup.show_catch("fish_waderes", 1)
			if not gui.catch_popup.visible:
				fails.append("CatchPopup tidak muncul saat fish_caught")

	var player_scn = load("res://Scenes/Entities/Player.tscn")
	var pl = player_scn.instantiate()
	tree.root.add_child(pl)
	if pl.get_node_or_null("FishingMachine") == null:
		fails.append("FishingMachine anak Player hilang")
	if pl.get_node_or_null("InteractArea") == null:
		fails.append("InteractArea anak Player hilang")

	var zone_scn = load("res://Scripts/World/FishingZone.gd")
	var zone = zone_scn.new()
	zone.map_id = "map_1"
	tree.root.add_child(zone)
	pl.global_position = zone.global_position
	pl._on_zone_enter(zone)
	pl._unhandled_input(_press("interact"))
	if pl._machine == null or pl._machine.state != pl._machine.State.CAST_IDLE:
		fails.append("F di zona mancing harus mulai CAST_IDLE")
	pl.free()
	zone.queue_free()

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
