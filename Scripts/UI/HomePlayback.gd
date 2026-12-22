extends Node2D
## HomePlayback — sutradara diorama kolam di Home (Revisi 17).
##
## Spawn 4 aktor dekorasi dari sprite `Player.tscn` (cuma AnimatedSprite2D; script
## Player, fisika, kamera, InteractArea, dan FishingMachine dibuang sebelum masuk
## tree) lalu mengatur aktivitasnya:
## - walker : keliling toko <-> koridor x=9 <-> kolam kiri (bibir barat & utara).
## - fisher : 2 pemancing diam di bibir timur & utara kolam kiri (mancing ke kolam).
## - idler  : mondar-mandir kecil di depan toko.
## Catatan map baru: area bawah (danau besar / fishing zone 2-3) tidak tersambung
## jalan kaki dari toko, jadi rute walker sengaja bertahan di pulau atas + kolam kiri.
## Semua titik & jalur ada di darat dan TIDAK menembus collision map (air, pohon,
## pagar, bangunan toko) — dites di smoke lewat MapMain.is_water_at + collision
## tile Decor/Ground + StaticBody2D. Kalau map berubah, tes smoke yang menandai.
##
## Tidak menyentuh GameManager/SaveManager/UI/SFX; aktor bukan grup "player"
## (FootstepMonitor tidak ikut bunyi). Kamera Home tetap `HomeCamera` yang pan sendiri.

const ACTOR_SCRIPT := preload("res://Scripts/UI/HomeActor.gd")
const PLAYER_SCENE := preload("res://Scenes/Entities/Player.tscn")

## Rute walker: mulai dari posisi spawn Player di map, lewat prelude sekali,
## lalu berputar terus mengikuti WALKER_ROUTE (entri terakhir nyambung ke entri 0).
## act: "walk" (cuma lewat), "idle" (diam `time` dtk), "fish" (mancing `casts` lemparan).
const WALKER_START := Vector2(142, 55)
const WALKER_PRELUDE := [
	Vector2(152, 56),    # tile (9,3)  — masuk koridor x=9
	Vector2(152, 248),   # tile (9,15) — turun koridor (pohon/pagar di x=10)
	Vector2(328, 248),   # tile (20,15)
	Vector2(328, 168),   # tile (20,10)
]
const WALKER_ROUTE := [
	{"pos": Vector2(248, 168), "act": "idle", "time": 2.5},                        # depan toko
	{"pos": Vector2(328, 184), "act": "fish", "casts": 1, "face": Vector2.RIGHT},  # bibir barat kolam kiri
	{"pos": Vector2(328, 248), "act": "walk"},
	{"pos": Vector2(152, 248), "act": "walk"},
	{"pos": Vector2(152, 56), "act": "walk"},                                     # naik koridor x=9
	{"pos": Vector2(472, 56), "act": "walk"},                                     # lorong atas (row 3)
	{"pos": Vector2(472, 152), "act": "fish", "casts": 1, "face": Vector2.DOWN},  # bibir utara kolam kiri
	{"pos": Vector2(472, 56), "act": "walk"},
	{"pos": Vector2(152, 56), "act": "walk"},
	{"pos": Vector2(152, 248), "act": "walk"},
	{"pos": Vector2(328, 248), "act": "walk"},
	{"pos": Vector2(328, 168), "act": "walk"},
]
const FISHER_SPOTS := [
	{"pos": Vector2(552, 184), "face": Vector2.LEFT},   # bibir timur kolam kiri (tile 34,11)
	{"pos": Vector2(424, 152), "face": Vector2.DOWN},   # bibir utara kolam kiri (tile 26,9)
]
const IDLER_HOME := Vector2(216, 168)   # tile (13,10) depan toko
const IDLER_SPOT := Vector2(200, 168)   # tile (12,10)
const IDLER_IDLE_MIN := 2.5
const IDLER_IDLE_MAX := 5.0

