extends Node2D
## HomeActor — aktor dekorasi Home (Revisi 17).
##
## Cuma visual: membungkus AnimatedSprite2D hasil clone `Player.tscn` (SpriteFrames
## asli, tanpa script Player, tanpa fisika, tanpa kamera, tanpa FishingMachine, bukan
## grup "player"). Dipakai `HomePlayback` untuk diorama kolam di Home: jalan, diam,
## atau mancing dengan gambar garis + pelampung + "!" sendiri (tanpa SFX dan tanpa
## menyentuh GameManager/tas/koin/save/minigame).
##
## Semua durasi & kecepatan ada di konstanta di bawah — gampang diatur.
## Logika berjalan lewat `advance(delta)` yang dipanggil HomePlayback, jadi bisa
## dites deterministik tanpa menunggu frame.

enum Mode { IDLE, WALK, FISH }
enum FishPhase { NONE, WAIT, NIBBLE, PAUSE }

const WALK_SPEED := 90.0
const ARRIVE_RADIUS := 2.0
const BOB_CAST_DISTANCE := 30.0
const CAST_WAIT_MIN := 2.0
const CAST_WAIT_MAX := 3.0
const NIBBLE_MIN := 1.0
const NIBBLE_MAX := 1.5
const FISH_PAUSE_MIN := 0.9
const FISH_PAUSE_MAX := 1.4

var mode: Mode = Mode.IDLE
var fish_phase: FishPhase = FishPhase.NONE
var facing := Vector2.DOWN
## Sisa lemparan di sesi mancing sekarang; -1 = ulang terus (pemancing diam).
var casts_left := 0

var _sprite: AnimatedSprite2D
var _target := Vector2.ZERO
var _timer := 0.0
var _on_done := Callable()
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.randomize()

