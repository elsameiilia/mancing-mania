# Project Specification: Blater Fishing Simulator (AI Coding Agent Context)

## 1. Project Overview & Tech Stack
* **Engine:** Godot 4.x (GDScript)
* **Genre:** 2D Top-Down Cozy Fishing & Progression RPG
* **Art Direction:** 2D Pixel Art (16x16 grid standard), Top-Down perspective with `Y-Sort Enabled` on characters and environment decor.
* **Core Game Loop:** 
  `Cast Line (F)` -> `3-Stage Bite System` -> `Stardew-Style Fishing Minigame` -> `Store in 15-Slot Stackable Bag` -> `Sell at Shop for Coins` -> `Buy Bait / Upgrade Gear / Unlock New Water Areas`.

---

## 2. Input Controls & Keybindings (`ProjectSettings` Input Map)
AI Agent must configure and use the following exact input actions:

| Action Name | Keybindings | Context / Behavior |
| :--- | :--- | :--- |
| `move_up`, `move_down`, `move_left`, `move_right` | `W`, `S`, `A`, `D` or `Arrow Keys` | 4-directional top-down movement (disabled while fishing minigame or UI menus are open). |
| `interact` | `F` | Context-sensitive toggle trigger: starts casting/fishing when inside a water `Area2D` zone, opens Shop/Unlock UI when inside a Shop/Booth `Area2D`, or hooks fish during Stage 2 (`NIBBLE_WARNING`). |
| `toggle_bag` | `B` | Opens or closes the 15-slot Bag (Inventory) UI overlay. |
| `equip_toggle` | `E` | **Valid ONLY while the Bag UI is open.** Equips or unequips the currently selected item in the bag into one of the 2 active hand/equipment slots. |
| `minigame_reel` | `F`, `Space`, or `Left Click` | Holds the green catch bar up during the Stage 3 fishing minigame. |

---

## 3. Directory Structure Convention
All code and scenes generated must adhere to the following project layout:
```text
res://
├── Assets/
│   ├── Audio/          # SFX (splash, reel, UI, coin) & BGM
│   ├── Fonts/          # Pixel fonts
│   ├── Sprites/        # Characters, fish icons, bait, trash, UI elements
│   └── Tilemaps/       # Tileset textures
├── Scenes/
│   ├── Maps/           # Water area scenes (BlaterRiver.tscn, MasEdiPond.tscn, BlaterSea.tscn)
│   ├── UI/             # HUD (including 2-slot Equipped Display), Bag UI, Shop UI, Minigame UI
│   └── Entities/       # Player.tscn, NPCs
├── Scripts/
│   ├── Autoload/       # Global singletons (GameManager.gd, DataManager.gd, SignalBus.gd)
│   ├── Player/         # Movement & interaction state machine
│   ├── Fishing/        # Minigame & RNG loot table logic
│   └── UI/             # Inventory, Hotbar HUD & Shop controllers
└── Data/               # Fish database, bait stats, save files
```

---

## 4. Core Mechanics & State Machines

### A. Stackable Inventory (Bag) & 2-Slot Equipment System
* **Bag Capacity & Stacking Rules:**
  * Fixed maximum of **15 unique item slots** (`MAX_BAG_SLOTS = 15`).
  * Opened/closed via key `B` (`toggle_bag`).
  * **Stacking Behavior:** All items of the same `item_id` stack into a **single slot** regardless of quantity (e.g., 50x Waderes Fish = 1 slot; 20x Worm Bait = 1 slot). A new slot is only occupied when acquiring an item type not currently present in the bag.
  * **Full Bag Handling:** If `bag.size() >= 15` and a newly caught item does not match any existing `item_id` in the bag, prevent fishing (or discard overflow) and notify the player that the bag is full.
* **Active Equipment / Held Slots (HUD):**
  * The player can hold/equip a maximum of **2 items** simultaneously (e.g., 1 Fishing Rod + 1 Bait type).
  * **HUD Display:** Always display these **2 equipped slots on the main screen HUD** (Stardew Valley-style mini hotbar/gear slots) showing item icons and remaining bait quantity.
  * **Equip / Unequip Rule:** Equipping and unequipping items can **ONLY** be performed while the Bag UI is open by selecting an item and pressing `E` (`equip_toggle`). Pressing `E` outside the Bag UI does nothing.

### B. Fishing Mechanics (3-Stage Bite + Minigame)
Requires a Fishing Rod equipped in one of the 2 active slots. When the player stands inside a water `Area2D` trigger and presses `F` (`interact`), execute the following state machine:
1. **Stage 1: Idle (`CAST_IDLE`)**
   * Bobber floats in the water. Wait for a randomized timer (e.g., `1.5s` – `4.0s`).