## Daftar semua aktor (urutan: walker, fisher 1, fisher 2, idler).
var actors: Array = []
var walker
var idler
var fishers: Array = []

var _walker_entries: Array = []
var _walker_index := 0
var _walker_cycle_start := 0
var _idler_at_home := true
var _rng := RandomNumberGenerator.new()
var _running := false

func _ready() -> void:
	set_process(false)

## Spawn semua aktor lalu mulai playback. Aman dipanggil sekali.
func setup() -> void:
	if _running:
		return
	_rng.randomize()
	walker = _spawn_actor(WALKER_START, "HomeWalker")
	if walker == null:
		push_warning("HomePlayback: gagal menyiapkan walker")
		return
	_running = true
	_walker_entries = []
	for p in WALKER_PRELUDE:
		_walker_entries.append({"pos": p, "act": "walk"})
	for entry in WALKER_ROUTE:
		_walker_entries.append(entry)
	_walker_cycle_start = WALKER_PRELUDE.size()
	walker.idle()
	_walker_go_to(0)
	for i in FISHER_SPOTS.size():
		var spot: Dictionary = FISHER_SPOTS[i]
		var fisher = _spawn_actor(spot["pos"], "HomeFisher%d" % (i + 1))
		if fisher == null:
			continue
		fisher.idle()
		fisher.fish(spot["face"], -1)
		fishers.append(fisher)
	idler = _spawn_actor(IDLER_HOME, "HomeIdler")
	if idler != null:
		idler.idle()
		idler.idle(_rng.randf_range(IDLER_IDLE_MIN, IDLER_IDLE_MAX), _idler_walk)
	set_process(true)

## Hentikan playback (dipanggil HomeScreen saat keluar). Tidak ada state global yang perlu dibalikin.
func stop() -> void:
	_running = false
	set_process(false)

func _process(delta: float) -> void:
	advance(delta)

## Tick semua aktor sekaligus (dipakai _process dan tes deterministik).
func advance(delta: float) -> void:
	if not _running:
		return
	for a in actors:
		if is_instance_valid(a):
			a.advance(delta)

func _spawn_actor(pos: Vector2, node_name: String):
	var src := PLAYER_SCENE.instantiate()
	var sprite := src.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		src.free()
		return null
	# Lepas sprite dari Player sebelum Player dibuang: script Player/FishingMachine,
	# kamera, collision, dan InteractArea tidak pernah masuk tree dan ikut terbuang.
	src.remove_child(sprite)
	src.free()
	var actor = ACTOR_SCRIPT.new()
	actor.name = node_name
	actor.position = pos
	add_child(actor)
	actor.attach_sprite(sprite)
	actors.append(actor)
	return actor

# --- walker ---

func _walker_go_to(index: int) -> void:
	if not _running or walker == null:
		return
	_walker_index = index
	var entry: Dictionary = _walker_entries[index]
	walker.walk_to(entry["pos"], _walker_arrived)

func _walker_arrived() -> void:
	if not _running or walker == null:
		return
	var entry: Dictionary = _walker_entries[_walker_index]
	match str(entry.get("act", "walk")):
		"idle":
			walker.idle(float(entry.get("time", 2.5)), _walker_continue)
		"fish":
			walker.fish(entry.get("face", Vector2.RIGHT), int(entry.get("casts", 1)), _walker_continue)
		_:
			_walker_continue()

func _walker_continue() -> void:
	if not _running or walker == null:
		return
	var next_index := _walker_index + 1
	if next_index >= _walker_entries.size():
		next_index = _walker_cycle_start
	_walker_go_to(next_index)

# --- idler ---

func _idler_walk() -> void:
	if not _running or idler == null:
		return
	_idler_at_home = not _idler_at_home
	idler.walk_to(IDLER_HOME if _idler_at_home else IDLER_SPOT, _idler_arrived)

func _idler_arrived() -> void:
	if not _running or idler == null:
		return
	idler.idle(_rng.randf_range(IDLER_IDLE_MIN, IDLER_IDLE_MAX), _idler_walk)
