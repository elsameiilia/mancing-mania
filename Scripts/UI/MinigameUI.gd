extends Control
class_name MinigameUI
## Bar hijau naik saat minigame_reel ditahan, turun oleh gravitasi.
## Progress mulai 100% dan dipertahankan selama ikan berada di bar hijau.
## Progress habis atau timer habis = ikan lepas.

const TRACK_W := 48.0
const TRACK_H := 320.0        # memanjang vertikal (dulu 240)
const BASE_BAR_H := 64.0
const PANEL_W := 150.0
const PANEL_H := 396.0        # 12 + 320 track + 64 hint 2 baris
const TIME_LIMIT := 20.0      # batas waktu keseluruhan minigame (detik)
const WIN_HOLD_TIME := 0.5   # tahan bar di 100% selama ini untuk menang
const PROGRESS_GAIN := 15.0
const PROGRESS_LOSS_BASE := 8.0
const PROGRESS_LOSS_DIFFICULTY := 20.0
## Fisika bar hijau (dilunakkan supaya tidak terlalu sensitif).
const REEL_ACCEL := 420.0
const GRAVITY_ACCEL := 480.0
const BAR_MAX_SPEED := 220.0
## Gerak ikan: liar seperti versi awal, tapi turunnya diperlambat (tidak langsung drop).
const FISH_SPEED_MIN := 60.0
const FISH_SPEED_RANGE := 200.0
const FISH_DOWN_FACTOR := 0.5

var _item_id := ""
var _difficulty := 0.5
var _progress := 100.0        # stamina tangkapan (100..0)
var _time_left := TIME_LIMIT
var _full_hold := 0.0        # lama bar bertahan di 100%
var _was_dropped := false    # bar sempat turun (syarat "kembali ke 100%")
var _bar_y := 0.0      # posisi atas bar hijau (lokal track)
var _bar_vel := 0.0
var _fish_y := 0.0
var _fish_target := 0.0
var _fish_timer := 0.0
var _input_grace := 0.0   # F yang dipakai untuk hook jangan langsung menarik bar

var _panel: Panel
var _track: Control
var _bar: ColorRect
var _fish: Panel
var _prog_bar: ProgressBar
var _hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = Panel.new()
	_panel.size = Vector2(PANEL_W, PANEL_H)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.13, 0.11, 0.09, 0.94)
	panel_sb.border_color = Color(0.78, 0.62, 0.35, 1.0)
	panel_sb.set_border_width_all(3)
	panel_sb.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", panel_sb)
	add_child(_panel)
	get_viewport().size_changed.connect(_place_panel)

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

	_hint = Label.new()
	_hint.text = "Tahan F / Spasi / Klik"
	_hint.position = Vector2(8, 12 + TRACK_H + 6)
	_hint.size = Vector2(PANEL_W - 16, 46)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 11)
	_panel.add_child(_hint)

## Pastikan root full-rect lalu tempatkan panel sesuai ukuran viewport sekarang.
func _fit_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place_panel()

func open(item_id: String) -> void:
	if not DataManager.FISH.has(item_id):
		push_warning("MinigameUI.open: item tidak dikenal '%s'" % item_id)
		return
	_item_id = item_id
	_difficulty = float(DataManager.FISH[item_id]["difficulty"])
	_progress = 100.0
	_time_left = TIME_LIMIT
	_full_hold = 0.0
	_was_dropped = false
	_bar_y = (TRACK_H - _bar_h()) * 0.5
	_bar_vel = 0.0
	_fish_y = TRACK_H * 0.5
	_fish_target = _fish_y
	_fish_timer = 0.4
	_input_grace = 0.25
	_fit_viewport()
	_layout()
	visible = true
	move_to_front()
	SFX.bgm_overlay("bgm_minigame")

## Panel selalu di kanan-tengah layar (tidak tergantung kamera / posisi player).
func _place_panel() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	_panel.size = Vector2(PANEL_W, PANEL_H)
	var x := vp.x * 0.5 + 90.0
	x = clampf(x, 4.0, maxf(4.0, vp.x - PANEL_W - 4.0))
	var y := (vp.y - PANEL_H) * 0.5
	y = clampf(y, 4.0, maxf(4.0, vp.y - PANEL_H - 4.0))
	_panel.position = Vector2(floor(x), floor(y))