2. **Stage 2: Nibble / Warning (`NIBBLE_WARNING`)**
   * Visual/Audio cue (exclamation mark `!` above player/bobber + splash SFX) indicating a fish is nudging the hook.
   * Player has a short reaction window (e.g., `1.0s` – `1.5s`) to press `F` (`interact`) to hook the fish. Failing to react resets to idle without consuming bait.
3. **Stage 3: Strike (`STRIKE_MINIGAME`)**
   * Triggered when the player presses `F` in time during Stage 2.
   * **Bait Consumption Rule:** If bait is equipped in the active slots, **1 unit of equipped bait is immediately consumed** from the stack as soon as `STRIKE_MINIGAME` starts, regardless of whether the player succeeds or fails the minigame. (If stack reaches `0`, automatically unequip the bait slot).
   * **Minigame Gameplay (Stardew Valley Style):**
     * A vertical UI bar containing a player-controlled green catch bar and an erratic fish icon.
     * Holding `minigame_reel` moves the green bar up; releasing lets gravity pull it down.
     * Keeping the fish icon inside the green bar fills a progress meter; losing overlap drains the meter.
     * Fish movement speed/erraticism scales with Fish Rarity.
     * Filling the meter to `100%` catches the item and adds `+1` to its stack in the Bag.

---

## 5. World Progression & Maps (Water Areas)
There are 3 distinct fishing areas. Traveling between areas is handled via map transitions/booths triggered with `F` (`interact`):
**Catatan: ketiga area ini BUKAN scene terpisah — semuanya ada di SATU peta (`Scene/Map/map_main.tscn`), cuma beda posisi/lokasi di map.** Perbedaan area ditandai oleh node `FishingZone` dengan `map_id` yang berbeda.

| Area ID | Area Name | Environment Type | Unlock Cost | Unlock Mechanic |
| :--- | :--- | :--- | :--- | :--- |
| `map_1` | **Blater River** | River | **0 Coins** (Unlocked by default) | Starting area. |
| `map_2` | **Mas Edi Blater Fishing Pond** | Local Fishing Pond | **2,000 Coins** | Paid unlock via NPC/Gate trigger (`F`). |
| `map_3` | **Blater Sea** | Ocean / Sea | **5,000 Coins** | Paid unlock via Ticket Booth (*Loket*) interaction (`F`). |

---

## 6. Loot Tables, Rarity & RNG Logic

### A. Base Catch Weights per Map
Each cast rolls against the active map's spawn table. Note that in addition to the 5 fish rarities, there is an **80% base weight/chance pool for Trash (`Can`)** outside of the rarity weights.

*(Implementation Note for AI Agent: Normalize the weights below into a cumulative probability distribution / weighted random pool: `Can + Common + Uncommon + Rare + SuperRare + Legendary`, applying active bait bonuses to the 5 fish rarity weights).*

| Category / Rarity | Map 1: Blater River | Map 2: Mas Edi Pond | Map 3: Blater Sea |
| :--- | :--- | :--- | :--- |
| **Trash (`Can`)** | `80%` | `80%` | `80%` |
| **Common** | `50%` | `60%` | `75%` |
| **Uncommon** | `20%` | `40%` | `50%` |
| **Rare** | `10%` | `20%` | `25%` |
| **Super Rare** | `5%` | `8%` | `10%` |
| **Legendary** | `0.001%` | `0.1%` | `1%` |

### B. Fish Database & Sell Prices (Coins)
Each rarity tier contains 2 distinct fish species (50/50 split when a rarity tier is selected):

| Rarity | Item ID | Fish Name | Sell Value (Coins) | Minigame Difficulty |
| :--- | :--- | :--- | :--- | :--- |
| **Trash** | `trash_can` | Can | `0` (or `1` - discardable) | Auto-catch / Very Easy |
| **Common** | `fish_waderes` | Waderes Fish | `10` | Very Easy (Slow, steady) |
| **Common** | `fish_waderes_super` | Waderes Super Fish | `25` | Easy |
| **Uncommon** | `fish_nilowoh` | Nilowoh Fish | `50` | Medium-Low |
| **Uncommon** | `fish_nilowoh_wonder` | Nilowoh Wonderfish | `75` | Medium |
| **Rare** | `fish_patil` | Patil Fish | `100` | Medium-High |
| **Rare** | `fish_patil_saber` | Patil Saber Fish | `175` | Hard |
| **Super Rare** | `fish_terikik` | Terikik Fish | `250` | Very Hard (Fast darts) |
| **Super Rare** | `fish_terikik_promax` | Terikik Pro Max Fish | `500` | Very Hard (Erratic) |
| **Legendary** | `fish_meowjair` | Meowjair Fish | `750` | Extreme |
| **Legendary** | `fish_meowjair_catfish` | Meowjair Catfish | `1,000` | Extreme (Boss-tier movement) |