## Pasang sprite (dari clone Player.tscn). Sprite dijadikan anak aktor ini.
func attach_sprite(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	if _sprite == null:
		return
	if _sprite.get_parent() != self:
		if _sprite.get_parent() != null:
			_sprite.get_parent().remove_child(_sprite)
		add_child(_sprite)
	_apply_idle_anim()

## Diam di tempat. duration <= 0 = diam sampai dipanggil perintah lain.
func idle(duration := 0.0, on_done := Callable()) -> void:
	mode = Mode.IDLE
	_target = position
	_timer = maxf(duration, 0.0)
	_on_done = on_done
	fish_phase = FishPhase.NONE
	casts_left = 0
	_apply_idle_anim()
	queue_redraw()

## Jalan lurus ke target; on_done dipanggil setelah sampai.
func walk_to(target: Vector2, on_done := Callable()) -> void:
	mode = Mode.WALK
	_target = target
	_timer = 0.0
	_on_done = on_done
	fish_phase = FishPhase.NONE
	casts_left = 0
	_face_toward(target - position)
	_apply_walk_anim()
	queue_redraw()

## Mancing ke arah dir (4 arah: kiri/kanan/depan/belakang). casts = jumlah lemparan
## sebelum selesai; -1 = ulang terus. on_done dipanggil setelah lemparan terakhir.
func fish(dir: Vector2, casts := -1, on_done := Callable()) -> void:
	mode = Mode.FISH
	_timer = 0.0
	_on_done = on_done
	if dir.length_squared() > 0.0:
		_face_toward(dir)
	casts_left = casts
	_start_cast()

## Arahkan hadap (tanpa mengubah mode). Dipakai untuk diam menghadap arah tertentu.
func face(dir: Vector2) -> void:
	if dir.length_squared() > 0.0:
		_face_toward(dir)
	if mode == Mode.IDLE:
		_apply_idle_anim()

## Tick manual: dipanggil HomePlayback (dan tes) supaya perilaku bisa dites tanpa nunggu frame.
func advance(delta: float) -> void:
	match mode:
		Mode.WALK:
			_advance_walk(delta)
		Mode.IDLE:
			_advance_idle(delta)
		Mode.FISH:
			_advance_fish(delta)

## Posisi pelampung relatif aktor saat garis sedang terlihat (Vector2.ZERO kalau tidak).
func bobber_local() -> Vector2:
	if mode != Mode.FISH:
		return Vector2.ZERO
	if fish_phase != FishPhase.WAIT and fish_phase != FishPhase.NIBBLE:
		return Vector2.ZERO
	return facing * BOB_CAST_DISTANCE

func _advance_walk(delta: float) -> void:
	var to := _target - position
	var dist := to.length()
	if dist <= ARRIVE_RADIUS or dist <= WALK_SPEED * delta:
		position = _target
		_finish_action()
		return
	position += to / dist * WALK_SPEED * delta
	_face_toward(to)
	_apply_walk_anim()

func _advance_idle(delta: float) -> void:
	if _timer <= 0.0:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.0
		_finish_action()

func _advance_fish(delta: float) -> void:
	match fish_phase:
		FishPhase.WAIT:
			_timer -= delta
			if _timer <= 0.0:
				fish_phase = FishPhase.NIBBLE
				_timer = _rng.randf_range(NIBBLE_MIN, NIBBLE_MAX)
				queue_redraw()
		FishPhase.NIBBLE:
			_timer -= delta
			if _timer <= 0.0:
				fish_phase = FishPhase.PAUSE
				_timer = _rng.randf_range(FISH_PAUSE_MIN, FISH_PAUSE_MAX)
				queue_redraw()
		FishPhase.PAUSE:
			_timer -= delta
			if _timer <= 0.0:
				_start_cast()

func _start_cast() -> void:
	if casts_left == 0:
		_finish_action()
		return
	if casts_left > 0:
		casts_left -= 1
	fish_phase = FishPhase.WAIT
	_timer = _rng.randf_range(CAST_WAIT_MIN, CAST_WAIT_MAX)
	_apply_fish_anim()
	queue_redraw()

func _finish_action() -> void:
	var cb := _on_done
	_on_done = Callable()
	mode = Mode.IDLE
	fish_phase = FishPhase.NONE
	casts_left = 0
	_timer = 0.0
	_apply_idle_anim()
	queue_redraw()
	if cb.is_valid():
		cb.call()

func _face_toward(delta_vec: Vector2) -> void:
	if delta_vec.length_squared() > 0.0001:
		facing = delta_vec.normalized()

func _dir_name() -> String:
	if absf(facing.x) > absf(facing.y):
		return "right" if facing.x > 0.0 else "left"
	return "front" if facing.y >= 0.0 else "back"

func _apply_idle_anim() -> void:
	if _sprite == null:
		return
	var anim := StringName("idle_" + _dir_name())
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(anim):
		anim = StringName("walk_" + _dir_name())
	_sprite.play(anim)
	_sprite.stop()
	_sprite.frame = 0

func _apply_walk_anim() -> void:
	if _sprite == null:
		return
	var anim := StringName("walk_" + _dir_name())
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)

func _apply_fish_anim() -> void:
	if _sprite == null:
		return
	var anim := StringName("fishing_" + _dir_name())
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(anim):
		anim = StringName("fishing_right" if facing.x >= 0.0 else "fishing_left")
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)

## Placeholder garis pancing + pelampung + "!" — sama seperti FishingMachine._draw,
## tapi tanpa logic/umpan/SFX. Digambar hanya saat cast menunggu atau ikan menggigit.
func _draw() -> void:
	var bobber := bobber_local()
	if bobber == Vector2.ZERO:
		return
	draw_line(Vector2(0, -4), bobber, Color(0.95, 0.95, 0.95, 0.8), 1.0)
	draw_circle(bobber, 3.5, Color(0.95, 0.95, 0.95))
	draw_circle(bobber + Vector2(0, -1.5), 1.8, Color(0.9, 0.2, 0.2))
	if fish_phase == FishPhase.NIBBLE:
		var pos := bobber + Vector2(-6, -16)
		draw_string_outline(ThemeDB.fallback_font, pos, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, 4, Color(0, 0, 0, 0.85))
		draw_string(ThemeDB.fallback_font, pos, "!", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 30, Color(1.0, 0.85, 0.2))
