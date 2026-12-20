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
| `interact` | `F` | Context-sensitive toggle trigger: starts casting/fishing when inside a water `Area2D` zone, or opens Shop/Unlock UI when inside a Shop/Booth `Area2D`. Minigame muncul otomatis setelah cast (tanpa tekan `F` lagi). |
| `toggle_bag` | `B` | Opens or closes the 15-slot Bag (Inventory) UI overlay. |
| `equip_toggle` | `E` | **Valid ONLY while the Bag UI is open.** Equips or unequips the currently selected item in the bag into one of the 2 active hand/equipment slots. |
| `minigame_reel` | `F`, `Space`, or `Left Click` | Holds the green catch bar up during the Stage 3 fishing minigame. |
| `cancel_fishing` | `Esc` | Membatalkan mancing di state mana pun (CAST_IDLE / STRIKE_MINIGAME). Batal sebelum tahap Strike **tidak** memotong umpan; batal saat minigame menutup UI minigame dan umpan yang sudah terpakai tetap terpakai. |
| `zoom_in` / `zoom_out` | Scroll mouse / `=` `-` | Zoom kamera (default 2.0×, rentang 1.5×–3.0×). |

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

### B. Fishing Mechanics (Cast Wait + Minigame)
Requires a Fishing Rod equipped in one of the 2 active slots and an unlocked map (`GameManager.is_map_unlocked(map_id)`). Mancing **hanya** bisa dimulai saat berdiri di dalam `FishingZone` (Area2D) dan menekan `F` (`interact`). Selama mancing aktif, gerakan Player terkunci, tas (`B`) diblok, dan `Esc` (`cancel_fishing`) membatalkan mancing. Setelah `F` ditekan, jalankan state machine berikut:
1. **Stage 1: Cast / Menunggu (`CAST_IDLE`)**
   * Bobber floats in the water. Tunggu timer acak **2.0-3.0 detik** (`CAST_WAIT_MIN` / `CAST_WAIT_MAX`).
   * Tidak perlu menekan `F` lagi untuk memunculkan minigame; tekan `F` saat menunggu hanya memunculkan notifikasi "Tunggu ikannya menggigit...".
   * `Esc` saat menunggu membatalkan mancing **tanpa** memotong umpan.
2. **Stage 2: Strike (`STRIKE_MINIGAME`)**
   * Begitu timer habis, minigame **langsung terbuka otomatis** (`SignalBus.minigame_start`).
   * **Bait Consumption Rule:** If bait is equipped in the active slots, **1 unit of equipped bait is immediately consumed** from the stack as soon as `STRIKE_MINIGAME` starts, regardless of whether the player succeeds, fails, or cancels (`Esc`) the minigame. (If stack reaches `0`, automatically unequip the bait slot). Cancelling during `CAST_IDLE` (via `Esc`) does **not** consume bait.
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

> **Revisi 4 (2026-12-20):** aturan lama "80% Trash flat lalu 20% sisa baru di-roll" sudah **dihapus**. Sekarang `Can` (Trash) ikut jadi bobot di pool yang sama dengan 5 tier ikan.

Setiap lemparan menarik satu item dari **satu pool ternormalisasi**: `Can + Common + Uncommon + Rare + Super Rare + Legendary`. Tabel di bawah berisi **bobot mentah** (bukan persen); peluang = bobot item / total bobot pool.

| Kategori / Rarity | Map 1: Blater River | Map 2: Mas Edi Pond | Map 3: Blater Sea |
| :--- | :--- | :--- | :--- |
| **Trash (`Can`)** | `55` | `60` | `50` |
| **Common** | `50` | `60` | `75` |
| **Uncommon** | `20` | `40` | `50` |
| **Rare** | `10` | `20` | `25` |
| **Super Rare** | `5` | `8` | `10` |
| **Legendary** | `0.001` | `0.1` | `1` |

