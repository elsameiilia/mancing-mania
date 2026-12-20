extends Node
## DataManager — semua data ikan, umpan, pancingan, peta, dan loot table (game_guide.md §6, §7).

const FISH := {
	"trash_can": {"name": "Can", "rarity": "Trash", "sell": 0, "difficulty": 0.0, "icon": "res://Assets/Sprites/Fish/can.png"},
	"fish_waderes": {"name": "Waderes Fish", "rarity": "Common", "sell": 10, "difficulty": 0.15, "icon": "res://Assets/Sprites/Fish/common_carp.png"},
	"fish_waderes_super": {"name": "Waderes Super Fish", "rarity": "Common", "sell": 25, "difficulty": 0.25, "icon": "res://Assets/Sprites/Fish/bream.png"},
	"fish_nilowoh": {"name": "Nilowoh Fish", "rarity": "Uncommon", "sell": 50, "difficulty": 0.4, "icon": "res://Assets/Sprites/Fish/napoleon_fish.png"},
	"fish_nilowoh_wonder": {"name": "Nilowoh Wonderfish", "rarity": "Uncommon", "sell": 75, "difficulty": 0.5, "icon": "res://Assets/Sprites/Fish/bonefish.png"},
	"fish_patil": {"name": "Patil Fish", "rarity": "Rare", "sell": 100, "difficulty": 0.6, "icon": "res://Assets/Sprites/Fish/mackerel.png"},
	"fish_patil_saber": {"name": "Patil Saber Fish", "rarity": "Rare", "sell": 175, "difficulty": 0.7, "icon": "res://Assets/Sprites/Fish/atlantic_salmon.png"},
	"fish_terikik": {"name": "Terikik Fish", "rarity": "Super Rare", "sell": 250, "difficulty": 0.8, "icon": "res://Assets/Sprites/Fish/Bass Outline.png"},
	"fish_terikik_promax": {"name": "Terikik Pro Max Fish", "rarity": "Super Rare", "sell": 500, "difficulty": 0.9, "icon": "res://Assets/Sprites/Fish/Catfish Outline.png"},
	"fish_meowjair": {"name": "Meowjair Fish", "rarity": "Legendary", "sell": 750, "difficulty": 0.95, "icon": "res://Assets/Sprites/Fish/Rainbow Trout Outline.png"},
	"fish_meowjair_catfish": {"name": "Meowjair Catfish", "rarity": "Legendary", "sell": 1000, "difficulty": 1.0, "icon": "res://Assets/Sprites/Fish/Goldfish Outline.png"},
}

const SPECIES := {
	"Common": ["fish_waderes", "fish_waderes_super"],
	"Uncommon": ["fish_nilowoh", "fish_nilowoh_wonder"],
	"Rare": ["fish_patil", "fish_patil_saber"],
	"Super Rare": ["fish_terikik", "fish_terikik_promax"],
	"Legendary": ["fish_meowjair", "fish_meowjair_catfish"],
}

## Bobot satu pool: Can (Trash) + 5 tier ikan, lalu dinormalisasi (game_guide.md §6.A).
## Umpan TIDAK menambah bobot flat — umpamanya mengalikan bobot Can (trash_mult) dan
## bobot Rare/Super Rare (rare_mult) lewat `BAITS`. Legendary sengaja tidak dikali.
const WEIGHTS := {
	"map_1": {"Trash": 55.0, "Common": 50.0, "Uncommon": 20.0, "Rare": 10.0, "Super Rare": 5.0, "Legendary": 0.001},
	"map_2": {"Trash": 60.0, "Common": 60.0, "Uncommon": 40.0, "Rare": 20.0, "Super Rare": 8.0, "Legendary": 0.1},
	"map_3": {"Trash": 50.0, "Common": 75.0, "Uncommon": 50.0, "Rare": 25.0, "Super Rare": 10.0, "Legendary": 1.0},
}

## Umpan: 1 unit = 1 lemparan (dikonsumsi saat STRIKE_MINIGAME mulai).
## trash_mult = pengali bobot Can, rare_mult = pengali bobot Rare & Super Rare.
const BAITS := {
	"bait_bobber": {"name": "Bobber", "price": 5, "trash_mult": 0.40, "rare_mult": 1.15, "icon": "res://Assets/Sprites/Tools/bobber-red.png"},
	"bait_seaweed": {"name": "Seaweed", "price": 12, "trash_mult": 0.20, "rare_mult": 1.35, "icon": "res://Assets/Sprites/Tools/seaweed.png"},
	"bait_worm": {"name": "Worm", "price": 20, "trash_mult": 0.08, "rare_mult": 1.60, "icon": "res://Assets/Sprites/Tools/worm.png"},
}

