extends CharacterBody2D

const SPEED := 90.0

@onready var _machine: FishingMachine = $FishingMachine
@onready var _interact: Area2D = $InteractArea
@onready var _anim: AnimatedSprite2D = $AnimatedSprite2D 

var _zones: Array = []
var _facing := Vector2.DOWN

func _ready() -> void:
	add_to_group("player")
	_interact.area_entered.connect(_on_zone_enter)
	_interact.area_exited.connect(_on_zone_exit)
	SignalBus.equipped_slots_updated.connect(_refresh_prompt)
	SignalBus.map_unlocked.connect(_on_map_unlocked)

func _physics_process(_delta: float) -> void:
	if GameManager.ui_open or _machine.is_busy():
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * SPEED
		if velocity.length_squared() > 1.0:
			var nf := velocity.normalized()
			if nf != _facing:
				_facing = nf
	move_and_slide()
	_update_animation()

func _is_fishing() -> bool:
	return _machine.state != FishingMachine.State.IDLE

func _update_animation() -> void:
	var dir_name := _dir_name(_facing)
	if _is_fishing():
		_anim.play("fishing_" + dir_name)
		return
	if velocity.length_squared() > 1.0:
		_anim.play("walk_" + dir_name)
	else:
		_anim.play("idle_" + dir_name)

## Nama arah (4 arah, sumbu dominan) dari sebuah vektor arah.
func _dir_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "front" if v.y > 0.0 else "back"

## Putar hadap ke titik target (4 arah). Dipakai saat mulai mancing supaya
## animasi fishing_* menghadap air, bukan arah jalan terakhir.
func _face_toward(target: Vector2) -> void:
	var d := target - global_position
	if d.length() < 0.5:
		return
	if absf(d.x) > absf(d.y):
		_facing = Vector2(signf(d.x), 0.0)
	else:
		_facing = Vector2(0.0, signf(d.y))

func _unhandled_input(event: InputEvent) -> void:
	# Esc = batalkan mancing (hanya saat state mancing aktif)
	if event.is_action_pressed("cancel_fishing"):
		if _machine.is_busy():
			_machine.cancel_fishing()
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("interact"):
		return
	# F saat toko terbuka = tutup toko
	if GameUI.shop_visible():
		GameUI.close_shop()
		get_viewport().set_input_as_handled()
		return
	if GameManager.ui_open:
		return
	# Stage 2 (nibble) atau sedang cast: F jangan dipakai buat zona
	if _machine.on_interact():
		get_viewport().set_input_as_handled()
		return
	var z = _pick_zone()
	if z == null:
		return
	get_viewport().set_input_as_handled()
	if z.is_in_group("fishing_zone"):
		# Arah hadap + titik lempar diambil dari bentuk air zona lalu dicek ke tile
		# air (kalau arahnya menghadap darat, dibalik ke sisi berair), bukan arah
		# jalan terakhir: karakter selalu menghadap perairan saat mancing.
		var target: Vector2 = z.global_position
		if z.has_method("cast_point_from"):
			target = z.cast_point_from(global_position)
		_face_toward(target)
		_machine.start_fishing(str(z.get("map_id")), target)
	elif z.is_in_group("shop_zone"):
		GameUI.open_shop(z)
	elif z.is_in_group("unlock_booth"):
		_unlock(z)

func _unlock(z) -> void:
	var map_id := str(z.get("map_id"))
	if z.is_unlocked():
		GameManager.notify("Sudah terbuka: " + str(DataManager.MAPS[map_id]["name"]))
	elif GameManager.try_unlock_map(map_id):
		SFX.play("coin")
		GameManager.notify("Berhasil dibuka: " + str(DataManager.MAPS[map_id]["name"]))
	else:
		GameManager.notify("Koin kurang (%d)" % z.cost())
	_refresh_prompt()

func _pick_zone():
	var best = null
	var best_rank := 99
	for z in _zones:
		var rank := 5
		if z.is_in_group("shop_zone"):
			rank = 1
		elif z.is_in_group("npc_dialog"):
			rank = 2
		elif z.is_in_group("unlock_booth"):
			rank = 3
		elif z.is_in_group("fishing_zone"):
			rank = 4
		if rank < best_rank:
			best_rank = rank
			best = z
	return best

func _refresh_prompt() -> void:
	var z = _pick_zone()
	var text := ""
	if z != null:
		if z.is_in_group("fishing_zone"):
			var map_id := str(z.get("map_id"))
			if not GameManager.is_map_unlocked(map_id):
				var cost := int(DataManager.MAPS.get(map_id, {}).get("unlock_cost", 0))
				text = "Area terkunci — buka lewat loket (%d koin)" % cost
			elif GameManager.has_rod_equipped():
				text = "[F] Kail"
			else:
				text = "Butuh pancingan — beli di toko"
		elif z.is_in_group("shop_zone"):
			text = "[F] Toko"
		elif z.is_in_group("unlock_booth") and z.is_unlocked():
			text = str(DataManager.MAPS[z.get("map_id")]["name"]) + " — terbuka"
		elif z.is_in_group("unlock_booth"):
			text = "[F] Buka %s (%d)" % [str(DataManager.MAPS[z.get("map_id")]["name"]), z.cost()]
	SignalBus.prompt_changed.emit(text)

func _on_map_unlocked(_map_id: String) -> void:
	_refresh_prompt()

func _on_zone_enter(a: Area2D) -> void:
	if not _zones.has(a):
		_zones.append(a)
	if a.is_in_group("fishing_zone"):
		GameManager.current_map_id = str(a.get("map_id"))
	_refresh_prompt()

func _on_zone_exit(a: Area2D) -> void:
	_zones.erase(a)
	_refresh_prompt()