*(Implementation Note: satu pool dinormalisasi — `roll = randf() * total_bobot`. Umpan mengalikan bobot `Trash` dengan `trash_mult` dan bobot `Rare`/`Super Rare` dengan `rare_mult` (lihat §7.A). `Legendary` sengaja tidak dikali apa pun supaya tetap langka. Di dalam tier yang terpilih, 2 spesies dipilih 50/50.)*

**Peluang aktual Map 1 (Blater River):**

| Kondisi | Can | Common | Uncommon | Rare | Super Rare | Legendary |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Tanpa umpan | 39.29% | 35.71% | 14.29% | 7.14% | 3.57% | 0.0007% |
| Bobber | 20.14% | 45.77% | 18.31% | 10.53% | 5.26% | 0.0009% |
| Seaweed | 10.86% | 49.38% | 19.75% | 13.33% | 6.67% | 0.001% |
| Worm | 4.47% | 50.81% | 20.33% | 16.26% | 8.13% | 0.001% |

Tanpa umpan `Can` Map 2 ~31.9% dan Map 3 ~23.7%. Sisanya tetap bisa dimancing tanpa umpan (tidak pernah buntu); umpan hanya membuat hasil jauh lebih bagus.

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

### UI Toko (satu bangunan, gaya Stardew)
- Satu bangunan toko di map (`ShopBuilding` + `ShopZone` di depan pintu); prompt tetap teks polos `[F] Toko`.
- Layout UI: portrait shopkeeper di kiri + kotak dialog di bawah portrait + tab **Beli** dan **Jual** di kanan.
- Dialog acak per konteks diambil dari export `ShopZone` (`hello_lines`, `buy_lines`, `sell_lines`, `shopkeeper_name`).
- Tab **Beli** menjual umpan & pancingan; tab **Jual** menjual ikan dari tas (harga > 0).
- Buka peta **tidak** dilakukan di toko — unlock area berbayar lewat `UnlockBooth` (loket) masing-masing di map.
- `F` menutup toko; `E` hanya untuk equip/unequip item di dalam Tas (`B`).

### A. Bait Shop (Consumables)

> **Revisi 4 (2026-12-20):** harga umpan turun dari 20/50/70 → **5/12/20 koin** (karena 1 umpan = 1 lemparan). Efek umpan diubah dari bonus flat ke dua pengali bobot: **`trash_mult`** (mengali bobot `Can`) dan **`rare_mult`** (mengali bobot `Rare` & `Super Rare`). `Legendary` tidak dikali.

Players can buy bait at the shop (interacted via `F`) and equip it via the Bag (`B` -> select -> `E`). Umpan **opsional**: tanpa umpan tetap bisa memancing, hanya peluang `Can` lebih besar. 1 unit umpan dikonsumsi tiap 1 lemparan yang mencapai `STRIKE_MINIGAME`.

| Item ID | Bait Name | Buy Price | `trash_mult` (bobot Can) | `rare_mult` (Rare & Super Rare) | Tampilan toko |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `bait_bobber` | **Bobber** | `5 Coins` | `×0.40` | `×1.15` | `Can -60% \| rare +15%` |
| `bait_seaweed` | **Seaweed** | `12 Coins` | `×0.20` | `×1.35` | `Can -80% \| rare +35%` |
| `bait_worm` | **Worm** | `20 Coins` | `×0.08` | `×1.60` | `Can -92% \| rare +60%` |

- Konsumsi: `-1` stack saat `STRIKE_MINIGAME` mulai (sama untuk menang/kalah/`Esc`). `Esc` saat `CAST_IDLE` tidak memotong umpan. Stack habis → auto unequip.
- Semua umpan untung secara rata-rata di Map 1 (nilai harapan per lemparan tanpa umpan ~38 koin → Bobber ~54, Seaweed ~64, Worm ~74).

### B. Rod / Gear Upgrades
* Players start with a basic Fishing Rod (`rod_basic`) and can purchase upgraded rods at the shop using coins to increase the green catch bar size and stabilize minigame physics for higher-tier maps.

### C. Start Kit, Koin & Toko (Revisi 4)

