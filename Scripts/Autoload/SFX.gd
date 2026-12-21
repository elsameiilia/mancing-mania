extends Node
## SFX — semua audio game (SFX one-shot + BGM world/overlay).
## File ditaruh di Assets/Audios/ dengan nama persis; kalau file belum ada = silent (tanpa error).
##
## gain_db : kompensasi level file (diukur dari peak tiap file) supaya hasil akhir rata.
## start   : lewati senyap di awal file (detik) supaya bunyi tidak terasa telat.
## loop    : BGM di-loop penuh (loop point = awal file).

const DIR := "res://Assets/Audios/"
const FOOTSTEP_MONITOR := preload("res://Scripts/Audio/FootstepMonitor.gd")
## Bus audio (dibuat SettingsManager): BGM di Music, one-shot/VO/langkah di SFX.
const BUS_SFX := "SFX"
const BUS_MUSIC := "Music"

const TRACKS := {
	# --- SFX core ---
	"cast": {"file": "sfx_fishing_rod_cast.wav", "gain_db": 2.7, "start": 0.27},
	"splash": {"file": "sfx_splash.wav", "gain_db": 1.4, "start": 0.16},
	"bite": {"file": "sfx_bite.wav", "gain_db": 5.7, "start": 0.04},
	"reel": {"file": "sfx_reel.wav", "gain_db": 3.3, "start": 0.28},
	"catch": {"file": "sfx_catch.wav", "gain_db": -3.0, "start": 0.0},
	"catch_junk": {"file": "sfx_catch_junk.wav", "gain_db": 1.6, "start": 0.0},
	"escape": {"file": "sfx_escape.wav", "gain_db": -2.5, "start": 0.0},
	"ui": {"file": "sfx_ui.wav", "gain_db": 11.7, "start": 0.0},
	"coin": {"file": "sfx_coin.wav", "gain_db": 13.2, "start": 0.0},
	"step": {"file": "sfx_walk.wav", "gain_db": -4.0, "start": 0.06},
	# --- BGM: world dipakai juga di toko (toko tetap lagu world, tanpa overlay) ---
	"bgm_world": {"file": "bgm_world.ogg", "gain_db": -2.0, "start": 0.0, "loop": true},
	"bgm_shop": {"file": "bgm_shop.ogg", "gain_db": 0.0, "start": 0.0, "loop": true},
	"bgm_minigame": {"file": "bgm_fishing_memento.ogg", "gain_db": -2.0, "start": 0.0, "loop": true},
	# --- VO merchant (dubbing toko, diputar hanya saat dialog berubah) ---
	"vo_shop_hello": {"file": "shop_welcome.wav", "gain_db": 1.9, "start": 0.05},
	"vo_shop_buy": {"file": "shop_buy.wav", "gain_db": 7.2, "start": 0.16},
	"vo_shop_sell": {"file": "shop_sell.wav", "gain_db": 6.6, "start": 0.11},
	"vo_shop_bye": {"file": "shop_comeback.wav", "gain_db": 0.3, "start": 0.02},
}

const BGM_KEYS := ["bgm_world", "bgm_shop", "bgm_minigame"]
const BGM_WORLD := "bgm_world"
const BGM_BASE_DB := -8.0     # volume BGM normal
const BGM_DUCK_DB := -20.0    # world diredam saat overlay main
const BGM_SILENT_DB := -60.0
const BGM_FADE_IN := 0.4
const BGM_FADE_OUT := 0.35

## Key terakhir yang diputar (dipakai tes).
var last_played := ""
## Key BGM overlay yang sedang aktif ("" = tidak ada).
var overlay_key := ""

var _streams: Dictionary = {}
var _players: Dictionary = {}
var _world: AudioStreamPlayer
var _overlay: AudioStreamPlayer
var _world_tween: Tween
var _overlay_tween: Tween
var _footsteps: Node

func _ready() -> void:
	# Audio tetap jalan saat SceneTree di-pause (menu jeda): kalau tidak, BGM ikut mati.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in TRACKS:
		_streams[key] = _load_stream(key)
		if BGM_KEYS.has(key):
			continue
		var p := AudioStreamPlayer.new()
		p.stream = _streams[key]
		p.bus = _resolve_bus(BUS_SFX)
		add_child(p)
		_players[key] = p

	_world = _make_bgm_player()
	_overlay = _make_bgm_player()
	if _streams.get(BGM_WORLD) != null:
		_world.stream = _streams[BGM_WORLD]
		_world.volume_db = _bgm_base(BGM_WORLD)
		_world.play()

	# Langkah kaki: monitor di layer audio (Player.gd/Player.tscn tidak disentuh).
	_footsteps = FOOTSTEP_MONITOR.new()
	_footsteps.name = "FootstepMonitor"
	add_child(_footsteps)

## Volume dasar BGM = BGM_BASE_DB + gain_db track (kompensasi level file sama seperti SFX).
func _bgm_base(key: String) -> float:
	return BGM_BASE_DB + float(TRACKS[key].get("gain_db", 0.0))

func _make_bgm_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = _resolve_bus(BUS_MUSIC)
	add_child(p)
	return p

## Bus yang dipakai player untuk key ini (dipakai tes).
func bus_of(key: String) -> String:
	if BGM_KEYS.has(key):
		return _resolve_bus(BUS_MUSIC)
	if _players.has(key):
		return (_players[key] as AudioStreamPlayer).bus
	return ""