---

## 7. Shop & Equipment System

### A. Bait Shop (Consumables)
Players can buy bait at the shop (interacted via `F`) and equip it via the Bag (`B` -> select -> `E`) to boost the rarity chance of **all fish tiers** (adds flat percentage bonus to all 5 fish rarity weights during RNG calculation).

| Item ID | Bait Name | Buy Price | Rarity Bonus (All Tiers) | Consumption Rule |
| :--- | :--- | :--- | :--- | :--- |
| `bait_bobber` | **Bobber** | `20 Coins` | `+1%` | Consumed (`-1` stack) on Stage 3 (Strike) |
| `bait_seaweed` | **Seaweed** | `50 Coins` | `+3%` | Consumed (`-1` stack) on Stage 3 (Strike) |
| `bait_worm` | **Worm** | `70 Coins` | `+5%` | Consumed (`-1` stack) on Stage 3 (Strike) |

### B. Rod / Gear Upgrades
* Players start with a basic Fishing Rod (`rod_basic`) and can purchase upgraded rods at the shop using coins to increase the green catch bar size and stabilize minigame physics for higher-tier maps.

---

## 8. Coding Guidelines for AI Agent
1. **Inventory Data Structure:** Represent the bag as an array/dictionary of item stacks (e.g., `Array[Dictionary]` where each entry holds `{ "item_id": String, "quantity": int, "is_equipped": bool }`), enforcing a hard cap of `15` entries.
2. **Data-Driven Design:** Store Fish definitions, Map drop tables, and Bait stats in Godot `Resource` files (`.tres`) or structured dictionaries inside `DataManager.gd`.
3. **Signal-Based Architecture:** Decouple UI from gameplay logic using `SignalBus.gd` (e.g., `fish_caught`, `coins_updated`, `bag_updated`, `equipped_slots_updated`, `bait_consumed`).
4. **TileMapLayer Standards:** Use Godot 4 `TileMapLayer` nodes (`GroundLayer`, `DecorLayer`) with `Y-Sort Enabled` for depth sorting and `Area2D` nodes for fishing zones, shop doors, and map unlock booths.

---

## 9. Placeholder Assets — Where to Swap in Your Own Art

Semua aset visual/audio saat ini **placeholder** (kotak/label berwarna + shape bawaan Godot, tanpa file gambar/audio tambahan). Ganti dengan asetmu sendiri di lokasi berikut:

| # | Placeholder sekarang | File yang diedit | Cara mengganti |
| :-- | :-- | :-- | :-- |
| 1 | ~~Player: kotak biru~~ **SUDAH ADA** — `AnimatedSprite2D` di `Scenes/Entities/Player.tscn`, animasi `walk_front/back/left/right` (4 frame) + `fishing_left/right` | `Assets/Sprites/Chara/` | Tambah/ganti frame: `Walk *.png` (jalan 4 arah) & `mancing left/right (1).png` (animasi mancing). Tambah frame baru = tambah di `SpriteFrames` di Editor, jangan ubah kode |
| 2 | Bobber mancing + tanda `!` (digambar via `_draw()`) | `Scripts/Fishing/FishingMachine.gd` → `func _draw()` | Hapus isi `_draw()`, tambah `Sprite2D` anak node di `Player.tscn` (di bawah `FishingMachine`), toggle `visible` sesuai `state` |
| 3 | Kolam/zona toko/loket: kotak transparan berwarna (biru/cokelat/ungu) | `Scripts/World/FishingZone.gd`, `ShopZone.gd`, `UnlockBooth.gd` → `func _draw()` | Hapus isi `_draw()`, ganti dengan sprite dekorasi. **Jangan hapus `collision_layer = 2` dan `add_to_group(...)`** — itu deteksi interaksi Player |
| 4 | ~~Ikon item~~ **SUDAH ADA** — semua ikan + can pakai asli dari `Assets/Sprites/Fish/`, seaweed dari `Assets/Sprites/Tools/` | `Scripts/Autoload/DataManager.gd` → `const FISH` / `const BAITS`, key `icon` | Ganti path `icon` per item. File baru drop di `Assets/Sprites/Fish/` atau `Tools/` |
| 5 | ~~Ikan di minigame~~ **DESAIN**: species disembunyikan, pakai lingkaran placeholder abu-abu (by design, biar penasaran) | `Scripts/UI/MinigameUI.gd` → `_fish` (Panel + StyleBoxFlat radius 10) | Ubah warna/ukuran di `_ready()`. Species asli muncul di popup hasil (item 11) |
| 11 | **Catch popup "you got:"** — tampil saat ikan didapat: gambar ikan + `nama | rarity`, auto masuk tas | `Scripts/UI/CatchPopup.gd` | Ubah layout (`SHOW_TIME` = lama tampil, posisi Panel, font). Ikon otomatis ikut `DataManager.item_icon()` |
| 6 | Bar hijau minigame: ColorRect polos | `Scripts/UI/MinigameUI.gd` → `_ready()` (`_bar`) | Ganti `color`, atau pakai `StyleBoxFlat`/texture strip |
| 7 | Warna rarity (kuning=Legendary, dst) | `Scripts/Autoload/DataManager.gd` → `const RARITY_COLOR` | Ubah `Color(...)` per rarity, atau ganti pemakaian warna dengan ikon rarity di file #4 |
| 8 | Font bawaan Godot | `project.godot` → `gui/theme/custom_font` | Drop `.ttf` di `Assets/Fonts/`, set sebagai default font di Project Settings → GUI → Theme |
| 9 | **Audio: belum ada file sama sekali** (silent) | taruh file di `Assets/Audio/` dengan nama persis: `splash.wav`, `reel.wav`, `ui.wav`, `coin.wav`, `bgm.ogg` | Otomatis ke-load oleh `Scripts/Autoload/SFX.gd` — tidak perlu ubah kode |
| 10 | Test scene (ruang uji polos dengan 3 zona) | `Scenes/Test/TestScene.tscn` | Uji cepat saja. **Main scene = `Scene/Map/map_main.tscn`** (sudah diset di `project.godot`) |