## rod_basic gratis; rod_pro placeholder — ganti harga/nama sesuai kebutuhan.
const RODS := {
	"rod_basic": {"name": "Pancingan Dasar", "price": 0, "bar_bonus": 0.0, "icon": "res://Assets/Sprites/Tools/rod-wood.png"},
	"rod_pro": {"name": "Pancingan Pro", "price": 1000, "bar_bonus": 20.0, "icon": "res://Assets/Sprites/Tools/hook.png"},
}

const COIN_ICON := "res://Assets/Sprites/Tools/coin.png"

const MAPS := {
	"map_1": {"name": "Blater River", "unlock_cost": 0},
	"map_2": {"name": "Mas Edi Blater Fishing Pond", "unlock_cost": 2000},
	"map_3": {"name": "Blater Sea", "unlock_cost": 5000},
}

## Warna placeholder per rarity (dipakai HUD/Bag/Minigame).
const RARITY_COLOR := {
	"Trash": Color(0.6, 0.6, 0.6),
	"Common": Color(0.5, 0.8, 0.5),
	"Uncommon": Color(0.4, 0.6, 0.95),
	"Rare": Color(0.75, 0.5, 0.95),
	"Super Rare": Color(0.95, 0.6, 0.25),
	"Legendary": Color(1.0, 0.85, 0.2),
}

func rarity_color(rarity: String) -> Color:
	return RARITY_COLOR.get(rarity, Color.WHITE)

func _icon_tex(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	return null

## Ikon ikan sesuai item_id (null kalau tidak ada).
func fish_icon(id: String) -> Texture2D:
	if FISH.has(id):
		return _icon_tex(str(FISH[id]["icon"]))
	return null

## Ikon koin (HUD & panel profil tas).
func coin_icon() -> Texture2D:
	return _icon_tex(COIN_ICON)

## Ikon item apa pun (ikan, umpan, pancingan) — dipakai CatchPopup & BagUI.
func item_icon(id: String) -> Texture2D:
	var icon := fish_icon(id)
	if icon != null:
		return icon
	if BAITS.has(id) and BAITS[id].has("icon"):
		return _icon_tex(str(BAITS[id]["icon"]))
	if RODS.has(id) and RODS[id].has("icon"):
		return _icon_tex(str(RODS[id]["icon"]))
	return null

func display_name(id: String) -> String:
	if FISH.has(id):
		return str(FISH[id]["name"])
	if BAITS.has(id):
		return str(BAITS[id]["name"])
	if RODS.has(id):
		return str(RODS[id]["name"])
	return id

func sell_price(id: String) -> int:
	return int(FISH[id]["sell"]) if FISH.has(id) else 0

func price_of(id: String) -> int:
	if BAITS.has(id):
		return int(BAITS[id]["price"])
	if RODS.has(id):
		return int(RODS[id]["price"])
	return -1

func bait_trash_mult(id: String) -> float:
	if id != "" and BAITS.has(id):
		return float(BAITS[id].get("trash_mult", 1.0))
	return 1.0

func bait_rare_mult(id: String) -> float:
	if id != "" and BAITS.has(id):
		return float(BAITS[id].get("rare_mult", 1.0))
	return 1.0

## Persen penurunan peluang Can untuk tampilan toko (0.40 -> 60).
func bait_trash_reduction(id: String) -> int:
	return int(round((1.0 - bait_trash_mult(id)) * 100.0))

## Persen kenaikan peluang Rare/Super Rare untuk tampilan toko (1.15 -> 15).
func bait_rare_bonus(id: String) -> int:
	return int(round((bait_rare_mult(id) - 1.0) * 100.0))

func rarity_of(id: String) -> String:
	return str(FISH[id]["rarity"]) if FISH.has(id) else ""

func _weight_of(w: Dictionary, rarity: String, rare_mult: float) -> float:
	var weight := float(w.get(rarity, 0.0))
	if rarity == "Rare" or rarity == "Super Rare":
		weight *= rare_mult
	return weight

## Satu pool ternormalisasi: Can + 5 tier ikan, lalu 50/50 spesies per tier.
## Umpan mengali bobot Can (trash_mult) dan bobot Rare/Super Rare (rare_mult).
func roll_catch(map_id: String, bait_id: String = "") -> String:
	var w: Dictionary = WEIGHTS.get(map_id, WEIGHTS["map_1"])
	var trash_mult := bait_trash_mult(bait_id)
	var rare_mult := bait_rare_mult(bait_id)
	var trash_weight := float(w.get("Trash", 0.0)) * trash_mult

	var total := trash_weight
	for rarity in SPECIES:
		total += _weight_of(w, rarity, rare_mult)
	if total <= 0.0:
		return "fish_waderes"

	var roll := randf() * total
	roll -= trash_weight
	if roll <= 0.0:
		return "trash_can"
	for rarity in SPECIES:
		roll -= _weight_of(w, rarity, rare_mult)
		if roll <= 0.0:
			var pool: Array = SPECIES[rarity]
			return str(pool[randi() % pool.size()])
	return "fish_waderes"