- **Start kit pemain baru** (`GameManager.START_COINS`, `START_BAIT`, `START_BAIT_QTY`): **50 koin** + **10 Bobber** di tas; `rod_basic` otomatis ter-equip di slot 1.
- Umpan awal **tidak** auto-equip — pemain belajar `B` (tas) → pilih umpan → `E` (equip ke slot 2).
- **Belum ada sistem save/load.** Semua state (`coins`, `bag`, `equipped`, `unlocked_maps`) hanya ada di memori `GameManager`. Setiap kali game dijalankan ulang (F5 / stop lalu run), pemain kembali ke start kit ini. Pindah scene dalam satu sesi tidak me-reset.
- Koin didapat dari tab **Jual** di toko (harga jual ikan di §6.B; `Can` = 0 koin) dan dipakai untuk umpan, `rod_pro` (1.000 koin), serta unlock area lewat loket (`map_2` 2.000, `map_3` 5.000).
- `HUD.gd` sekarang mengisi label koin dari `GameManager.coins` saat `_ready()` supaya 50 koin awal langsung tampil.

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
- **Validasi map:** `godot --headless --path . res://tools/validate_map.tscn` → harus cetak `MAP VALID`.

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
- `tools/add_gameplay_nodes.gd` — sudah usang setelah map final; jangan dipakai untuk rebuild.
- `tools/validate_map.gd` (+ `validate_map.tscn`) — validasi map otomatis: `godot --headless --path . res://tools/validate_map.tscn` harus cetak `MAP VALID` (cek 3 FishingZone + map_id, loket, toko, collision air, tepi daratan, non-overlap zona, spawn).
- `tools/smoke.gd` — smoke test logika: `godot --headless --path . res://tools/smoke.tscn` harus cetak `SMOKE PASS`.

---

## 11. Log Perubahan (Changelog)

Format entri: `Revisi N — YYYY-MM-DD (terakhir HH:MM) — ringkasan`. Nomor revisi naik tiap batch perubahan logika/konten (Revisi 1 = commit awal).

### Revisi 1 — 2026-12-10 (terakhir 20:49)
- Commit awal proyek Mancing Mania (`a9da21f`).
- Menambahkan `README.md` berisi deskripsi game, kontrol, dan cara menjalankan (`e56622d`).

### Revisi 2 — 2026-12-19 (terakhir 20:54)
- Main scene dipindah ke `Scene/Map/map_main.tscn` (`88ba266`).

### Revisi 3 — 2026-12-20 (terakhir 07:22) — Langkah 1-3 + perbaikan minigame, UI & auto-minigame (belum di-commit)
- **Map (`Scene/Map/map_main.tscn`)**:
  - Map dinormalisasi (`MapMain` dan `GroundLayer` di posisi 0,0, `y_sort_enabled`), baris bawah tanah diisi penuh, kolam lama di kiri-bawah dibersihkan, plaza depan toko dirapikan.
  - 3 kolam + `FishingZone` (masing-masing melebar 32 px ke daratan): `FishingZone_Map1` Blater River (`map_1`), `FishingZone_Map2` Mas Edi Blater Fishing Pond (`map_2`), `FishingZone_Map3` Blater Sea (`map_3`).
  - Semua tile air memakai set 9-slice kolam (slice 36-44) dan punya collision penuh; `MapMain.gd` baru (bounds map + deteksi tile air slice 10-18 dan 36-44).
  - Toko terlihat: `Assets/Sprites/World/shop.png` + `shopkeeper.png` (`ShopKeeper`), `ShopBuilding` + `Blocker` (collision dinding), `ShopZone` di depan pintu, spawn `Player` di depan toko.
  - Loket unlock baru: `UnlockBooth_Map2` dan `UnlockBooth_Map3`.
  - Dekorasi di `DecorLayer`: 20 pohon (4 varian, collision di batang), 12 batu, 5 papan tanda - semua di luar zona interaksi.