func _bar_h() -> float:
	return BASE_BAR_H + GameManager.rod_bar_bonus()

func _process(delta: float) -> void:
	if not visible:
		return

	# Bar hijau: reel = dorong ke atas, lepas = gravitasi.
	if _input_grace > 0.0:
		_input_grace -= delta
	if _input_grace <= 0.0 and Input.is_action_pressed("minigame_reel"):
		_bar_vel -= REEL_ACCEL * delta
	else:
		_bar_vel += GRAVITY_ACCEL * delta
	_bar_vel = clampf(_bar_vel, -BAR_MAX_SPEED, BAR_MAX_SPEED)
	_bar_y += _bar_vel * delta
	var bh := _bar_h()
	if _bar_y < 0.0:
		_bar_y = 0.0
		_bar_vel = 0.0
	elif _bar_y > TRACK_H - bh:
		_bar_y = TRACK_H - bh
		_bar_vel = 0.0

	# Ikan: makin tinggi difficulty makin cepat & liar (target ke seluruh track),
	# hanya kecepatan turun yang dikurangi supaya tidak langsung drop.
	_fish_timer -= delta
	if _fish_timer <= 0.0:
		_fish_timer = randf_range(0.3, 0.9) / (0.5 + _difficulty)
		_fish_target = randf_range(8.0, TRACK_H - 8.0)
	var fish_speed := FISH_SPEED_MIN + FISH_SPEED_RANGE * _difficulty
	# Layar: y membesar ke bawah -> target > posisi sekarang = ikan turun.
	if _fish_target > _fish_y:
		fish_speed *= FISH_DOWN_FACTOR
	_fish_y = move_toward(_fish_y, _fish_target, fish_speed * delta)

	# Progress: ikan di dalam bar hijau = pertahankan/pulihkan sedikit;
	# ikan di luar = bar turun. Player harus menjaga ikan tetap tertangkap.
	var pad := 6.0
	var inside := _fish_y >= _bar_y + pad and _fish_y <= _bar_y + bh - pad
	if inside:
		_progress += PROGRESS_GAIN * delta
	else:
		_progress -= (PROGRESS_LOSS_BASE + PROGRESS_LOSS_DIFFICULTY * _difficulty) * delta

	_time_left -= delta
	_progress = clampf(_progress, 0.0, 100.0)
	_time_left = maxf(_time_left, 0.0)

	# Menang: bar sempat turun lalu kembali ke 100% dan tahan WIN_HOLD_TIME.
	if _progress < 100.0:
		_was_dropped = true
		_full_hold = 0.0
	elif _was_dropped:
		_full_hold += delta

	_layout()

	if _full_hold >= WIN_HOLD_TIME:
		_end(true)
	elif _progress <= 0.0:
		_end(false)
	elif _time_left <= 0.0:
		_end(false)

func _layout() -> void:
	var bh := _bar_h()
	_bar.position = Vector2(2, _bar_y)
	_bar.size = Vector2(TRACK_W - 4, bh)
	# placeholder lingkaran abu-abu (species ikan tidak ditampilkan)
	_fish.position = Vector2(TRACK_W * 0.5 - 10, _fish_y - 10)
	_fish.size = Vector2(20, 20)
	_prog_bar.value = _progress
	_hint.text = "Tahan F / Spasi" 

func _end(won: bool) -> void:
	visible = false
	SFX.clear_bgm_overlay()
	if won:
		var junk := DataManager.rarity_of(_item_id) == "Trash"
		SFX.play("catch_junk" if junk else "catch")
	else:
		SFX.play("escape")
	SignalBus.minigame_finished.emit(won)

## Tutup paksa tanpa emit hasil (dipakai saat Esc membatalkan mancing).
func force_close() -> void:
	visible = false
	SFX.clear_bgm_overlay()
