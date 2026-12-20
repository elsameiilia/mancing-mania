extends Node
## SettingsManager — pengaturan audio & layar (Revisi 15).
##
## Audio bus: project ini awalnya hanya punya bus "Master". Di sini bus "Music" (BGM)
## dan "SFX" (one-shot, VO, langkah kaki) dibuat saat runtime, lalu SFX.gd memasukkan
## player-nya ke bus yang benar. Tidak perlu file bus layout terpisah.
##
## File: user://settings.cfg (Windows: %APPDATA%\Godot\app_userdata\mancing-mania\settings.cfg).
## Format:
##   [audio]
##   music=0.85
##   sfx=0.9
##   [display]
##   fullscreen=false
## (field `master` lama diabaikan: Master tidak diekspos supaya volume tidak dobel)
##
## Headless / tes (argumen user `-- --smoke-save`, sama seperti SaveManager):
## pakai user://settings_smoke_test.cfg dan window tidak disentuh, jadi setting asli aman.

const CFG_PATH := "user://settings.cfg"
const TEST_CFG_PATH := "user://settings_smoke_test.cfg"
const TEST_FLAG := "--smoke-save"
const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
## Hanya Music & SFX yang bisa diatur pemain. Master sengaja TIDAK diekspos: kalau
## Master ikut diturunkan sementara Music/SFX juga, hasilnya volume turun dua kali.
const VOLUME_BUSES := ["Music", "SFX"]
const DEFAULT_VOLUMES := {"Music": 0.85, "SFX": 0.9}
const DEFAULT_FULLSCREEN := false
## Batas bawah linear_to_db supaya volume 0 tidak jadi -inf (bus di-mute terpisah).
const MIN_LINEAR := 0.001

## Path cfg aktif. Bisa diganti tes.
var cfg_path := CFG_PATH

var _volumes: Dictionary = {}
var _fullscreen := DEFAULT_FULLSCREEN

func _ready() -> void:
	_ensure_buses()
	_volumes = DEFAULT_VOLUMES.duplicate()
	cfg_path = TEST_CFG_PATH if _is_test_run() else CFG_PATH
	load_settings()

func _is_test_run() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has(TEST_FLAG)

## Buat bus Music/SFX kalau belum ada (idempotent; aman dipanggil berkali-kali).
func _ensure_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, BUS_MASTER)

# --- API publik ---

## Volume linear 0..1 untuk bus "Music"/"SFX" (bus lain selalu 1.0 — Master tidak diatur).
func get_volume(bus_name: String) -> float:
	return float(_volumes.get(bus_name, 1.0))

## Set volume bus "Music"/"SFX" (0..1), terapkan langsung ke AudioServer, lalu simpan cfg.
## Nama bus lain (mis. "Master") diabaikan: volume tidak boleh turun dua kali.
func set_volume(bus_name: String, linear: float) -> void:
	if not _volumes.has(bus_name):
		return
	_volumes[bus_name] = clampf(linear, 0.0, 1.0)
	_apply_bus(bus_name)
	save_settings()

func is_fullscreen() -> bool:
	return _fullscreen

## Set fullscreen, terapkan ke window (tidak di headless), lalu simpan cfg.
func set_fullscreen(on: bool) -> void:
	_fullscreen = on
	_apply_window()
	save_settings()

## Kembalikan semua ke default (volume & windowed) lalu simpan.
func reset_defaults() -> void:
	_volumes = DEFAULT_VOLUMES.duplicate()
	_fullscreen = DEFAULT_FULLSCREEN
	_apply_audio()
	_apply_window()
	save_settings()

## Baca cfg (kalau ada & valid) lalu terapkan. Field asing/tipe salah diabaikan.
func load_settings() -> void:
	_volumes = DEFAULT_VOLUMES.duplicate()
	_fullscreen = DEFAULT_FULLSCREEN
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK:
		for bus_name in VOLUME_BUSES:
			var v = cfg.get_value("audio", bus_name.to_lower(), DEFAULT_VOLUMES[bus_name])
			if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
				_volumes[bus_name] = clampf(float(v), 0.0, 1.0)
		var fs = cfg.get_value("display", "fullscreen", DEFAULT_FULLSCREEN)
		_fullscreen = typeof(fs) == TYPE_BOOL and bool(fs)
	_apply_audio()
	_apply_window()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for bus_name in VOLUME_BUSES:
		cfg.set_value("audio", bus_name.to_lower(), float(_volumes.get(bus_name, 1.0)))
	cfg.set_value("display", "fullscreen", _fullscreen)
	var err := cfg.save(cfg_path)
	if err != OK:
		push_warning("SettingsManager: gagal menyimpan %s (%s)" % [cfg_path, error_string(err)])

## Hapus file cfg aktif (dipakai tes; nanti bisa dipakai tombol reset).
func delete_settings_file() -> void:
	if FileAccess.file_exists(cfg_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))

# --- internal ---

func _apply_bus(bus_name: String) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := float(_volumes.get(bus_name, 1.0))
	AudioServer.set_bus_mute(idx, v <= 0.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, MIN_LINEAR)))

func _apply_audio() -> void:
	# Master tetap 0 dB: volume akhir hanya Music/SFX, jadi tidak dobel.
	var master_idx := AudioServer.get_bus_index(BUS_MASTER)
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, false)
		AudioServer.set_bus_volume_db(master_idx, 0.0)
	for bus_name in VOLUME_BUSES:
		_apply_bus(bus_name)

func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if _fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
