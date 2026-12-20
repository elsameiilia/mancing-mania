extends Node
## SEMENTARA (dihapus setelah ukur): ukur peak/RMS/lead silence via AudioEffectCapture.
## OGG di-load lewat load_from_file (instance baru) supaya tidak ikut stream cache SFX
## yang sudah di-set loop=true (kalau ke-cache, `finished` tidak pernah terpicu).

const THR := 0.00316227766  # -50 dBFS

var _cap: AudioEffectCapture
var _player: AudioStreamPlayer
var _peak := 0.0
var _sq := 0.0
var _n := 0
var _lead := -1
var _last_loud := 0
var _ending := false
var _end_wait := 0.0
var _done := false
var _path := "res://Assets/Audios/bgm_world.ogg"
var _max_len := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_path = String(args[0])
	SFX.stop_all()
	var s: AudioStream = null
	if _path.ends_with(".ogg"):
		s = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(_path))
		if s != null:
			(s as AudioStreamOggVorbis).loop = false
	elif _path.ends_with(".wav"):
		s = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(_path))
	else:
		s = load(_path)
	if s == null:
		print("OGGMEASURE load gagal: " + _path)
		get_tree().quit()
		return
	_max_len = s.get_length() + 8.0
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 2.0
	AudioServer.add_bus_effect(0, _cap)
	_player = AudioStreamPlayer.new()
	_player.stream = s
	_player.volume_db = 0.0
	add_child(_player)
	_player.finished.connect(_on_finished)
	# Biarkan capture jalan dulu supaya beberapa frame awal stream tidak hilang.
	await get_tree().create_timer(0.3).timeout
	_cap.clear_buffer()
	_player.play()

func _process(delta: float) -> void:
	if _done:
		return
	var avail := _cap.get_frames_available()
	if avail > 0:
		var buf := _cap.get_buffer(avail)
		for v in buf:
			var a: float = maxf(absf(v.x), absf(v.y))
			if a > _peak:
				_peak = a
			_sq += 0.5 * (v.x * v.x + v.y * v.y)
			if a > THR:
				if _lead < 0:
					_lead = _n
				_last_loud = _n
			_n += 1
	if _ending:
		_end_wait -= delta
		if _end_wait <= 0.0 and _cap.get_frames_available() == 0:
			_finish()
	elif _max_len > 0.0 and float(_n) / float(AudioServer.get_mix_rate()) > _max_len:
		print("OGGMEASURE timeout (stream tidak selesai)")
		_finish()

func _on_finished() -> void:
	_ending = true
	_end_wait = 0.3

func _finish() -> void:
	if _done:
		return
	_done = true
	var rate := float(AudioServer.get_mix_rate())
	var peak_db := 20.0 * log(maxf(_peak, 1e-9)) / log(10.0)
	var rms_db := 10.0 * log(maxf(_sq / maxf(_n, 1), 1e-18)) / log(10.0)
	print("OGGMEASURE n=%d dur=%.2f peak=%.2f rms=%.2f lead=%.3f tail=%.3f" % [
		_n, _n / rate, peak_db, rms_db,
		maxf(_lead, 0) / rate, maxf(_n - 1 - _last_loud, 0) / rate])
	get_tree().quit()