- **Setting & kamera**:
  - `project.godot`: window 1280x720, texture filter nearest, input action baru `cancel_fishing` (Esc).
  - `CameraZoom.gd`: zoom default 2.0x, rentang 1.5x-3.0x, arah zoom dibetulkan, limit kamera otomatis mengikuti bounds map.
- **Logika memancing & Player**:
  - `GameManager.gd`: tambah `fishing_active`.
  - `FishingMachine.gd`: ditulis ulang - `is_busy()`, cek rod & status unlock map, bobber diarahkan ke tengah zona, `on_interact()`, `cancel_fishing()` (Esc), umpan hanya dikonsumsi 1 buah saat `STRIKE_MINIGAME` mulai, gambar garis pancing + bobber + tanda `!`.
  - `MinigameUI.gd`: tambah `force_close()` untuk menutup UI minigame saat dibatalkan.
  - `Player.gd`: gerakan terkunci saat UI terbuka / memancing, Esc membatalkan mancing, routing `F` (tutup toko, mancing, toko, loket), prompt area terkunci / butuh rod, prioritas zona Toko > NPC > Loket > Zona Mancing.
- **Toko & UI**:
  - `ShopUI.gd`: desain ulang gaya Stardew - portrait shopkeeper + kotak dialog acak di kiri, tab **Beli** (umpan & pancingan) dan **Jual** (ikan dari tas) di kanan; bagian "BUKA PETA" dihapus; `F` menutup toko.
  - `ShopZone.gd`: export `shopkeeper_name`, `hello_lines`, `buy_lines`, `sell_lines` + `random_line(kind)`.
  - `GameUI.gd`: `open_shop(zone)` menerima `ShopZone`, `cancel_minigame()`, tas (`B`) diblok saat memancing/minigame/toko terbuka.
- **Validasi, tes & dokumentasi**:
  - `tools/validate_map.gd` + `validate_map.tscn`: validasi otomatis map (spawn, collision air, 3 `FishingZone` + `map_id`, loket, toko, tepi daratan, non-overlap zona, limit kamera) - output `MAP VALID`.
  - `tools/smoke.gd`: diperluas (aturan konsumsi umpan & batal Esc, tolak map terkunci, tanpa rod, prioritas zona, kunci gerak & tas, UI toko, batal minigame, zoom kamera, input `cancel_fishing`) - output `SMOKE PASS`.
  - `README.md` dan `game_guide.md`: diperbarui (kontrol `F`/`Esc`, 3 area, loket unlock, tab toko, zoom kamera, cara validasi map).
  - Menghapus tool sementara (`tools/_inspect.gd`, `_dump.*`, `_apply_map.*`).
- **Perbaikan minigame & UI (07:16)**:
  - Semua root UI di `CanvasLayer` (`HUD`, `BagUI`, `ShopUI`, `MinigameUI`, `CatchPopup`) diperbaiki jadi seluas viewport (`set_anchors_and_offsets_preset(PRESET_FULL_RECT)`) - sebelumnya berukuran 0x0 sehingga panel toko/tas/popup setengah di luar layar dan prompt/notifikasi HUD tidak kelihatan.
  - `MinigameUI.gd`: panel sekarang punya ukuran tetap `150x376` + background/border, diposisikan di kanan-tengah layar (tidak bergantung kamera/posisi player), ada jeda input 0.25 detik untuk `F` yang dipakai hook, dan guard kalau item tidak dikenal.
  - `FishingMachine.gd`: jendela gigitan diperpanjang jadi 1.6-2.2 detik, muncul notifikasi "Ikan menggigit! Tekan F sekarang!", tekan `F` saat masih menunggu memberi notifikasi "Tunggu ikannya menggigit...", tanda `!` diperbesar + outline.
  - `tools/smoke.gd`: ditambah cek ukuran root UI, ukuran & posisi panel minigame di dalam layar, dan alur menang minigame (ikan masuk tas, state reset).
