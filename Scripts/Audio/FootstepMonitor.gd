extends Node
## FootstepMonitor — SFX langkah mengikuti sprite pemain tanpa menyentuh Player.gd/Player.tscn.
## Pemain dicari lewat group "player" (di-add oleh Player.gd), lalu tiap frame dicek:
##   walk_left/walk_right (4 frame) -> bunyi di frame 0 & 2
##   walk_front/walk_back (2 frame) -> bunyi di frame 0 saja (tempo sama, 0,4 dtk)
## Idle (sprite stop), animasi mancing, atau file SFX belum ada = diam tanpa error.

const STEP_KEY := "step"
const FOOT_FRAMES := {
	"walk_front": [0],
	"walk_back": [0],
	"walk_left": [0, 2],
	"walk_right": [0, 2],
}
const MIN_GAP_MS := 150
const PITCH_MIN := 0.94
const PITCH_MAX := 1.06
const VOL_MIN_DB := -1.5
const VOL_MAX_DB := 0.5

var _sprite: AnimatedSprite2D = null
var _last_anim := ""
var _last_frame := -1
var _was_playing := false
var _last_step_ms := -1000000

func _process(_delta: float) -> void:
	poll()

## Cek satu kali; dipisah dari _process supaya bisa dites tanpa menunggu frame.
func poll() -> void:
	if not SFX.has_sound(STEP_KEY):
		return
	if not is_instance_valid(_sprite):
		_sprite = _find_sprite()
		if _sprite == null:
			_reset_tracking()
			return
	if not _sprite.is_playing():
		_reset_tracking()
		return
	var anim := String(_sprite.animation)
	if not anim.begins_with("walk_"):
		_reset_tracking()
		return

	var frame := _sprite.frame
	var started := not _was_playing
	var anim_changed := anim != _last_anim
	var frame_changed := frame != _last_frame
	_was_playing = true
	_last_anim = anim
	_last_frame = frame

	if not (FOOT_FRAMES.get(anim, []) as Array).has(frame):
		return
	# Langkah pertama saat mulai jalan (frame 0), atau frame tapakan berikutnya.
	# Ganti arah (animasi reset ke frame 0) tidak memicu langkah dobel.
	if not (started or (frame_changed and not anim_changed)):
		return
	var now := Time.get_ticks_msec()
	if now - _last_step_ms < MIN_GAP_MS:
		return
	_last_step_ms = now
	SFX.play(STEP_KEY, randf_range(VOL_MIN_DB, VOL_MAX_DB), -1.0, randf_range(PITCH_MIN, PITCH_MAX))

func _reset_tracking() -> void:
	_was_playing = false
	_last_anim = ""
	_last_frame = -1

func _find_sprite() -> AnimatedSprite2D:
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		return null
	var direct := p.get_node_or_null("AnimatedSprite2D")
	if direct is AnimatedSprite2D:
		return direct
	for c in p.find_children("*", "AnimatedSprite2D", true, false):
		if c is AnimatedSprite2D:
			return c
	return null
