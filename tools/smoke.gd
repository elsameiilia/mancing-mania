extends Node
## Smoke test logika inti. Jalan: godot --headless --path . res://tools/smoke.tscn

var _fails: Array[String] = []

func _ready() -> void:
	var fails := _fails

	# save: run headless harus otomatis pakai file tes (save pemain asli tidak disentuh),
	# lalu mulai dari kondisi new game yang deterministik.
	if SaveManager.slot_prefix != SaveManager.TEST_SLOT_PREFIX:
		fails.append("run headless harus otomatis pakai slot tes, dapat '%s'" % SaveManager.slot_prefix)
	# scene tes (res://tools/...) juga harus dianggap mode tes walau dibuka dengan jendela biasa:
	# tanpa ini, autosave menulis item tes ke save pemain asli.
	if not SaveManager._is_test_run():
		fails.append("scene tools harus dianggap mode tes (tanpa ini save asli bisa tertimpa)")
	if not SaveManager._tools_scene_active():
		fails.append("scene aktif res://tools/smoke.tscn harus terdeteksi sebagai scene tes")
	SaveManager.slot_prefix = SaveManager.TEST_SLOT_PREFIX
	SaveManager.profile_path = SaveManager.TEST_PROFILE_PATH
	SaveManager.legacy_path = SaveManager.TEST_LEGACY_PATH
	SaveManager.autosave_enabled = false
	SaveManager.save_on_exit = false
	_clear_test_save()
	SaveManager.set_active_slot(0)
	SaveManager.reset_to_new_game()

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
	for pair in [["bait_bobber", 2], ["bait_seaweed", 5], ["bait_worm", 10]]:
		if DataManager.price_of(pair[0]) != int(pair[1]):
			fails.append("harga %s harus %d, dapat %d" % [pair[0], pair[1], DataManager.price_of(pair[0])])

	# tas: stacking + cap 15
	GameManager.bag.clear()
	GameManager.active_bait = ""
	for i in 20:
		GameManager.add_item("fish_waderes" if i == 0 else "fish_%d" % i)
	if GameManager.bag.size() != 15:
		fails.append("bag cap harus 15, dapat %d" % GameManager.bag.size())
	GameManager.bag.clear()
	GameManager.add_item("fish_waderes", 5)
	GameManager.add_item("fish_waderes", 3)
	if GameManager.bag.size() != 1 or int(GameManager.bag[0]["quantity"]) != 8:
		fails.append("stacking rusak")

	# kapasitas tumpukan: ikan/umpan maks 99 per slot (lewat 99 -> slot baru), pancingan 1 per slot
	GameManager.bag.clear()
	GameManager.add_item("bait_worm", 100)
	if GameManager.bag.size() != 2 or int(GameManager.bag[0]["quantity"]) != 99 or int(GameManager.bag[1]["quantity"]) != 1:
		fails.append("stack 99 salah: size %d" % GameManager.bag.size())
	if GameManager.item_count("bait_worm") != 100:
		fails.append("item_count harus 100, dapat %d" % GameManager.item_count("bait_worm"))
	GameManager.remove_item("bait_worm", 100)
	if GameManager.bag_find("bait_worm") >= 0:
		fails.append("remove_item harus menghabiskan semua stack")
	# ikan: maks 10 per slot (11 -> 2 slot 10 + 1)
	GameManager.bag.clear()
	GameManager.add_item("fish_waderes", 12)
	if GameManager.bag.size() != 2 or int(GameManager.bag[0]["quantity"]) != 10 or int(GameManager.bag[1]["quantity"]) != 2:
		fails.append("stack ikan maks 10 salah: size %d" % GameManager.bag.size())
	if GameManager.item_count("fish_waderes") != 12:
		fails.append("item_count ikan harus 12")
	GameManager.bag.clear()
	if not GameManager.add_item("rod_basic", 1) or not GameManager.add_item("rod_basic", 1):
		fails.append("tambah 2 rod_basic harus muat di 2 slot")
	if GameManager.bag.size() != 2:
		fails.append("pancingan harus 1 unit per slot, dapat %d slot" % GameManager.bag.size())
	GameManager.bag.clear()
	GameManager.active_bait = ""

	# pancingan otomatis (rod terbaik) + umpan aktif tunggal (boleh kosong)
	GameManager.add_item("bait_worm", 2)
	if GameManager.has_rod_equipped():
		fails.append("tanpa pancingan has_rod_equipped harus false")
	if not GameManager.toggle_bait("bait_worm") or GameManager.equipped_bait() != "bait_worm":
		fails.append("toggle_bait harus mengaktifkan umpan")
	if GameManager.toggle_bait("bait_worm") or GameManager.equipped_bait() != "":
		fails.append("toggle_bait kedua harus melepas umpan")
	if GameManager.toggle_bait("fish_waderes"):
		fails.append("bukan umpan tidak boleh dijadikan umpan aktif")
	GameManager.toggle_bait("bait_worm")
	GameManager.consume_equipped_bait()
	var wi := GameManager.bag_find("bait_worm")
	if wi < 0 or int(GameManager.bag[wi]["quantity"]) != 1:
		fails.append("konsumsi umpan salah")
	GameManager.consume_equipped_bait()
	if GameManager.equipped_bait() != "":
		fails.append("umpan habis harus otomatis kosong")
	# remove_item habis juga mengosongkan umpan aktif
	GameManager.add_item("bait_worm", 1)
	GameManager.toggle_bait("bait_worm")
	GameManager.remove_item("bait_worm", 1)
	if GameManager.equipped_bait() != "":
		fails.append("remove_item habis harus mengosongkan umpan aktif")
	# rod terbaik yang dimiliki otomatis aktif
	GameManager.add_item("rod_basic", 1)
	if GameManager.active_rod() != "rod_basic" or not GameManager.has_rod_equipped():
		fails.append("rod_basic harus otomatis aktif")
	var basic_bonus := GameManager.rod_bar_bonus()
	GameManager.add_item("rod_pro", 1)
	if GameManager.active_rod() != "rod_pro":
		fails.append("rod_pro harus jadi rod aktif otomatis")
	if GameManager.rod_bar_bonus() <= basic_bonus:
		fails.append("bonus rod_pro harus lebih besar dari rod_basic")
	GameManager.remove_item("rod_pro", 1)
	if GameManager.active_rod() != "rod_basic":
		fails.append("rod_pro hilang harus kembali ke rod_basic")
	GameManager.bag.clear()
	GameManager.active_bait = ""
	GameManager.add_item("rod_basic", 1)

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

	# unlock peta (harga dibaca dari DataManager, bukan angka hardcode)
	var price_map2 := int(DataManager.MAPS["map_2"]["unlock_cost"])
	GameManager.coins = 0
	if GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus gagal tanpa koin")
	GameManager.add_coins(price_map2 - 1)
	if GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus gagal kalau koin kurang dari %d" % price_map2)
	GameManager.add_coins(1)
	if not GameManager.try_unlock_map("map_2"):
		fails.append("unlock harus berhasil dgn %d koin" % price_map2)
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
	# F5/F9 sudah dihapus: save hanya lewat 3 slot di Home (Revisi 31)
	for a in ["save_manual", "load_manual"]:
		if InputMap.has_action(a):
			fails.append("input action %s harus dihapus (save lewat slot di Home)" % a)

	# save/load: 3 slot terpisah, autosave slot aktif, file rusak, migrasi save lama
	_test_save(fails)

	# settings: bus Music/SFX, volume, fullscreen, settings.cfg
	_test_settings(fails)

	# menu jeda [Esc]: buka/tutup, pause, guard saat sibuk, panel pengaturan & bantuan
	_test_menu(fails)

	# home: background auto-pan, tombol Lanjut/Mulai Baru/Pengaturan/Bantuan/Keluar, HUD
	_test_home(fails)

	# audio: tabel track + file asli di Assets/Audios/ + overlay BGM
	for k in ["cast", "splash", "bite", "reel", "catch", "catch_junk", "escape", "ui", "coin", "step",
			"bgm_world", "bgm_shop", "bgm_minigame", "vo_shop_hello", "vo_shop_buy", "vo_shop_sell", "vo_shop_bye"]:
		if not SFX.TRACKS.has(k):
			fails.append("SFX track hilang: " + k)
	for k in ["cast", "splash", "bite", "reel", "catch", "catch_junk", "escape", "ui", "coin", "step",
			"bgm_world", "bgm_minigame", "vo_shop_hello", "vo_shop_buy", "vo_shop_sell", "vo_shop_bye"]:
		if not SFX.has_sound(k):
			fails.append("file audio tidak ditemukan untuk key: " + k)
	SFX.play("bite")
	if SFX.last_played != "bite":
		fails.append("last_played harus mencatat key terakhir")
	SFX.play("key_ngawur")
	if SFX.last_played != "bite":
		fails.append("play key tak dikenal tidak boleh mengubah last_played")
	# pitch opsional: play(..., pitch) mengeset pitch_scale, panggilan default balik 1.0
	SFX.play("step", 0.0, -1.0, 1.25)
	if absf((SFX._players["step"] as AudioStreamPlayer).pitch_scale - 1.25) > 0.001:
		fails.append("play dengan pitch harus set pitch_scale, dapat %.3f" % (SFX._players["step"] as AudioStreamPlayer).pitch_scale)
	SFX.play("step")
	if absf((SFX._players["step"] as AudioStreamPlayer).pitch_scale - 1.0) > 0.001:
		fails.append("play default harus reset pitch_scale ke 1.0")
	_test_footsteps(fails)
	SFX.bgm_overlay("bgm_shop")
	if SFX.overlay_key != "":
		fails.append("bgm_overlay tanpa file harus no-op")
	SFX.bgm_overlay("bgm_minigame")
	if SFX.overlay_key != "bgm_minigame":
		fails.append("bgm_overlay minigame harus aktif")
	var mgs = SFX.stream_for("bgm_minigame")
	if mgs == null or mgs.get_length() < 1.0:
		fails.append("BGM minigame harus ter-load dengan durasi > 1 dtk")
	if not SFX.is_looping("bgm_minigame"):
		fails.append("BGM minigame harus di-loop penuh")
	if mgs is AudioStreamWAV:
		if mgs.loop_end <= 0 or mgs.loop_begin != 0:
			fails.append("BGM minigame loop range harus 0..panjang file (dapat %d..%d)" % [mgs.loop_begin, mgs.loop_end])
	# BGM world: file ada, loop, mulai diputar, volume = base + gain track
	var wbg = SFX.stream_for("bgm_world")
	if wbg == null or wbg.get_length() < 5.0:
		fails.append("BGM world harus ter-load dengan durasi > 5 dtk")
	if not SFX.is_looping("bgm_world"):
		fails.append("BGM world harus di-loop")
	if wbg is AudioStreamOggVorbis and not wbg.loop:
		fails.append("BGM world OGG harus loop = true")
	if wbg is AudioStreamWAV and (wbg.loop_begin <= 0 or wbg.loop_end <= wbg.loop_begin):
		fails.append("BGM world loop range harus dipotong (dapat %d..%d)" % [wbg.loop_begin, wbg.loop_end])
	if not SFX.is_world_playing():
		fails.append("BGM world harus mulai diputar saat SFX siap")
	var want_world_db := SFX.BGM_BASE_DB + float(SFX.TRACKS["bgm_world"].get("gain_db", 0.0))
	if absf(SFX._world.volume_db - want_world_db) > 0.01:
		fails.append("BGM world harus di %.2f dB (base + gain), dapat %.2f" % [want_world_db, SFX._world.volume_db])
	SFX.clear_bgm_overlay()
	if SFX.overlay_key != "":
		fails.append("clear_bgm_overlay harus mengosongkan overlay")

	# --- bagian interaktif: butuh node masuk tree, jadi deferred ---
	_run_interactive.call_deferred()

func _test_save(fails: Array[String]) -> void:
	# 3 slot terpisah + profile slot terakhir
	if SaveManager.SLOT_COUNT != 3:
		fails.append("jumlah slot harus 3, dapat %d" % SaveManager.SLOT_COUNT)
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(i)
	SaveManager.set_active_slot(0)
	if SaveManager.has_save():
		fails.append("has_save harus false tanpa slot aktif")
	if SaveManager.save_game(false):
		fails.append("save_game tanpa slot aktif harus ditolak")
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		var nxt := i % SaveManager.SLOT_COUNT + 1
		if SaveManager.slot_path(i) == SaveManager.slot_path(nxt):
			fails.append("path slot %d harus unik" % i)

	# Mulai Baru di slot 2: reset start kit lalu tulis ke slot 2 saja
	SaveManager.reset_to_new_game()
	if not SaveManager.new_game(2):
		fails.append("new_game(2) harus berhasil")
		return
	if SaveManager.active_slot != 2:
		fails.append("slot aktif harus 2 setelah new_game(2), dapat %d" % SaveManager.active_slot)
	if not FileAccess.file_exists(SaveManager.slot_path(2)):
		fails.append("new_game harus menulis file slot 2")
		return
	if FileAccess.file_exists(SaveManager.slot_path(1)) or FileAccess.file_exists(SaveManager.slot_path(3)):
		fails.append("new_game slot 2 tidak boleh menyentuh slot lain")
	if SaveManager.last_slot() != 2:
		fails.append("profile harus mengingat slot terakhir (2), dapat %d" % SaveManager.last_slot())
	if int(SaveManager.slot_summary(2).get("coins", -1)) != GameManager.START_COINS:
		fails.append("ringkasan slot 2 harus memuat koin start kit")
	if bool(SaveManager.slot_summary(1).get("exists", true)):
		fails.append("slot 1 harus kosong")
	var d = _read_save()
	if typeof(d) != TYPE_DICTIONARY:
		fails.append("save harus berupa JSON object")
		return
	if int(d.get("version", -1)) != SaveManager.VERSION:
		fails.append("version save harus %d, dapat %s" % [SaveManager.VERSION, str(d.get("version"))])
	if int(d.get("coins", -1)) != GameManager.START_COINS:
		fails.append("coins di save harus %d" % GameManager.START_COINS)
	if (d.get("bag", []) as Array).is_empty():
		fails.append("bag di save harus berisi start kit")
	if not bool((d.get("unlocked_maps", {}) as Dictionary).get("map_1", false)):
		fails.append("unlocked_maps.map_1 harus true di save")
	for bad in ["player_position", "position", "current_map_id", "fishing_active", "ui_open"]:
		if d.has(bad):
			fails.append("save tidak boleh menyimpan field runtime: " + bad)

	# round-trip: ubah state -> save -> ubah lagi -> load (slot aktif = 2)
	GameManager.coins = 1234
	GameManager.bag.clear()
	GameManager.add_item("fish_waderes", 7)
	GameManager.add_item("bait_worm", 3)
	GameManager.add_item("rod_pro", 1)
	GameManager.toggle_bait("bait_worm")
	GameManager.unlocked_maps["map_2"] = true
	if not SaveManager.save_game(false):
		fails.append("save round-trip gagal")
	GameManager.coins = 0
	GameManager.bag.clear()
	GameManager.active_bait = ""
	GameManager.unlocked_maps["map_2"] = false
	if not SaveManager.load_game(false):
		fails.append("load_game harus berhasil untuk save valid")
	if GameManager.coins != 1234:
		fails.append("load koin salah: %d (harap 1234)" % GameManager.coins)
	if GameManager.item_count("fish_waderes") != 7 or GameManager.item_count("bait_worm") != 3 or GameManager.item_count("rod_pro") != 1:
		fails.append("load isi tas salah (ikan %d, umpan %d, rod %d)" % [GameManager.item_count("fish_waderes"), GameManager.item_count("bait_worm"), GameManager.item_count("rod_pro")])
	if GameManager.equipped_bait() != "bait_worm":
		fails.append("load umpan aktif salah: '%s'" % GameManager.equipped_bait())
	if not GameManager.is_map_unlocked("map_2") or not GameManager.is_map_unlocked("map_1"):
		fails.append("load unlock peta salah")
	if GameManager.is_map_unlocked("map_3"):
		fails.append("map_3 tidak ada di save, harus tetap terkunci")
	if GameManager.item_count("bait_bobber") != 0:
		fails.append("load harus menimpa tas lama, bukan menambah")

	# pindah slot: Mulai Baru di slot 1 tidak menimpa slot 2
	if not SaveManager.new_game(1):
		fails.append("new_game(1) harus berhasil")
	if GameManager.coins != GameManager.START_COINS:
		fails.append("new_game harus reset koin ke start kit, dapat %d" % GameManager.coins)
	if SaveManager.active_slot != 1:
		fails.append("new_game(1) harus mengaktifkan slot 1")
	if int(_read_slot(2).get("coins", -1)) != 1234:
		fails.append("slot 2 harus tetap 1234 setelah slot 1 dibuat")
	if int(_read_slot(2).get("coins", -1)) == int(_read_slot(1).get("coins", -1)):
		fails.append("slot 1 dan slot 2 tidak boleh berbagi isi yang sama")
	# Lanjut slot 2 memuat state slot 2
	if not SaveManager.continue_game(2):
		fails.append("continue_game(2) harus berhasil")
	if GameManager.coins != 1234:
		fails.append("continue_game(2) harus memuat koin slot 2, dapat %d" % GameManager.coins)
	if SaveManager.active_slot != 2:
		fails.append("continue_game harus mengaktifkan slot 2")
	if SaveManager.continue_game(3):
		fails.append("continue_game(3) harus gagal untuk slot kosong")
	if SaveManager.active_slot != 2:
		fails.append("continue_game slot kosong tidak boleh mengubah slot aktif")
	# save_game tanpa slot aktif ditolak & tidak menulis file
	SaveManager.set_active_slot(0)
	GameManager.coins = 555
	if SaveManager.save_game(false):
		fails.append("save_game tanpa slot aktif harus gagal")
	if int(_read_slot(2).get("coins", -1)) != 1234:
		fails.append("save_game tanpa slot aktif tidak boleh menulis slot mana pun")
	SaveManager.set_active_slot(2)

	# autosave: perubahan state ditandai dirty lalu ditulis sekali per frame ke slot aktif
	SaveManager.save_game(false)
	SaveManager.autosave_enabled = true
	SaveManager._dirty = false
	var slot1_coins_before := int(_read_slot(1).get("coins", -1))
	GameManager.add_coins(5)
	if not SaveManager._dirty:
		fails.append("perubahan koin harus menandai save dirty untuk autosave")
	SaveManager._process(0.0)
	if SaveManager._dirty:
		fails.append("autosave harus menulis saat _process")
	if int(_read_slot(2).get("coins", -1)) != GameManager.coins:
		fails.append("autosave harus menulis koin terbaru ke slot aktif (%s vs %d)" % [str(_read_slot(2).get("coins")), GameManager.coins])
	if int(_read_slot(1).get("coins", -1)) != slot1_coins_before:
		fails.append("autosave tidak boleh menyentuh slot lain")
	# unlock peta juga memicu autosave
	GameManager.coins = int(DataManager.MAPS["map_3"]["unlock_cost"])
	GameManager.try_unlock_map("map_3")
	SaveManager._process(0.0)
	if not bool((_read_slot(2).get("unlocked_maps", {}) as Dictionary).get("map_3", false)):
		fails.append("autosave harus menyimpan unlock peta")
	SaveManager.autosave_enabled = false
	SaveManager._dirty = false

	# file rusak: JSON invalid -> load gagal, state utuh, file dibackup ke .bak
	SaveManager.delete_slot(2)
	# delete_slot menonaktifkan slot aktif; tes tetap mau menguji slot 2.
	SaveManager.set_active_slot(2)
	_write_text(SaveManager.slot_path(2), "{ ini bukan json")
	GameManager.coins = 42
	if SaveManager.load_game(false):
		fails.append("load JSON rusak harus gagal")
	if GameManager.coins != 42:
		fails.append("load gagal tidak boleh mengubah state")
	if not FileAccess.file_exists(SaveManager.slot_path(2) + SaveManager.BACKUP_SUFFIX):
		fails.append("file rusak harus dibackup ke .bak")
	# versi tak dikenal
	_write_text(SaveManager.slot_path(2), JSON.stringify({"version": 99, "coins": 10, "bag": [], "active_bait": "", "unlocked_maps": {}}))
	if SaveManager.load_game(false):
		fails.append("load versi tak dikenal harus gagal")
	if GameManager.coins != 42:
		fails.append("load versi tak dikenal tidak boleh mengubah state")
	# koin negatif
	_write_text(SaveManager.slot_path(2), JSON.stringify({"version": 1, "coins": -5, "bag": [], "active_bait": "", "unlocked_maps": {}}))
	if SaveManager.load_game(false):
		fails.append("load koin negatif harus gagal")
	if bool(SaveManager.slot_summary(2).get("valid", true)):
		fails.append("ringkasan slot rusak harus valid=false")
	# item asing / umpan tanpa stok / map asing diabaikan, sisanya tetap masuk
	_write_text(SaveManager.slot_path(2), JSON.stringify({
		"version": 1,
		"coins": 100,
		"bag": [{"item_id": "item_ngawur", "quantity": 3}, {"item_id": "fish_waderes", "quantity": 2}],
		"active_bait": "bait_worm",
		"unlocked_maps": {"map_2": true, "map_99": true},
	}))
	if not SaveManager.load_game(false):
		fails.append("load save dengan item asing harus tetap berhasil")
	if GameManager.coins != 100:
		fails.append("load koin 100 gagal, dapat %d" % GameManager.coins)
	if GameManager.bag_find("item_ngawur") >= 0:
		fails.append("item_id tak dikenal harus diabaikan")
	if GameManager.item_count("fish_waderes") != 2:
		fails.append("item valid harus tetap masuk tas")
	if GameManager.equipped_bait() != "":
		fails.append("umpan tanpa stok harus dilepas saat load")
	if not GameManager.is_map_unlocked("map_2"):
		fails.append("map_2 harus terbuka dari save")
	if GameManager.unlocked_maps.has("map_99"):
		fails.append("map asing tidak boleh masuk unlocked_maps")
	if not FileAccess.file_exists(SaveManager.slot_path(2) + SaveManager.BACKUP_SUFFIX):
		fails.append("save rusak sebelumnya harus tetap ada backup-nya")

	# keluar game: NOTIFICATION_WM_CLOSE_REQUEST menyimpan state terakhir ke slot aktif
	SaveManager.save_on_exit = true
	GameManager.coins = 321
	SaveManager._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	if int(_read_slot(2).get("coins", -1)) != 321:
		fails.append("close request harus menyimpan state terakhir")
	SaveManager.save_on_exit = false

	# delete_slot membersihkan file + .bak + .tmp slot itu saja (slot 1 tetap)
	if not SaveManager.slot_exists(1):
		fails.append("slot 1 harus tetap ada sebelum delete_slot(2)")
	SaveManager.delete_slot(2)
	if SaveManager.slot_exists(2) or FileAccess.file_exists(SaveManager.slot_path(2) + SaveManager.BACKUP_SUFFIX):
		fails.append("delete_slot harus membersihkan file + backup slot 2")
	if not SaveManager.slot_exists(1):
		fails.append("delete_slot(2) tidak boleh menghapus slot 1")

	# profile: nilai aneh di-clamp ke 1..SLOT_COUNT
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "last_slot", 99)
	cfg.save(SaveManager.profile_path)
	if SaveManager.last_slot() != SaveManager.SLOT_COUNT:
		fails.append("last_slot harus di-clamp ke %d, dapat %d" % [SaveManager.SLOT_COUNT, SaveManager.last_slot()])
	cfg = ConfigFile.new()
	cfg.set_value("profile", "last_slot", -4)
	cfg.save(SaveManager.profile_path)
	if SaveManager.last_slot() != 1:
		fails.append("last_slot negatif harus di-clamp ke 1, dapat %d" % SaveManager.last_slot())

	# migrasi sekali: save lama (user://save.json) -> slot 1
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(i)
	SaveManager.set_active_slot(0)
	_write_text(SaveManager.legacy_path, JSON.stringify({
		"version": 1, "coins": 88, "bag": [],
		"active_bait": "", "unlocked_maps": {"map_1": true},
	}))
	SaveManager._migrate_legacy_save()
	if not FileAccess.file_exists(SaveManager.slot_path(1)):
		fails.append("migrasi harus memindahkan save lama ke slot 1")
	elif int(_read_slot(1).get("coins", -1)) != 88:
		fails.append("isi slot 1 hasil migrasi harus koin 88")
	if FileAccess.file_exists(SaveManager.legacy_path):
		fails.append("save lama harus dihapus setelah migrasi")
	if SaveManager.last_slot() != 1:
		fails.append("profil hasil migrasi harus menunjuk slot 1")
	# migrasi tidak boleh menimpa slot 1 yang sudah berisi
	_write_text(SaveManager.legacy_path, JSON.stringify({
		"version": 1, "coins": 5, "bag": [],
		"active_bait": "", "unlocked_maps": {"map_1": true},
	}))
	SaveManager._migrate_legacy_save()
	if int(_read_slot(1).get("coins", -1)) != 88:
		fails.append("migrasi tidak boleh menimpa slot 1 yang sudah ada")

	# bersihkan semua jejak tes + tinggalkan state start kit yang bersih
	_clear_test_save()
	SaveManager.set_active_slot(0)
	SaveManager.reset_to_new_game()

