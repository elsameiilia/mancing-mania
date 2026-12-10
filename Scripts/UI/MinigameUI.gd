extends Control
class_name MinigameUI
## Bar hijau naik saat minigame_reel ditahan, turun oleh gravitasi.
## Ikan harus berada di dalam bar hijau agar progress terisi.

const TRACK_W := 48.0
const TRACK_H := 320.0        # memanjang vertikal (dulu 240)
const BASE_BAR_H := 64.0
const PANEL_W := 150.0
const PANEL_H := 376.0        # 12 + 320 track + 44 hint

var _item_id := ""
var _difficulty := 0.5
var _progress := 50.0
var _bar_y := 0.0      # posisi atas bar hijau (lokal track)
var _bar_vel := 0.0
var _fish_y := 0.0
var _fish_target := 0.0
var _fish_timer := 0.0

var _panel: Panel
var _track: Control
var _bar: ColorRect
var _fish: Panel
var _prog_bar: ProgressBar

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = Panel.new()
	add_child(_panel)

	_track = Control.new()
	_track.position = Vector2(60, 12)
	_track.size = Vector2(TRACK_W, TRACK_H)
	_track.clip_contents = true
	_panel.add_child(_track)

	var track_bg := ColorRect.new()
	track_bg.color = Color(0.1, 0.1, 0.12, 0.9)
	track_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.add_child(track_bg)

	_bar = ColorRect.new()
	_bar.color = Color(0.3, 0.85, 0.35, 0.75)
	_track.add_child(_bar)

	# Placeholder lingkaran — species ikan sengaja disembunyikan.
	_fish = Panel.new()
	var fish_sb := StyleBoxFlat.new()
	fish_sb.bg_color = Color(0.88, 0.88, 0.88)
	fish_sb.set_corner_radius_all(10)
	_fish.add_theme_stylebox_override("panel", fish_sb)
	_track.add_child(_fish)

	_prog_bar = ProgressBar.new()
	_prog_bar.position = Vector2(30, 12)
	_prog_bar.size = Vector2(16, TRACK_H)
	_prog_bar.max_value = 100.0
	_prog_bar.show_percentage = false
	_prog_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_panel.add_child(_prog_bar)

	var hint := Label.new()
	hint.text = "Tahan F / Spasi / Klik"
	hint.position = Vector2(10, 12 + TRACK_H + 8)
	hint.size = Vector2(PANEL_W - 20, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	_panel.add_child(hint)

func open(item_id: String) -> void:
	_item_id = item_id
	_difficulty = float(DataManager.FISH[item_id]["difficulty"])
	_progress = 50.0
	_bar_y = (TRACK_H - _bar_h()) * 0.5
	_bar_vel = 0.0
	_fish_y = TRACK_H * 0.5
	_fish_target = _fish_y
	_fish_timer = 0.4
	_place_panel()
	visible = true
	_layout()

## Panel nempel di samping player, seberang arah hadap (kiri -> kiri, kanan -> kanan).
func _place_panel() -> void:
	var left := false
	var screen := get_viewport_rect().size * 0.5
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		var p := players[0] as Node2D
		left = p.get("_facing").x < -0.1
		screen = get_viewport().get_canvas_transform() * p.global_position
	var gap := 28.0
	var x := (screen.x - gap - PANEL_W) if left else (screen.x + gap)
	var vw := get_viewport_rect().size.x
	var vh := get_viewport_rect().size.y
	x = clampf(x, 4.0, vw - PANEL_W - 4.0)
	var y := clampf(screen.y - PANEL_H * 0.5, 4.0, vh - PANEL_H - 4.0)
	_panel.position = Vector2(x, y)

func _bar_h() -> float:
	return BASE_BAR_H + GameManager.rod_bar_bonus()

func _process(delta: float) -> void:
	if not visible:
		return

	# Bar hijau: reel = dorong ke atas, lepas = gravitasi.
	if Input.is_action_pressed("minigame_reel"):
		_bar_vel -= 600.0 * delta
	else:
		_bar_vel += 700.0 * delta
	_bar_vel = clampf(_bar_vel, -420.0, 420.0)
	_bar_y += _bar_vel * delta
	var bh := _bar_h()
	if _bar_y < 0.0:
		_bar_y = 0.0
		_bar_vel = 0.0
	elif _bar_y > TRACK_H - bh:
		_bar_y = TRACK_H - bh
		_bar_vel = 0.0

	# Ikan: makin tinggi difficulty makin cepat & liar.
	_fish_timer -= delta
	if _fish_timer <= 0.0:
		_fish_timer = randf_range(0.3, 0.9) / (0.5 + _difficulty)
		_fish_target = randf_range(8.0, TRACK_H - 8.0)
	var fish_speed := 60.0 + 180.0 * _difficulty
	_fish_y = move_toward(_fish_y, _fish_target, fish_speed * delta)

	# Progress: ikan di dalam bar = isi, di luar = kosong.
	var pad := 6.0
	var inside := _fish_y >= _bar_y + pad and _fish_y <= _bar_y + bh - pad
	if inside:
		_progress += 30.0 * delta
	else:
		_progress -= (12.0 + 30.0 * _difficulty) * delta
	_progress = clampf(_progress, 0.0, 100.0)

	_layout()

	if _progress >= 100.0:
		_end(true)
	elif _progress <= 0.0:
		_end(false)

func _layout() -> void:
	var bh := _bar_h()
	_bar.position = Vector2(2, _bar_y)
	_bar.size = Vector2(TRACK_W - 4, bh)
	# placeholder lingkaran abu-abu (species ikan tidak ditampilkan)
	_fish.position = Vector2(TRACK_W * 0.5 - 10, _fish_y - 10)
	_fish.size = Vector2(20, 20)
	_prog_bar.value = _progress

func _end(won: bool) -> void:
	visible = false
	SignalBus.minigame_finished.emit(won)