- **Auto minigame (07:22)**:
  - `FishingMachine.gd`: setelah lempar pancing (`F`), tunggu acak **2.0-3.0 detik** (`CAST_WAIT_MIN`/`CAST_WAIT_MAX`) lalu minigame langsung muncul otomatis - tidak perlu tekan `F` kedua kali. Stage `NIBBLE_WARNING` tidak dipakai lagi.
  - Umpan tetap hanya dikonsumsi 1 buah saat `STRIKE_MINIGAME` mulai; `Esc` saat menunggu tetap membatalkan tanpa memotong umpan.
  - `tools/smoke.gd` disesuaikan untuk alur auto-minigame (cek rentang timer 2-3 detik, minigame muncul otomatis saat timer habis, `F` saat menunggu tidak hook manual).
  - `README.md` dan `game_guide.md` diperbarui (deskripsi tahap mancing).

### Revisi 4 — 2026-12-20 (terakhir 08:58) — Sistem koin, toko & bobot hasil pancing Map 1 (belum di-commit)
- **Koin awal, start kit & toko**:
  - `GameManager.gd`: konstanta `START_COINS = 50`, `START_BAIT = "bait_bobber"`, `START_BAIT_QTY = 10`; `_ready()` memberi `rod_basic` (auto-equip) + 10 Bobber di tas (tidak auto-equip, pemain belajar `B` -> `E`). Belum ada sistem save, jadi tiap game dibuka ulang kembali ke kit ini.
  - `HUD.gd`: label koin diisi dari `GameManager.coins` saat `_ready()` - sebelumnya hanya update lewat signal sehingga 50 koin awal tidak tampil.
  - `ShopUI.gd`: baris umpan menampilkan efek nyata dari data, mis. `Bobber (Can -60% | rare +15%)`, `Seaweed (Can -80% | rare +35%)`, `Worm (Can -92% | rare +60%)`.
- **Bobot hasil pancing (Map 1 dulu, Map 2-3 ikut disesuaikan)**:
  - `DataManager.gd`: hapus `TRASH_CHANCE` (roll 80% flat terpisah) -> satu pool ternormalisasi `Can + 5 tier`; `WEIGHTS` ditambah key `Trash`: Map 1 `55`, Map 2 `60`, Map 3 `50`.
  - Map 1 tanpa umpan: Can **39.29%** (dulu 80%), Common 35.71%, Uncommon 14.29%, Rare 7.14%, Super Rare 3.57%, Legendary 0.0007%.
  - Map 1 dengan umpan: Can 20.14% (Bobber) / 10.86% (Seaweed) / 4.47% (Worm). Tanpa umpan Map 2 ~31.9% dan Map 3 ~23.7%.
- **Umpan (harga & efek)**:
  - `DataManager.BAITS`: harga `20/50/70` -> `5/12/20` (karena 1 umpan = 1 lemparan); `bonus` flat (+1/+3/+5%) diganti `trash_mult` (`0.40/0.20/0.08`) & `rare_mult` (`1.15/1.35/1.60`) yang mengali bobot `Can` dan `Rare`/`Super Rare`. `Legendary` tidak dikali (bug bonus flat 0.001 + 5 sudah hilang).
  - `DataManager.gd`: `roll_catch(map_id, bait_id := "")`; helper baru `bait_trash_mult`, `bait_rare_mult`, `bait_trash_reduction`, `bait_rare_bonus`; `bait_bonus()` dihapus.
  - `FishingMachine.gd`: `_hook()` mengirim `GameManager.equipped_bait()` ke `roll_catch` (bukan float bonus).
- **Tes & dokumentasi**:
  - `tools/smoke.gd`: cek start kit (50 koin, 10 Bobber, rod ter-equip, umpan tidak auto-equip), harga umpan 5/12/20, distribusi 20.000 roll Map 1 tanpa umpan (Can 34-44%, Common 31-41%), efek Worm (Can 2-7%, Rare+SR >= 18%, Legendary <= 3 dari 5.000 roll).
  - `game_guide.md` §6.A (tabel bobot + tabel peluang Map 1), §7.A (harga & efek umpan), §7.C (start kit, koin, toko, belum ada save), changelog diberi nomor revisi; `README.md` diperbarui.