func _read_save() -> Variant:
	return _read_slot(SaveManager.active_slot)

func _read_slot(slot: int) -> Variant:
	var f := FileAccess.open(SaveManager.slot_path(slot), FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	return JSON.parse_string(text)

## Hapus semua file tes: 3 slot + backup, profile, dan save legacy tes.
func _clear_test_save() -> void:
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(i)
	for path in [SaveManager.profile_path, SaveManager.legacy_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.close()

func _test_settings(fails: Array[String]) -> void:
	# run headless otomatis pakai file tes (settings asli tidak disentuh)
	if SettingsManager.cfg_path != SettingsManager.TEST_CFG_PATH:
		fails.append("run headless harus pakai settings tes, dapat '%s'" % SettingsManager.cfg_path)
	for b in ["Master", "Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			fails.append("audio bus hilang: " + b)

	# routing: one-shot/VO/langkah di SFX, BGM di Music
	for key in ["cast", "step", "ui", "coin", "vo_shop_buy"]:
		if SFX.bus_of(key) != "SFX":
			fails.append("%s harus di bus SFX, dapat '%s'" % [key, SFX.bus_of(key)])
	for key in ["bgm_world", "bgm_shop", "bgm_minigame"]:
		if SFX.bus_of(key) != "Music":
			fails.append("%s harus di bus Music, dapat '%s'" % [key, SFX.bus_of(key)])
	if SFX.bus_of("key_ngawur") != "":
		fails.append("bus_of key tak dikenal harus kosong")

	SettingsManager.delete_settings_file()
	SettingsManager.reset_defaults()

	# volume -> bus AudioServer + tersimpan ke cfg
	SettingsManager.set_volume("Music", 0.25)
	var music_idx := AudioServer.get_bus_index("Music")
	if absf(SettingsManager.get_volume("Music") - 0.25) > 0.001:
		fails.append("get_volume Music harus 0.25, dapat %.3f" % SettingsManager.get_volume("Music"))
	if absf(AudioServer.get_bus_volume_db(music_idx) - linear_to_db(0.25)) > 0.01:
		fails.append("bus Music harus %.2f dB, dapat %.2f" % [linear_to_db(0.25), AudioServer.get_bus_volume_db(music_idx)])
	if AudioServer.is_bus_mute(music_idx):
		fails.append("bus Music tidak boleh mute di volume 0.25")
	if not FileAccess.file_exists(SettingsManager.cfg_path):
		fails.append("set_volume harus menulis settings.cfg tes")

	# volume 0 = mute penuh
	SettingsManager.set_volume("SFX", 0.0)
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if not AudioServer.is_bus_mute(sfx_idx):
		fails.append("volume 0 harus mute bus SFX")
	if SettingsManager.get_volume("SFX") != 0.0:
		fails.append("get_volume SFX harus 0.0 saat mute, dapat %.3f" % SettingsManager.get_volume("SFX"))
	SettingsManager.set_volume("SFX", 0.9)
	if AudioServer.is_bus_mute(sfx_idx):
		fails.append("volume > 0 harus unmute bus SFX")

	# clamp 0..1 (Master tidak diekspos: volume Master harus tetap 0 dB)
	SettingsManager.set_volume("Music", 5.0)
	if SettingsManager.get_volume("Music") > 1.0:
		fails.append("volume harus di-clamp maksimal 1.0")
	SettingsManager.set_volume("Music", -2.0)
	if SettingsManager.get_volume("Music") < 0.0:
		fails.append("volume harus di-clamp minimal 0.0")
	var master_idx := AudioServer.get_bus_index("Master")
	SettingsManager.set_volume("Master", 0.1)
	if absf(AudioServer.get_bus_volume_db(master_idx)) > 0.01:
		fails.append("Master tidak boleh ikut diatur (volume jadi dobel), dB = %.2f" % AudioServer.get_bus_volume_db(master_idx))
	if absf(SettingsManager.get_volume("Master") - 1.0) > 0.001:
		fails.append("get_volume Master harus tetap 1.0, dapat %.3f" % SettingsManager.get_volume("Master"))

	# load_settings dari cfg manual (field master lama diabaikan)
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", 0.1)
	cfg.set_value("audio", "music", 0.4)
	cfg.set_value("audio", "sfx", 0.3)
	cfg.set_value("display", "fullscreen", true)
	if cfg.save(SettingsManager.cfg_path) != OK:
		fails.append("gagal menulis settings.cfg tes manual")
	SettingsManager.load_settings()
	if absf(SettingsManager.get_volume("Music") - 0.4) > 0.001 or absf(SettingsManager.get_volume("SFX") - 0.3) > 0.001:
		fails.append("load_settings harus membaca volume Music/SFX dari cfg")
	if absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.4)) > 0.01:
		fails.append("load_settings harus menerapkan volume Music ke bus")
	if absf(AudioServer.get_bus_volume_db(master_idx)) > 0.01:
		fails.append("load_settings tidak boleh menyentuh Master (field master lama diabaikan)")
	if not SettingsManager.is_fullscreen():
		fails.append("load_settings harus membaca fullscreen=true")
	if DisplayServer.get_name() == "headless" and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		fails.append("headless tidak boleh mengubah window jadi fullscreen")

	# cfg hasil save tidak boleh punya field master
	SettingsManager.set_volume("Music", 0.5)
	var written := ConfigFile.new()
	if written.load(SettingsManager.cfg_path) != OK:
		fails.append("gagal membaca settings.cfg hasil save")
	elif written.has_section_key("audio", "master"):
		fails.append("settings.cfg tidak boleh menyimpan volume master")

	# nilai aneh di cfg: pakai default / clamp, tidak crash
	var bad := ConfigFile.new()
	bad.set_value("audio", "music", 99.0)
	bad.set_value("audio", "sfx", "bukan angka")
	bad.set_value("display", "fullscreen", "ya")
	bad.save(SettingsManager.cfg_path)
	SettingsManager.load_settings()
	if absf(SettingsManager.get_volume("Music") - 1.0) > 0.001:
		fails.append("volume di luar range harus di-clamp ke 1.0")
	if absf(SettingsManager.get_volume("SFX") - 0.9) > 0.001:
		fails.append("tipe salah di cfg harus pakai default SFX")
	if SettingsManager.is_fullscreen():
		fails.append("fullscreen non-bool harus dianggap false")

	# reset ke default
	SettingsManager.reset_defaults()
	for pair in [["Music", 0.85], ["SFX", 0.9]]:
		if absf(SettingsManager.get_volume(pair[0]) - float(pair[1])) > 0.001:
			fails.append("reset_defaults %s harus %.2f, dapat %.2f" % [pair[0], float(pair[1]), SettingsManager.get_volume(pair[0])])
	if SettingsManager.is_fullscreen():
		fails.append("reset_defaults harus windowed")
	for bus_name in ["Music", "SFX"]:
		if AudioServer.is_bus_mute(AudioServer.get_bus_index(bus_name)):
			fails.append("reset_defaults tidak boleh mute bus " + bus_name)
	if absf(AudioServer.get_bus_volume_db(master_idx)) > 0.01:
		fails.append("reset_defaults harus mengembalikan Master ke 0 dB")

	SettingsManager.delete_settings_file()
	if FileAccess.file_exists(SettingsManager.cfg_path):
		fails.append("delete_settings_file harus menghapus file tes")

func _test_menu(fails: Array[String]) -> void:
	var tree := get_tree()
	if tree.root.get_node_or_null("MenuUI") == null:
		fails.append("autoload MenuUI hilang")
		return
	if MenuUI.process_mode != Node.PROCESS_MODE_ALWAYS:
		fails.append("MenuUI harus process_mode ALWAYS supaya bisa dipakai saat pause")
	for fn in ["open", "close", "open_settings", "open_help", "quit_game", "go_home", "is_open"]:
		if not MenuUI.has_method(fn):
			fails.append("MenuUI." + fn + " tidak ada")
	if MenuUI.is_open():
		fails.append("MenuUI harus tertutup saat mulai")
	for label in ["Lanjut", "Pengaturan", "Bantuan", "Kembali ke Home", "Keluar Game"]:
		if not MenuUI.has_button(label):
			fails.append("tombol menu jeda hilang: " + label)
	if MenuUI.has_button("Simpan [F5]") or MenuUI._buttons.has("Simpan"):
		fails.append("tombol Simpan [F5] harus dihapus dari menu jeda")
	if MenuUI.get("_status_label") != null:
		fails.append("status label Simpan harus dihapus dari menu jeda")
	for child in MenuUI._pause_box.get_children():
		if child is Label and (child as Label).text.contains("[Esc]"):
			fails.append("hint [Esc] lanjut bermain harus dihapus dari panel jeda")
	for key in ["[WASD]", "[F]", "[B]", "[Esc]", "[X]", "[Space]"]:
		if not MenuUI.help_text().contains(key):
			fails.append("teks bantuan harus menyebut " + key)

	# [Esc] saat mancing/minigame = pause (state dibekukan); Esc lagi lanjut
	GameManager.fishing_active = true
	MenuUI._input(_press("cancel_fishing"))
	if not MenuUI.is_open() or not tree.paused:
		fails.append("[Esc] saat mancing harus membuka menu jeda + pause")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] kedua saat mancing harus menutup menu + unpause")
	GameManager.fishing_active = false
	GameManager.ui_open = true
	GameUI.minigame.visible = true
	MenuUI._input(_press("cancel_fishing"))
	if not MenuUI.is_open() or not tree.paused:
		fails.append("[Esc] saat minigame terbuka harus membuka menu jeda + pause")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] kedua saat minigame harus menutup menu + unpause")
	GameManager.ui_open = false
	GameUI.minigame.visible = false
	# tas/toko: [Esc] tetap menutup UI itu, bukan membuka menu jeda
	GameUI.bag.open()
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] saat tas terbuka tidak boleh membuka menu")
	GameUI._unhandled_input(_press("cancel_fishing"))
	if GameUI.bag.visible:
		fails.append("[Esc] saat tas terbuka harus menutup tas")
	GameUI.open_shop()
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] saat toko terbuka tidak boleh membuka menu")
	GameUI._unhandled_input(_press("cancel_fishing"))
	if GameUI.shop.visible:
		fails.append("[Esc] saat toko terbuka harus menutup toko")
	GameManager.ui_open = false

	# [Esc] saat senggang: buka menu + pause
	MenuUI._input(_press("cancel_fishing"))
	if not MenuUI.is_open():
		fails.append("[Esc] saat senggang harus membuka menu jeda")
	if not tree.paused:
		fails.append("menu jeda harus mem-pause SceneTree")
	if MenuUI.view != MenuUI.VIEW_PAUSE:
		fails.append("view awal menu harus pause, dapat '%s'" % MenuUI.view)
	if get_viewport().gui_get_focus_owner() != MenuUI._buttons["Lanjut"]:
		fails.append("fokus awal panel jeda harus di Lanjut")
	# Navigasi keyboard: hover mouse disembunyikan supaya tidak ada 2 tombol tampak aktif.
	var pause_btn := MenuUI._buttons["Pengaturan"] as Button
	var pause_norm: StyleBox = pause_btn.get_meta("_q_normal_sb")
	var pause_hover: StyleBox = pause_btn.get_meta("_q_hover_sb")
	MenuUI._input(_press_key(KEY_DOWN))
	if not MenuUI._hover_suppressed:
		fails.append("navigasi keyboard menu jeda harus menyembunyikan hover mouse")
	if pause_btn.get_theme_stylebox("hover") != pause_norm:
		fails.append("style hover tombol menu jeda harus sama dengan normal saat navigasi keyboard")
	MenuUI._input(InputEventMouseMotion.new())
	if MenuUI._hover_suppressed:
		fails.append("gerakan mouse harus mengaktifkan hover menu jeda lagi")
	if pause_btn.get_theme_stylebox("hover") != pause_hover:
		fails.append("style hover tombol menu jeda harus kembali setelah mouse bergerak")

	# Balik dari Pengaturan/Bantuan: fokus kembali ke tombol yang membukanya.
	(MenuUI._buttons["Pengaturan"] as Button).pressed.emit()
	if MenuUI.view != MenuUI.VIEW_SETTINGS:
		fails.append("tombol Pengaturan panel jeda harus membuka Pengaturan")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_PAUSE:
		fails.append("[Esc] dari Pengaturan harus balik ke panel jeda")
	if get_viewport().gui_get_focus_owner() != MenuUI._buttons["Pengaturan"]:
		fails.append("fokus panel jeda harus balik ke Pengaturan, bukan Lanjut")
	(MenuUI._buttons["Bantuan"] as Button).pressed.emit()
	if MenuUI.view != MenuUI.VIEW_HELP:
		fails.append("tombol Bantuan panel jeda harus membuka Bantuan")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_PAUSE:
		fails.append("[Esc] dari Bantuan harus balik ke panel jeda")
	if get_viewport().gui_get_focus_owner() != MenuUI._buttons["Bantuan"]:
		fails.append("fokus panel jeda harus balik ke Bantuan, bukan Lanjut")
	# open_settings/open_help yang dipanggil langsung tetap mengingat tombol yang fokus.
	(MenuUI._buttons["Keluar"] as Button).grab_focus()
	MenuUI.open_settings()
	MenuUI._input(_press("cancel_fishing"))
	if get_viewport().gui_get_focus_owner() != MenuUI._buttons["Keluar"]:
		fails.append("open_settings langsung harus balik fokus ke tombol yang sedang fokus")
	# siapkan fokus awal Lanjut untuk rangkaian tes berikutnya
	(MenuUI._buttons["Lanjut"] as Button).grab_focus()

	# Panel Pengaturan: hanya Musik & SFX (tanpa Master), slider tersinkron, toggle fullscreen
	MenuUI.open_settings()
	if MenuUI.view != MenuUI.VIEW_SETTINGS:
		fails.append("open_settings harus pindah ke view settings")
	if MenuUI._volume_values.size() != 2 or MenuUI._volume_values.has("Master"):
		fails.append("pengaturan harus hanya punya slider Music & SFX (tanpa Master)")
	if MenuUI.get("_master_slider") != null:
		fails.append("slider Master harus sudah dihapus")
	var want_music := roundf(SettingsManager.get_volume("Music") * 100.0)
	if absf(MenuUI._music_slider.value - want_music) > 0.01:
		fails.append("slider Music harus sinkron (%.0f vs %.0f)" % [MenuUI._music_slider.value, want_music])
	MenuUI._music_slider.value = 40.0
	if absf(SettingsManager.get_volume("Music") - 0.4) > 0.02:
		fails.append("slider Music harus mengubah volume ke 0.40, dapat %.2f" % SettingsManager.get_volume("Music"))
	if not (MenuUI._volume_values["Music"] as Label).text.ends_with("%"):
		fails.append("label persen volume Music harus ada")
	MenuUI._fullscreen_toggle.button_pressed = true
	if not SettingsManager.is_fullscreen():
		fails.append("toggle fullscreen harus update SettingsManager")
	MenuUI._fullscreen_toggle.button_pressed = false
	if SettingsManager.is_fullscreen():
		fails.append("toggle fullscreen balik ke windowed harus update SettingsManager")

	# [Esc] di sub-panel balik ke panel jeda (tidak menutup menu)
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_PAUSE or not tree.paused:
		fails.append("[Esc] di pengaturan harus balik ke panel jeda")
	MenuUI.open_help()
	if MenuUI.view != MenuUI.VIEW_HELP:
		fails.append("open_help harus pindah ke view help")
	if MenuUI.help_tab() != MenuUI.HELP_TAB_BASICS:
		fails.append("bantuan harus membuka tab Dasar")
	var tutorial_tabs: Array = MenuUI.tutorial_tabs()
	if tutorial_tabs.size() < 5:
		fails.append("panel bantuan harus punya minimal 5 tutorial, dapat %d" % tutorial_tabs.size())
	var expected_tab_order := [
		MenuUI.HELP_TAB_BASICS, MenuUI.HELP_TAB_BAG, MenuUI.HELP_TAB_SHOP,
		MenuUI.HELP_TAB_TUTORIAL, MenuUI.HELP_TAB_UNLOCK,
	]
	if tutorial_tabs != expected_tab_order:
		fails.append("urutan tab bantuan harus Dasar-Tas-Toko-Mancing-Loket, dapat %s" % str(tutorial_tabs))
	if not MenuUI._help_tab_buttons.has(MenuUI.HELP_TAB_CONTROLS):
		fails.append("panel bantuan harus tetap punya tab Kontrol")
	if MenuUI._help_tabs != null and MenuUI._help_tabs.get_child_count() != tutorial_tabs.size() + 1:
		fails.append("jumlah tombol tab harus = semua tutorial + Kontrol")
	if MenuUI._help_tabs != null and MenuUI._help_tabs.get_child_count() > 0:
		var first_tab_btn := MenuUI._help_tabs.get_child(0) as Button
		var last_tab_btn := MenuUI._help_tabs.get_child(MenuUI._help_tabs.get_child_count() - 1) as Button
		if first_tab_btn == null or first_tab_btn.text != "Dasar":
			fails.append("tab pertama bantuan harus Dasar")
		if last_tab_btn == null or last_tab_btn.text != "Kontrol":
			fails.append("tab terakhir bantuan harus Kontrol")
	# Harga loket di teks tutorial dibaca dari DataManager (format ribuan pakai titik).
	var fmt_coins := func(n: int) -> String:
		var s := str(maxi(n, 0))
		var out := ""
		while s.length() > 3:
			out = "." + s.substr(s.length() - 3) + out
			s = s.substr(0, s.length() - 3)
		return s + out
	var tutorial_tokens := {
		MenuUI.HELP_TAB_TUTORIAL: ["[F]", "!"],
		MenuUI.HELP_TAB_BASICS: ["[WASD]", "[F]", "[B]", "[Esc]", "[X]"],
		MenuUI.HELP_TAB_BAG: ["[B]", "[E]", "Buang 1"],
		MenuUI.HELP_TAB_SHOP: ["[Q]", "[R]", "[-]", "[+]", "[Enter]", "[F]", "[Esc]"],
		MenuUI.HELP_TAB_UNLOCK: ["[F]",
			fmt_coins.call(int(DataManager.MAPS["map_2"]["unlock_cost"])),
			fmt_coins.call(int(DataManager.MAPS["map_3"]["unlock_cost"]))],
	}
	var tutorial_state_before := {
		"coins": GameManager.coins,
		"bag": GameManager.bag.duplicate(true),
		"active_bait": GameManager.active_bait,
		"unlocked": GameManager.unlocked_maps.duplicate(true),
		"map": GameManager.current_map_id,
		"fishing_active": GameManager.fishing_active,
		"ui_open": GameManager.ui_open,
	}
	var last_sfx := str(SFX.last_played)
	for tab_v in tutorial_tabs:
		var tab := str(tab_v)
		MenuUI._show_help_tab(tab)
		if MenuUI.help_tab() != tab:
			fails.append("tab tutorial '%s' harus aktif setelah dipilih" % tab)
		var demo: TutorialDemoBase = MenuUI.tutorial_demo(tab)
		if demo == null:
			fails.append("tab tutorial '%s' harus punya demo" % tab)
			continue
		if MenuUI._tutorial_demo != demo:
			fails.append("demo aktif tab '%s' harus menunjuk ke demo tab itu" % tab)
		if not demo.has_sprite():
			fails.append("demo tutorial '%s' harus memakai sprite Player" % tab)
		if not MenuUI._help_tab_pages.has(tab) or not (MenuUI._help_tab_pages[tab] as Control).visible:
			fails.append("halaman tutorial '%s' harus terlihat" % tab)
		if not MenuUI._help_tutorial.visible or MenuUI._help_controls.visible:
			fails.append("tab tutorial '%s' harus menyembunyikan tabel Kontrol" % tab)
		if not demo.is_running():
			fails.append("demo tutorial '%s' harus berjalan saat tab aktif" % tab)
		for other_v in tutorial_tabs:
			var other := str(other_v)
			if other == tab:
				continue
			var od: TutorialDemoBase = MenuUI.tutorial_demo(other)
			if od != null and od.is_running():
				fails.append("demo tutorial '%s' harus berhenti saat tab '%s' aktif" % [other, tab])
		var step_texts: Array = demo.step_texts()
		if MenuUI._tutorial_step_labels.size() != step_texts.size():
			fails.append("jumlah label langkah tab '%s' harus sama dengan fase demo" % tab)
		else:
			for i in step_texts.size():
				var step_label := MenuUI._tutorial_step_labels[i] as Label
				if step_label == null or step_label.text != str(step_texts[i]):
					fails.append("label langkah %d tab '%s' harus sesuai teks tutorial" % [i + 1, tab])
		if demo.step_count() != step_texts.size() or demo.phase_labels().size() != step_texts.size():
			fails.append("fase/label demo '%s' harus sama banyak dengan langkah" % tab)
		var tutorial_text := MenuUI.tutorial_text_for(tab)
		if MenuUI.tutorial_text() != tutorial_text:
			fails.append("tutorial_text() harus mengembalikan langkah tab aktif '%s'" % tab)
		for token in tutorial_tokens.get(tab, []):
			if not tutorial_text.contains(str(token)):
				fails.append("teks tutorial '%s' harus menyebut %s" % [tab, str(token)])
		demo.restart()
		demo.set_running(true)
		var seen_steps := {}
		var total_seconds := 0.0
		for seconds in demo.phase_seconds():
			total_seconds += float(seconds)
		for i in range(int(ceil(total_seconds / 0.1)) + 8):
			demo.advance(0.1)
			seen_steps[demo.active_step()] = true
		if seen_steps.size() != step_texts.size():
			fails.append("animasi tutorial '%s' harus melewati semua langkah (%d/%d)" % [tab, seen_steps.size(), step_texts.size()])
		if demo.phase_label() == "":
			fails.append("demo tutorial '%s' harus punya label fase aktif" % tab)
		MenuUI._on_tutorial_restart(tab)
		if demo.active_step() != 0:
			fails.append("Putar ulang tutorial '%s' harus kembali ke langkah 1" % tab)
		if not demo.is_running():
			fails.append("demo tutorial '%s' harus berjalan lagi setelah Putar ulang" % tab)
	if str(SFX.last_played) != last_sfx:
		fails.append("semua animasi tutorial tidak boleh memutar SFX")
	var tutorial_state_after := {
		"coins": GameManager.coins,
		"bag": GameManager.bag.duplicate(true),
		"active_bait": GameManager.active_bait,
		"unlocked": GameManager.unlocked_maps.duplicate(true),
		"map": GameManager.current_map_id,
		"fishing_active": GameManager.fishing_active,
		"ui_open": GameManager.ui_open,
	}
	if tutorial_state_after != tutorial_state_before:
		fails.append("semua animasi tutorial tidak boleh mengubah state game")
	MenuUI._show_help_tab(MenuUI.HELP_TAB_CONTROLS)
	if not MenuUI._help_controls.visible or MenuUI._help_tutorial.visible:
		fails.append("tab Kontrol harus menampilkan tabel kontrol")
	if not MenuUI.help_text().contains("[WASD]"):
		fails.append("tab Kontrol harus tetap berisi kontrol lama")
	for tab_v in tutorial_tabs:
		var demo_k: TutorialDemoBase = MenuUI.tutorial_demo(str(tab_v))
		if demo_k != null and demo_k.is_running():
			fails.append("semua demo tutorial harus berhenti saat tab Kontrol aktif")
	MenuUI._show_help_tab(MenuUI.HELP_TAB_TUTORIAL)
	if not MenuUI._help_tutorial.visible or MenuUI._help_controls.visible:
		fails.append("tab Tutorial harus menampilkan animasi + langkah")
	if MenuUI.help_tab() != MenuUI.HELP_TAB_TUTORIAL or MenuUI._tutorial_demo == null or not MenuUI._tutorial_demo.is_running():
		fails.append("kembali ke tab Tutorial harus menjalankan demo mancing lagi")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_PAUSE:
		fails.append("[Esc] di bantuan harus balik ke panel jeda")
	for tab_v in tutorial_tabs:
		var demo_c: TutorialDemoBase = MenuUI.tutorial_demo(str(tab_v))
		if demo_c != null and demo_c.is_running():
			fails.append("animasi tutorial '%s' harus berhenti saat panel bantuan ditutup" % str(tab_v))

	# menu jeda tidak lagi punya tombol/status Simpan (autosave ke slot aktif tetap jalan)
	SaveManager.save_on_exit = false
	SaveManager.autosave_enabled = false

	# [Esc] di panel jeda: tutup + unpause
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] di panel jeda harus menutup menu dan unpause")

	# buka/tutup via API
	MenuUI.open()
	if not MenuUI.is_open() or not tree.paused:
		fails.append("MenuUI.open() harus membuka + pause")
	MenuUI.close()
	if MenuUI.is_open() or tree.paused:
		fails.append("MenuUI.close() harus menutup + unpause")

	# Keluar: simpan dulu ke slot aktif; quit_allowed=false supaya tes tidak ikut keluar
	# (delete_slot menonaktifkan slot aktif, jadi slot 3 dipilih ulang setelah dihapus)
	SaveManager.delete_slot(3)
	SaveManager.set_active_slot(3)
	GameManager.coins = 4321
	MenuUI.open()
	MenuUI.quit_allowed = false
	MenuUI.quit_game()
	var saved_quit = _read_save()
	if typeof(saved_quit) != TYPE_DICTIONARY or int(saved_quit.get("coins", -1)) != 4321:
		fails.append("quit_game harus menyimpan state terakhir (koin 4321) ke slot aktif")
	if not SaveManager.slot_exists(3):
		fails.append("quit_game harus menulis slot aktif (3)")
	if SaveManager.slot_exists(1) or SaveManager.slot_exists(2):
		fails.append("quit_game tidak boleh menulis slot lain")
	MenuUI.quit_allowed = true
	MenuUI.close()

	# Kembali ke Home: simpan dulu, tutup menu + unpause; change_scene_allowed=false (tes)
	SaveManager.delete_slot(3)
	SaveManager.set_active_slot(3)
	GameManager.coins = 1234
	MenuUI.open()
	MenuUI.change_scene_allowed = false
	MenuUI.go_home()
	var saved_home = _read_save()
	if typeof(saved_home) != TYPE_DICTIONARY or int(saved_home.get("coins", -1)) != 1234:
		fails.append("go_home harus menyimpan state terakhir (koin 1234)")
	if MenuUI.is_open() or tree.paused:
		fails.append("go_home harus menutup menu & unpause")
	MenuUI.change_scene_allowed = true

	# bersihkan state supaya tes berikutnya mulai dari start kit
	_clear_test_save()
	SaveManager.set_active_slot(0)
	SettingsManager.reset_defaults()
	SettingsManager.delete_settings_file()
	SaveManager.reset_to_new_game()

