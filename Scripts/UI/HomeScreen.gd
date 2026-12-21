extends Node2D
## HomeScreen — layar utama: judul, tombol menu, background map auto-pan (Revisi 16).
##
## UI-nya (judul, panel, 5 tombol, dialog konfirmasi) adalah node biasa di
## `Scenes/UI/HomeScreen.tscn` — posisi/ukuran bisa diatur langsung di editor.
## Warna, stylebox, dan ukuran font ada di `Assets/UI/ui_theme.tres`:
## `HomeTitle`, `HomeSubtitle`, `Caption`, `Hint`, `PrimaryButton`, `Button`, `PanelContainer`.
## Script ini cuma mengurus logic; angka layout & perilakunya sama seperti sebelumnya.
##
## Background memakai `Scene/Map/map_main.tscn` APA ADANYA sebagai dekorasi:
## node `Player` dibuang SEBELUM masuk tree, jadi tidak ada script/gerak/input/fisika
## pemain di Home. Kamera `HomeCamera` menyusuri `MapMain.get_world_rect()` sendiri
## (tidak mengikuti karakter). `HomePlayback` menambah diorama aktor dekorasi
## (jalan/mancing/diam) dari sprite `Player.tscn` tanpa menyentuh state game.
## Bagian background sengaja tetap di kode: map tidak boleh diubah dari Home.
##
## HUD (milik autoload `GameUI`) disembunyikan di `_ready()` dan dipulihkan di
## `_exit_tree()`, jadi masuk map tetap memakai HUD yang sama tanpa mengubah HUD.
##
## Tes (`tools/smoke.gd`) mematikan `build_background` / `change_scene_allowed` /
## `quit_allowed` supaya tidak mengubah scene global atau keluar dari proses.

const GAME_SCENE := "res://Scene/Map/map_main.tscn"
const HOME_CAMERA := preload("res://Scripts/UI/HomeCamera.gd")
const HOME_PLAYBACK := preload("res://Scripts/UI/HomePlayback.gd")

## Tes: jangan instantiate map (lebih ringan, tidak menyentuh map/kamera player).
var build_background := true
## Tes: jangan benar-benar pindah ke map.
var change_scene_allowed := true
## Tes: jangan benar-benar quit.
var quit_allowed := true

var _world: Node2D
var _camera: Camera2D
var _playback: Node2D
## Tombol Home per label; dipakai tes: "Lanjut", "Mulai Baru", "Pengaturan", "Bantuan", "Keluar".
var _buttons: Dictionary = {}

@onready var _save_info: Label = %SaveInfo
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog

func _ready() -> void:
	MenuUI.home_mode = true
	GameUI.hud.visible = false
	if build_background:
		_build_background()
	_buttons = {
		"Lanjut": %ContinueButton,
		"Mulai Baru": %NewGameButton,
		"Pengaturan": %SettingsButton,
		"Bantuan": %HelpButton,
		"Keluar": %QuitButton,
	}
	_refresh_save_info()

func _exit_tree() -> void:
	# HUD & menu flag milik autoload: selalu dipulihkan, termasuk kalau Home ditutup paksa.
	if _playback != null and is_instance_valid(_playback):
		_playback.stop()
	GameUI.hud.visible = true
	MenuUI.home_mode = false

# --- API publik ---

## Masuk ke map. new_game=true -> hapus save lama lalu reset ke start kit dulu.
func start_game(new_game := false) -> void:
	if new_game:
		SaveManager.delete_save()
		SaveManager.reset_to_new_game()
		SaveManager.save_game(false)
	SaveManager.mark_started()
	if change_scene_allowed:
		get_tree().change_scene_to_file(GAME_SCENE)

func quit_game() -> void:
	SaveManager.save_game(false)
	if quit_allowed:
		get_tree().quit()

func has_button(text: String) -> bool:
	return _buttons.has(text)

# --- background (tetap dari kode: map dipakai apa adanya, tanpa Player) ---

func _build_background() -> void:
	var packed := load(GAME_SCENE) as PackedScene
	if packed == null:
		push_warning("HomeScreen: gagal memuat " + GAME_SCENE)
		return
	_world = packed.instantiate() as Node2D
	if _world == null:
		return
	# Buang Player sebelum masuk tree: tanpa _ready, grup "player", input, dan fisika.
	var player := _world.get_node_or_null("Player")
	if player != null:
		player.free()
	add_child(_world)

	_camera = HOME_CAMERA.new()
	_camera.name = "HomeCamera"
	add_child(_camera)

	# Diorama kolam: aktor dekorasi dari sprite Player (tanpa Player asli / state game).
	_playback = HOME_PLAYBACK.new()
	_playback.name = "HomePlayback"
	add_child(_playback)
	_playback.setup()

# --- status tombol & info save ---

func _refresh_save_info() -> void:
	var lanjut: Button = _buttons.get("Lanjut")
	if lanjut != null:
		lanjut.disabled = not SaveManager.has_progress
	if SaveManager.has_progress:
		_save_info.text = "Progress tersimpan: %d koin · %d item di tas" % [GameManager.coins, GameManager.bag.size()]
	else:
		_save_info.text = "Belum ada progress — pilih Mulai Baru"

# --- tombol ---

func _on_continue() -> void:
	start_game(false)

func _on_new_game_pressed() -> void:
	_confirm_dialog.popup_centered()

func _on_new_game_confirmed() -> void:
	start_game(true)

func _on_settings() -> void:
	MenuUI.open_settings(false)

func _on_help() -> void:
	MenuUI.open_help(false)
