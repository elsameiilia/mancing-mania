extends Control
class_name TutorialDemoBase
## Dasar semua demo tutorial animasi di panel Bantuan (tanpa file video).
##
## Subclass mengisi `step_texts()`, `phase_seconds()`, dan `phase_labels()`,
## lalu menggambar sendiri di `_draw()`. Mesin fase (`advance`, `restart`,
## `set_running`, `active_step`) ada di sini supaya bisa dites deterministik.
##
## Sprite karakter diambil dari `Player.tscn` (hanya `AnimatedSprite2D`; script
## Player, FishingMachine, kamera, collision, dan InteractArea dibuang sebelum
## masuk tree). Semua demo murni dekorasi: tidak menyentuh state game atau SFX.

signal step_changed(step: int)

const PLAYER_SCENE := preload("res://Scenes/Entities/Player.tscn")

const COL_GOLD := Color(1.0, 0.85, 0.4, 1.0)
const COL_TEXT := Color(0.95, 0.95, 0.95, 1.0)
const COL_DIM := Color(1.0, 1.0, 1.0, 0.55)
const COL_DARK := Color(0.08, 0.08, 0.08, 0.85)
const COL_GRASS := Color(0.16, 0.28, 0.18)
const COL_WATER := Color(0.16, 0.38, 0.55)
const COL_WOOD := Color(0.43, 0.3, 0.18)
const COL_PANEL := Color(0.13, 0.11, 0.09, 0.96)
const COL_BORDER := Color(0.55, 0.4, 0.25, 1.0)
const COL_GREEN := Color(0.2, 0.75, 0.3, 0.9)

var _phase := 0
var _timer := 0.0
var _clock := 0.0
var _running := true
var _sprite: AnimatedSprite2D

func _ready() -> void:
	custom_minimum_size = Vector2(480, 270)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _wants_sprite():
		_attach_sprite()
	_apply_anim()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	advance(delta)

## Majukan animasi secara deterministik (dipakai _process dan tes).
func advance(delta: float) -> void:
	if not _running:
		return
	_clock += delta
	_timer += delta
	var durs := phase_seconds()
	if durs.is_empty():
		return
	var guard := 0
	while guard < 16:
		var dur := maxf(float(durs[_phase]), 0.01)
		if _timer < dur:
			break
		_timer -= dur
		_phase = (_phase + 1) % durs.size()
		_apply_anim()
		step_changed.emit(_phase)
		guard += 1
	if guard >= 16:
		_timer = 0.0
	queue_redraw()

## Mulai ulang dari fase pertama.
func restart() -> void:
	_phase = 0
	_timer = 0.0
	_clock = 0.0
	_apply_anim()
	step_changed.emit(_phase)
	queue_redraw()

## Nyalakan/matikan animasi (panel ditutup atau pindah tab).
func set_running(on: bool) -> void:
	_running = on
	set_process(on)
	if _sprite == null:
		return
	if on:
		_apply_anim()
	else:
		_sprite.stop()

func is_running() -> bool:
	return _running

func active_step() -> int:
	return _phase

func phase_label() -> String:
	var labels := phase_labels()
	if labels.is_empty() or _phase >= labels.size():
		return ""
	return str(labels[_phase])

func phase_progress() -> float:
	var durs := phase_seconds()
	if durs.is_empty() or _phase >= durs.size():
		return 0.0
	return clampf(_timer / maxf(float(durs[_phase]), 0.01), 0.0, 1.0)

func step_count() -> int:
	return step_texts().size()

func has_sprite() -> bool:
	return _sprite != null

# --- kontrak subclass ---

func step_texts() -> Array:
	return []

func phase_seconds() -> Array:
	return []

func phase_labels() -> Array:
	return step_texts()

func _wants_sprite() -> bool:
	return true

func _apply_anim() -> void:
	pass

# --- sprite & helper gambar ---

func _attach_sprite() -> void:
	var src := PLAYER_SCENE.instantiate()
	var sprite := src.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		src.free()
		return
	src.remove_child(sprite)
	src.free()
	_sprite = sprite
	_sprite.name = "PlayerSprite"
	_sprite.scale = Vector2(3, 3)
	_sprite.z_index = 2
	add_child(_sprite)
	_sprite.position = _player_pos()

func _play_anim(anim: String, hold_frame := false) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	if not _sprite.sprite_frames.has_animation(anim):
		return
	_sprite.play(anim)
	if hold_frame:
		_sprite.stop()
		_sprite.frame = 0

func _player_pos() -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2(130, 180)
	return Vector2(size.x * 0.27, size.y * 0.68)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if _sprite != null:
			_sprite.position = _player_pos()
		queue_redraw()

func _draw_key(pos: Vector2, label: String, box := Vector2(24, 24), font_size := 15) -> void:
	draw_rect(Rect2(pos, box), COL_DARK, true)
	draw_rect(Rect2(pos, box), COL_GOLD, false, 2.0)
	var text_w := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := pos.y + (box.y + font_size * 0.7) * 0.5
	draw_string(ThemeDB.fallback_font, Vector2(pos.x + (box.x - text_w) * 0.5, baseline),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

func _draw_phase_tag(text: String, width := 148.0) -> void:
	draw_rect(Rect2(8, 8, width, 26), Color(0, 0, 0, 0.45), true)
	draw_string(ThemeDB.fallback_font, Vector2(14, 26), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_GOLD)

func _draw_tex(tex: Texture2D, rect: Rect2) -> void:
	if tex != null:
		draw_texture_rect(tex, rect, false)

func _draw_panel(rect: Rect2, fill := COL_PANEL, border := COL_BORDER) -> void:
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 2.0)