### Struktur yang sudah jadi (tidak perlu diubah)
- **Autoload:** `SignalBus`, `DataManager`, `GameManager`, `SFX`, `GameUI` — terdaftar di `project.godot`.
- **Input:** 8 action (`move_*`, `interact`, `toggle_bag`, `equip_toggle`, `minigame_reel`) sudah dikonfigurasi di `project.godot` sesuai §2.
- **Zona interaksi:** taruh `Area2D` + `CollisionShape2D` (Rectangle) di map, lalu attach script `FishingZone.gd` / `ShopZone.gd` / `UnlockBooth.gd`. Set `map_id` (`map_1`/`map_2`/`map_3`) di Inspector. Player otomatis deteksi lewat `collision_layer = 2`.
- **Uji logika:** `godot --headless --path . res://tools/smoke.tscn` → harus cetak `SMOKE PASS`.

---

## 10. Checklist Edit Map (`Scene/Map/map_main.tscn`)

Map adalah **satu scene** yang terus diedit di editor. Saat menambah kolam/objek baru, sesuaikan yang berikut:

### A. Zona mancing (WAJIB)
1. Geser/resize node `FishingZone` supaya menutup kolam baru.
2. Kolam lebih dari satu? Copy-paste node `FishingZone` — bisa banyak, Player mendeteksi otomatis.
3. **`map_id` di Inspector = loot table area itu** (paling penting):
   - `map_1` = Blater River (loot mudah)
   - `map_2` = Mas Edi Blater Fishing Pond
   - `map_3` = Blater Sea (loot susah)
   - Salah set = ikan langka muncul di area pemula.

### B. Collision tile (per TileMapLayer)
Pilih node TileMapLayer → panel **TileSet** di bawah → tab **Paint → Physics Layer 0** → pilih ubin → gambar poligon:

| Objek | Layer TileMap | Collision | Catatan |
| :-- | :-- | :-- | :-- |
| Kolam | `GroundLayer` | Full 1 ubin di SEMUA ubin air | Biar karakter tertahan di tepi, tidak nyemplung |
| Rumah/Toko | `DecorLayer` | Badan/dinding saja; **atap paling atas TANPA collision** | Kepala karakter bisa terlihat di balik atap |
| Pohon | `DecorLayer` | HANYA 1 ubin batang paling bawah | Daun atas dilewati karakter |
| Pagar | `DecorLayer` | Full tiap ubin | Tidak bisa ditembus |

### C. Zona interaksi lain
- `ShopZone` → geser ke depan pintu toko.
- Loket buka area berbayar: copy node `ShopZone`, ganti script-nya ke `Scripts/World/UnlockBooth.gd`, set `map_id` tujuan di Inspector.

### D. Spawn player & kamera
- Spawn: node `Player` → ubah `position` di Inspector.
- Batas kamera (opsional, kalau map besar): anak `Camera2D` di Player → Inspector → **Limit** (Left/Top/Right/Bottom).

### E. Yang TIDAK perlu disentuh saat edit map
- Tile paint/decor bebas — gameplay cuma dipengaruhi collision + posisi zona.
- Data ikan/harga/umpan → `DataManager.gd`, bukan map.

### F. Tools
- `tools/build_map.gd` — **JANGAN dijalankan lagi** (regenerate map, menimpa editan).
- `tools/add_gameplay_nodes.gd` — aman (idempoten, cuma menambah Player + 2 zona; node lama diganti dengan nama sama).