func _test_home(fails: Array[String]) -> void:
	# HomeCamera: pan ping-pong di dalam bounds + clamp
	var cam = load("res://Scripts/UI/HomeCamera.gd").new()
	add_child(cam)
	cam.bounds = Rect2(0, -16, 1104, 608)
	cam.zoom = Vector2.ONE * cam.ZOOM_LEVEL
	cam.update_bounds()
	var pan_a: Vector2 = cam.sample_position(0.0)
	var pan_b: Vector2 = cam.sample_position(cam.TRAVEL_SECONDS)
	if pan_a.distance_to(pan_b) < 10.0:
		fails.append("HomeCamera harus pan cukup jauh (A ke B)")
	for i in range(0, 17):
		var t: float = cam.TRAVEL_SECONDS * 2.0 * float(i) / 16.0
		var p: Vector2 = cam.sample_position(t)
		if not cam.bounds.has_point(p):
			fails.append("sample_position(%.1f) di luar bounds: %s" % [t, str(p)])
	var pan_back: Vector2 = cam.sample_position(cam.TRAVEL_SECONDS * 2.0)
	if pan_back.distance_to(pan_a) > 0.5:
		fails.append("sample_position harus ping-pong (2x TRAVEL_SECONDS balik ke A)")
	if not cam.bounds.has_point(cam.clamp_inside(Vector2(-99999, -99999))):
		fails.append("clamp_inside harus menahan kamera di dalam map")
	if not cam.bounds.has_point(cam.clamp_inside(Vector2(99999, 99999))):
		fails.append("clamp_inside (atas) harus menahan kamera di dalam map")
	cam.free()

	# HomeScreen tanpa background (tes cepat, tidak instantiate map)
	var packed := load("res://Scenes/UI/HomeScreen.tscn") as PackedScene
	if packed == null:
		fails.append("HomeScreen.tscn harus bisa di-load")
		return
	var home = packed.instantiate()
	home.build_background = false
	home.change_scene_allowed = false
	home.quit_allowed = false
	add_child(home)
	if not MenuUI.home_mode:
		fails.append("Home harus menyalakan MenuUI.home_mode")
	if GameUI.hud.visible:
		fails.append("HUD harus disembunyikan di Home")
	for label in ["Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar"]:
		if not home.has_button(label):
			fails.append("tombol Home hilang: " + label)
	# Home UI = scene + theme resource (Assets/UI/ui_theme.tres)
	var home_root := home.get_node_or_null("UI/Root") as Control
	if home_root == null or home_root.theme == null:
		fails.append("UI/Root Home harus punya theme (Assets/UI/ui_theme.tres)")
	else:
		var th := home_root.theme
		for pair in [["PrimaryButton", "Button"], ["Caption", "Label"], ["Hint", "Label"],
				["HomeTitle", "Label"], ["HomeSubtitle", "Label"]]:
			if th.get_type_variation_base(pair[0]) != pair[1]:
				fails.append("theme Home harus punya variasi %s (base %s)" % [pair[0], pair[1]])
		if th.get_font_size("font_size", "HomeTitle") != 54:
			fails.append("font HomeTitle harus 54, dapat %d" % th.get_font_size("font_size", "HomeTitle"))
		if th.get_font_size("font_size", "Caption") != 12 or th.get_font_size("font_size", "Hint") != 11:
			fails.append("font Caption/Hint harus 12/11")
		if th.get_font_size("font_size", "Button") != 16:
			fails.append("font Button harus 16")
	var home_panel := home.get_node_or_null("%MenuPanel") as Control
	if home_panel == null or home_panel.custom_minimum_size.x < 420.0:
		fails.append("MenuPanel Home harus punya lebar minimum 420")
	if home_panel != null:
		var panel_sb := home_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if panel_sb == null or panel_sb.bg_color.a < 0.999:
			fails.append("panel Home harus opaque (alpha 1) supaya map yang bergerak tidak tembus dan UI tampak stabil")
	var home_title := home.get_node_or_null("%Title") as Label
	if home_title == null or home_title.theme_type_variation != &"HomeTitle":
		fails.append("judul Home harus pakai variasi HomeTitle")
	if home._save_info.theme_type_variation != &"Caption":
		fails.append("SaveInfo Home harus pakai variasi Caption")
	for label in ["Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar"]:
		var btn: Button = home._buttons[label]
		if btn.custom_minimum_size != Vector2(360, 42):
			fails.append("tombol Home %s harus 360x42" % label)
	if (home._buttons["Lanjut"] as Button).theme_type_variation != &"PrimaryButton":
		fails.append("tombol Lanjut Home harus pakai variasi PrimaryButton")
	if home_root != null and home_root.theme != null:
		var th2 := home_root.theme
		var pb_normal := th2.get_stylebox("normal", "PrimaryButton") as StyleBoxFlat
		var pb_hover := th2.get_stylebox("hover", "PrimaryButton") as StyleBoxFlat
		var btn_normal := th2.get_stylebox("normal", "Button") as StyleBoxFlat
		var btn_hover := th2.get_stylebox("hover", "Button") as StyleBoxFlat
		var focus_sb := th2.get_stylebox("focus", "Button") as StyleBoxFlat
		if pb_normal == null or pb_hover == null or btn_normal == null or btn_hover == null or focus_sb == null:
			fails.append("stylebox PrimaryButton/Button normal/hover/focus harus ada")
		else:
			if pb_normal.bg_color != btn_normal.bg_color or pb_normal.border_color != btn_normal.border_color or pb_normal.border_width_left != btn_normal.border_width_left:
				fails.append("PrimaryButton normal harus sama dengan tombol Home lain (tidak ada tombol tampak aktif kedua)")
			if pb_hover.bg_color != btn_hover.bg_color or pb_hover.border_color != btn_hover.border_color:
				fails.append("PrimaryButton hover harus sama dengan tombol Home lain")
			if pb_normal.border_color == focus_sb.border_color and pb_normal.border_width_left >= focus_sb.border_width_left:
				fails.append("border PrimaryButton normal tidak boleh sama dengan focus (biar tidak 2 tombol tampak ter-highlight)")

	# --- slot save (Revisi 32): pop-up pilih slot, bukan bar di dalam panel menu ---
	var content_node := home.get_node_or_null("UI/Root/MenuArea/MenuPanel/Margin/Content")
	if content_node != null and content_node.get_node_or_null("SlotBar") != null:
		fails.append("bar slot tidak boleh ada di dalam panel menu Home (pakai pop-up)")
	if home.get_node_or_null("%SlotPicker") == null or home._slot_picker == null:
		fails.append("Home harus punya pop-up SlotPicker")
	if home._slot_picker_buttons.size() != 3:
		fails.append("pop-up slot harus punya 3 tombol slot, dapat %d" % home._slot_picker_buttons.size())
	if home._slot_names.size() != 3 or home._slot_name_edits.size() != 3 or home._slot_details.size() != 3 \
			or home._slot_coins.size() != 3 or home._slot_playtimes.size() != 3 or home._slot_deletes.size() != 3:
		fails.append("tiap baris slot harus punya nama (label + input), detail, koin, waktu main, dan tombol hapus")
	if home.get("_slot_metas") != null or home.get("_slot_chevrons") != null:
		fails.append("field baris lama (_slot_metas/_slot_chevrons) harus sudah dihapus")
	# ikon koin & jam sama besar (24 px), teks koin & waktu main sama ukuran (18) biar seimbang
	var coin_icon := home._slot_picker_buttons[0].get_node_or_null("RowMargin/Row/Stats/CoinRow/CoinIcon") as TextureRect
	var time_icon := home._slot_picker_buttons[0].get_node_or_null("RowMargin/Row/Stats/TimeRow/TimeIcon") as Control
	if coin_icon == null or time_icon == null:
		fails.append("baris slot harus punya ikon koin + ikon jam")
	else:
		if coin_icon.custom_minimum_size != Vector2(24, 24) or time_icon.custom_minimum_size != Vector2(24, 24):
			fails.append("ikon koin & jam harus sama besar 24x24, dapat %s / %s" % [
				str(coin_icon.custom_minimum_size), str(time_icon.custom_minimum_size)])
		if coin_icon.texture == null or coin_icon.texture.get_size() != Vector2(6, 6):
			fails.append("ikon koin harus di-crop ke gambar koin (6x6) supaya tidak kecil di kotak 24x24, dapat %s" % (
				str(coin_icon.texture.get_size()) if coin_icon.texture != null else "null"))
	var coin_fs: int = home._slot_coins[0].get_theme_font_size("font_size")
	var time_fs: int = home._slot_playtimes[0].get_theme_font_size("font_size")
	if coin_fs != time_fs:
		fails.append("ukuran font koin & waktu main harus sama, dapat %d vs %d" % [coin_fs, time_fs])
	if coin_fs < 18:
		fails.append("font koin & waktu main minimal 18, dapat %d" % coin_fs)
	# kolom tombol hapus lebarnya tetap walau tombolnya disembunyikan, supaya ikon koin
	# & jam di slot kosong tetap sejajar dengan slot berisi
	var del_col := home._slot_picker_buttons[2].get_node_or_null("RowMargin/Row/DelCol") as Control
	if del_col == null or del_col.custom_minimum_size.x < 26.0:
		fails.append("DelCol harus punya lebar minimum 26 supaya kolom ikon tidak bergeser saat tombol hapus hilang")
	if home._picker_subtitle == null or home._slot_picker_title == null:
		fails.append("pop-up slot harus punya judul + subjudul")
	if home._slot_picker.visible:
		fails.append("pop-up slot harus tertutup saat Home dibuka")
	if (home._buttons["Mulai Baru"] as Button).disabled:
		fails.append("Mulai Baru harus selalu aktif")
	# tanpa save: Lanjut nonaktif, info mengajak Mulai Baru
	_clear_test_save()
	SaveManager.set_active_slot(0)
	home._refresh_save_info()
	if not (home._buttons["Lanjut"] as Button).disabled:
		fails.append("Lanjut harus nonaktif kalau belum ada save valid")
	if not home._save_info.text.contains("Mulai Baru"):
		fails.append("info Home tanpa save harus mengajak Mulai Baru, dapat '%s'" % home._save_info.text)

	# slot 1 berisi koin 777 + saved_at tetap -> Lanjut aktif + info slot + tanggal
	SaveManager.new_game(1)
	GameManager.coins = 777
	SaveManager.save_game(false)
	var played_at := 1766400000
	var d1 = _read_slot(1)
	if typeof(d1) != TYPE_DICTIONARY:
		fails.append("slot 1 harus berupa JSON object")
	else:
		d1["saved_at"] = played_at
		_write_text(SaveManager.slot_path(1), JSON.stringify(d1, "\t"))
	if int(SaveManager.slot_summary(1).get("saved_at", 0)) != played_at:
		fails.append("slot_summary harus mengembalikan saved_at %d, dapat %d" % [played_at, int(SaveManager.slot_summary(1).get("saved_at", 0))])
	home._refresh_save_info()
	if (home._buttons["Lanjut"] as Button).disabled:
		fails.append("Lanjut harus aktif kalau ada slot berisi")
	if not home._save_info.text.contains("Slot 1") or not home._save_info.text.contains("777"):
		fails.append("info Home harus menampilkan slot terakhir (Slot 1, 777), dapat '%s'" % home._save_info.text)
	var played_text: String = home._format_played_at(played_at)
	if played_text.length() != 16 or not home._save_info.text.contains(played_text):
		fails.append("info Home harus memuat tanggal main '%s', dapat '%s'" % [played_text, home._save_info.text])

	# Lanjut -> pop-up: slot 1 berisi (koin + tanggal), slot 2/3 kosong & nonaktif
	(home._buttons["Lanjut"] as Button).pressed.emit()
	if not home._slot_picker.visible:
		fails.append("Lanjut harus membuka pop-up pilih slot")
	if not home._slot_picker_title.text.contains("Lanjut"):
		fails.append("judul pop-up mode Lanjut harus memuat 'Lanjut', dapat '%s'" % home._slot_picker_title.text)
	if not home._picker_subtitle.text.contains("dilanjutkan"):
		fails.append("subjudul pop-up Lanjut harus mengajak melanjutkan save, dapat '%s'" % home._picker_subtitle.text)
	var pick1: Button = home._slot_picker_buttons[0]
	var pick2: Button = home._slot_picker_buttons[1]
	var pick3: Button = home._slot_picker_buttons[2]
	if pick1.disabled or not home._slot_row_text(0).contains("777") or not home._slot_row_text(0).contains(played_text):
		fails.append("baris Slot 1 di pop-up Lanjut harus aktif + koin 777 + tanggal '%s', dapat '%s'" % [played_text, home._slot_row_text(0)])
	if not home._slot_row_text(0).contains("Slot 1"):
		fails.append("baris slot harus menampilkan judul 'Slot 1', dapat '%s'" % home._slot_row_text(0))
	if home.get("_slot_chevrons") != null:
		fails.append("panah '>' lama harus sudah diganti tombol hapus")
	if not home._slot_deletes[0].visible:
		fails.append("baris slot berisi harus menampilkan ikon hapus")
	if home._slot_deletes[1].visible:
		fails.append("ikon hapus harus disembunyikan di slot kosong")
	if not pick2.disabled or not home._slot_row_text(1).contains("Kosong"):
		fails.append("slot kosong harus nonaktif + 'Kosong' di pop-up Lanjut, dapat '%s'" % home._slot_row_text(1))
	if not home._slot_row_text(0).contains("0 mnt"):
		fails.append("baris slot baru harus menampilkan waktu main 0 mnt, dapat '%s'" % home._slot_row_text(0))
	if not pick3.disabled:
		fails.append("slot 3 kosong harus nonaktif di pop-up Lanjut")
	# navigasi pop-up: panah hanya lewat slot enabled lalu Batal
	if get_viewport().gui_get_focus_owner() != pick1:
		fails.append("fokus awal pop-up Lanjut harus di slot valid (Slot 1)")
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_cancel:
		fails.append("panah bawah di pop-up harus melewati slot nonaktif ke Batal")
	home._input(_press("ui_up"))
	if get_viewport().gui_get_focus_owner() != pick1:
		fails.append("panah atas di pop-up harus balik ke slot enabled terakhir (Slot 1)")
	# Esc menutup pop-up tanpa memuat apa pun, fokus balik ke Lanjut
	home._input(_press("cancel_fishing"))
	if home._slot_picker.visible:
		fails.append("[Esc] harus menutup pop-up pilih slot")
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("fokus harus balik ke Lanjut setelah pop-up ditutup")
	if GameManager.coins != 777:
		fails.append("menutup pop-up tidak boleh mengubah state")

	# Lanjut: pilih slot 2 (koin 321) lewat pop-up -> state termuat, slot aktif 2
	SaveManager.new_game(2)
	GameManager.coins = 321
	SaveManager.save_game(false)
	SaveManager.set_active_slot(1)
	home._refresh_save_info()
	(home._buttons["Lanjut"] as Button).pressed.emit()
	home._slot_picker_buttons[1].pressed.emit()
	if home._slot_picker.visible:
		fails.append("memilih slot Lanjut harus menutup pop-up")
	if GameManager.coins != 321:
		fails.append("Lanjut slot 2 harus memuat koin 321, dapat %d" % GameManager.coins)
	if SaveManager.active_slot != 2:
		fails.append("Lanjut slot 2 harus mengaktifkan slot 2, dapat %d" % SaveManager.active_slot)

	# navigasi keyboard Home: 5 tombol menu (satu langkah, lewati disabled, clamp di ujung),
	# Enter menjalankan tombol
	home._focus_default()
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("fokus awal Home harus di tombol Lanjut saat ada save")
	home._input(_press("ui_left"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("panah kiri di tombol pertama Home harus clamp")
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Mulai Baru"]:
		fails.append("panah bawah di Home harus pindah ke Mulai Baru")
	home._input(_press("ui_left"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("panah kiri di Home harus pindah ke tombol sebelumnya")
	home._input(_press("ui_right"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Mulai Baru"]:
		fails.append("panah kanan di Home harus pindah ke tombol berikutnya")
	home._input(_press("ui_up"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("panah atas di Home harus balik ke Lanjut")
	home._input(_press("ui_up"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Lanjut"]:
		fails.append("panah atas di tombol pertama Home harus clamp")
	for i in 10:
		home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Keluar"]:
		fails.append("panah bawah berulang di Home harus clamp di Keluar")
	for i in 10:
		home._input(_press("ui_right"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Keluar"]:
		fails.append("panah kanan berulang di Home harus clamp di Keluar")
	# Lanjut disabled (belum ada save): navigasi melewatinya
	home._buttons["Lanjut"].disabled = true
	home._focus_default()
	if get_viewport().gui_get_focus_owner() != home._buttons["Mulai Baru"]:
		fails.append("fokus awal Home harus melewati Lanjut yang disabled")
	home._input(_press("ui_up"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Mulai Baru"]:
		fails.append("panah atas di Home harus melewati Lanjut yang disabled")
	home._refresh_save_info()
	home._focus_default()
	home._input(_press("ui_down"))
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._buttons["Pengaturan"]:
		fails.append("fokus Home harus di Pengaturan sebelum tes Enter")
	var enter_probe := {"count": 0, "handled": false}
	var probe := func():
		enter_probe["count"] += 1
		enter_probe["handled"] = home.is_inside_tree() and home.get_viewport() != null and home.get_viewport().is_input_handled()
	(home._buttons["Pengaturan"] as Button).pressed.connect(probe)
	home._input(_press("ui_accept"))
	(home._buttons["Pengaturan"] as Button).pressed.disconnect(probe)
	if MenuUI.view != MenuUI.VIEW_SETTINGS:
		fails.append("Enter di Home harus menjalankan tombol Pengaturan")
	if int(enter_probe["count"]) != 1:
		fails.append("Enter di Home harus memicu aksi tombol tepat sekali, dapat %d" % int(enter_probe["count"]))
	if not bool(enter_probe["handled"]):
		fails.append("event Enter harus ditandai handled sebelum aksi tombol dijalankan (agar Lanjut ganti scene tidak error)")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open():
		fails.append("Esc harus menutup Pengaturan dari Home")
	if get_viewport().gui_get_focus_owner() != home._buttons["Pengaturan"]:
		fails.append("fokus Home harus balik ke Pengaturan setelah menutup Pengaturan")
	# Enter tanpa fokus memfokuskan + menjalankan tombol default
	home._focus_default()
	home._buttons["Lanjut"].disabled = true
	home._buttons["Mulai Baru"].disabled = true
	get_viewport().gui_release_focus()
	var focus_probe := {"focused": false}
	var on_focus := func(): focus_probe["focused"] = true
	(home._buttons["Pengaturan"] as Button).focus_entered.connect(on_focus)
	home._input(_press("ui_accept"))
	(home._buttons["Pengaturan"] as Button).focus_entered.disconnect(on_focus)
	if MenuUI.view != MenuUI.VIEW_SETTINGS:
		fails.append("Enter di Home tanpa fokus harus menjalankan tombol default")
	if not bool(focus_probe["focused"]):
		fails.append("Enter tanpa fokus harus memfokuskan tombol default dulu")
	# Panel Pengaturan langsung memfokuskan slider Musik (fokus pindah dari tombol)
	if get_viewport().gui_get_focus_owner() != MenuUI._music_slider:
		fails.append("membuka Pengaturan harus memfokuskan slider Musik")
	MenuUI._input(_press("cancel_fishing"))
	home._buttons["Mulai Baru"].disabled = false
	home._refresh_save_info()

	# [Esc] di Home tidak boleh membuka menu jeda
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or get_tree().paused:
		fails.append("[Esc] di Home tidak boleh membuka menu jeda")

	# Pengaturan & Bantuan dari Home: buka lewat MenuUI, Esc menutup tanpa pause
	(home._buttons["Pengaturan"] as Button).pressed.emit()
	if MenuUI.view != MenuUI.VIEW_SETTINGS:
		fails.append("tombol Pengaturan Home harus membuka panel pengaturan")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_NONE:
		fails.append("[Esc] di pengaturan Home harus menutup panel")
	if get_viewport().gui_get_focus_owner() != home._buttons["Pengaturan"]:
		fails.append("fokus Home harus balik ke Pengaturan setelah panel Pengaturan ditutup")
	(home._buttons["Bantuan"] as Button).pressed.emit()
	if MenuUI.view != MenuUI.VIEW_HELP:
		fails.append("tombol Bantuan Home harus membuka panel bantuan")
	if MenuUI.help_tab() != MenuUI.HELP_TAB_BASICS or MenuUI._tutorial_demo == null:
		fails.append("Bantuan dari Home harus membuka tab Dasar")
	if MenuUI._help_tabs.get_child_count() != MenuUI.tutorial_tabs().size() + 1:
		fails.append("Bantuan dari Home harus menampilkan semua tab tutorial + Kontrol")
	if MenuUI._tutorial_demo != null and not MenuUI._tutorial_demo.is_running():
		fails.append("animasi tutorial dari Home harus langsung berjalan")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.view != MenuUI.VIEW_NONE or get_tree().paused:
		fails.append("[Esc] di bantuan Home harus menutup panel tanpa pause")
	if get_viewport().gui_get_focus_owner() != home._buttons["Bantuan"]:
		fails.append("fokus Home harus balik ke Bantuan setelah panel Bantuan ditutup")
	for tab_v in MenuUI.tutorial_tabs():
		var hd: TutorialDemoBase = MenuUI.tutorial_demo(str(tab_v))
		if hd != null and hd.is_running():
			fails.append("animasi tutorial '%s' harus berhenti setelah Bantuan Home ditutup" % str(tab_v))

	# navigasi keyboard tidak boleh menyisakan hover tombol lama (mis. Lanjut tetap
	# ter-highlight saat fokus pindah). Hover = normal sampai mouse benar-benar bergerak.
	var lanjut_btn := home._buttons["Lanjut"] as Button
	if not home._hover_suppressed:
		fails.append("navigasi keyboard Home harus menyembunyikan hover mouse")
	if lanjut_btn.get_theme_stylebox("hover") != lanjut_btn.get_theme_stylebox("normal"):
		fails.append("style hover Lanjut harus sama dengan normal saat navigasi keyboard")
	home._input(InputEventMouseMotion.new())
	if home._hover_suppressed:
		fails.append("gerakan mouse harus mengaktifkan hover Home lagi")
	if lanjut_btn.get_theme_stylebox("hover") == lanjut_btn.get_theme_stylebox("normal"):
		fails.append("style hover Lanjut harus kembali setelah mouse bergerak")

	# Mulai Baru -> pop-up semua slot aktif; pilih slot kosong (3) langsung mulai tanpa konfirmasi
	GameManager.coins = 111
	(home._buttons["Mulai Baru"] as Button).pressed.emit()
	if not home._slot_picker.visible:
		fails.append("Mulai Baru harus membuka pop-up pilih slot")
	if not home._slot_picker_title.text.contains("Mulai Baru"):
		fails.append("judul pop-up mode Mulai Baru harus memuat 'Mulai Baru', dapat '%s'" % home._slot_picker_title.text)
	if not home._picker_subtitle.text.contains("game baru"):
		fails.append("subjudul pop-up Mulai Baru harus menyebut game baru, dapat '%s'" % home._picker_subtitle.text)
	for i in 3:
		if home._slot_picker_buttons[i].disabled:
			fails.append("semua slot harus aktif di pop-up Mulai Baru (slot %d)" % (i + 1))
	if not home._slot_row_text(2).contains("Kosong"):
		fails.append("slot 3 kosong harus bertulis 'Kosong', dapat '%s'" % home._slot_row_text(2))
	if not home._slot_row_text(0).contains("777") or not home._slot_row_text(1).contains("321"):
		fails.append("pop-up Mulai Baru harus menampilkan koin slot berisi")
	if home._slot_picker_buttons[2].disabled:
		fails.append("slot kosong harus tetap bisa dipilih di mode Mulai Baru")
	if home._slot_deletes[2].visible:
		fails.append("slot kosong tidak boleh punya ikon hapus walau mode Mulai Baru")
	home._slot_picker_buttons[2].pressed.emit()
	if home._slot_picker.visible:
		fails.append("memilih slot di Mulai Baru harus menutup pop-up")
	if home._confirm_dialog.visible:
		fails.append("Mulai Baru di slot kosong tidak perlu dialog konfirmasi")
	if GameManager.coins != GameManager.START_COINS:
		fails.append("Mulai Baru harus reset koin ke %d, dapat %d" % [GameManager.START_COINS, GameManager.coins])
	if SaveManager.active_slot != 3:
		fails.append("Mulai Baru slot 3 harus mengaktifkan slot 3, dapat %d" % SaveManager.active_slot)
	if not bool(SaveManager.slot_summary(3).get("valid", false)):
		fails.append("Mulai Baru harus menulis slot 3 yang valid")
	if int(SaveManager.slot_summary(3).get("coins", -1)) != GameManager.START_COINS:
		fails.append("slot 3 harus berisi start kit")
	if int(SaveManager.slot_summary(1).get("coins", -1)) != 777 or int(SaveManager.slot_summary(2).get("coins", -1)) != 321:
		fails.append("Mulai Baru di slot 3 tidak boleh menimpa slot 1/2")
	if SaveManager.last_slot() != 3:
		fails.append("profile harus mengingat slot terakhir (3), dapat %d" % SaveManager.last_slot())
	# siapkan slot 3 = 60 buat uji konfirmasi & Lanjut berikutnya
	GameManager.coins = 60
	SaveManager.save_game(false)
	home._refresh_save_info()
	if (home._buttons["Lanjut"] as Button).disabled:
		fails.append("Lanjut harus aktif setelah ada save")

	# Mulai Baru -> pilih slot 2 (berisi 321): minta konfirmasi dulu; batal tidak menimpa
	GameManager.coins = 999
	(home._buttons["Mulai Baru"] as Button).pressed.emit()
	home._slot_picker_buttons[1].pressed.emit()
	if home._slot_picker.visible:
		fails.append("memilih slot berisi harus menutup pop-up sebelum konfirmasi")
	if not home._confirm_dialog.visible:
		fails.append("Mulai Baru di slot berisi harus minta konfirmasi")
	if GameManager.coins != 999:
		fails.append("Mulai Baru tidak boleh reset sebelum konfirmasi")
	if not home._confirm_dialog.dialog_text.contains("Slot 2") or not home._confirm_dialog.dialog_text.contains("321"):
		fails.append("dialog konfirmasi harus menyebut Slot 2 & koin 321, dapat '%s'" % home._confirm_dialog.dialog_text)
	home._confirm_dialog.hide()
	if get_viewport().gui_get_focus_owner() != home._buttons["Mulai Baru"]:
		fails.append("fokus Home harus balik ke Mulai Baru setelah dialog dibatalkan")
	if int(SaveManager.slot_summary(2).get("coins", -1)) != 321:
		fails.append("batal konfirmasi tidak boleh menimpa slot 2")
	(home._buttons["Mulai Baru"] as Button).pressed.emit()
	home._slot_picker_buttons[1].pressed.emit()
	home._on_new_game_confirmed()
	home._confirm_dialog.hide()
	if GameManager.coins != GameManager.START_COINS:
		fails.append("Mulai Baru (konfirmasi) harus reset koin ke %d, dapat %d" % [GameManager.START_COINS, GameManager.coins])
	if SaveManager.active_slot != 2:
		fails.append("Mulai Baru (konfirmasi) harus mengaktifkan slot 2, dapat %d" % SaveManager.active_slot)
	if int(SaveManager.slot_summary(2).get("coins", -1)) != GameManager.START_COINS:
		fails.append("Mulai Baru (konfirmasi) harus menulis ulang slot 2")
	if int(SaveManager.slot_summary(1).get("coins", -1)) != 777 or int(SaveManager.slot_summary(3).get("coins", -1)) != 60:
		fails.append("Mulai Baru di slot 2 tidak boleh menimpa slot 1/3")

	# Lanjut lewat keyboard: fokus default pop-up = slot terakhir dipakai (slot 2),
	# panah bawah ke slot 3, Enter memuat slot 3
	(home._buttons["Lanjut"] as Button).pressed.emit()
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[1]:
		fails.append("fokus awal pop-up Lanjut harus di slot terakhir dipakai (Slot 2)")
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[2]:
		fails.append("panah bawah di pop-up harus pindah ke Slot 3")
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_cancel:
		fails.append("panah bawah di slot terakhir pop-up harus pindah ke Batal")
	home._input(_press("ui_down"))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_cancel:
		fails.append("panah bawah di Batal harus clamp")
	home._input(_press("ui_up"))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[2]:
		fails.append("panah atas dari Batal harus balik ke Slot 3")
	home._input(_press("ui_accept"))
	if home._slot_picker.visible:
		fails.append("Enter di slot pop-up harus menutup pop-up")
	if GameManager.coins != 60:
		fails.append("Lanjut slot 3 harus memuat koin 60, dapat %d" % GameManager.coins)
	if SaveManager.active_slot != 3:
		fails.append("Lanjut slot 3 harus mengaktifkan slot 3, dapat %d" % SaveManager.active_slot)

	# Keluar dari Home: simpan ke slot aktif (3), tidak benar-benar quit
	GameManager.coins = 654
	home.quit_game()
	var saved = _read_save()
	if typeof(saved) != TYPE_DICTIONARY or int(saved.get("coins", -1)) != 654:
		fails.append("Keluar dari Home harus menyimpan state terakhir (koin 654)")
	if int(SaveManager.slot_summary(1).get("coins", -1)) != 777 or int(SaveManager.slot_summary(2).get("coins", -1)) != GameManager.START_COINS:
		fails.append("Keluar dari Home tidak boleh menimpa slot lain")

	# --- Revisi 35: nama slot (bisa diganti), waktu main, ikon hapus ---
	if home._format_playtime(0) != "0 mnt" or home._format_playtime(45) != "45 dtk" \
			or home._format_playtime(600) != "10 mnt" or home._format_playtime(5400) != "1 jam 30 mnt":
		fails.append("format waktu main salah: '%s' '%s' '%s' '%s'" % [
			home._format_playtime(0), home._format_playtime(45), home._format_playtime(600), home._format_playtime(5400)])
	if home._slot_names[0].mouse_filter != Control.MOUSE_FILTER_STOP:
		fails.append("nama slot berisi harus bisa diklik (mouse_filter STOP)")
	# waktu main slot aktif ikut tersimpan + tampil di baris
	SaveManager.add_play_time(5400.0)
	SaveManager.save_game(false)
	if int(_read_slot(3).get("play_seconds", -1)) != 5400:
		fails.append("play_seconds slot aktif harus tersimpan 5400, dapat %s" % str(_read_slot(3).get("play_seconds")))
	if int(SaveManager.slot_summary(3).get("play_seconds", -1)) != 5400:
		fails.append("slot_summary harus mengembalikan play_seconds 5400")
	home._slot_picker.visible = true
	home._refresh_slot_picker()
	if not home._slot_row_text(2).contains("1 jam 30 mnt"):
		fails.append("baris slot 3 harus menampilkan waktu main '1 jam 30 mnt', dapat '%s'" % home._slot_row_text(2))
	# klik nama -> LineEdit muncul; Esc batal tanpa menyimpan, pop-up tetap terbuka
	home._slot_picker_buttons[0].grab_focus()
	var name_click := InputEventMouseButton.new()
	name_click.button_index = MOUSE_BUTTON_LEFT
	name_click.pressed = true
	home._on_slot_name_gui_input(name_click, 0)
	if home._slot_rename_index != 0 or not home._slot_name_edits[0].visible or home._slot_names[0].visible:
		fails.append("klik nama slot harus memunculkan input nama (label disembunyikan)")
	home._slot_name_edits[0].text = "Batal Simpan"
	home._input(_press("cancel_fishing"))
	if home._slot_rename_index != -1 or home._slot_name_edits[0].visible or not home._slot_names[0].visible:
		fails.append("[Esc] saat ganti nama harus membatalkan edit")
	if not home._slot_picker.visible:
		fails.append("[Esc] saat ganti nama tidak boleh menutup pop-up")
	if str(SaveManager.slot_summary(1).get("name", "x")) != "":
		fails.append("batal ganti nama tidak boleh menyimpan apa pun")
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[0]:
		fails.append("fokus harus balik ke baris slot setelah batal ganti nama")
	# [R] di baris valid membuka input nama; Enter (text_submitted) menyimpan
	home._input(_press_key(KEY_R))
	if home._slot_rename_index != 0 or not home._slot_name_edits[0].visible:
		fails.append("[R] di baris slot valid harus membuka input nama")
	if home._slot_name_edits[0].text != "" or home._slot_name_edits[0].placeholder_text != "Slot 1":
		fails.append("input nama slot 1 harus kosong + placeholder 'Slot 1', dapat '%s' / '%s'" % [
			home._slot_name_edits[0].text, home._slot_name_edits[0].placeholder_text])
	home._slot_name_edits[0].text = "Mancing Santai"
	home._slot_name_edits[0].text_submitted.emit("Mancing Santai")
	if home._slot_rename_index != -1 or home._slot_name_edits[0].visible or not home._slot_names[0].visible:
		fails.append("Enter di input nama harus menutup mode ganti nama")
	if home._slot_names[0].text != "Mancing Santai":
		fails.append("nama slot 1 harus 'Mancing Santai', dapat '%s'" % home._slot_names[0].text)
	if str(_read_slot(1).get("slot_name", "")) != "Mancing Santai":
		fails.append("slot_name slot 1 harus tersimpan di JSON, dapat '%s'" % str(_read_slot(1).get("slot_name", "")))
	if int(_read_slot(1).get("coins", -1)) != 777:
		fails.append("ganti nama slot non-aktif tidak boleh mengubah koin slot 1")
	if not home._slot_row_text(0).contains("Mancing Santai"):
		fails.append("baris slot harus memakai nama kustom, dapat '%s'" % home._slot_row_text(0))
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[0]:
		fails.append("fokus harus balik ke baris slot setelah simpan nama")
	# ganti nama slot aktif (3) -> info Home ikut memakai nama kustom, koin utuh
	if not SaveManager.rename_slot(3, "Slot Utama"):
		fails.append("rename_slot(3) harus berhasil")
	home._refresh_save_info()
	home._refresh_slot_picker()
	if not home._save_info.text.contains("Slot Utama") or not home._save_info.text.contains("654"):
		fails.append("info Home harus memakai nama kustom slot aktif, dapat '%s'" % home._save_info.text)
	if str(_read_slot(3).get("slot_name", "")) != "Slot Utama" or int(_read_slot(3).get("coins", -1)) != 654:
		fails.append("ganti nama slot aktif harus tersimpan tanpa mengubah koin")
	if home._slot_names[2].text != "Slot Utama":
		fails.append("baris slot 3 harus menampilkan nama 'Slot Utama', dapat '%s'" % home._slot_names[2].text)
	# nama dipotong 16 karakter, nama kosong = kembali ke "Slot N"
	if not SaveManager.rename_slot(1, "  12345678901234567890  ") or str(_read_slot(1).get("slot_name", "")) != "1234567890123456":
		fails.append("nama slot harus dirapikan + dipotong 16 karakter, dapat '%s'" % str(_read_slot(1).get("slot_name", "")))
	SaveManager.rename_slot(1, "")
	home._refresh_slot_picker()
	if home._slot_names[0].text != "Slot 1" or str(_read_slot(1).get("slot_name", "x")) != "":
		fails.append("nama kosong harus kembali ke 'Slot 1', dapat '%s' / '%s'" % [home._slot_names[0].text, str(_read_slot(1).get("slot_name", "x"))])
	# ikon hapus: konfirmasi dulu; batal = file utuh
	home._slot_deletes[1].pressed.emit()
	if not home._confirm_dialog.visible:
		fails.append("ikon hapus harus membuka dialog konfirmasi")
	if home._confirm_dialog.title != "Hapus Slot 2" or home._confirm_dialog.ok_button_text != "Hapus":
		fails.append("dialog hapus harus berjudul 'Hapus Slot 2' + tombol 'Hapus', dapat '%s' / '%s'" % [
			home._confirm_dialog.title, home._confirm_dialog.ok_button_text])
	if not home._confirm_dialog.dialog_text.contains("Slot 2"):
		fails.append("dialog hapus harus menyebut slot 2, dapat '%s'" % home._confirm_dialog.dialog_text)
	if home._pending_delete_slot != 2:
		fails.append("pending delete harus slot 2, dapat %d" % home._pending_delete_slot)
	home._on_new_game_canceled()
	home._confirm_dialog.hide()
	if not SaveManager.slot_exists(2) or int(SaveManager.slot_summary(2).get("coins", -1)) != GameManager.START_COINS:
		fails.append("batal hapus tidak boleh menghapus slot 2")
	if not home._slot_picker.visible:
		fails.append("batal hapus harus membiarkan pop-up slot tetap terbuka")
	if get_viewport().gui_get_focus_owner() != home._slot_picker_buttons[1]:
		fails.append("fokus harus balik ke baris slot 2 setelah batal hapus")
	# OK -> file slot 2 hilang, baris jadi "Kosong", slot lain & slot aktif tidak tersentuh
	home._slot_deletes[1].pressed.emit()
	home._on_confirm_dialog_confirmed()
	home._confirm_dialog.hide()
	if SaveManager.slot_exists(2):
		fails.append("OK di dialog hapus harus menghapus file slot 2")
	if int(SaveManager.slot_summary(1).get("coins", -1)) != 777 or int(SaveManager.slot_summary(3).get("coins", -1)) != 654:
		fails.append("hapus slot 2 tidak boleh menyentuh slot 1/3")
	if SaveManager.active_slot != 3:
		fails.append("hapus slot lain tidak boleh mengubah slot aktif, dapat %d" % SaveManager.active_slot)
	if not home._slot_row_text(1).contains("Kosong") or home._slot_deletes[1].visible:
		fails.append("baris slot 2 harus jadi 'Kosong' + ikon hapus hilang, dapat '%s'" % home._slot_row_text(1))
	if home._slot_names[1].mouse_filter != Control.MOUSE_FILTER_IGNORE:
		fails.append("nama slot kosong tidak boleh bisa diklik untuk rename")
	if not home._slot_picker_buttons[1].disabled:
		fails.append("slot 2 yang dihapus harus nonaktif di pop-up Lanjut")
	home._slot_deletes[1].pressed.emit()
	if home._confirm_dialog.visible:
		fails.append("tombol hapus di slot kosong tidak boleh membuka dialog")
	# hapus slot aktif (3): slot aktif dinonaktifkan, save berikutnya ditolak, tidak ada tulisan balik
	home._slot_deletes[2].pressed.emit()
	home._on_confirm_dialog_confirmed()
	home._confirm_dialog.hide()
	if SaveManager.slot_exists(3) or SaveManager.active_slot != 0:
		fails.append("hapus slot aktif harus menghapus file + menonaktifkan slot aktif, dapat %d" % SaveManager.active_slot)
	if SaveManager.save_game(false) or SaveManager.slot_exists(3):
		fails.append("save setelah slot aktif dihapus tidak boleh menulis ulang file slot 3")
	if (home._buttons["Lanjut"] as Button).disabled or not home._save_info.text.contains("Slot 1"):
		fails.append("setelah slot aktif dihapus, Home harus jatuh ke slot valid lain (Slot 1), dapat '%s'" % home._save_info.text)
	home._slot_picker.visible = false

	# HUD & flag pulih saat Home ditutup
	home.free()
	if not GameUI.hud.visible:
		fails.append("HUD harus pulih setelah Home ditutup")
	if MenuUI.home_mode:
		fails.append("MenuUI.home_mode harus false setelah Home ditutup")

	# Home versi asli: background map terpasang, Player dibuang, kamera di dalam map,
	# diorama HomePlayback (4 aktor dekorasi dari sprite Player, tanpa efek ke state game)
	var home_bg = packed.instantiate()
	home_bg.change_scene_allowed = false
	home_bg.quit_allowed = false
	add_child(home_bg)
	var home_actors_ref: Array = []
	if home_bg._world == null:
		fails.append("Home harus memasang background map")
	else:
		if home_bg._world.get_node_or_null("Player") != null:
			fails.append("Player harus dibuang dari background Home")
		if home_bg._world.find_children("*", "Camera2D", true, false).size() > 0:
			fails.append("background Home tidak boleh punya Camera2D selain HomeCamera")
		if home_bg._camera == null:
			fails.append("Home harus punya HomeCamera")
		else:
			if home_bg._camera.bounds.size.x <= 0.0 or home_bg._camera.bounds.size.y <= 0.0:
				fails.append("HomeCamera harus dapat bounds dari map")
			elif not home_bg._camera.bounds.has_point(home_bg._camera.position):
				fails.append("HomeCamera harus mulai di dalam bounds map (%s)" % str(home_bg._camera.position))
			if home_bg._camera.get_parent() != home_bg:
				fails.append("HomeCamera harus anak langsung HomeScreen")
			if home_bg.get_viewport().get_camera_2d() != home_bg._camera:
				fails.append("kamera aktif di Home harus HomeCamera")
		var pb = home_bg._playback
		if pb == null:
			fails.append("Home harus memasang HomePlayback")
		else:
			pb.set_process(false)
			home_actors_ref = pb.actors.duplicate()
			if pb.actors.size() != 4:
				fails.append("HomePlayback harus punya 4 aktor, dapat %d" % pb.actors.size())
			if pb.fishers.size() != 2 or pb.walker == null or pb.idler == null:
				fails.append("HomePlayback harus punya 1 walker, 2 fisher, 1 idler")
			# Semua titik & jalur walker/idler harus di darat & tidak menembus collision
			# map (pohon/pagar/bangunan); pelampung harus jatuh di air
			var land_points: Array = [pb.WALKER_START, pb.IDLER_HOME, pb.IDLER_SPOT]
			var route_points: Array = [pb.WALKER_START]
			for p in pb.WALKER_PRELUDE:
				land_points.append(p)
				route_points.append(p)
			for entry in pb.WALKER_ROUTE:
				land_points.append(entry["pos"])
				route_points.append(entry["pos"])
			for spot in pb.FISHER_SPOTS:
				land_points.append(spot["pos"])
			for p in land_points:
				if _home_pos_blocked(home_bg._world, p):
					fails.append("titik aktor Home kena air/collision map: %s" % str(p))
			var closure_index: int = 1 + pb.WALKER_PRELUDE.size()
			for i in route_points.size():
				var a_pt: Vector2 = route_points[i]
				var b_pt: Vector2 = route_points[i + 1] if i + 1 < route_points.size() else route_points[closure_index]
				var seg_steps := int(ceil(a_pt.distance_to(b_pt) / 4.0))
				for s in range(seg_steps + 1):
					var sample: Vector2 = a_pt.lerp(b_pt, float(s) / maxf(float(seg_steps), 1.0))
					if _home_pos_blocked(home_bg._world, sample):
						fails.append("jalur walker Home menembus air/pohon/bangunan: %s -> %s" % [str(a_pt), str(b_pt)])
						break
			var idler_steps := int(ceil(pb.IDLER_HOME.distance_to(pb.IDLER_SPOT) / 4.0))
			for s in range(idler_steps + 1):
				var sample: Vector2 = pb.IDLER_HOME.lerp(pb.IDLER_SPOT, float(s) / maxf(float(idler_steps), 1.0))
				if _home_pos_blocked(home_bg._world, sample):
					fails.append("jalur idler Home menembus air/collision map")
					break
			var cast_checks: Array = []
			for entry in pb.WALKER_ROUTE:
				if str(entry.get("act", "")) == "fish":
					cast_checks.append(entry["pos"] + (entry["face"] as Vector2) * 30.0)
			for spot in pb.FISHER_SPOTS:
				cast_checks.append(spot["pos"] + (spot["face"] as Vector2) * 30.0)
			for p in cast_checks:
				if not home_bg._world.is_water_at(p):
					fails.append("pelampung aktor Home harus jatuh di air: %s" % str(p))
			# Aktor cuma visual: tanpa script Player/FishingMachine, kamera, fisika, grup player, tint
			var player_script := load("res://Scripts/Player/Player.gd")
			var fishing_script := load("res://Scripts/Fishing/FishingMachine.gd")
			for actor in pb.actors:
				if actor.is_in_group("player"):
					fails.append("aktor Home tidak boleh masuk grup player")
				if actor is CharacterBody2D:
					fails.append("aktor Home tidak boleh CharacterBody2D (Player asli)")
				if actor.get_script() == player_script or actor.get_script() == fishing_script:
					fails.append("aktor Home tidak boleh memakai script Player/FishingMachine")
				if actor.get_node_or_null("Camera2D") != null or actor.get_node_or_null("FishingMachine") != null:
					fails.append("aktor Home tidak boleh punya Camera2D/FishingMachine")
				if not actor.find_children("*", "Camera2D", true, false).is_empty():
					fails.append("aktor Home tidak boleh punya Camera2D")
				if not actor.find_children("*", "CollisionObject2D", true, false).is_empty():
					fails.append("aktor Home tidak boleh punya fisika (CollisionObject2D)")
				var spr := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
				if spr == null or spr.sprite_frames == null:
					fails.append("aktor Home harus punya AnimatedSprite2D + SpriteFrames")
				elif not spr.sprite_frames.has_animation("fishing_right") or not spr.sprite_frames.has_animation("walk_left"):
					fails.append("aktor Home harus memakai animasi asli Player")
				if actor.modulate != Color.WHITE:
					fails.append("aktor Home harus tanpa tint (modulate putih)")
			# Simulasi playback 90 dtk: aktivitas jalan/mancing/mondar-mandir berjalan,
			# tanpa menyentuh state game, tanpa UI, tanpa SFX, tanpa menembus air/pohon/bangunan, kamera diam.
			var coins_before := GameManager.coins
			var bag_before := str(GameManager.bag)
			var bait_before := GameManager.active_bait
			var fishing_before := GameManager.fishing_active
			var ui_before := GameManager.ui_open
			var map_before := GameManager.current_map_id
			var sfx_before := SFX.last_played
			var cam_before: Vector2 = home_bg._camera.position
			var walker_start: Vector2 = pb.walker.position
			var seen_walker_moved := false
			var seen_walker_fish := false
			var seen_walker_nibble := false
			var seen_walker_shop := false
			var seen_walker_north_pond := false
			var seen_fisher_nibble := [false, false]
			var seen_bobber := false
			var seen_idler_moved := false
			var seen_blocked := false
			var seen_ui := false
			var dt := 1.0 / 30.0
			for step in range(int(90.0 / dt)):
				pb.advance(dt)
				for actor in pb.actors:
					if _home_pos_blocked(home_bg._world, actor.position):
						seen_blocked = true
				if pb.walker.position.distance_to(walker_start) > 8.0:
					seen_walker_moved = true
				if pb.walker.position.distance_to(Vector2(248, 168)) < 4.0:
					seen_walker_shop = true
				if pb.walker.position.distance_to(Vector2(472, 152)) < 4.0:
					seen_walker_north_pond = true
				if pb.walker.mode == pb.walker.Mode.FISH:
					seen_walker_fish = true
					if pb.walker.fish_phase == pb.walker.FishPhase.NIBBLE:
						seen_walker_nibble = true
				for fi in pb.fishers.size():
					var fisher = pb.fishers[fi]
					if fisher.mode == fisher.Mode.FISH and fisher.fish_phase == fisher.FishPhase.NIBBLE:
						seen_fisher_nibble[fi] = true
					if fisher.bobber_local() != Vector2.ZERO:
						seen_bobber = true
				if pb.idler.position.distance_to(pb.IDLER_HOME) > 8.0:
					seen_idler_moved = true
				if GameManager.ui_open or GameUI.hud.visible or GameUI.minigame.visible \
						or GameUI.shop_visible() or GameUI.bag.visible:
					seen_ui = true
			if not seen_walker_moved:
				fails.append("walker Home harus berjalan")
			if not seen_walker_shop:
				fails.append("walker Home harus mampir ke depan toko")
			if not seen_walker_fish or not seen_walker_nibble:
				fails.append("walker Home harus mancing sampai tanda !")
			if not seen_walker_north_pond:
				fails.append("walker Home harus sampai bibir utara kolam kiri")
			if not seen_fisher_nibble[0] or not seen_fisher_nibble[1]:
				fails.append("2 pemancing diam Home harus mancing di kolam kiri")
			if not seen_bobber:
				fails.append("aktor mancing Home harus menampilkan pelampung")
			if not seen_idler_moved:
				fails.append("idler Home harus mondar-mandir di depan toko")
			if seen_blocked:
				fails.append("aktor Home tidak boleh masuk ke air/menembus pohon atau bangunan")
			if seen_ui:
				fails.append("playback Home tidak boleh menampilkan HUD/UI apa pun")
			if home_bg._camera.position != cam_before:
				fails.append("HomeCamera tidak boleh ikut bergerak karena aktor")
			if GameManager.coins != coins_before:
				fails.append("playback Home tidak boleh mengubah koin")
			if str(GameManager.bag) != bag_before:
				fails.append("playback Home tidak boleh mengubah tas")
			if GameManager.active_bait != bait_before:
				fails.append("playback Home tidak boleh mengubah umpan aktif")
			if GameManager.fishing_active != fishing_before:
				fails.append("playback Home tidak boleh mengubah fishing_active")
			if GameManager.ui_open != ui_before:
				fails.append("playback Home tidak boleh mengubah ui_open")
			if GameManager.current_map_id != map_before:
				fails.append("playback Home tidak boleh mengubah current_map_id")
			if SFX.last_played != sfx_before:
				fails.append("playback Home harus senyap (SFX tidak boleh berbunyi)")
			# stop() menghentikan tick aktor
			pb.stop()
			var stop_positions: Array = []
			for actor in pb.actors:
				stop_positions.append(actor.position)
			pb.advance(1.0)
			for i in pb.actors.size():
				if pb.actors[i].position != stop_positions[i]:
					fails.append("HomePlayback.stop() harus menghentikan gerak aktor")
					break
	home_bg.free()
	for actor in home_actors_ref:
		if is_instance_valid(actor):
			fails.append("aktor Home harus ikut terhapus saat Home ditutup")
			break
	if not GameUI.hud.visible or MenuUI.home_mode:
		fails.append("Home background harus memulihkan HUD & home_mode saat ditutup")

	# bersihkan state
	_clear_test_save()
	SaveManager.set_active_slot(0)
	SaveManager.reset_to_new_game()

## True kalau titik kena air, tile collision (Ground/Decor/Decor2), atau StaticBody2D map.
func _home_pos_blocked(world: Node2D, pos: Vector2) -> bool:
	if world.is_water_at(pos):
		return true
	for layer in world.find_children("*", "TileMapLayer", true, false):
		var l: TileMapLayer = layer as TileMapLayer
		var cell: Vector2i = l.local_to_map(l.to_local(pos))
		var td: TileData = l.get_cell_tile_data(cell)
		if td != null and td.get_collision_polygons_count(0) > 0:
			return true
	for body in world.find_children("*", "StaticBody2D", true, false):
		var sb: StaticBody2D = body as StaticBody2D
		for cs in sb.get_children():
			if not (cs is CollisionShape2D):
				continue
			var c2: CollisionShape2D = cs as CollisionShape2D
			var gpos: Vector2 = sb.global_position + c2.position
			var shape: Shape2D = c2.shape
			if shape is RectangleShape2D:
				var r: RectangleShape2D = shape as RectangleShape2D
				if Rect2(gpos - r.size * 0.5, r.size).has_point(pos):
					return true
			elif shape is CircleShape2D:
				if pos.distance_to(gpos) <= (shape as CircleShape2D).radius:
					return true
	return false

func _test_footsteps(fails: Array[String]) -> void:
	var mon = SFX.get_node_or_null("FootstepMonitor")
	if mon == null:
		fails.append("FootstepMonitor node hilang dari SFX")
		return
	# sprite palsu: animasi walk_left (4 frame), walk_front (2 frame), fishing_left (1 frame)
	var frames := SpriteFrames.new()
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	for a in ["walk_left", "walk_front", "fishing_left"]:
		frames.add_animation(a)
		frames.set_animation_speed(a, 5.0)
		frames.set_animation_loop(a, true)
	for i in 4:
		frames.add_frame("walk_left", tex, 1.0)
	for i in 2:
		frames.add_frame("walk_front", tex, 1.0)
	frames.add_frame("fishing_left", tex, 1.0)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames

	var prev_processing: bool = mon.is_processing()
	mon.set_process(false)
	mon._sprite = spr
	mon._last_step_ms = -1000000
	spr.play("walk_left")
	spr.frame = 1
	SFX.last_played = "bite"
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("frame non-tapakan walk_left (1) tidak boleh memicu langkah")
	mon._last_step_ms = -1000000
	spr.frame = 2
	mon.poll()
	if SFX.last_played != "step":
		fails.append("walk_left frame 2 harus memicu SFX step, dapat '%s'" % SFX.last_played)
	var step_player: AudioStreamPlayer = SFX._players["step"]
	if step_player.pitch_scale < mon.PITCH_MIN - 0.001 or step_player.pitch_scale > mon.PITCH_MAX + 0.001:
		fails.append("pitch langkah harus dalam range %.2f..%.2f, dapat %.3f" % [mon.PITCH_MIN, mon.PITCH_MAX, step_player.pitch_scale])
	SFX.last_played = "bite"
	spr.frame = 3
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("walk_left frame 3 tidak boleh memicu langkah")
	# sprite berhenti (idle) = tidak bunyi
	spr.stop()
	SFX.last_played = "bite"
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("sprite berhenti tidak boleh memicu langkah")
	# walk_front: frame 0 saja (2 frame @5fps -> 1 langkah per 0,4 dtk)
	spr.play("walk_front")
	spr.frame = 0
	mon._last_step_ms = -1000000
	mon.poll()
	if SFX.last_played != "step":
		fails.append("walk_front frame 0 harus memicu SFX step")
	SFX.last_played = "bite"
	spr.frame = 1
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("walk_front frame 1 tidak boleh memicu langkah (frame 0 saja)")
	# animasi mancing tidak boleh memicu langkah
	spr.stop()
	mon.poll()
	spr.play("fishing_left")
	spr.frame = 0
	mon._last_step_ms = -1000000
	SFX.last_played = "bite"
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("animasi fishing_* tidak boleh memicu langkah")
	# min gap 150 ms menahan langkah dobel (belok arah / reset animasi)
	spr.stop()
	mon.poll()
	spr.play("walk_left")
	spr.frame = 0
	mon._last_step_ms = Time.get_ticks_msec()
	SFX.last_played = "bite"
	mon.poll()
	if SFX.last_played != "bite":
		fails.append("min gap 150 ms harus menahan langkah dobel")
	mon._sprite = null
	mon.set_process(prev_processing)
	spr.free()

func _test_fishing_machine(fails: Array[String]) -> void:
	var fs := load("res://Scripts/Fishing/FishingMachine.gd")
	var m = fs.new()
	var ok_start: bool = m.start_fishing("map_1")
	if not ok_start or m.state != m.State.CAST_IDLE:
		fails.append("start_fishing harus CAST_IDLE")
	if SFX.last_played != "cast":
		fails.append("start_fishing harus memutar SFX cast, dapat '%s'" % SFX.last_played)
	if not GameManager.fishing_active:
		fails.append("start_fishing harus set fishing_active")
	if m._timer < m.CAST_WAIT_MIN or m._timer > m.CAST_WAIT_MAX:
		fails.append("tunggu gigitan harus %.1f-%.1f detik, dapat %.2f" % [m.CAST_WAIT_MIN, m.CAST_WAIT_MAX, m._timer])
	if not m.on_interact():
		fails.append("F saat CAST harus dikonsumsi")
	if m.state != m.State.CAST_IDLE:
		fails.append("F saat CAST tidak boleh hook manual")
	# Esc sebelum timer habis: batal tanpa memotong umpan
	m.cancel_fishing()
	if m.state != m.State.IDLE or GameManager.fishing_active:
		fails.append("cancel_fishing harus reset ke IDLE")
	# aktifkan umpan utk cek aturan konsumsi
	GameManager.add_item("bait_worm", 3)
	GameManager.toggle_bait("bait_worm")
	if GameManager.equipped_bait() != "bait_worm":
		fails.append("gagal mengaktifkan umpan utk tes")
	# batal saat CAST_IDLE: umpan tetap
	m.start_fishing("map_1")
	m.cancel_fishing()
	if _bait_qty("bait_worm") != 3:
		fails.append("cancel saat CAST_IDLE tidak boleh memotong umpan")
	# timer habis -> NIBBLE, belum potong umpan; F -> minigame + potong umpan
	if not m.start_fishing("map_1"):
		fails.append("start_fishing ke-2 gagal")
	m._timer = 0.0
	m._process(0.1)
	if m.state != m.State.NIBBLE_WARNING:
		fails.append("timer cast harus masuk NIBBLE_WARNING")
	if SFX.last_played != "bite":
		fails.append("ikan menggigit harus memutar SFX bite, dapat '%s'" % SFX.last_played)
	if _bait_qty("bait_worm") != 3:
		fails.append("umpan tidak boleh dipotong saat NIBBLE")
	if not m.on_interact():
		fails.append("F saat NIBBLE harus hook")
	if m.state != m.State.STRIKE_MINIGAME:
		fails.append("F saat NIBBLE harus masuk STRIKE_MINIGAME")
	if SFX.last_played != "reel":
		fails.append("hook harus memutar SFX reel, dapat '%s'" % SFX.last_played)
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
	# telat tekan F saat gigitan: ikan lepas + SFX escape, umpan tidak terpotong
	if not m.start_fishing("map_1"):
		fails.append("start_fishing ke-3 gagal")
	m._timer = 0.0
	m._process(0.1)
	if m.state != m.State.NIBBLE_WARNING:
		fails.append("timer cast ke-3 harus masuk NIBBLE_WARNING")
	m._timer = 0.0
	m._process(0.1)
	if m.state != m.State.IDLE:
		fails.append("telat tekan F harus kembali IDLE")
	if SFX.last_played != "escape":
		fails.append("ikan lepas karena telat F harus memutar SFX escape, dapat '%s'" % SFX.last_played)
	if _bait_qty("bait_worm") != 2:
		fails.append("ikan lepas saat gigitan tidak boleh memotong umpan")
	if GameUI.minigame.visible:
		fails.append("ikan lepas saat gigitan tidak boleh membuka minigame")
	# map terkunci tidak bisa dipakai mancing
	if m.start_fishing("map_3"):
		fails.append("start_fishing di map terkunci harus gagal")
		m.cancel_fishing()
	if m.state != m.State.IDLE:
		fails.append("start_fishing gagal harus tetap IDLE")
	# tanpa rod tidak bisa mancing (rod otomatis: tidak punya rod = tidak bisa)
	GameManager.remove_item("rod_basic", 1)
	if m.start_fishing("map_1"):
		fails.append("start_fishing tanpa rod harus gagal")
	GameManager.add_item("rod_basic", 1)
	m.free()

func _bait_qty(id: String) -> int:
	return GameManager.item_count(id)

func _run_interactive() -> void:
	var fails := _fails
	var tree := get_tree()
	var gui = tree.root.get_node_or_null("GameUI")
	if gui == null:
		fails.append("autoload GameUI hilang")
		_finish(fails)
		return
	for fn in ["shop_visible", "open_shop", "close_shop", "toggle_bag", "open_minigame", "cancel_minigame", "open_equip_wheel"]:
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
	for nm in ["hud", "bag", "wheel", "shop", "minigame", "catch_popup"]:
		var c = gui.get(nm)
		if c is Control and (c as Control).size != vp_size:
			fails.append("%s harus seluas viewport (%s vs %s)" % [nm, str((c as Control).size), str(vp_size)])

	# ikon: koin + umpan + pancingan semua ada
	if DataManager.coin_icon() == null:
		fails.append("ikon koin (coin.png) tidak ketemu")
	for iid in ["rod_basic", "rod_pro", "bait_bobber", "bait_seaweed", "bait_worm", "trash_can"]:
		if DataManager.item_icon(iid) == null:
			fails.append("ikon item hilang: " + iid)

	# UI tas: grid 5x3 = 15 slot, panel di dalam layar, koin HUD sinkron, tombol Buang
	if gui.hud.coins_label.text != str(GameManager.coins):
		fails.append("label koin HUD harus '%s', dapat '%s'" % [str(GameManager.coins), gui.hud.coins_label.text])

	# HUD baru: tombol menu ≡ kiri-atas, koin kanan-atas (klik = tas), slot equip berikon di kanan
	var hud = gui.hud
	if hud.menu_button == null or hud.menu_button.position != Vector2(8, 8):
		fails.append("tombol menu HUD harus di kiri atas (8, 8)")
	if hud.menu_button != null and (hud.menu_button.size.x <= 0.0 or hud.menu_button.size.y <= 0.0):
		fails.append("tombol menu HUD harus punya ukuran")
	if hud.coin_panel == null or hud.coin_panel.anchor_left != 1.0:
		fails.append("pill koin HUD harus di kanan atas")
	# tunggu pulse koin (tween skala 0.2 dtk) selesai supaya cek batas layar pakai skala normal
	await tree.create_timer(0.25).timeout
	for hb in [hud.menu_button, hud.coin_panel] + hud.slot_buttons:
		if hb != null:
			var hb_rect: Rect2 = (hb as Control).get_global_rect()
			if not Rect2(Vector2.ZERO, vp_size).encloses(hb_rect):
				fails.append("tombol HUD keluar layar: %s" % str(hb_rect))
	if hud.slot_icons[0].texture != DataManager.item_icon(GameManager.active_rod()) or not hud.slot_icons[0].visible:
		fails.append("slot pancingan HUD harus menampilkan ikon rod aktif")
	if hud.slot_icons[1].visible or GameManager.equipped_bait() != "":
		fails.append("slot umpan HUD harus kosong saat belum ada umpan aktif")
	# klik koin = buka tas; saat mancing klik diabaikan
	hud.coin_panel.pressed.emit()
	if not gui.bag.visible:
		fails.append("klik pill koin HUD harus membuka tas")
	gui.bag.close()
	GameManager.fishing_active = true
	hud.coin_panel.pressed.emit()
	if gui.bag.visible:
		fails.append("klik HUD saat mancing tidak boleh membuka tas")
	GameManager.fishing_active = false
	GameManager.add_item("bait_bobber", 5)
	gui.bag.open()
	if gui.bag._slots.size() != 15:
		fails.append("tas harus punya 15 slot, dapat %d" % gui.bag._slots.size())
	if gui.bag._grid.columns != 5:
		fails.append("grid tas harus 5 kolom, dapat %d" % gui.bag._grid.columns)
	if gui.bag._panel.size != Vector2(gui.bag.PANEL_W, gui.bag.PANEL_H):
		fails.append("panel tas size salah: %s" % str(gui.bag._panel.size))
	var bag_rect: Rect2 = gui.bag._panel.get_global_rect()
	var view_rect0 := Rect2(Vector2.ZERO, vp_size)
	if not view_rect0.encloses(bag_rect):
		fails.append("panel tas keluar layar: %s (layar %s)" % [str(bag_rect), str(view_rect0)])
	GameManager.add_item("trash_can", 1)
	gui.bag._refresh()
	var can_idx := GameManager.bag_find("trash_can")
	if can_idx >= 0:
		gui.bag._on_slot_pressed(can_idx)
		if gui.bag._selected != can_idx or gui.bag._detail_name.text != "Can":
			fails.append("klik slot Can harus mengisi detail item")
		if not gui.bag._discard_btn.visible:
			fails.append("tombol Buang harus muncul saat item terpilih")
		gui.bag._on_discard()
		if GameManager.bag_find("trash_can") >= 0:
			fails.append("Buang 1 harus menghapus Can dari tas")
	else:
		fails.append("gagal menambah Can untuk tes buang")
	GameManager.add_item("trash_can", 1)
	gui.bag._refresh()
	var can_x_idx := GameManager.bag_find("trash_can")
	if can_x_idx >= 0:
		gui.bag._on_slot_pressed(can_x_idx)
		var ev_x := InputEventKey.new()
		ev_x.keycode = KEY_X
		ev_x.physical_keycode = KEY_X
		ev_x.pressed = true
		gui.bag._unhandled_input(ev_x)
		if GameManager.bag_find("trash_can") >= 0:
			fails.append("shortcut X harus membuang 1 item terpilih")
	else:
		fails.append("gagal menambah Can untuk tes shortcut X")
	# profil gaya tutorial: kartu kiri dengan koin ringkas, sprite pemancing,
	# dan 2 baris equip (Pancingan auto + Umpan aktif); tanpa daftar umpan lama.
	if gui.bag.get("_wealth_label") != null:
		fails.append("label Kekayaan harus dihapus dari profil tas")
	if gui.bag.get("_bait_rows") != null or gui.bag.get("_slot_badges") != null or gui.bag.get("_detail_hint") != null:
		fails.append("sisa UI tas lama (baris umpan/badge E/hint detail) harus dihapus")
	if gui.bag._card.position != gui.bag.CARD_POS or gui.bag._card.size != gui.bag.CARD_SIZE:
		fails.append("kartu profil tas harus gaya tutorial di %s ukuran %s" % [str(gui.bag.CARD_POS), str(gui.bag.CARD_SIZE)])
	var portrait_mid: float = gui.bag._portrait.position.x + gui.bag._portrait.size.x * 0.5
	if gui.bag._portrait.texture == null or absf(portrait_mid - gui.bag.CARD_SIZE.x * 0.5) > 0.01:
		fails.append("sprite pemancing harus berada di tengah kartu profil")
	if gui.bag._grid.position != gui.bag.GRID_POS or gui.bag._grid.columns != 5:
		fails.append("grid tas harus gaya tutorial 5 kolom di %s" % str(gui.bag.GRID_POS))
	if gui.bag._detail_panel.position != gui.bag.DETAIL_POS or gui.bag._detail_panel.size != gui.bag.DETAIL_SIZE:
		fails.append("strip detail tas harus gaya tutorial di %s ukuran %s" % [str(gui.bag.DETAIL_POS), str(gui.bag.DETAIL_SIZE)])
	if gui.bag._coin_icon.position != Vector2(15, 42) or gui.bag._coin_icon.size != Vector2(24, 24):
		fails.append("ikon koin profil harus 24x24 di (15,42), dapat %s %s" % [str(gui.bag._coin_icon.position), str(gui.bag._coin_icon.size)])
	if gui.bag._profile_coins.get_theme_font_size("font_size") != 17:
		fails.append("font angka koin profil harus 17, dapat %d" % gui.bag._profile_coins.get_theme_font_size("font_size"))
	if gui.bag._rod_label.text != "Pancingan (auto)" or gui.bag._rod_icon.texture == null:
		fails.append("baris pancingan profil harus 'Pancingan (auto)' dengan ikon")
	# baris umpan profil mengikuti umpan aktif
	var eq_bait := str(GameManager.equipped_bait())
	if eq_bait != "":
		GameManager.toggle_bait(eq_bait)
	gui.bag._refresh()
	if gui.bag._bait_label.text != "Umpan: —" or gui.bag._bait_icon.visible or not gui.bag._bait_empty.visible:
		fails.append("baris umpan profil tanpa umpan harus 'Umpan: —', dapat '%s'" % gui.bag._bait_label.text)
	GameManager.toggle_bait("bait_bobber")
	gui.bag._refresh()
	if gui.bag._bait_label.text != "Umpan: Bobber" or not gui.bag._bait_icon.visible or gui.bag._bait_empty.visible:
		fails.append("baris umpan profil harus menampilkan umpan aktif Bobber, dapat '%s'" % gui.bag._bait_label.text)
	# HUD kanan: slot umpan berubah jadi ikon umpan aktif + badge jumlah
	if not hud.slot_icons[1].visible or hud.slot_icons[1].texture != DataManager.item_icon("bait_bobber"):
		fails.append("slot umpan HUD harus menampilkan ikon umpan aktif")
	if not hud.slot_counts[1].visible or not hud.slot_counts[1].text.begins_with("x"):
		fails.append("badge jumlah umpan HUD harus tampil, dapat '%s'" % hud.slot_counts[1].text)
	GameManager.toggle_bait("bait_bobber")
	gui.bag._refresh()
	if hud.slot_icons[1].visible:
		fails.append("slot umpan HUD harus kosong setelah umpan dilepas")
	# UI tas bersih dari hint tombol; hanya tombol aksi yang memuat label shortcut.
	if _collect_ui_texts(gui.bag, [gui.bag._bait_btn, gui.bag._discard_btn]).contains("["):
		fails.append("UI tas tidak boleh memuat info tombol berkurung selain label aksi")
	if gui.bag._discard_btn.text != "Buang 1 [X]":
		fails.append("tombol buang harus 'Buang 1 [X]', dapat '%s'" % gui.bag._discard_btn.text)
	# tombol Pakai/Lepas di detail: hanya untuk umpan
	var bobber_idx := GameManager.bag_find("bait_bobber")
	if bobber_idx >= 0:
		gui.bag._on_slot_pressed(bobber_idx)
		if not gui.bag._bait_btn.visible:
			fails.append("tombol Pakai/Lepas harus muncul untuk umpan")
		if gui.bag._bait_btn.text != "Pakai [E]":
			fails.append("tombol umpan harus 'Pakai [E]' saat belum aktif, dapat '%s'" % gui.bag._bait_btn.text)
		gui.bag._on_bait_action()
		if GameManager.equipped_bait() != "bait_bobber" or gui.bag._bait_btn.text != "Lepas [E]":
			fails.append("tombol Pakai [E] harus mengaktifkan umpan & berubah jadi Lepas [E]")
		if gui.bag._bait_label.text != "Umpan: Bobber":
			fails.append("profil harus ikut update saat umpan dipasang lewat tombol")
		gui.bag._on_bait_action()
		if GameManager.equipped_bait() != "":
			fails.append("tombol Lepas harus melepas umpan")
	else:
		fails.append("gagal menemukan Bobber untuk tes tombol Pakai")
	# E di tas: pasang/lepas umpan slot terpilih (tanpa badge E di grid)
	if bobber_idx >= 0:
		gui.bag._on_slot_pressed(bobber_idx)
		gui._unhandled_input(_press("equip_toggle"))
		if GameManager.equipped_bait() != "bait_bobber":
			fails.append("E di tas harus memasang umpan slot terpilih")
		if gui.bag._bait_btn.text != "Lepas [E]":
			fails.append("tombol detail harus 'Lepas [E]' setelah E memasang umpan")
		if gui.bag._bait_label.text != "Umpan: Bobber":
			fails.append("baris umpan profil harus menampilkan Bobber aktif setelah E")
		gui._unhandled_input(_press("equip_toggle"))
		if GameManager.equipped_bait() != "":
			fails.append("E kedua di tas harus melepas umpan")
		if gui.bag._bait_label.text != "Umpan: —":
			fails.append("baris umpan profil harus kembali kosong setelah dilepas")
	# ikan & pancingan tidak punya logika equip
	var rod_idx := GameManager.bag_find("rod_basic")
	if rod_idx >= 0:
		gui.bag._on_slot_pressed(rod_idx)
		if gui.bag._bait_btn.visible:
			fails.append("pancingan tidak boleh punya tombol Pakai/Lepas")
		if not gui.bag._detail_meta.text.contains("Pancingan"):
			fails.append("detail pancingan harus menyebut Pancingan")
		gui._unhandled_input(_press("equip_toggle"))
		if GameManager.equipped_bait() != "":
			fails.append("E pada pancingan tidak boleh mengubah umpan aktif")
	var fish_idx := GameManager.bag_find("fish_waderes")
	if fish_idx >= 0:
		gui.bag._on_slot_pressed(fish_idx)
		if gui.bag._bait_btn.visible:
			fails.append("ikan tidak boleh punya tombol Pakai/Lepas")
		gui._unhandled_input(_press("equip_toggle"))
		if GameManager.equipped_bait() != "":
			fails.append("E pada ikan tidak boleh mengubah umpan aktif")
	# navigasi panah/WASD saat tas terbuka
	gui.bag._on_slot_pressed(0)
	gui._unhandled_input(_press("move_right"))
	if gui.bag._selected != 1:
		fails.append("panah kanan harus pindah ke slot 1, dapat %d" % gui.bag._selected)
	gui._unhandled_input(_press("move_down"))
	if gui.bag._selected != GameManager.bag.size() - 1:
		fails.append("panah bawah harus clamp ke item terakhir, dapat %d" % gui.bag._selected)
	# Esc menutup tas
	gui._unhandled_input(_press("cancel_fishing"))
	if gui.bag.visible:
		fails.append("Esc harus menutup tas")
	gui.bag.close()

	# tombol X kanan-atas panel tas: harus ada, di pojok kanan-atas, tidak menumpuk grid
	gui.bag.open()
	if gui.bag._close_btn == null or gui.bag._dim == null:
		fails.append("tas harus punya tombol X + latar redup untuk tutup")
	else:
		var bag_rect_x: Rect2 = gui.bag._panel.get_global_rect()
		var x_rect: Rect2 = gui.bag._close_btn.get_global_rect()
		if not bag_rect_x.encloses(x_rect):
			fails.append("tombol X harus di dalam panel tas: %s vs %s" % [str(x_rect), str(bag_rect_x)])
		if absf(x_rect.end.x - (bag_rect_x.end.x - 10.0)) > 0.5 or absf(x_rect.position.y - (bag_rect_x.position.y + 10.0)) > 0.5:
			fails.append("tombol X harus menempel pojok kanan-atas panel: %s (panel %s)" % [str(x_rect), str(bag_rect_x)])
		if gui.bag._close_btn.text != "×":
			fails.append("tombol X tas harus berlabel '×', dapat '%s'" % gui.bag._close_btn.text)
		if gui.bag._close_btn.get_global_rect().intersects(gui.bag._grid.get_global_rect()):
			fails.append("tombol X tidak boleh menumpuk grid tas")
		if gui.bag._dim.size != vp_size or gui.bag._dim.mouse_filter != Control.MOUSE_FILTER_STOP:
			fails.append("latar tas harus seluas layar & menangkap klik (area kosong)")
		if gui.bag._panel.mouse_filter != Control.MOUSE_FILTER_STOP:
			fails.append("panel tas harus menangkap klik supaya klik di dalam tidak menutup")
		gui.bag._close_btn.pressed.emit()
		if gui.bag.visible:
			fails.append("klik tombol X harus menutup tas")
	# klik area kosong (luar panel) menutup tas; klik di dalam panel tidak menutup
	gui.bag.open()
	var bag_rect_c: Rect2 = gui.bag._panel.get_global_rect()
	var spot_out := Vector2(6.0, vp_size.y - 6.0)
	if bag_rect_c.has_point(spot_out):
		spot_out = Vector2(vp_size.x - 6.0, 6.0)
	_click(spot_out)
	if gui.bag.visible:
		fails.append("klik di area kosong (luar panel) harus menutup tas")
	gui.bag.open()
	_click(bag_rect_c.position + bag_rect_c.size * 0.5)
	if not gui.bag.visible:
		fails.append("klik di dalam panel tas tidak boleh menutup")
	gui.bag.close()

	# roda equip HUD: klik slot pancingan = roda khusus pancingan, slot umpan = roda khusus umpan
	if GameManager.bag_find("rod_pro") >= 0:
		GameManager.remove_item("rod_pro", 1)
	if GameManager.bag_find("rod_basic") < 0:
		GameManager.add_item("rod_basic", 1)
	hud.slot_buttons[0].pressed.emit()
	if not gui.wheel.visible:
		fails.append("klik slot pancingan HUD harus membuka roda pancingan")
	if gui.bag.visible:
		fails.append("klik slot pancingan HUD tidak boleh membuka tas lagi")
	if gui.wheel.kind != "rod" or gui.wheel.items.size() != DataManager.RODS.size():
		fails.append("roda pancingan harus berisi semua pancingan (%d), dapat kind '%s' %d item" % [
			DataManager.RODS.size(), gui.wheel.kind, gui.wheel.items.size()])
	for rid in DataManager.RODS:
		if not gui.wheel.items.has(rid):
			fails.append("roda pancingan kehilangan " + rid)
	# geometri roda: tiap item punya segmen sendiri; hub & pojok layar bukan segmen
	for wi in gui.wheel.items.size():
		var seg_pt: Vector2 = gui.wheel.segment_center(wi)
		if gui.wheel.segment_at_point(seg_pt) != wi:
			fails.append("hit-test segmen pancingan %d gagal di %s" % [wi, str(seg_pt)])
	if gui.wheel.segment_at_point(gui.wheel.center()) != -1:
		fails.append("titik tengah roda harus hub (bukan segmen)")
	if gui.wheel.segment_at_point(Vector2(4, 4)) != -1:
		fails.append("pojok layar harus di luar roda equip")
	# item belum dimiliki = terkunci; klik menampilkan harga + cara mendapatkannya
	var pro_i: int = gui.wheel.items.find("rod_pro")
	if pro_i < 0:
		fails.append("rod_pro harus ada di roda pancingan")
	else:
		if gui.wheel.is_unlocked("rod_pro"):
			fails.append("rod_pro harus terkunci selama belum dimiliki")
		gui.wheel.activate(pro_i)
		if not gui.wheel.visible:
			fails.append("klik segmen terkunci tidak boleh menutup roda")
		if gui.wheel.picked != pro_i:
			fails.append("segmen terkunci yang diklik harus ditandai terpilih")
		if not gui.wheel._info_name.text.contains("Pro"):
			fails.append("panel info harus menampilkan nama item, dapat '%s'" % gui.wheel._info_name.text)
		if not gui.wheel._info_price.text.contains("150"):
			fails.append("panel info harus menampilkan harga 150 koin, dapat '%s'" % gui.wheel._info_price.text)
		if not gui.wheel._info_obtain.text.contains("Toko"):
			fails.append("panel info harus menyebut cara dapat (toko), dapat '%s'" % gui.wheel._info_obtain.text)
	# item dimiliki: klik = dipakai lalu roda tertutup
	var basic_i: int = gui.wheel.items.find("rod_basic")
	if basic_i >= 0:
		gui.wheel.activate(basic_i)
		if GameManager.active_rod() != "rod_basic" or GameManager.selected_rod != "rod_basic":
			fails.append("klik segmen pancingan dimiliki harus memakainya")
		if gui.wheel.visible:
			fails.append("memilih pancingan harus menutup roda")
		GameManager.clear_selected_rod()
	# Esc menutup roda; MenuUI harus menganggap roda sebagai UI aktif (tidak buka menu jeda)
	hud.slot_buttons[0].pressed.emit()
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.visible:
		fails.append("Esc saat roda equip terbuka tidak boleh membuka menu jeda")
		MenuUI.close()
	gui._unhandled_input(_press("cancel_fishing"))
	if gui.wheel.visible:
		fails.append("Esc harus menutup roda equip")
	# roda umpan: hanya umpan (tidak campur pancingan)
	if GameManager.item_count("bait_bobber") <= 0:
		GameManager.add_item("bait_bobber", 5)
	if GameManager.item_count("bait_seaweed") > 0:
		GameManager.remove_item("bait_seaweed", GameManager.item_count("bait_seaweed"))
	hud.slot_buttons[1].pressed.emit()
	if not gui.wheel.visible or gui.wheel.kind != "bait":
		fails.append("klik slot umpan HUD harus membuka roda umpan")
	if gui.wheel.items.size() != DataManager.BAITS.size():
		fails.append("roda umpan harus berisi semua umpan (%d), dapat %d" % [
			DataManager.BAITS.size(), gui.wheel.items.size()])
	for bid in gui.wheel.items:
		if not DataManager.BAITS.has(bid):
			fails.append("roda umpan tidak boleh berisi non-umpan: " + bid)
	# geometri roda umpan (3 segmen): tiap item kena di segmennya sendiri
	for wi2 in gui.wheel.items.size():
		var seg_pt2: Vector2 = gui.wheel.segment_center(wi2)
		if gui.wheel.segment_at_point(seg_pt2) != wi2:
			fails.append("hit-test segmen umpan %d gagal di %s" % [wi2, str(seg_pt2)])
	# umpan tanpa stok = terkunci: harga + cara dapat muncul, roda tetap terbuka
	var weed_i: int = gui.wheel.items.find("bait_seaweed")
	if weed_i >= 0:
		if gui.wheel.is_unlocked("bait_seaweed"):
			fails.append("umpan tanpa stok harus terkunci")
		gui.wheel.activate(weed_i)
		if not gui.wheel.visible:
			fails.append("klik umpan terkunci tidak boleh menutup roda")
		if not gui.wheel._info_price.text.contains(str(DataManager.price_of("bait_seaweed"))):
			fails.append("harga umpan terkunci harus tampil, dapat '%s'" % gui.wheel._info_price.text)
		if not gui.wheel._info_obtain.text.contains("Toko"):
			fails.append("cara dapat umpan terkunci harus tampil, dapat '%s'" % gui.wheel._info_obtain.text)
	# umpan dimiliki: klik = pasang, lalu roda tertutup
	var bobber_i: int = gui.wheel.items.find("bait_bobber")
	if bobber_i >= 0:
		if GameManager.equipped_bait() != "":
			GameManager.toggle_bait(GameManager.equipped_bait())
		gui.wheel.activate(bobber_i)
		if GameManager.equipped_bait() != "bait_bobber":
			fails.append("klik segmen umpan dimiliki harus memasang umpan")
		if gui.wheel.visible:
			fails.append("memilih umpan harus menutup roda")
		GameManager.toggle_bait("bait_bobber")
	# klik nyata: di luar roda menutup; di segmen memilih item
	hud.slot_buttons[0].pressed.emit()
	if not gui.wheel.visible:
		fails.append("roda pancingan harus bisa dibuka ulang")
	var outside_pt := Vector2(6.0, vp_size.y - 6.0)
	if gui.wheel._info.get_global_rect().has_point(outside_pt):
		outside_pt = Vector2(vp_size.x - 6.0, 6.0)
	_click(outside_pt)
	if gui.wheel.visible:
		fails.append("klik di luar roda equip harus menutupnya")
	hud.slot_buttons[0].pressed.emit()
	_click(gui.wheel.segment_center(0))
	if gui.wheel.visible:
		fails.append("klik nyata di segmen roda harus menutup setelah memilih")
	GameManager.clear_selected_rod()
	GameManager.active_bait = ""

	# pastikan rod+bait siap (rod otomatis aktif, umpan cukup punya stok)
	if GameManager.bag_find("rod_basic") < 0:
		GameManager.add_item("rod_basic", 1)
	if GameManager.bag_find("bait_worm") < 0:
		GameManager.add_item("bait_worm", 2)
	if GameManager.equipped_bait() == "":
		GameManager.toggle_bait("bait_worm")
	var bait_before := _bait_qty("bait_worm")

	var player_scn = load("res://Scenes/Entities/Player.tscn")
	var pl = player_scn.instantiate()
	tree.root.add_child(pl)
	if SFX._footsteps == null:
		fails.append("FootstepMonitor harus dibuat SFX")
	elif SFX._footsteps._find_sprite() == null:
		fails.append("FootstepMonitor harus menemukan AnimatedSprite2D pemain lewat group player")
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

	# zona mancing asli: F mulai CAST_IDLE, gerak terkunci, B diblok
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
	# [Esc] saat mancing = menu jeda (state dibekukan), bukan batal mancing
	MenuUI._input(_press("cancel_fishing"))
	if not MenuUI.is_open() or not tree.paused:
		fails.append("[Esc] saat mancing harus membuka menu jeda + pause")
	if pl._machine.state != pl._machine.State.CAST_IDLE:
		fails.append("[Esc] saat mancing tidak boleh membatalkan mancing")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] kedua saat mancing harus menutup jeda + unpause")
	if pl._machine.state != pl._machine.State.CAST_IDLE:
		fails.append("setelah jeda, mancing harus lanjut (state CAST_IDLE)")
	# [X] batalkan mancing (pengganti [Esc]) tanpa potong umpan
	MenuUI._input(_press_key(KEY_X))
	if pl._machine.state != pl._machine.State.IDLE:
		fails.append("[X] harus membatalkan mancing")
	if _bait_qty("bait_worm") != bait_before:
		fails.append("[X] saat CAST_IDLE tidak boleh memotong umpan")
	if SFX.last_played != "escape":
		fails.append("[X] batal mancing harus memutar SFX escape, dapat '%s'" % SFX.last_played)
	gui._process(0.0)
	gui._unhandled_input(_press("toggle_bag"))
	if not gui.bag.visible:
		fails.append("tas harus bisa dibuka setelah batal mancing")
	else:
		gui.bag.close()

	# arah mancing: karakter menghadap bentuk air zona (bukan arah jalan terakhir)
	var fz_script = load("res://Scripts/World/FishingZone.gd")
	var facing_cases := [
		["utara", PackedVector2Array([Vector2(-40, -90), Vector2(40, -90), Vector2(40, -40), Vector2(-40, -40)]), "fishing_back"],
		["selatan", PackedVector2Array([Vector2(-40, 40), Vector2(40, 40), Vector2(40, 90), Vector2(-40, 90)]), "fishing_front"],
		["timur", PackedVector2Array([Vector2(40, -40), Vector2(90, -40), Vector2(90, 40), Vector2(40, 40)]), "fishing_right"],
		["barat", PackedVector2Array([Vector2(-90, -40), Vector2(-40, -40), Vector2(-40, 40), Vector2(-90, 40)]), "fishing_left"],
	]
	for fc in facing_cases:
		var fz = fz_script.new()
		fz.map_id = "map_1"
		var fpoly := CollisionPolygon2D.new()
		fpoly.polygon = fc[1]
		fz.add_child(fpoly)
		tree.root.add_child(fz)
		pl.global_position = Vector2.ZERO
		pl._facing = Vector2.DOWN  # arah jalan terakhir sengaja salah
		gui._process(0.0)
		pl._zones = [fz]
		GameManager.fishing_active = false
		pl._machine.state = pl._machine.State.IDLE
		var rect := Rect2(fc[1][0], Vector2.ZERO)
		for p in fc[1]:
			rect = rect.expand(p)
		var target: Vector2 = fz.cast_point_from(pl.global_position)
		if not rect.has_point(target):
			fails.append("cast_point_from air %s harus jatuh di dalam air, dapat %s (rect %s)" % [fc[0], str(target), str(rect)])
		pl._unhandled_input(_press("interact"))
		if pl._machine.state != pl._machine.State.CAST_IDLE:
			fails.append("F di zona mancing (air %s) harus mulai mancing" % fc[0])
		pl._update_animation()
		if str(pl._anim.animation) != fc[2]:
			fails.append("mancing ke air %s harus animasi %s, dapat '%s'" % [fc[0], fc[2], str(pl._anim.animation)])
		var bob: Vector2 = pl._machine._bobber_local
		if bob.length() > float(pl._machine.BOB_CAST_DISTANCE) + 0.5:
			fails.append("bobber air %s harus dalam jarak lempar %.0f, dapat %s" % [fc[0], float(pl._machine.BOB_CAST_DISTANCE), str(bob)])
		if pl._dir_name(bob) != pl._dir_name(pl._facing):
			fails.append("arah bobber harus searah hadap karakter (air %s): bobber %s vs hadap %s" % [fc[0], str(bob), str(pl._facing)])
		if pl._machine._cast_target.distance_to(target) > 0.5:
			fails.append("titik lempar harus sama dengan cast_point_from (air %s)" % fc[0])
		pl._machine.cancel_fishing()
		pl._zones = []
		fz.queue_free()
	# pemain sudah berdiri di dalam air: hadap ke bagian air yang lebih dalam
	var fz_in = fz_script.new()
	fz_in.map_id = "map_1"
	var poly_in := CollisionPolygon2D.new()
	poly_in.polygon = PackedVector2Array([Vector2(-60, -60), Vector2(60, -60), Vector2(60, 60), Vector2(-60, 60)])
	fz_in.add_child(poly_in)
	tree.root.add_child(fz_in)
	pl.global_position = Vector2(0, -52)
	pl._facing = Vector2.DOWN
	gui._process(0.0)
	pl._zones = [fz_in]
	GameManager.fishing_active = false
	pl._machine.state = pl._machine.State.IDLE
	pl._unhandled_input(_press("interact"))
	pl._update_animation()
	if str(pl._anim.animation) != "fishing_front":
		fails.append("di dalam air dekat tepi utara harus menghadap ke dalam air (fishing_front), dapat '%s'" % str(pl._anim.animation))
	pl._machine.cancel_fishing()
	pl._zones = []
	fz_in.queue_free()
	# zona dengan CollisionShape2D persegi panjang (bentuk yang dipakai FishingZone_Map2)
	var fz_rect = fz_script.new()
	fz_rect.map_id = "map_1"
	var rect_shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(80, 60)
	rect_shape.shape = box
	rect_shape.position = Vector2(70, 0)
	fz_rect.add_child(rect_shape)
	tree.root.add_child(fz_rect)
	pl.global_position = Vector2.ZERO
	pl._facing = Vector2.LEFT  # arah jalan terakhir sengaja menjauh dari air
	gui._process(0.0)
	pl._zones = [fz_rect]
	GameManager.fishing_active = false
	pl._machine.state = pl._machine.State.IDLE
	var rect_target: Vector2 = fz_rect.cast_point_from(pl.global_position)
	if not Rect2(Vector2(30, -30), Vector2(80, 60)).has_point(rect_target):
		fails.append("cast_point_from persegi panjang harus di dalam air, dapat %s" % str(rect_target))
	pl._unhandled_input(_press("interact"))
	pl._update_animation()
	if str(pl._anim.animation) != "fishing_right":
		fails.append("mancing ke kotak air di timur harus fishing_right, dapat '%s'" % str(pl._anim.animation))
	pl._machine.cancel_fishing()
	pl._zones = []
	fz_rect.queue_free()
	pl.global_position = Vector2.ZERO

	# toko: 2 tab (Beli/Jual), list + panel detail, stepper jumlah, dialog, Esc/F tutup
	var shop_zone_scn = load("res://Scripts/World/ShopZone.gd")
	var sz = shop_zone_scn.new()
	# Dialog aktif di map_main.tscn (ShopZone): set yang dipakai in-game.
	sz.hello_lines.assign(["Selamat datang!"])
	sz.buy_lines.assign(["Mantap, mampir lagi mas!"])
	sz.sell_lines.assign(["Loh ya boleh lah wong ditawarin."])
	tree.root.add_child(sz)
	if gui.shop.DEFAULT_HELLO != "Selamat datang!" or gui.shop.DEFAULT_BUY != "Mantap, mampir lagi mas!" or gui.shop.DEFAULT_SELL != "Loh ya boleh lah wong ditawarin.":
		fails.append("dialog fallback ShopUI harus sama dengan dialog ShopZone aktif di map")
	GameManager.coins = 50
	GameManager.bag.clear()
	GameManager.active_bait = ""
	GameManager.add_item("rod_basic", 1)
	if GameManager.bag_room_for("bait_bobber") != 14 * 99:
		fails.append("bag_room_for umpan salah: %d" % GameManager.bag_room_for("bait_bobber"))
	gui.open_shop(sz)
	if not gui.shop_visible():
		fails.append("open_shop harus menampilkan ShopUI")
	if gui.shop._tab != "buy":
		fails.append("ShopUI harus mulai di tab Beli")
	if gui.shop._dialogue_label.text != "Selamat datang!":
		fails.append("dialog default toko harus 'Selamat datang!', dapat '%s'" % gui.shop._dialogue_label.text)
	if gui.shop._tab_buy.text != "Beli [Q]" or gui.shop._tab_sell.text != "Jual [R]":
		fails.append("tab toko harus 'Beli [Q]' / 'Jual [R]', dapat '%s' / '%s'" % [gui.shop._tab_buy.text, gui.shop._tab_sell.text])
	if gui.shop._hint_label == null or not gui.shop._hint_label.text.contains("Panah pilih"):
		fails.append("hint baris atas toko harus kembali (Panah pilih · Enter aksi · [F]/[Esc] tutup)")
	var shop_texts := _collect_ui_texts(gui.shop)
	for token in ["[Q]", "[R]", "[Enter]", "[F]", "[Esc]"]:
		if not shop_texts.contains(token):
			fails.append("UI toko harus menampilkan shortcut %s" % token)
	if gui.shop._keeper_label == null or gui.shop._keeper_label.text == "":
		fails.append("box dialog keeper toko harus tetap ada")
	if gui.shop.PANEL_W < 800.0 or gui.shop.PANEL_H < 380.0:
		fails.append("panel toko gaya tutorial harus cukup besar, dapat %sx%s" % [str(gui.shop.PANEL_W), str(gui.shop.PANEL_H)])
	# baris beli: 3 umpan + rod_pro (rod_basic yang sudah dimiliki tidak dijual)
	var buy_ids: Array = []
	for r in gui.shop._rows:
		buy_ids.append(r["id"])
	for need in ["bait_bobber", "bait_seaweed", "bait_worm", "rod_pro"]:
		if not buy_ids.has(need):
			fails.append("baris beli harus memuat %s" % need)
	if buy_ids.has("rod_basic"):
		fails.append("rod_basic yang sudah dimiliki tidak boleh tampil di daftar beli")
	# shortcut keyboard: [Q]/[R] pindah tab (dengan SFX ui), panah atas/bawah pilih item
	gui.shop._unhandled_input(_press("shop_tab_sell"))
	if gui.shop._tab != "sell":
		fails.append("shortcut R harus pindah ke tab Jual, tab sekarang '%s'" % gui.shop._tab)
	if SFX.last_played != "ui":
		fails.append("pindah tab [R] harus memutar SFX ui, dapat '%s'" % SFX.last_played)
	gui.shop._unhandled_input(_press("shop_tab_buy"))
	if gui.shop._tab != "buy":
		fails.append("shortcut Q harus pindah ke tab Beli, tab sekarang '%s'" % gui.shop._tab)
	if SFX.last_played != "ui":
		fails.append("pindah tab [Q] harus memutar SFX ui, dapat '%s'" % SFX.last_played)
	# tekan Q saat sudah di tab Beli: tidak pindah tab = tidak ada suara
	SFX.play("bite")
	gui.shop._unhandled_input(_press("shop_tab_buy"))
	if SFX.last_played != "bite":
		fails.append("tekan [Q] di tab yang sama tidak boleh memutar SFX, dapat '%s'" % SFX.last_played)
	if gui.shop._sel_id != "bait_bobber":
		fails.append("baris pertama Beli harus terpilih otomatis, dapat '%s'" % gui.shop._sel_id)
	gui.shop._unhandled_input(_press("move_down"))
	if gui.shop._sel_id != "bait_seaweed":
		fails.append("panah bawah di toko harus ke Bait Seaweed, dapat '%s'" % gui.shop._sel_id)
	gui.shop._unhandled_input(_press("move_up"))
	if gui.shop._sel_id != "bait_bobber":
		fails.append("panah atas di toko harus balik ke Bobber, dapat '%s'" % gui.shop._sel_id)
	gui.shop._unhandled_input(_press("move_up"))
	if gui.shop._sel_id != "bait_bobber":
		fails.append("panah atas di baris pertama harus clamp, dapat '%s'" % gui.shop._sel_id)
	for i in 10:
		gui.shop._unhandled_input(_press("move_down"))
	if gui.shop._sel_id != "rod_pro":
		fails.append("panah bawah berulang harus clamp di baris terakhir (rod_pro), dapat '%s'" % gui.shop._sel_id)
	# hover/select -> detail + stepper
	gui.shop._select("buy", "bait_bobber")
	if gui.shop._d_name.text != "Bobber":
		fails.append("detail Beli harus menampilkan nama item, dapat '%s'" % gui.shop._d_name.text)
	if gui.shop._action_btn.text != "Beli [Enter]":
		fails.append("tombol aksi beli harus 'Beli [Enter]', dapat '%s'" % gui.shop._action_btn.text)
	if gui.shop._d_meta.text.find("Can") < 0:
		fails.append("detail umpan harus menampilkan efek (Can -X%%)")
	var bobber_price := DataManager.price_of("bait_bobber")
	var wader_sell := DataManager.sell_price("fish_waderes")
	var bobber_max := GameManager.coins / bobber_price
	if gui.shop._max_qty() != bobber_max:
		fails.append("maks beli Bobber harus %d (50 koin / %d), dapat %d" % [bobber_max, bobber_price, gui.shop._max_qty()])
	gui.shop._on_plus()
	if gui.shop._qty != 2:
		fails.append("tombol + harus menaikkan qty ke 2, dapat %d" % gui.shop._qty)
	gui.shop._on_minus()
	if gui.shop._qty != 1:
		fails.append("tombol - harus menurunkan qty ke 1, dapat %d" % gui.shop._qty)
	gui.shop._on_max_qty()
	if gui.shop._qty != bobber_max:
		fails.append("tombol Maks harus mengisi qty ke %d, dapat %d" % [bobber_max, gui.shop._qty])
	gui.shop._qty = 5
	gui.shop._unhandled_input(_press("shop_action"))
	if GameManager.coins != 50 - 5 * bobber_price:
		fails.append("beli 5 Bobber harus mengurangi koin %d, sisa %d" % [5 * bobber_price, GameManager.coins])
	var coins_after_buy := GameManager.coins
	if GameManager.item_count("bait_bobber") != 5:
		fails.append("beli 5 Bobber harus menambah 5 stok, dapat %d" % GameManager.item_count("bait_bobber"))
	if gui.shop._dialogue_label.text != "Mantap, mampir lagi mas!":
		fails.append("dialog setelah beli salah: '%s'" % gui.shop._dialogue_label.text)
	if gui.shop._revert_timer <= 0.0:
		fails.append("dialog beli harus punya timer balik ke default")
	if gui.shop._qty != 1:
		fails.append("qty harus reset ke 1 setelah transaksi, dapat %d" % gui.shop._qty)
	# pindah tab tidak mengubah dialog; tab jual kosong = placeholder
	gui.shop._switch_tab("sell")
	if gui.shop._tab != "sell":
		fails.append("ShopUI harus bisa pindah ke tab Jual")
	if gui.shop._dialogue_label.text != "Mantap, mampir lagi mas!":
		fails.append("pindah tab tidak boleh mengubah dialog")
	if gui.shop._rows.size() != 0 or gui.shop._list.get_child_count() == 0:
		fails.append("tab Jual tanpa ikan harus menampilkan placeholder")
	# jual: ikan dikelompokkan, stepper Maks, Jual 1 lalu Jual semua
	GameManager.add_item("fish_waderes", 4)
	gui.shop._switch_tab("buy")
	if gui.shop._dialogue_label.text != "Mantap, mampir lagi mas!":
		fails.append("pindah tab balik ke Beli tidak boleh mengubah dialog")
	gui.shop._switch_tab("sell")
	if gui.shop._rows.size() != 1 or gui.shop._rows[0]["id"] != "fish_waderes":
		fails.append("tab Jual harus memuat 1 baris fish_waderes")
	gui.shop._select("sell", "fish_waderes")
	if gui.shop._max_qty() != 4:
		fails.append("maks jual fish_waderes harus 4, dapat %d" % gui.shop._max_qty())
	gui.shop._on_action()
	if GameManager.item_count("fish_waderes") != 3 or GameManager.coins != coins_after_buy + wader_sell:
		fails.append("jual 1 fish_waderes salah: stok %d, koin %d" % [GameManager.item_count("fish_waderes"), GameManager.coins])
	if gui.shop._dialogue_label.text != "Loh ya boleh lah wong ditawarin.":
		fails.append("dialog setelah jual salah: '%s'" % gui.shop._dialogue_label.text)
	gui.shop._select("sell", "fish_waderes")
	gui.shop._on_max_qty()
	if gui.shop._qty != 3:
		fails.append("Maks jual sisa fish_waderes harus 3, dapat %d" % gui.shop._qty)
	gui.shop._on_action()
	if GameManager.item_count("fish_waderes") != 0 or GameManager.coins != coins_after_buy + 4 * wader_sell:
		fails.append("jual semua ikan salah: stok %d, koin %d" % [GameManager.item_count("fish_waderes"), GameManager.coins])
	# dialog transien balik ke default setelah LINE_HOLD_TIME
	gui.shop._process(gui.shop.LINE_HOLD_TIME + 0.1)
	if gui.shop._dialogue_label.text != "Selamat datang!":
		fails.append("dialog harus balik ke default setelah %.1f dtk, dapat '%s'" % [gui.shop.LINE_HOLD_TIME, gui.shop._dialogue_label.text])
	# koin kurang: rod_pro (harga dari DataManager) tidak bisa dibeli
	var rod_price := DataManager.price_of("rod_pro")
	if GameManager.coins >= rod_price:
		fails.append("tes koin kurang butuh koin < harga rod_pro (%d), dapat %d" % [rod_price, GameManager.coins])
	gui.shop._switch_tab("buy")
	gui.shop._select("buy", "rod_pro")
	if not gui.shop._action_btn.disabled or gui.shop._total_label.text != "Koin kurang":
		fails.append("rod_pro saat koin kurang harus disabled + 'Koin kurang', dapat '%s'" % gui.shop._total_label.text)
	gui.shop._on_action()
	gui.shop._unhandled_input(_press("shop_action"))
	if GameManager.item_count("rod_pro") != 0:
		fails.append("beli saat koin kurang tidak boleh menambah item (termasuk lewat Enter)")
	# beli rod_pro -> masuk tas, baris hilang, otomatis jadi rod aktif
	GameManager.add_coins(rod_price - GameManager.coins)
	gui.shop._select("buy", "rod_pro")
	if gui.shop._max_qty() != 1:
		fails.append("maks beli pancingan harus 1, dapat %d" % gui.shop._max_qty())
	gui.shop._on_action()
	if GameManager.item_count("rod_pro") != 1 or GameManager.active_rod() != "rod_pro":
		fails.append("beli rod_pro harus masuk tas & otomatis jadi rod aktif")
	if gui.shop._is_listed("buy", "rod_pro"):
		fails.append("rod_pro yang sudah dimiliki harus hilang dari daftar beli")
	# tombol [×] kanan-atas panel toko + klik area kosong = tutup toko (sama seperti tas)
	if gui.shop._close_btn == null or gui.shop._dim == null:
		fails.append("toko harus punya tombol × + latar redup untuk tutup")
	else:
		var shop_rect_x: Rect2 = gui.shop._panel.get_global_rect()
		var sx_rect: Rect2 = gui.shop._close_btn.get_global_rect()
		if not shop_rect_x.encloses(sx_rect):
			fails.append("tombol × toko harus di dalam panel: %s vs %s" % [str(sx_rect), str(shop_rect_x)])
		if absf(sx_rect.end.x - (shop_rect_x.end.x - 10.0)) > 0.5 or absf(sx_rect.position.y - (shop_rect_x.position.y + 10.0)) > 0.5:
			fails.append("tombol × toko harus menempel pojok kanan-atas panel: %s (panel %s)" % [str(sx_rect), str(shop_rect_x)])
		if gui.shop._close_btn.text != "×":
			fails.append("tombol × toko harus berlabel '×', dapat '%s'" % gui.shop._close_btn.text)
		if sx_rect.size != Vector2(gui.shop.CLOSE_BTN_SIZE, gui.shop.CLOSE_BTN_SIZE):
			fails.append("tombol × toko harus kotak %sx%s, dapat %s" % [
				str(gui.shop.CLOSE_BTN_SIZE), str(gui.shop.CLOSE_BTN_SIZE), str(sx_rect.size)])
		if gui.shop._dim.size != vp_size or gui.shop._dim.mouse_filter != Control.MOUSE_FILTER_STOP:
			fails.append("latar toko harus seluas layar & menangkap klik (area kosong)")
		if gui.shop._panel.mouse_filter != Control.MOUSE_FILTER_STOP:
			fails.append("panel toko harus menangkap klik supaya klik di dalam tidak menutup")
		gui.shop._close_btn.pressed.emit()
		if gui.shop.visible:
			fails.append("klik tombol × harus menutup toko")
		if SFX.last_played != "vo_shop_bye":
			fails.append("tutup toko lewat × harus memutar VO vo_shop_bye, dapat '%s'" % SFX.last_played)
		if SFX.overlay_key != "":
			fails.append("overlay BGM toko harus bersih setelah ditutup lewat ×")
	# klik area kosong (luar panel) menutup toko; klik di dalam panel tidak menutup
	gui.open_shop(sz)
	var shop_rect_c: Rect2 = gui.shop._panel.get_global_rect()
	var s_spot := Vector2(6.0, vp_size.y - 6.0)
	if shop_rect_c.has_point(s_spot):
		s_spot = Vector2(vp_size.x - 6.0, 6.0)
	_click(s_spot)
	if gui.shop.visible:
		fails.append("klik di area kosong (luar panel) harus menutup toko")
	if SFX.last_played != "vo_shop_bye":
		fails.append("klik luar panel toko harus memutar VO vo_shop_bye, dapat '%s'" % SFX.last_played)
	gui.open_shop(sz)
	_click(shop_rect_c.position + Vector2(shop_rect_c.size.x * 0.5, shop_rect_c.size.y - 12.0))
	if not gui.shop.visible:
		fails.append("klik di dalam panel toko tidak boleh menutup")
	# Esc menutup toko (tick ui + VO penutup, overlay BGM bersih)
	gui._unhandled_input(_press("cancel_fishing"))
	if gui.shop_visible():
		fails.append("Esc harus menutup toko")
	if SFX.last_played != "vo_shop_bye":
		fails.append("tutup toko harus memutar VO vo_shop_bye, dapat '%s'" % SFX.last_played)
	if SFX.overlay_key != "":
		fails.append("overlay BGM toko harus bersih setelah toko ditutup")
	# buka lagi = default lagi; F (interact) juga menutup toko + VO penutup
	gui.open_shop(sz)
	if gui.shop._dialogue_label.text != "Selamat datang!":
		fails.append("buka toko lagi harus mulai dari dialog default")
	pl._unhandled_input(_press("interact"))
	if gui.shop_visible():
		fails.append("F harus menutup toko")
	if SFX.last_played != "vo_shop_bye":
		fails.append("tutup toko dengan F harus memutar VO vo_shop_bye, dapat '%s'" % SFX.last_played)
	if sz.random_line("buy") == "" or sz.random_line("sell") == "":
		fails.append("ShopZone harus punya dialog beli/jual")
	if not sz.has_method("random_line"):
		fails.append("ShopZone.random_line hilang")
	# close() saat toko sudah tertutup = tidak memutar suara apa pun
	SFX.play("bite")
	gui.shop.close()
	if SFX.last_played != "bite":
		fails.append("close() saat toko tidak visible tidak boleh memutar SFX, dapat '%s'" % SFX.last_played)
	sz.free()
	# siapkan lagi rod + umpan untuk tes mancing berikutnya
	GameManager.bag.clear()
	GameManager.active_bait = ""
	GameManager.add_item("rod_basic", 1)
	GameManager.add_item("bait_worm", 2)
	GameManager.toggle_bait("bait_worm")

	# Nibble harus ditekan F untuk masuk minigame.
	gui._process(0.0)
	pl._on_zone_enter(zone)
	gui._process(0.0)
	pl._unhandled_input(_press("interact"))
	pl._machine._timer = 0.0
	pl._machine._process(0.1)
	if pl._machine.state != pl._machine.State.NIBBLE_WARNING:
		fails.append("interactive: timer habis harus masuk NIBBLE_WARNING")
	pl._unhandled_input(_press("interact"))
	if pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("interactive: F saat NIBBLE harus masuk STRIKE_MINIGAME")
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
	# [Esc] saat minigame = menu jeda (minigame dibekukan, tidak hilang); Esc lagi lanjut
	MenuUI._input(_press("cancel_fishing"))
	if not MenuUI.is_open() or not tree.paused:
		fails.append("[Esc] saat minigame harus membuka menu jeda + pause")
	if not gui.minigame.visible or pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("[Esc] saat minigame tidak boleh membatalkan minigame")
	MenuUI._input(_press("cancel_fishing"))
	if MenuUI.is_open() or tree.paused:
		fails.append("[Esc] kedua saat minigame harus menutup jeda + unpause")
	if not gui.minigame.visible or pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("setelah jeda, minigame harus tetap berjalan")
	# [X] membatalkan minigame + reset state
	MenuUI._input(_press_key(KEY_X))
	if gui.minigame.visible:
		fails.append("[X] harus menutup minigame UI")
	if pl._machine.state != pl._machine.State.IDLE:
		fails.append("[X] saat minigame harus reset state")
	if SFX.last_played != "escape":
		fails.append("[X] batal minigame harus memutar SFX escape, dapat '%s'" % SFX.last_played)
	gui._process(0.0)
	if GameManager.ui_open:
		fails.append("ui_open harus false setelah minigame dibatalkan")

	# fisika bar hijau & ikan lebih kalem: kecepatan bar dibatasi, ikan tidak lompat jauh
	var mg2 = gui.minigame
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	Input.action_press("minigame_reel")
	for i in 10:
		mg2._process(0.1)
	Input.action_release("minigame_reel")
	if absf(mg2._bar_vel) > mg2.BAR_MAX_SPEED + 0.01:
		fails.append("kecepatan bar hijau harus dibatasi %.0f, dapat %.1f" % [mg2.BAR_MAX_SPEED, mg2._bar_vel])
	# ikan liar lagi (target seluruh track), tapi turunnya diperlambat
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	mg2._progress = 50.0
	mg2._fish_timer = 999.0
	var fish_full: float = float(mg2.FISH_SPEED_MIN) + float(mg2.FISH_SPEED_RANGE) * float(mg2._difficulty)
	mg2._fish_y = 20.0
	mg2._fish_target = 300.0
	mg2._process(0.1)
	var moved_down: float = mg2._fish_y - 20.0
	var exp_down: float = fish_full * float(mg2.FISH_DOWN_FACTOR) * 0.1
	if absf(moved_down - exp_down) > 0.2:
		fails.append("ikan turun harus diperlambat x%.1f: %.2f px (harap %.2f)" % [mg2.FISH_DOWN_FACTOR, moved_down, exp_down])
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	mg2._progress = 50.0
	mg2._fish_timer = 999.0
	mg2._fish_y = 300.0
	mg2._fish_target = 20.0
	mg2._process(0.1)
	var moved_up: float = 300.0 - mg2._fish_y
	var exp_up: float = fish_full * 0.1
	if absf(moved_up - exp_up) > 0.2:
		fails.append("ikan naik harus kecepatan penuh: %.2f px (harap %.2f)" % [moved_up, exp_up])
	# target baru: interval & jangkauan versi lama
	mg2._fish_timer = 0.0
	mg2._process(0.01)
	var lo: float = 0.3 / (0.5 + float(mg2._difficulty))
	var hi: float = 0.9 / (0.5 + float(mg2._difficulty))
	if mg2._fish_timer < lo - 0.001 or mg2._fish_timer > hi + 0.001:
		fails.append("interval target ikan harus %.2f-%.2f, dapat %.2f" % [lo, hi, mg2._fish_timer])
	if mg2._fish_target < 8.0 or mg2._fish_target > mg2.TRACK_H - 8.0:
		fails.append("target ikan harus di dalam track 8..%d, dapat %.1f" % [int(mg2.TRACK_H - 8.0), mg2._fish_target])
	mg2.force_close()

	# audio: BGM overlay minigame + SFX hasil (Can vs ikan) + kalah
	mg2.open("trash_can")
	if SFX.overlay_key != "bgm_minigame":
		fails.append("minigame harus memutar BGM overlay minigame")
	mg2._end(true)
	if SFX.last_played != "catch_junk":
		fails.append("dapat Can harus memutar SFX catch_junk, dapat '%s'" % SFX.last_played)
	if SFX.overlay_key != "":
		fails.append("BGM overlay harus berhenti saat minigame selesai")
	mg2.open("fish_waderes")
	mg2._end(true)
	if SFX.last_played != "catch":
		fails.append("dapat ikan biasa harus memutar SFX catch, dapat '%s'" % SFX.last_played)
	mg2.open("fish_waderes")
	mg2._end(false)
	if SFX.last_played != "escape":
		fails.append("kalah minigame harus memutar SFX escape, dapat '%s'" % SFX.last_played)

	# minigame: bar mulai 100, dipertahankan; timer habis atau bar 0 -> kalah
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	mg2._fish_timer = 999.0
	if absf(mg2._progress - 100.0) > 0.01:
		fails.append("bar minigame harus mulai dari 100, dapat %.1f" % mg2._progress)
	if absf(mg2._time_left - mg2.TIME_LIMIT) > 0.01:
		fails.append("timer minigame harus mulai dari %.1f" % mg2.TIME_LIMIT)
	for i in 20:
		var bh2: float = mg2._bar_h()
		mg2._fish_y = mg2._bar_y + bh2 * 0.5
		mg2._fish_target = mg2._fish_y
		mg2._process(0.1)
		if not mg2.visible:
			break
	if not mg2.visible:
		fails.append("bar masih tertahan di dalam harus tetap aktif")
	if mg2._progress <= 0.0 or mg2._progress > 100.0:
		fails.append("bar harus berada di 0..100, dapat %.2f" % mg2._progress)
	# bar tetap turun karena timer berjalan
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	mg2._fish_timer = 999.0
	for i in 25:
		var bh3: float = mg2._bar_h()
		mg2._fish_y = mg2._bar_y + bh3 * 0.5
		mg2._fish_target = mg2._fish_y
		mg2._process(0.1)
	if not mg2.visible:
		fails.append("2,5 dtk di bar hijau belum boleh menang")
	if mg2._time_left >= mg2.TIME_LIMIT:
		fails.append("timer harus turun, sisa %.1f" % mg2._time_left)
	# bar habis -> kalah
	mg2._progress = 0.2
	mg2._time_left = mg2.TIME_LIMIT
	mg2._fish_timer = 999.0
	mg2._bar_y = mg2.TRACK_H - mg2._bar_h()
	mg2._bar_vel = 0.0
	mg2._fish_y = 4.0
	mg2._fish_target = 4.0
	mg2._process(0.1)
	if mg2.visible:
		fails.append("progress habis harus kalah")
	# timer habis juga kalah walau progress masih ada
	mg2.open("fish_waderes")
	mg2._progress = 50.0
	mg2._time_left = 0.01
	mg2._fish_timer = 999.0
	mg2._fish_y = mg2._bar_y + mg2._bar_h() * 0.5
	mg2._fish_target = mg2._fish_y
	mg2._process(0.1)
	if mg2.visible:
		fails.append("timer habis harus kalah")

	# menang lewat gameplay: bar sempat turun, kembali 100%, tahan WIN_HOLD_TIME
	mg2.open("fish_waderes")
	mg2._input_grace = 0.0
	mg2._fish_timer = 999.0
	# belum boleh menang instan walau bar masih 100% dari awal
	for i in 15:
		var bh4: float = mg2._bar_h()
		mg2._fish_y = mg2._bar_y + bh4 * 0.5
		mg2._fish_target = mg2._fish_y
		mg2._process(0.1)
	if not mg2.visible:
		fails.append("bar 100% dari awal tanpa drop belum boleh menang")
	if not mg2._was_dropped and mg2._full_hold > 0.0:
		fails.append("hold tidak boleh berjalan sebelum bar pernah turun")
	# turunkan bar (ikan di luar bar hijau)
	mg2._bar_y = 0.0
	mg2._bar_vel = 0.0
	mg2._fish_y = mg2.TRACK_H - 4.0
	mg2._fish_target = mg2._fish_y
	for i in 8:
		mg2._process(0.1)
	if not mg2._was_dropped or mg2._progress >= 100.0:
		fails.append("ikan di luar bar harus menurunkan bar, progress %.1f" % mg2._progress)
	# tahan ikan di dalam bar -> pulih ke 100% -> tahan WIN_HOLD_TIME -> menang
	for i in 80:
		if not mg2.visible:
			break
		var bh5: float = mg2._bar_h()
		mg2._fish_y = mg2._bar_y + bh5 * 0.5
		mg2._fish_target = mg2._fish_y
		mg2._process(0.1)
	if mg2.visible:
		fails.append("bar kembali 100% ditahan %.1f dtk harus menang" % mg2.WIN_HOLD_TIME)
	mg2.force_close()

	# minigame menang: item masuk tas, state reset, gerak hidup lagi
	pl._on_zone_enter(zone)
	gui._process(0.0)
	pl._unhandled_input(_press("interact"))
	pl._machine._timer = 0.0
	pl._machine._process(0.1)
	pl._unhandled_input(_press("interact"))
	if pl._machine.state != pl._machine.State.STRIKE_MINIGAME:
		fails.append("interactive: F saat NIBBLE kedua harus masuk STRIKE_MINIGAME")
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

	# layout menu jeda: panel muat di layar untuk semua view, tombol punya ukuran
	MenuUI.open()
	await tree.process_frame
	if not MenuUI.is_open() or not tree.paused:
		fails.append("menu jeda harus bisa dibuka saat idle")
	if not SFX.is_world_playing():
		fails.append("BGM world harus tetap jalan saat menu jeda (SFX process_mode ALWAYS)")
	_check_menu_panel(fails, vp_size, MenuUI.VIEW_PAUSE)
	for b in MenuUI._buttons.values():
		if (b as Button).size.x <= 0.0 or (b as Button).size.y <= 0.0:
			fails.append("tombol menu '%s' harus punya ukuran" % (b as Button).text)
	MenuUI.open_settings()
	await tree.process_frame
	_check_menu_panel(fails, vp_size, MenuUI.VIEW_SETTINGS)
	MenuUI.open_help()
	await tree.process_frame
	_check_menu_panel(fails, vp_size, MenuUI.VIEW_HELP)
	if MenuUI._panel.size.x > MenuUI.PANEL_W + 1.0:
		fails.append("panel bantuan tidak boleh melebar melebihi %.0f px karena tab (dapat %.1f)" % [MenuUI.PANEL_W, MenuUI._panel.size.x])
	var tabs_rect: Rect2 = MenuUI._help_tabs.get_global_rect()
	for key in MenuUI._help_tab_buttons:
		var tb := MenuUI._help_tab_buttons[key] as Button
		if tb == null or tb.size.x <= 0.0 or tb.size.y <= 0.0:
			fails.append("tombol tab bantuan '%s' harus punya ukuran" % str(key))
			continue
		var br: Rect2 = tb.get_global_rect()
		if br.position.x < tabs_rect.position.x - 1.0 or br.end.x > tabs_rect.end.x + 1.0:
			fails.append("tombol tab bantuan '%s' keluar dari baris tab" % str(tb.text))
	for tab_v in MenuUI.tutorial_tabs():
		var tab := str(tab_v)
		MenuUI._show_help_tab(tab)
		await tree.process_frame
		_check_menu_panel(fails, vp_size, MenuUI.VIEW_HELP + ":" + tab)
		if MenuUI._panel.size.x > MenuUI.PANEL_W + 1.0:
			fails.append("panel bantuan tab '%s' tidak boleh melebar melebihi %.0f px (dapat %.1f)" % [tab, MenuUI.PANEL_W, MenuUI._panel.size.x])
		var demo_l: TutorialDemoBase = MenuUI.tutorial_demo(tab)
		if demo_l == null:
			fails.append("demo tab '%s' harus ada saat layout check" % tab)
		elif demo_l.size.x <= 0.0 or demo_l.size.y <= 0.0 or demo_l.size.x > vp_size.x or demo_l.size.y > vp_size.y:
			fails.append("ukuran demo tab '%s' harus valid di dalam layar, dapat %s" % [tab, str(demo_l.size)])
		var page_l := MenuUI._help_tab_pages.get(tab) as Control
		if page_l != null and page_l.size.x <= 0.0:
			fails.append("halaman tutorial '%s' harus punya ukuran" % tab)
	MenuUI._show_help_tab(MenuUI.HELP_TAB_CONTROLS)
	await tree.process_frame
	_check_menu_panel(fails, vp_size, MenuUI.VIEW_HELP + ":controls")
	MenuUI.close()
	if MenuUI.is_open() or tree.paused:
		fails.append("menu jeda harus tertutup & unpause setelah layout check")

	# bersihkan sisa file tes save (save pemain asli tidak pernah tersentuh)
	SaveManager.save_on_exit = false
	SaveManager.autosave_enabled = false
	_clear_test_save()
	SaveManager.set_active_slot(0)
	_finish(fails)

func _collect_ui_texts(node: Node, skip: Array = []) -> String:
	if skip.has(node):
		return ""
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is Button:
		out += (node as Button).text + "\n"
	for child in node.get_children():
		out += _collect_ui_texts(child, skip)
	return out

func _check_menu_panel(fails: Array[String], vp_size: Vector2, view_name: String) -> void:
	var psize: Vector2 = MenuUI._panel.size
	if psize.x <= 0.0 or psize.y <= 0.0:
		fails.append("panel menu %s harus punya ukuran, dapat %s" % [view_name, str(psize)])
	elif psize.x > vp_size.x or psize.y > vp_size.y:
		fails.append("panel menu %s tidak boleh melebihi layar (%s vs %s)" % [view_name, str(psize), str(vp_size)])

func _finish(fails: Array) -> void:
	# Hentikan audio lalu beri 1 frame + 0,1 dtk supaya audio thread melepas playback sebelum quit.
	SFX.stop_all()
	await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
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

## Klik kiri nyata di viewport (posisi = koordinat viewport) untuk tes hit-test GUI.
func _click(pos: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	get_viewport().push_input(mv, true)
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.position = pos
		mb.global_position = pos
		get_viewport().push_input(mb, true)

## Tekan tombol keyboard fisik (mis. KEY_X untuk batalkan mancing).
func _press_key(keycode: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.physical_keycode = keycode
	e.pressed = true
	return e
