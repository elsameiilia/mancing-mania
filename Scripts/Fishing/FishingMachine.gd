extends Node2D
class_name FishingMachine
## State machine mancing 3 tahap (game_guide.md §4.B).

enum State { IDLE, CAST_IDLE, NIBBLE_WARNING, STRIKE_MINIGAME }

var state: State = State.IDLE
var _timer := 0.0
var _map_id := "map_1"
var _pending := ""

func _ready() -> void:
	SignalBus.minigame_finished.connect(_on_minigame_finished)

func start_fishing(map_id: String) -> void:
	if state != State.IDLE:
		return
	if not GameManager.has_rod_equipped():
		GameManager.notify("Butuh pancingan — buka tas (B), pilih, tekan E")
		return
	_map_id = map_id
	GameManager.current_map_id = map_id
	state = State.CAST_IDLE
	_timer = randf_range(1.5, 4.0)
	SFX.play("splash")
	queue_redraw()

## Dipanggil Player saat F ditekan. True = event terkonsumsi.
func on_interact() -> bool:
	if state == State.NIBBLE_WARNING:
		_hook()
		return true
	return state == State.CAST_IDLE  # F saat menunggu: jangan jatuh ke zona

func _process(delta: float) -> void:
	if state == State.CAST_IDLE:
		_timer -= delta
		if _timer <= 0.0:
			state = State.NIBBLE_WARNING
			_timer = randf_range(1.0, 1.5)
			SFX.play("splash")
			queue_redraw()
	elif state == State.NIBBLE_WARNING:
		_timer -= delta
		if _timer <= 0.0:
			GameManager.notify("Yah, ikan lepas...")
			_reset()

## Hook di Stage 2: umpan langsung dikonsumsi, roll ikan, buka minigame.
func _hook() -> void:
	var bait := GameManager.equipped_bait()
	var bonus := DataManager.bait_bonus(bait)
	GameManager.consume_equipped_bait()
	_pending = DataManager.roll_catch(_map_id, bonus)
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
	queue_redraw()

## Placeholder bobber + tanda "!". Ganti dengan sprite (game_guide.md §9).
func _draw() -> void:
	if state == State.IDLE:
		return
	var bobber := Vector2(0, 20)
	draw_circle(bobber, 3.0, Color(0.95, 0.95, 0.95))
	draw_circle(bobber + Vector2(0, -1.5), 1.5, Color(0.9, 0.2, 0.2))
	if state == State.NIBBLE_WARNING:
		draw_string(ThemeDB.fallback_font, Vector2(-4, -18), "!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.2))