## Bus diminta kalau ada; kalau SettingsManager belum bikin bus, fallback ke Master.
func _resolve_bus(bus_name: String) -> String:
	return bus_name if AudioServer.get_bus_index(bus_name) != -1 else "Master"

func _load_stream(key: String) -> AudioStream:
	var path: String = DIR + str(TRACKS[key]["file"])
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if s == null:
		return null
	if bool(TRACKS[key].get("loop", false)):
		_apply_loop(s, key)
	return s

## Loop BGM. WAV: loop_mode + loop_begin/loop_end (frame). OGG/MP3: properti loop (+ loop_offset).
## TRACKS boleh isi `loop_begin` / `loop_end` (detik) untuk memotong senyap awal/ekor;
## default 0 .. panjang file.
func _apply_loop(stream: AudioStream, key: String) -> void:
	var info: Dictionary = TRACKS[key]
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var total := wav.get_length()
		var lb := clampf(float(info.get("loop_begin", 0.0)), 0.0, total)
		var le := float(info.get("loop_end", -1.0))
		if le <= 0.0 or le > total:
			le = total
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = maxi(int(round(lb * wav.mix_rate)), 0)
		wav.loop_end = maxi(int(round(le * wav.mix_rate)), wav.loop_begin + 1)
	elif "loop" in stream:
		stream.set("loop", true)
		if info.has("loop_begin") and "loop_offset" in stream:
			stream.set("loop_offset", float(info["loop_begin"]))

## True kalau BGM world sedang diputar (dipakai tes).
func is_world_playing() -> bool:
	return _world != null and _world.playing

func has_sound(key: String) -> bool:
	return _streams.get(key) != null

## True kalau stream key ini di-loop (WAV/Ogg/MP3 sama-sama dicek).
func is_looping(key: String) -> bool:
	var s: AudioStream = _streams.get(key)
	if s == null:
		return false
	if s is AudioStreamWAV:
		return (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if "loop" in s:
		return bool(s.get("loop"))
	return false

func stream_for(key: String) -> AudioStream:
	return _streams.get(key)

## Hentikan SFX key tertentu (dipakai untuk memotong VO toko saat toko ditutup).
func stop(key: String) -> void:
	if _players.has(key):
		(_players[key] as AudioStreamPlayer).stop()

## Putar SFX one-shot. vol_db = offset tambahan (gain dasar sudah dari tabel).
## from_position < 0 = pakai offset start bawaan (lewati senyap awal).
## pitch = pitch_scale (1.0 = normal); dipakai langkah kaki supaya 1 sampel tidak monoton.
func play(key: String, vol_db: float = 0.0, from_position: float = -1.0, pitch: float = 1.0) -> void:
	if not _players.has(key):
		return
	var p: AudioStreamPlayer = _players[key]
	if p.stream == null:
		return
	last_played = key
	var start := from_position
	if start < 0.0:
		start = float(TRACKS[key].get("start", 0.0))
	p.volume_db = float(TRACKS[key].get("gain_db", 0.0)) + vol_db
	p.pitch_scale = maxf(pitch, 0.01)
	p.play(maxf(start, 0.0))

## BGM overlay (toko / minigame): world diredam (tidak di-stop) lalu overlay fade-in.
## File overlay belum ada = no-op (world tetap seperti apa adanya).
func bgm_overlay(key: String) -> void:
	if overlay_key == key:
		return
	var s: AudioStream = _streams.get(key)
	if s == null:
		return
	overlay_key = key
	_kill(_overlay_tween)
	_overlay.stream = s
	_overlay.volume_db = BGM_SILENT_DB
	_overlay.play()
	_overlay_tween = create_tween()
	_overlay_tween.tween_property(_overlay, "volume_db", _bgm_base(key), BGM_FADE_IN)
	if _world.playing:
		_kill(_world_tween)
		_world_tween = create_tween()
		_world_tween.tween_property(_world, "volume_db", BGM_DUCK_DB, BGM_FADE_IN)

## Hentikan overlay, world balik ke volume normal.
func clear_bgm_overlay() -> void:
	if overlay_key == "":
		return
	overlay_key = ""
	_kill(_overlay_tween)
	_overlay_tween = create_tween()
	_overlay_tween.tween_property(_overlay, "volume_db", BGM_SILENT_DB, BGM_FADE_OUT)
	_overlay_tween.tween_callback(_stop_overlay_if_idle)
	if _world.playing:
		_kill(_world_tween)
		_world_tween = create_tween()
		_world_tween.tween_property(_world, "volume_db", _bgm_base(BGM_WORLD), BGM_FADE_IN)

func _exit_tree() -> void:
	stop_all()

## Stop semua suara + tween BGM (dipakai saat keluar / selesai tes).
func stop_all() -> void:
	for key in _players:
		(_players[key] as AudioStreamPlayer).stop()
	_kill(_world_tween)
	_kill(_overlay_tween)
	if _world != null:
		_world.stop()
	if _overlay != null:
		_overlay.stop()
	overlay_key = ""

func _stop_overlay_if_idle() -> void:
	if overlay_key == "":
		_overlay.stop()

func _kill(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()
