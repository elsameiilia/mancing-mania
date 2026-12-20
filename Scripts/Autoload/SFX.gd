extends Node
## SFX — pemutar audio placeholder.
## Drop file dengan nama persis di Assets/Audio/ langsung kepakai, tanpa ubah kode.

const FILES := {
	"splash": "res://Assets/Audio/splash.wav",
	"reel": "res://Assets/Audio/reel.wav",
	"ui": "res://Assets/Audio/ui.wav",
	"coin": "res://Assets/Audio/coin.wav",
	"bgm": "res://Assets/Audio/bgm.ogg",
	# VO toko opsional: file belum ada = otomatis silent (tanpa ubah kode).
	"vo_shop_hello": "res://Assets/Audio/vo_shop_hello.wav",
	"vo_shop_buy": "res://Assets/Audio/vo_shop_buy.wav",
	"vo_shop_sell": "res://Assets/Audio/vo_shop_sell.wav",
}

var _players: Dictionary = {}

func _ready() -> void:
	for key in FILES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		if FileAccess.file_exists(FILES[key]):
			p.stream = load(FILES[key])
			if key == "bgm" and "loop" in p.stream:
				p.stream.loop = true
				p.volume_db = -8.0
				p.play()
		_players[key] = p

func play(key: String, vol_db: float = 0.0) -> void:
	if not _players.has(key):
		return
	var p: AudioStreamPlayer = _players[key]
	if p.stream == null:
		return
	p.volume_db = vol_db
	p.play()
