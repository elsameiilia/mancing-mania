extends CharacterBody2D

@export var speed := 25.0
@export var wander_radius_x := 1088.0 
@export var wander_radius_y := 800.0 
@export var wait_min := 1.0       
@export var wait_max := 5.0       

@onready var _anim: AnimatedSprite2D = $AnimatedSprite2D

var _start_pos: Vector2
var _target_pos: Vector2
var _is_waiting := false
var _wait_timer := 0.0

func _ready() -> void:
	_start_pos = global_position
	_pick_new_target()

func _physics_process(delta: float) -> void:
	if _is_waiting:
		velocity = Vector2.ZERO
		_wait_timer -= delta
		if _anim.sprite_frames.has_animation("idle"):
			_anim.play("idle")
		if _wait_timer <= 0.0:
			_is_waiting = false
			_pick_new_target()
		return

	var to_target := _target_pos - global_position
	if to_target.length() < 4.0:
		_is_waiting = true
		_wait_timer = randf_range(wait_min, wait_max)
		velocity = Vector2.ZERO
	else:
		var dir := to_target.normalized()
		velocity = dir * speed
		_anim.flip_h = dir.x < 0
		if _anim.sprite_frames.has_animation("walk"):
			_anim.play("walk")

	move_and_slide()

	if get_slide_collision_count() > 0:
		_is_waiting = true
		_wait_timer = randf_range(0.5, 1.5)

func _pick_new_target() -> void:
	var offset := Vector2(
		randf_range(-wander_radius_x, wander_radius_x),
		randf_range(-wander_radius_y, wander_radius_y)
	)
	_target_pos = _start_pos + offset
