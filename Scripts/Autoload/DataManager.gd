extends Node
## DataManager — semua data ikan, umpan, pancingan, peta, dan loot table (game_guide.md §6, §7).

const TRASH_CHANCE := 0.8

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

## Bobot per rarity per peta (dikalikan (1 + bonus_umpan) untuk 5 rarity ikan).
const WEIGHTS := {
	"map_1": {"Common": 50.0, "Uncommon": 20.0, "Rare": 10.0, "Super Rare": 5.0, "Legendary": 0.001},
	"map_2": {"Common": 60.0, "Uncommon": 40.0, "Rare": 20.0, "Super Rare": 8.0, "Legendary": 0.1},
	"map_3": {"Common": 75.0, "Uncommon": 50.0, "Rare": 25.0, "Super Rare": 10.0, "Legendary": 1.0},
}

const BAITS := {
	"bait_bobber": {"name": "Bobber", "price": 20, "bonus": 0.01},
	"bait_seaweed": {"name": "Seaweed", "price": 50, "bonus": 0.03, "icon": "res://Assets/Sprites/Tools/seaweed.png"},
	"bait_worm": {"name": "Worm", "price": 70, "bonus": 0.05},
}

## rod_basic gratis; rod_pro placeholder — ganti harga/nama sesuai kebutuhan.
const RODS := {
	"rod_basic": {"name": "Pancingan Dasar", "price": 0, "bar_bonus": 0.0},
	"rod_pro": {"name": "Pancingan Pro", "price": 1000, "bar_bonus": 20.0},
}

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

## Ikon ikan sesuai item_id (null kalau tidak ada — mis. trash_can).
func fish_icon(id: String) -> Texture2D:
	if FISH.has(id):
		var path := str(FISH[id]["icon"])
		if path != "" and ResourceLoader.exists(path):
			return load(path)
	return null

## Ikon item apa pun (ikan, umpan, pancingan) — dipakai CatchPopup & BagUI.
func item_icon(id: String) -> Texture2D:
	var icon := fish_icon(id)
	if icon != null:
		return icon
	if BAITS.has(id) and BAITS[id].has("icon"):
		var path := str(BAITS[id]["icon"])
		if path != "" and ResourceLoader.exists(path):
			return load(path)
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

func bait_bonus(id: String) -> float:
	if id != "" and BAITS.has(id):
		return float(BAITS[id]["bonus"])
	return 0.0

func rarity_of(id: String) -> String:
	return str(FISH[id]["rarity"]) if FISH.has(id) else ""

## 80% Trash, sisa 20% dibagi weighted ke 5 rarity (+bonus umpan), lalu 50/50 spesies.
## Bonus umpan ditambahkan sebagai POIN BOBOT absolut (persen x 100), jadi tier
## langka (Legendary base 0.001) paling terdorong — bukan sekadar x(1+bonus)
## yang hasilnya identik untuk semua tier.
func roll_catch(map_id: String, bonus: float) -> String:
	if randf() < TRASH_CHANCE:
		return "trash_can"
	var w: Dictionary = WEIGHTS.get(map_id, WEIGHTS["map_1"])
	var bonus_pts := bonus * 100.0
	var total := 0.0
	for rarity in w:
		total += float(w[rarity]) + bonus_pts
	var roll := randf() * total
	for rarity in w:
		roll -= float(w[rarity]) + bonus_pts
		if roll <= 0.0:
			var pool: Array = SPECIES[rarity]
			return str(pool[randi() % pool.size()])
	return "fish_waderes"
