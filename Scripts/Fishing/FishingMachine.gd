extends Node2D
class_name FishingMachine
## State machine mancing (game_guide.md §4.B).
## Lempar F -> tunggu -> tanda ! -> tekan F -> minigame.

enum State { IDLE, CAST_IDLE, NIBBLE_WARNING, STRIKE_MINIGAME }

const BOB_CAST_DISTANCE := 30.0
const CAST_WAIT_MIN := 2.0   # detik sebelum minigame muncul otomatis
const CAST_WAIT_MAX := 3.0
const NIBBLE_MIN := 1.0
const NIBBLE_MAX := 1.5

var state: State = State.IDLE
var _timer := 0.0
var _map_id := "map_1"
var _pending := ""
var _cast_target := Vector2.ZERO
var _bobber_local := Vector2(0, 20)
var _splash_serial := 0

func _ready() -> void:
	SignalBus.minigame_finished.connect(_on_minigame_finished)

func is_busy() -> bool:
	return state != State.IDLE

func start_fishing(map_id: String, zone_center: Vector2 = Vector2.ZERO) -> bool:
	if state != State.IDLE:
		return false
	if not GameManager.has_rod_equipped():
		GameManager.notify("Butuh pancingan — beli pancingan dulu di toko")
		return false
	if not GameManager.is_map_unlocked(map_id):
		var cost := int(DataManager.MAPS.get(map_id, {}).get("unlock_cost", 0))
		GameManager.notify("Area terkunci — buka lewat loket (%d koin)" % cost)
		return false
	_map_id = map_id
	GameManager.current_map_id = map_id
	_cast_target = zone_center
	_update_bobber()
	state = State.CAST_IDLE
	GameManager.fishing_active = true
	_timer = randf_range(CAST_WAIT_MIN, CAST_WAIT_MAX)
	_splash_serial += 1
	SFX.play("cast")
	_schedule_landing_splash(_splash_serial)
	queue_redraw()
	return true

## Bobber mendarat: splash sedikit setelah whoosh lempar (batal kalau mancing dibatalkan).
## serial = penanda cast; cast baru / reset membatalkan splash lama.
func _schedule_landing_splash(serial: int) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(0.6).timeout.connect(_play_landing_splash.bind(serial))

func _play_landing_splash(serial: int) -> void:
	if serial != _splash_serial:
		return
	if state == State.CAST_IDLE:
		SFX.play("splash")

## Dipanggil Player saat F ditekan. True = event terkonsumsi.
func on_interact() -> bool:
	if state == State.NIBBLE_WARNING:
		_hook()
		return true
	if state == State.CAST_IDLE:
		GameManager.notify("Tunggu ikannya menggigit...")
		return true
	return false

## Esc: batalkan mancing. Pelet sudah dipotong saat STRIKE_MINIGAME dimulai;
## membatalkan sebelum minigame tidak memotong pelet.
func cancel_fishing() -> void:
	if state == State.IDLE:
		return
	if state == State.STRIKE_MINIGAME and GameUI.minigame.visible:
		GameUI.cancel_minigame()
	GameManager.notify("Mancing dibatalkan")
	_reset()

func _process(delta: float) -> void:
	if state == State.CAST_IDLE:
		_timer -= delta
		if _timer <= 0.0:
			# Stage 2: ikan menggigit, pemain punya waktu tekan F.
			SFX.play("bite")
			state = State.NIBBLE_WARNING
			_timer = randf_range(NIBBLE_MIN, NIBBLE_MAX)
			queue_redraw()
	elif state == State.NIBBLE_WARNING:
		_timer -= delta
		if _timer <= 0.0:
			# Telat tekan F: ikan lepas (SFX sama dengan kalah minigame).
			SFX.play("escape")
			GameManager.notify("Yah, ikan lepas...")
			_reset()

## Mulai Strike: umpan langsung dikonsumsi, roll ikan, buka minigame.
func _hook() -> void:
	var bait := GameManager.equipped_bait()
	GameManager.consume_equipped_bait()
	_pending = DataManager.roll_catch(_map_id, bait)
	state = State.STRIKE_MINIGAME
	SFX.play("reel")
	SignalBus.minigame_start.emit(_pending)
	queue_redraw()

func _on_minigame_finished(won: bool) -> void:
	if state != State.STRIKE_MINIGAME:
		return
	if won:
		if GameManager.add_item(_pending, 1):
			SignalBus.fish_caught.emit(_pending, 1)
			GameManager.notify("Dapat %s!" % DataManager.display_name(_pending))
		else:
			GameManager.notify("Tas penuh — %s dibuang" % DataManager.display_name(_pending))
	else:
		GameManager.notify("Ikan kabur...")
	_reset()

func _reset() -> void:
	state = State.IDLE
	_pending = ""
	_splash_serial += 1
	GameManager.fishing_active = false
	queue_redraw()

func _update_bobber() -> void:
	var parent2d := get_parent() as Node2D
	if parent2d == null or _cast_target == Vector2.ZERO:
		_bobber_local = Vector2(0, 20)
		return
	var to_target := _cast_target - parent2d.global_position
	if to_target.length() < 1.0:
		_bobber_local = Vector2(0, 20)
		return
	var dist := minf(BOB_CAST_DISTANCE, to_target.length())
	_bobber_local = to_target.normalized() * dist

## Placeholder garis pancing + bobber + tanda "!". Ganti dengan sprite (game_guide.md §9).
func _draw() -> void:
	if state == State.IDLE:
		return
	var bobber := _bobber_local if is_inside_tree() else Vector2(0, 20)
	draw_line(Vector2(0, -4), bobber, Color(0.95, 0.95, 0.95, 0.8), 1.0)
	draw_circle(bobber, 3.5, Color(0.95, 0.95, 0.95))
	draw_circle(bobber + Vector2(0, -1.5), 1.8, Color(0.9, 0.2, 0.2))
	if state == State.NIBBLE_WARNING:
		var pos := bobber + Vector2(-6, -16)
		draw_string_outline(ThemeDB.fallback_font, pos, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, 4, Color(0, 0, 0, 0.85))
		draw_string(ThemeDB.fallback_font, pos, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, Color(1.0, 0.85, 0.2))
