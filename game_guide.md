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
| `move_up`, `move_down`, `move_left`, `move_right` | `W`, `S`, `A`, `D` or `Arrow Keys` | 4-directional top-down movement (disabled while fishing minigame or UI menus are open). Saat **tas terbuka**, tombol yang sama dipakai untuk memindahkan pilihan item di grid (panah/WASD). |
| `interact` | `F` | Context-sensitive toggle trigger: melempar pancing saat berdiri di `FishingZone`, atau membuka Shop/Unlock saat di zona toko/loket. Setelah lempar: tunggu 2–3 detik → tanda `!` → tekan `F` dalam 1,0–1,5 detik untuk mengait ikan; minigame lalu terbuka otomatis. |
| `toggle_bag` | `B` | Opens or closes the 15-slot Bag (Inventory) UI overlay. |
| `equip_toggle` | `E` | Saat **Tas terbuka**: pasang/lepas umpan di slot terpilih (`BagUI.toggle_selected_bait`). Ikan & pancingan diabaikan — pancingan otomatis aktif. |
| `minigame_reel` | `F`, `Space`, or `Left Click` | Holds the green catch bar up during the Stage 3 fishing minigame. |
| `cancel_fishing` | `Esc` | Saat Tas/Toko terbuka: menutupnya. Saat mancing, minigame, atau senggang: membuka/menutup **menu jeda** (`MenuUI`, §7.E) — `Esc` **tidak** membatalkan mancing. Di Home: menutup panel Pengaturan/Bantuan atau pop-up pilih slot; tidak membuka menu jeda (`MenuUI.home_mode`). |
| `[X]` (bukan action InputMap) | `X` | Mancing/minigame aktif: batalkan mancing (`MenuUI._try_cancel_fishing`, SFX `escape`; batal sebelum tahap Strike tidak memotong umpan, batal saat minigame tetap memakai umpan yang sudah terpakai). Tas terbuka: buang 1 item terpilih (`BagUI.DISCARD_KEY`, tombol `Buang 1 [X]`). Toko terbuka: tidak dipakai. |
| `shop_tab_buy` / `shop_tab_sell` | `Q` / `R` | Saat **Toko terbuka**: pindah tab Beli (`Q`) / Jual (`R`). |
| `shop_action` | `Enter` / `KP Enter` | Saat **Toko terbuka**: jalankan aksi `Beli`/`Jual` sesuai stepper (diabaikan kalau tombol aksi disabled). |
| `zoom_in` / `zoom_out` | Scroll mouse / `=` `-` | Zoom kamera (default 2.0×, rentang 1.5×–3.0×). |
| — (dihapus) | `F5` / `F9` | Simpan manual `[F5]` / muat `[F9]` sudah dihapus: tidak ada action `save_manual`/`load_manual` di `project.godot` dan tidak ada tombol Simpan di menu jeda. Save berjalan otomatis (slot dipilih di Home, §7.D/§7.F). ProjectSettings sekarang berisi **11 action**. |

---

## 3. Directory Structure Convention
All code and scenes generated must adhere to the following project layout:
```text
res://
├── Assets/
│   ├── Audios/         # SFX (cast/splash/bite/reel/catch/escape/ui/coin), VO toko & BGM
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
  * Fixed maximum of **15 unique item slots** (`MAX_BAG_SLOTS = 15`), grid **5 kolom × 3 baris**.
  * Opened/closed via key `B` (`toggle_bag`), `Esc`, tombol `×` di pojok kanan-atas panel, atau klik area kosong di luar panel tas (latar redup).
  * **Stacking Behavior:** Ikan stack per `item_id` dengan **kapasitas maks 10 per slot** (`GameManager.MAX_FISH_STACK = 10`); umpan maks **99 per slot** (`MAX_STACK = 99`); pancingan **1 slot = 1 unit**. 1 ikan bukan 1 slot — contoh 12x Waderes = 2 slot (10 + 2), 100x Worm = 2 slot (99 + 1). Kalau stack penuh semua dan 15 slot terpakai, item tidak muat.
  * **Full Bag Handling:** If `bag.size() >= 15` and a newly caught item does not match any existing `item_id` with stack room, prevent fishing (or discard overflow) and notify the player that the bag is full.
* **Bag UI Layout (Revisi 8 — gaya Stardew, panel 640×404 di tengah):**
  * **Kiri (kartu profil 168×350):** portrait pemain (`Assets/Sprites/Chara/Walk front (1).png`), nama "Pemancing", **ikon `coin.png` 48×48 di x=14** + total koin **font 20** di kanan ikon (tanpa label `Kekayaan`), lalu **ringkasan umpan yang dimiliki** langsung di bawahnya — tiap jenis umpan yang ada di tas jadi satu baris (ikon + `Nama xN`; baris aktif berborder emas + `(aktif)`) di **x=14 (rata kiri dengan ikon koin)** dan **bisa diklik untuk pasang/lepas**; terakhir `Slot: N / 15`. Tanpa judul bagian; pancingan tidak ditampilkan di profil (tetap di grid).
  * **Kanan:** header `ISI TAS`, grid 5×3 slot **72×72** (ikon 44×44 nearest, border warna rarity, badge `xN` kanan-bawah, badge emas **`E`** hanya di slot umpan aktif), lalu **strip detail** item terpilih (nama, rarity/harga jual atau efek umpan, hint `[E] pasang / lepas` untuk umpan) + tombol **`Buang 1 [X]`** (shortcut `X`; menghapus 1 unit item terpilih, dipakai untuk membuang `Can` yang harga jualnya 0) + tombol **`Pakai [E]` / `Lepas [E]`** (hanya umpan). Ikan & pancingan tidak punya logika equip (pancingan cuma info `Bar +N px` + catatan aktif otomatis).
  * **Navigasi pilihan:** klik slot, atau tombol panah / WASD saat tas terbuka (`BagUI.move_selection`); pilihan tidak bisa keluar dari item yang ada. `E` = pasang/lepas umpan slot terpilih. `X` = buang 1 item terpilih. `Esc` / tombol `×` pojok kanan-atas / klik area kosong di luar panel menutup tas.
* **HUD Koin (Revisi 17):** pill rounded di **kanan-atas** berisi ikon `coin.png` 22×22 + angka koin (pulse saat koin berubah). Bisa diklik untuk buka/tutup tas (`GameUI.toggle_bag()`; diabaikan saat mancing/toko/minigame buka).
* **Tombol Menu (Revisi 17):** tombol `≡` (3 bar, dibuat dari `ColorRect`) di **kiri-atas** → `MenuUI.open()`, sama dengan `[Esc]` saat senggang.
* **Active Equipment / Held Slots (HUD) — Revisi 6 (otomatis), ikon sejak Revisi 17:**
  * HUD **pinggir kanan (tengah vertikal)** punya **2 slot kotak 56×56** berborder emas: atas **pancingan aktif**, bawah **umpan aktif**. Tiap slot menampilkan `DataManager.item_icon()` (40×40 nearest) sesuai item yang sedang aktif + badge `xN` untuk umpan; slot kosong diredupkan. Klik slot = buka **roda equip** (`GameUI.open_equip_wheel`): slot atas membuka roda berisi pancingan saja, slot bawah roda berisi umpan saja.
  * **Roda equip (`EquipWheelUI`):** lingkaran di tengah layar, tiap item satu segmen (`segment_at_point()` untuk hit-test busur). Segmen redup + ikon gembok untuk item yang belum dimiliki; klik segmen itu hanya menampilkan panel info (harga + cara dapat), roda tetap terbuka. Klik segmen milik = pakai item lalu roda tertutup. Tutup lewat klik area luar roda, `Esc`, atau `B`.
  * **Pancingan otomatis + pilihan manual:** default `GameManager.active_rod()` memilih rod yang dimiliki dengan `bar_bonus` tertinggi (`rod_basic` → otomatis `rod_pro` begitu dibeli). Pilihan manual dari roda equip disimpan di `GameManager.selected_rod` (`set_active_rod()` / `clear_selected_rod()`), ikut tersimpan di save slot. Tanpa rod di tas = tidak bisa memancing.
  * **Umpan opsional (boleh kosong):** satu `GameManager.active_bait` (default `""`). Pasang/lepas lewat Tas — tekan `E` pada slot umpan terpilih, klik baris umpan di ringkasan kiri, atau tombol `Pakai`/`Lepas` di detail. Tidak ada `is_equipped` di data tas.
  * Selain umpan, **tidak ada** logika equip: ikan tidak bisa dipakai; pancingan dipilih lewat roda equip HUD (default otomatis).

### B. Fishing Mechanics (3-Stage Bite + Timed Minigame)
Requires a Fishing Rod and an unlocked map (`GameManager.is_map_unlocked(map_id)`). Mancing **hanya** bisa dimulai saat berdiri di dalam `FishingZone` (Area2D) dan menekan `F` (`interact`). Saat `F` ditekan, karakter otomatis berputar menghadap perairan (`FishingZone.cast_point_from(pos)` → titik di dalam bentuk collision zona, lalu dikoreksi pakai tile air: kalau arah bentuk zona menghadap darat, dibalik ke sisi yang ada airnya; `Player._face_toward` memilih `fishing_front/back/left/right`), dan titik yang sama jadi `_cast_target` bobber — jadi garis pancing selalu searah badan, tidak lagi mengikuti arah jalan terakhir. Selama mancing aktif, gerakan Player terkunci, arah hadap dibekukan, tas (`B`) diblok, dan `[X]` membatalkan mancing (SFX `escape`); `Esc` membuka menu jeda (game ter-pause). Setelah `F` ditekan, jalankan state machine berikut:
1. **Stage 1: Cast / Menunggu (`CAST_IDLE`)**
   * Bobber floats in the water. Tunggu timer acak **2.0-3.0 detik** (`CAST_WAIT_MIN` / `CAST_WAIT_MAX`).
	* SFX `cast` saat lempar, lalu `splash` ±0,6 detik kemudian (bobber mendarat).
	* Tekan `F` saat menunggu hanya memunculkan notifikasi "Tunggu ikannya menggigit...".
	* `[X]` saat menunggu membatalkan mancing **tanpa** memotong umpan.
2. **Stage 2: Nibble / Warning (`NIBBLE_WARNING`)**
	* Setelah timer habis, tanda `!` muncul di atas bobber dan SFX `bite` diputar.
	* Pemain punya waktu acak **1.0-1.5 detik** (`NIBBLE_MIN` / `NIBBLE_MAX`) untuk menekan `F`.
	* Tekan `F` dalam jendela ini untuk mengait ikan dan masuk Stage 3. Gagal menekan sampai timer habis = ikan lepas (SFX `escape`), kembali `IDLE`, umpan tidak dikonsumsi.
	* `[X]` membatalkan tanpa konsumsi umpan.
3. **Stage 3: Strike / Minigame (`STRIKE_MINIGAME`)**
	* Setelah `F` berhasil di Stage 2, minigame terbuka (`SignalBus.minigame_start`).
	* **Bait Consumption Rule:** 1 unit umpan aktif langsung dikonsumsi saat Stage 3 mulai, walau pemain menang, kalah, atau membatalkan minigame (`X`). Jika stok habis, umpan otomatis nonaktif.
   * **Minigame Gameplay (Stardew Valley Style):**
	 * A vertical UI bar containing a player-controlled green catch bar and an erratic fish icon.
	 * Holding `minigame_reel` moves the green bar up; releasing lets gravity pull it down.
 	 * **Progress meter:** mulai dari `100%`. Saat ikan berada di dalam bar hijau, stamina pulih (`PROGRESS_GAIN = 15%/detik`, maksimum 100%). Saat ikan di luar bar, stamina turun sebesar `PROGRESS_LOSS_BASE + PROGRESS_LOSS_DIFFICULTY × difficulty` (`8 + 20 × difficulty` %/detik). Tugas pemain mempertahankan bar dengan menjaga ikan tetap di dalam bar hijau.
 	 * **Timer:** `TIME_LIMIT = 20` detik. Timer mulai penuh dan terus turun selama minigame.
	 * **Menang:** bar sempat turun di bawah `100%`, lalu berhasil **dikembalikan ke `100%`** dan **ditahan selama `WIN_HOLD_TIME = 0,5` detik penuh** → langsung menang (`_end(true)`), ikan masuk tas.
	 * **Kalah:** progress mencapai `0%` (bar habis = ikan lepas) **atau** timer habis sebelum syarat menang tercapai.
	 * Fish movement speed/erraticism scales with Fish Rarity.
	 * **Ikan liar, turun diperlambat:** ikan bergerak `60 + 200 × difficulty` px/s, ganti target tiap `rand(0.3–0.9) / (0.5 + difficulty)` detik, target bisa ke seluruh track (`8 .. TRACK_H-8`). Hanya arah turun yang diperlambat: kalau target di bawah posisi ikan (`_fish_target > _fish_y`), kecepatan dikali `FISH_DOWN_FACTOR = 0.5` supaya tidak langsung drop. Bar hijau tetap kalem: `REEL_ACCEL = 420`, `GRAVITY_ACCEL = 480`, `BAR_MAX_SPEED = 220` px/s, tinggi `BASE_BAR_H = 64` px + `GameManager.rod_bar_bonus()` (Pancingan Pro +20 px).
 	 * Menang menambahkan `+1` item ke stack di Bag (`add_item`, ikan maks 10/slot). Kalah tidak menambah item.

---

## 5. World Progression & Maps (Water Areas)
There are 3 distinct fishing areas. Traveling between areas is handled via map transitions/booths triggered with `F` (`interact`):
**Catatan: ketiga area ini BUKAN scene terpisah — semuanya ada di SATU peta (`Scene/Map/map_main.tscn`), cuma beda posisi/lokasi di map.** Perbedaan area ditandai oleh node `FishingZone` dengan `map_id` yang berbeda.

| Area ID | Area Name | Environment Type | Unlock Cost | Unlock Mechanic |
| :--- | :--- | :--- | :--- | :--- |
| `map_1` | **Blater River** | River | **0 Coins** (Unlocked by default) | Starting area. |
| `map_2` | **Mas Edi Blater Fishing Pond** | Local Fishing Pond | **200 Coins** | Paid unlock via NPC/Gate trigger (`F`). |
| `map_3` | **Blater Sea** | Ocean / Sea | **500 Coins** | Paid unlock via Ticket Booth (*Loket*) interaction (`F`). |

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

### UI Toko (satu bangunan, gaya Hogwarts Legacy — Revisi 7)
- Satu bangunan toko di map (`ShopBuilding` + `ShopZone` di depan pintu); prompt tetap teks polos `[F] Toko`.
- Panel **880×400** di tengah. Header: `TOKO BLATER`, hint `Panah pilih · Enter aksi · klik luar/[×] · [F]/[Esc] tutup`, pill koin berikon `coin.png` (sinkron `coins_updated`), tombol **`×` 26×26** di pojok kanan-atas panel (pill koin digeser ke kiri supaya tidak menumpuk).
- **Kiri:** portrait shopkeeper (`Assets/Sprites/World/shopkeeper.png`) + nama + kotak dialog.
- **Kanan:** 2 tab **`Beli [Q]` | `Jual [R]`** (gaya Hogwarts Legacy; shortcut `Q`/`R` lewat action `shop_tab_buy`/`shop_tab_sell`), di bawahnya **list scroll** (baris 34 px: ikon 24×24 + nama + harga; ikan jual `xN` + total) dan **panel detail** di kanan list.
  - Hover baris = preview detail, klik baris = pilih (**bukan** aksi beli/jual). **Panah atas/bawah** (atau `W`/`S`) = pindah baris terpilih, clamp di ujung, list ikut scroll (`ShopUI._move_selection`). Pilihan dipertahankan setelah rebuild kalau item masih ada; kalau tidak ada → pilih baris pertama; list kosong → placeholder (`( belum ada ikan )` / `( sudah punya semua pancingan )`).
  - Detail: ikon 48×48, nama (warna rarity untuk ikan), meta (umpan: `Umpan · Can -X% · rare +Y%`; pancingan: `Pancingan · Bar +N px`; ikan: `Rarity · jual N/ekor`), info `Punya: N · harga N` / `Di tas: N · total N koin`.
  - **Stepper jumlah** `[-] [N] [+]` + tombol **`Maks`**, lalu `Total: N koin` dan satu tombol aksi **`Beli [Enter]`** / **`Jual [Enter]`** (shortcut `Enter` lewat action `shop_action`, diabaikan kalau tombol disabled).
	- Beli: `maks = min(bag_room_for(id), coins / price)` (`GameManager.bag_room_for`); pancingan maks 1 dan baris hilang setelah dimiliki.
	- Jual: `maks = item_count(id)` (ikan dikelompokkan per jenis, harga > 0).
	- Qty reset ke 1 saat ganti item/tab/setelah transaksi; clamp ulang setelah rebuild; `maks == 0` → tombol aksi nonaktif + alasan (`Koin kurang` / `Tas penuh`).
  - **Beli** berhasil: koin berkurang, stok masuk tas, notifikasi `Beli <nama> xN`, SFX `coin`. **Jual** berhasil: stok berkurang, koin bertambah, notifikasi `Jual <nama> xN +N koin`, SFX `coin`.
  - Tab **Beli** menjual umpan & pancingan; tab **Jual** menjual ikan dari tas (harga > 0).
- **Dialog keeper (Revisi 7):** default `"welcomeeee!!"` dari `ShopZone.hello_lines`. Beli berhasil → `"mantep, beli lagi ya ntar"` (`buy_lines`); jual berhasil → `"bagus nih tangkepannya"` (`sell_lines`). Pindah tab **tidak** mengubah dialog. Dialog transien balik ke default otomatis setelah **3,5 dtk** (`LINE_HOLD_TIME`) selama toko masih terbuka. Tutup toko langsung tanpa dialog perpisahan; buka lagi selalu mulai dari default. `random_line(kind)` tetap ada (bisa multi-line lewat Inspector).
- **VO hook:** `SFX.play("vo_shop_hello"/"vo_shop_buy"/"vo_shop_sell")` — diputar saat dialog berubah dari default (anti-spam); `vo_shop_bye` diputar sekali saat toko ditutup. File: `Assets/Audios/shop_welcome.wav` / `shop_buy.wav` / `shop_sell.wav` / `shop_comeback.wav`; level & offset senyap diatur di tabel `SFX.TRACKS`. Pindah tab `[Q]`/`[R]` (dan klik tab) memutar SFX `ui`.
- Buka peta **tidak** dilakukan di toko — unlock area berbayar lewat `UnlockBooth` (loket) masing-masing di map.
- **`F`, `Esc`, tombol `×` pojok kanan-atas panel, atau klik area kosong di luar panel** menutup toko (semua lewat `ShopUI.close()`: SFX `ui` + `vo_shop_bye`, overlay BGM bersih). Klik di dalam panel tidak menutup karena panel `MOUSE_FILTER_STOP`, sedangkan latar redup (`_dim`, full-rect) menangkap klik luar. Umpan dipasang/lepas di dalam Tas (`B` → `E` pada slot umpan terpilih, klik baris umpan, atau tombol `Pakai`/`Lepas`); pancingan otomatis aktif.

### A. Bait Shop (Consumables)

> **Harga final:** **2/5/10 koin** per unit (Bobber/Seaweed/Worm); 1 umpan = 1 lemparan. Efek umpan berupa dua pengali bobot: **`trash_mult`** (mengali bobot `Can`) dan **`rare_mult`** (mengali bobot `Rare` & `Super Rare`); `Legendary` tidak dikali.

Players can buy bait at the shop (interacted via `F`) and activate it via the Bag (`B` -> tekan `E` pada slot umpan, klik baris umpan di ringkasan kiri, atau tombol `Pakai`/`Lepas`). Umpan **opsional**: tanpa umpan tetap bisa memancing, hanya peluang `Can` lebih besar. 1 unit umpan dikonsumsi tiap 1 lemparan yang mencapai `STRIKE_MINIGAME`.

| Item ID | Bait Name | Buy Price | `trash_mult` (bobot Can) | `rare_mult` (Rare & Super Rare) | Tampilan toko |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `bait_bobber` | **Bobber** | `2 Coins` | `×0.40` | `×1.15` | `Can -60% \| rare +15%` |
| `bait_seaweed` | **Seaweed** | `5 Coins` | `×0.20` | `×1.35` | `Can -80% \| rare +35%` |
| `bait_worm` | **Worm** | `10 Coins` | `×0.08` | `×1.60` | `Can -92% \| rare +60%` |

- Konsumsi: `-1` stack saat `STRIKE_MINIGAME` mulai (sama untuk menang/kalah/`X`). `[X]` saat `CAST_IDLE` tidak memotong umpan. Stok umpan aktif habis (konsumsi terakhir atau dibuang) → `active_bait` otomatis `""`.
- Semua umpan untung secara rata-rata di Map 1 (nilai harapan kotor per lemparan tanpa umpan ~38 koin → Bobber ~54, Seaweed ~64, Worm ~74; dengan harga 2/5/10 koin, untung bersih makin besar).

### B. Rod / Gear Upgrades
* Pemain mulai dengan **Pancingan Dasar** (`rod_basic`, gratis, `bar_bonus` 0) dan bisa membeli **Pancingan Pro** (`rod_pro`, **150 koin**, `bar_bonus +20 px`) di tab Beli toko. Pancingan tidak perlu di-equip: `GameManager.active_rod()` otomatis memakai rod yang dimiliki dengan `bar_bonus` tertinggi, dan `rod_pro` hilang dari daftar toko setelah dimiliki.

### C. Start Kit, Koin & Toko

- **Start kit pemain baru** (`GameManager.START_COINS`, `START_BAIT`, `START_BAIT_QTY`): **50 koin** + **10 Bobber** di tas; `rod_basic` di tas → otomatis jadi rod aktif (pancingan tidak perlu equip).
- Umpan awal **tidak** auto-aktif — pemain membuka tas (`B`) lalu tekan `E` pada slot Bobber (atau klik baris Bobber di ringkasan umpan / tombol `Pakai [E]`). Boleh juga memancing tanpa umpan.
- **Save 3 slot.** State (`coins`, `bag`, `active_bait`, `unlocked_maps` + `slot_name`, `play_seconds`, `saved_at`) disimpan di `user://save_slot_1..3.json` lewat autoload `SaveManager` — lihat §7.D. Slot dipilih di pop-up Home (§7.F); `Mulai Baru` mereset start kit lalu menulis ke slot itu (`SaveManager.new_game(slot)`), slot lain tidak disentuh.
- Koin didapat dari tab **Jual** di toko (harga jual ikan di §6.B; `Can` = 0 koin) dan dipakai untuk umpan (2/5/10 koin), `rod_pro` (**150 koin**), serta unlock area lewat loket (`map_2` **200**, `map_3` **500**).
- `HUD.gd` mengisi label koin dari `GameManager.coins` saat `_ready()` supaya koin awal langsung tampil.

### D. Save/Load 3 Slot

Progress pemain tersimpan otomatis di 3 slot terpisah: `user://save_slot_1.json` .. `user://save_slot_3.json`. `user://profile.cfg` menyimpan `[profile] last_slot` (slot terakhir yang dipakai, default 1) supaya Home tahu slot mana yang ditandai. Di Windows foldernya `%APPDATA%\Godot\app_userdata\mancing-mania\`. Semua logika ada di autoload **`SaveManager`** (`Scripts/Autoload/SaveManager.gd`); `GameManager.gd`, `GameUI.gd`, `Player.gd`, logic mancing, toko, tas, map, dan HUD tidak disentuh. Tidak ada simpan/muat manual (`[F5]`/`[F9]` sudah dihapus).

| Hal | Detail |
| :--- | :--- |
| **File** | `user://save_slot_N.json` (N = 1..3) + `user://profile.cfg` (`last_slot`). Slot terpisah: `Lanjut`/`Mulai Baru`/hapus hanya menyentuh satu slot |
| **Yang disimpan** | `version`, `coins`, `bag` (`[{item_id, quantity}]`), `active_bait`, `unlocked_maps`, `saved_at` (unix time), `slot_name` (maks 16 char), `play_seconds` |
| **Yang TIDAK disimpan** | posisi pemain, `current_map_id`, state mancing/minigame, dialog toko, isi UI |
| **Kapan ditulis** | (1) autosave tiap state berubah — dengar `coins_updated`/`bag_updated`/`equipped_slots_updated`/`map_unlocked`, tulis **sekali per frame** ke slot aktif; (2) tiap **20 detik** selama bermain di map (`PLAY_FLUSH_SECONDS`) supaya `play_seconds` tidak hilang kalau game mati paksa; (3) saat keluar (`NOTIFICATION_WM_CLOSE_REQUEST` + `_exit_tree` kalau masih ada perubahan); (4) aksi Home (`new_game`, `rename_slot`, `Keluar`) |
| **Kapan dibaca** | saat startup: `GameManager._ready()` beri start kit → `SaveManager._ready()` memuat `last_slot` kalau valid (kalau tidak, `active_slot = 0`). `Lanjut` di Home memanggil `continue_game(slot)`, `Mulai Baru` memanggil `new_game(slot)` (reset start kit + tulis slot itu). Setelah load, sinyal state dipancarkan ulang supaya HUD/tas segar |
| **Migrasi save lama** | `user://save.json` (format sebelum 3 slot) dipindah **sekali** ke `save_slot_1.json` saat boot, tanpa menimpa slot 1 yang sudah berisi; kalau `profile.cfg` belum ada, `last_slot` = 1 |
| **File rusak** | slot yang JSON-nya invalid / `version` bukan 1 / `coins` negatif dianggap tidak valid: `slot_summary()` → `valid = false` (Home menampilkan `Save rusak`), `load_game()` mencadangkan file ke `<file>.bak` lalu gagal tanpa crash |
| **Keamanan file** | tulis ke `<file>.tmp` lalu rename → file lama tidak korup kalau proses mati di tengah tulis; rename di-retry sekali setelah hapus target kalau platform menolak |
| **Validasi load** | `version` harus 1; `coins` angka ≥ 0; `bag` array of dict, `item_id` harus ada di `DataManager.FISH/RODS/BAITS`, `quantity` > 0 dan dimasukkan lewat `GameManager.add_item()` (stack + 15 slot dirapikan otomatis); `active_bait` harus umpan valid yang stoknya > 0; `unlocked_maps` hanya key `DataManager.MAPS` dan `map_1` selalu true; `slot_name` dibersihkan (karakter kontrol dibuang, spasi pinggir dipangkas, maks 16); `play_seconds` ≥ 0. Field aneh/tak dikenal diabaikan, tidak crash |
| **Hapus slot** | `delete_slot(slot)` buang `.json`, `.bak`, `.tmp`; kalau slot itu sedang aktif, `active_slot` dimatikan supaya autosave tidak menulis ulang file yang baru dihapus |
| **Nama slot** | `rename_slot(slot, name)`: string kosong = kembali tampil `Slot N`; slot aktif disimpan lewat `save_game`, slot lain cukup mengganti key `slot_name` di JSON-nya tanpa mengubah field lain |
| **Waktu main** | `add_play_time(delta)` dipanggil tiap frame **hanya saat scene `map_main.tscn` aktif dan tidak di-pause** (bukan di Home/menu jeda); `play_seconds()` mengembalikan total detik slot aktif |
| **API** | `slot_path(slot)`, `slot_exists(slot)`, `has_save()`, `has_any_save()`, `set_active_slot(slot)`, `last_slot()`, `slot_summary(slot)` → `{exists, valid, coins, items, saved_at, name, play_seconds}` (`items` = jumlah baris tas), `delete_slot(slot)`, `rename_slot(slot, name)`, `add_play_time(sec)`, `play_seconds()`, `continue_game(slot)`, `new_game(slot)`, `save_game(manual)`, `load_game(manual)`, `reset_to_new_game()` |
| **Tes** | `SaveManager` mendeteksi run **headless** (atau argumen `-- --smoke-save`) → otomatis pakai `user://save_smoke_test_slot_N.json` + `user://profile_smoke_test.cfg` + `user://save_smoke_test_legacy.json`, autosave mati, jadi `smoke.tscn` tidak pernah membaca/menulis save pemain asli |

### E. Menu Jeda, Pengaturan & Bantuan (Revisi 15)

Menu jeda dibuka dengan `[Esc]` **selama tidak ada tas/toko terbuka** — termasuk saat mancing atau minigame aktif (game di-pause). Mancing dibatalkan dengan `[X]`, bukan `Esc`. Seluruh UI dibuat dari kode di autoload **`MenuUI`** (`Scripts/UI/MenuUI.gd`, CanvasLayer layer 10, `PROCESS_MODE_ALWAYS`). Tidak ada satu baris pun di `GameManager.gd`, `GameUI.gd`, `HUD.gd`, `Player.gd`, map, `Scenes/`, `Scripts/World/`, maupun logic mancing/toko/tas yang berubah.

| Hal | Detail |
| :--- | :--- |
| **Isi menu** | `Lanjut` · `Pengaturan` · `Bantuan` · `Kembali ke Home` · `Keluar Game` (tidak ada tombol simpan manual) |
| **Pause** | `get_tree().paused = true` → gerak/mancing/UI berhenti. Audio tetap jalan karena autoload `SFX` = `PROCESS_MODE_ALWAYS` (tanpa itu BGM ikut mati saat pause) |
| **Urutan `[Esc]`** | (1) tas/toko terbuka → `GameUI` menutupnya (input diteruskan); (2) mancing/minigame/senggang → menu jeda terbuka (`MenuUI._input`, game ter-pause); `[Esc]` lagi / tombol `Lanjut` → tutup + unpause. Di Home `home_mode` mematikan menu jeda, `[Esc]` hanya menutup panel/pop-up |
| **Batalkan mancing `[X]`** | `MenuUI` menangkap `X` sebelum handler lain: kalau mancing/minigame aktif → `FishingMachine.cancel_fishing()` + SFX `escape`; kalau tas/toko terbuka → tidak dikonsumsi (tas memakai `X` untuk buang item) |
| **`Pengaturan`** | slider Volume Musik / SFX (0–100, apply langsung ke `AudioServer`) + toggle layar penuh. **Master sengaja tidak diekspos** supaya volume tidak turun dua kali. Semua perubahan langsung disimpan ke `user://settings.cfg`. `[Esc]`/`Kembali` di sub-panel balik ke panel jeda |
| **`Bantuan`** | 6 tab: **Dasar**, **Tas & Umpan**, **Toko**, **Tutorial Mancing**, **Loket**, **Kontrol**. Lima tab pertama menampilkan demo animasi (`BasicsTutorialDemo`, `BagTutorialDemo`, `ShopTutorialDemo`, `FishingTutorialDemo`, `UnlockTutorialDemo`), tab **Kontrol** menampilkan `MenuUI.HELP_LINES` (tanpa `[F5]`/`[F9]`) |
| **`Keluar Game`** | simpan dulu (`SaveManager.save_game(false)`) baru `get_tree().quit()`. Tes mematikan `MenuUI.quit_allowed` supaya run otomatis tidak ikut keluar |
| **`Kembali ke Home`** | simpan dulu (`SaveManager.save_game(false)`), tutup menu + unpause, lalu pindah ke `Scenes/UI/HomeScreen.tscn`. Tes mematikan `MenuUI.change_scene_allowed` |
| **Audio bus baru** | autoload `SettingsManager` membuat bus `Music` (BGM) dan `SFX` (one-shot/VO/langkah kaki) saat runtime — project ini sebelumnya cuma punya `Master`. `SFX.gd` mengarahkan tiap player ke bus yang benar (fallback ke `Master` kalau bus tidak ada) dan menambah `bus_of(key)` untuk tes. Tidak perlu file bus layout |
| **File & default** | `user://settings.cfg` (`[audio] music/sfx` 0..1, `[display] fullscreen`). Default **Music 85% / SFX 90%**, windowed, Master tetap 0 dB. Nilai aneh di file (tipe salah / di luar 0..1) diabaikan atau di-clamp, bukan crash; field `master` lama diabaikan. `SettingsManager.reset_defaults()` untuk kembali ke default |
| **Isolasi tes** | run **headless** (atau `-- --smoke-save`) memakai `user://settings_smoke_test.cfg` dan **tidak** mengubah window, jadi setting pemain asli aman |
| **API** | `MenuUI.open()`, `close()`, `is_open()`, `open_settings(back_to_pause)`, `open_help(back_to_pause)`, `quit_game()`, `go_home()`, `has_button(text)`, `help_text()`; `SettingsManager.set_volume(bus, v)`, `get_volume(bus)`, `set_fullscreen(b)`, `is_fullscreen()`, `load_settings()`, `save_settings()`, `reset_defaults()` |

### F. Home Screen & Slot Picker

Main scene `Scenes/UI/HomeScreen.tscn` (`project.godot` → `run/main_scene`). Isinya judul + baris info save + tombol **Lanjut · Mulai Baru · Pengaturan · Bantuan · Keluar**, dengan background `Scene/Map/map_main.tscn` yang di-`instantiate()` apa adanya (`HomeCamera` auto-pan, `HomePlayback` diorama). Map, `Scripts/World/*`, `Player.gd/.tscn`, `HUD.gd`, `GameUI.gd`, `GameManager.gd`, dan logic mancing **tidak diedit**. Layout pop-up slot ada langsung di scene (node `SlotPicker`, bisa diatur di editor); script hanya mengurus isi baris dan aksi.

| Hal | Detail |
| :--- | :--- |
| **Info save** | label di bawah judul: `<nama slot> · N koin · terakhir dd-mm-yyyy hh:mm` untuk slot terakhir yang valid, atau `Belum ada save — pilih Mulai Baru` |
| **`Lanjut` / `Mulai Baru`** | keduanya membuka **pop-up Pilih Slot** (3 baris). `Lanjut` → `SaveManager.continue_game(slot)`; `Mulai Baru` → slot kosong langsung `new_game(slot)`, slot berisi/rusak lewat `ConfirmationDialog` timpa dulu. `Lanjut` nonaktif kalau tidak ada slot valid (`slot_summary().valid`) |
| **Baris slot** | badge nomor + ikon panel abu berisi `rod-wood.png`, nama slot (klik nama atau `[R]` saat baris difokus untuk ganti nama; Enter/blur simpan, `[Esc]` batal, kosong = `Slot N`, maks 16 char), `Terakhir kali akses: dd-mm-yyyy hh:mm`, kanan: ikon koin + jumlah (`1.250`) dan ikon jam + total waktu main (`45 dtk` / `15 mnt` / `1 jam 30 mnt`). Slot kosong/rusak menampilkan `Kosong`/`Save rusak` dengan nilai `-`; di mode `Lanjut` baris tidak valid diredupkan dan tidak bisa dipilih |
| **Hapus slot** | tombol 26×26 di pojok kanan atas baris, hanya muncul kalau file slot ada. Membuka `ConfirmationDialog` (`Hapus`), lalu `SaveManager.delete_slot(slot)` (`.json`, `.bak`, `.tmp`); slot lain tidak tersentuh |
| **Navigasi pop-up** | panah/`WASD` pindah fokus (slot valid lalu `Batal`), `[Enter]` pilih, `[Esc]` tutup pop-up. `[R]` hanya aktif saat fokus di baris slot valid |
| **Background** | map di-instance sebagai dekorasi. Node `Player` dibuang **sebelum** masuk tree (tanpa `_ready`, grup, input, fisika), lalu `HomeCamera` menyusuri `MapMain.get_world_rect()` (grup `map_bounds`) bolak-balik diagonal; `HomePlayback` menambah aktor dekorasi (jalan & memancing) di tepi kolam. Konstanta `ZOOM_LEVEL` 2.0 / `TRAVEL_SECONDS` 32 / `MARGIN` 56 gampang diubah; `sample_position(t)` fungsi murni supaya bisa dites |
| **Kamera aman** | `clamp_inside()` menahan tampilan kamera di dalam rect map; kalau map lebih kecil dari layar, kamera ditaruh di tengah. Bounds dihitung dari `GroundLayer`, jadi map boleh diperluas tanpa ubah Home |
| **`Pengaturan` / `Bantuan`** | buka panel `MenuUI` yang sama dengan `back_to_pause = false`; `[Esc]` menutup panel, **tidak** membuka menu jeda (di Home `MenuUI.home_mode = true`) |
| **`Keluar`** | simpan state terakhir lalu `get_tree().quit()` (tes: `HomeScreen.quit_allowed = false`) |
| **HUD** | `GameUI.hud` disembunyikan saat Home tampil dan dipulihkan di `_exit_tree()`, jadi HUD/`GameUI` tetap dipakai saat masuk map. `HUD.gd` tidak disentuh |
| **Tes** | `build_background=false` + `change_scene_allowed=false` + `quit_allowed=false` supaya smoke test tidak mengubah scene global; tes tambahan menyalakan background untuk memastikan map terpasang, `Player` benar-benar dibuang, dan kamera mulai di dalam bounds; tes picker mengisi slot tes (nama, koin, playtime) lalu rename/hapus/`Lanjut`/`Mulai Baru` |

---

## 8. Coding Guidelines for AI Agent
1. **Inventory Data Structure:** Represent the bag as an array/dictionary of item stacks (e.g., `Array[Dictionary]` where each entry holds `{ "item_id": String, "quantity": int }`), enforcing a hard cap of `15` entries. Status aktif (umpan) disimpan terpisah di `GameManager.active_bait`, bukan di entry tas.
2. **Data-Driven Design:** Store Fish definitions, Map drop tables, and Bait stats in Godot `Resource` files (`.tres`) or structured dictionaries inside `DataManager.gd`.
3. **Signal-Based Architecture:** Decouple UI from gameplay logic using `SignalBus.gd` (e.g., `fish_caught`, `coins_updated`, `bag_updated`, `equipped_slots_updated`, `bait_consumed`).
4. **TileMapLayer Standards:** Use Godot 4 `TileMapLayer` nodes (`GroundLayer`, `DecorLayer`) with `Y-Sort Enabled` for depth sorting and `Area2D` nodes for fishing zones, shop doors, and map unlock booths.

---

## 9. Placeholder Assets — Where to Swap in Your Own Art

Semua aset visual saat ini masih **placeholder** (kotak/label berwarna + shape bawaan Godot); audio gameplay sudah memakai file asli (lihat tabel Audio di bawah). Ganti dengan asetmu sendiri di lokasi berikut:

| # | Placeholder sekarang | File yang diedit | Cara mengganti |
| :-- | :-- | :-- | :-- |
| 1 | ~~Player: kotak biru~~ **SUDAH ADA** — `AnimatedSprite2D` di `Scenes/Entities/Player.tscn`, animasi `walk_front/back/left/right` (4 frame) + `fishing_front/back/left/right` (4 arah) | `Assets/Sprites/Chara/MC/` | Tambah/ganti frame: `Walk *.png` (jalan 4 arah) & `mancing front/back/left/right (1).png` (animasi mancing 4 arah; `left` = cermin dari `right`). Tambah frame baru = tambah di `SpriteFrames` di Editor, jangan ubah kode. Arah `fishing_*` dipilih kode dari bentuk kolam (`FishingZone.cast_point_from`), bukan dari nama file |
| 2 | Bobber mancing + tanda `!` (digambar via `_draw()`) | `Scripts/Fishing/FishingMachine.gd` → `func _draw()` | Hapus isi `_draw()`, tambah `Sprite2D` anak node di `Player.tscn` (di bawah `FishingMachine`), toggle `visible` sesuai `state` |
| 3 | Kolam/zona toko/loket: kotak transparan berwarna (biru/cokelat/ungu) | `Scripts/World/FishingZone.gd`, `ShopZone.gd`, `UnlockBooth.gd` → `func _draw()` | Hapus isi `_draw()`, ganti dengan sprite dekorasi. **Jangan hapus `collision_layer = 2` dan `add_to_group(...)`** — itu deteksi interaksi Player |
| 4 | ~~Ikon item~~ **SUDAH ADA** — semua ikan + can (`Assets/Sprites/Fish/`), umpan (`bobber-red.png`, `seaweed.png`, `worm.png`), pancingan (`rod-wood.png`, `hook.png`), koin (`coin.png`) dari `Assets/Sprites/Tools/`. Semua 16×16, di-scale nearest di UI | `Scripts/Autoload/DataManager.gd` → `const FISH` / `BAITS` / `RODS`, key `icon`; `COIN_ICON` | Ganti path `icon` per item. File baru drop di `Assets/Sprites/Fish/` atau `Tools/` lalu jalankan `godot --headless --path . --import`. Pop-up slot memakai `AtlasTexture_coin` region `Rect2(5, 5, 6, 6)` (art koin cuma 6×6 di tengah `coin.png` 16×16) — sesuaikan region ini kalau art koin diganti |
| 5 | ~~Ikan di minigame~~ **DESAIN**: species disembunyikan, pakai lingkaran placeholder abu-abu (by design, biar penasaran) | `Scripts/UI/MinigameUI.gd` → `_fish` (Panel + StyleBoxFlat radius 10) | Ubah warna/ukuran di `_ready()`. Species asli muncul di popup hasil (item 11) |
| 11 | **Catch popup "you got:"** — tampil saat ikan didapat: gambar ikan + `nama | rarity`, auto masuk tas | `Scripts/UI/CatchPopup.gd` | Ubah layout (`SHOW_TIME` = lama tampil, posisi Panel, font). Ikon otomatis ikut `DataManager.item_icon()` |
| 6 | Bar hijau minigame: ColorRect polos | `Scripts/UI/MinigameUI.gd` → `_ready()` (`_bar`) | Ganti `color`, atau pakai `StyleBoxFlat`/texture strip |
| 7 | Warna rarity (kuning=Legendary, dst) | `Scripts/Autoload/DataManager.gd` → `const RARITY_COLOR` | Ubah `Color(...)` per rarity, atau ganti pemakaian warna dengan ikon rarity di file #4 |
| 8 | Font bawaan Godot | `project.godot` → `gui/theme/custom_font` | Drop `.ttf` di `Assets/Fonts/`, set sebagai default font di Project Settings → GUI → Theme |
| 9 | ~~Audio belum ada~~ **SUDAH ADA (Revisi 10–13)** — 10 SFX (termasuk langkah kaki) + VO toko + BGM world/minigame di `Assets/Audios/` | `Scripts/Autoload/SFX.gd` → `const TRACKS` (path, `gain_db`, `start`, `loop`) | Ganti file dengan nama sama (daftar di bawah) atau ubah `TRACKS` kalau nama beda. File belum ada = silent tanpa error |
| 10 | Test scene (ruang uji polos dengan 3 zona) | `Scenes/Test/TestScene.tscn` | Uji cepat saja. **Main scene = `Scenes/UI/HomeScreen.tscn`**, masuk map lewat tombol `Lanjut`/`Mulai Baru` |
| 12 | Ikon **jam** (total waktu main) & **tong sampah** (hapus slot) di pop-up Home — masih digambar kode | `Scripts/UI/PlaceholderIcon.gd` (+ node `TimeIcon` / tombol hapus di `Scenes/UI/HomeScreen.tscn`) | Siapkan tekstur 24×24 (jam) dan 26×26 (trash), lalu ganti node `PlaceholderIcon` di scene dengan `TextureRect`/`TextureButton`. Tebal garis placeholder ikut radius (`maxf(1.8, radius * 0.16)`) |
| 13 | Gaya pop-up slot (kartu parchment) | `Scenes/UI/HomeScreen.tscn` (`StyleBoxFlat_*`) + `Assets/UI/ui_theme.tres` | Parchment krem `#ffd68a` border `#7a3c0e`; label memakai serif 18 warna `#7a3c12`; ikon koin & jam `custom_minimum_size` 24×24; kolom hapus 26 px supaya kolom tidak bergeser |

### Audio (`Assets/Audios/`, Revisi 10–13)
Semua key, level, dan offset senyap diatur di `SFX.TRACKS` (`Scripts/Autoload/SFX.gd`). `gain_db` mengkompensasi level file supaya terdengar rata; `start` melewati senyap di awal file; `play(key)` memutar `volume_db = gain_db + offset`.

| Key | File | Diputar saat | gain | start |
| :--- | :--- | :--- | ---: | ---: |
| `cast` | `sfx_fishing_rod_cast.wav` | lempar pancing (`FishingMachine.start_fishing`) | +2,7 dB | 0,27 s |
| `splash` | `sfx_splash.wav` | bobber mendarat (±0,6 dtk setelah cast; dibatalkan kalau mancing batal) | +1,4 dB | 0,16 s |
| `bite` | `sfx_bite.wav` | ikan menggigit / tanda `!` (`CAST_IDLE → NIBBLE_WARNING`) | +5,7 dB | 0,04 s |
| `reel` | `sfx_reel.wav` | hook berhasil, minigame mulai | +3,3 dB | 0,28 s |
| `catch` | `sfx_catch.wav` | menang minigame — ikan biasa | -3,0 dB | 0 |
| `catch_junk` | `sfx_catch_junk.wav` | menang minigame — rarity `Trash` (`trash_can`/Can) | +1,6 dB | 0 |
| `escape` | `sfx_escape.wav` | kalah minigame (bar 0 / waktu habis) atau telat tekan `[F]` saat gigitan (ikan lepas) | -2,5 dB | 0 |
| `ui` | `sfx_ui.wav` | buka/tutup tas & toko, pilih, pasang umpan | +11,7 dB | 0 |
| `coin` | `sfx_coin.wav` | beli, jual, buka area | +13,2 dB | 0 |
| `step` | `sfx_walk.wav` | langkah kaki (`FootstepMonitor`, ngikut frame tapakan sprite) | -4,0 dB | 0,06 s |
| `vo_shop_hello` | `shop_welcome.wav` | dialog toko kembali ke default (anti-spam) | +1,9 dB | 0,05 s |
| `vo_shop_buy` | `shop_buy.wav` | dialog saat beli berhasil | +7,2 dB | 0,16 s |
| `vo_shop_sell` | `shop_sell.wav` | dialog saat jual berhasil | +6,6 dB | 0,11 s |
| `vo_shop_bye` | `shop_comeback.wav` | toko ditutup (`ShopUI.close`, VO toko yang masih jalan dipotong dulu) | +0,3 dB | 0,02 s |
| `bgm_minigame` | `bgm_fishing_memento.ogg` | BGM overlay selama minigame (`MinigameUI.open` → `_end`/`force_close`) | -2,0 dB | loop |
| `bgm_world` | `bgm_world.ogg` | BGM utama world **dan toko** — OGG 125,44 dtk, loop penuh, jalan terus (tidak restart saat buka/tutup toko) | -2,0 dB | loop |
| `bgm_shop` | `bgm_shop.ogg` | opsional: overlay BGM khusus toko kalau file ditambahkan (sekarang no-op = toko tetap lagu world) | 0 dB | loop |

- **Volume BGM:** `_world` main di `BGM_BASE_DB + gain_db` = **-10 dB** (base -8, `bgm_world` -2 karena peak file ±0 dBFS); overlay minigame fade-in ke -8 + (-2) = **-10 dB** juga, jadi world ↔ minigame seimbang. World diredam ke -20 dB saat overlay main (posisi lagu lanjut, tidak di-stop), lalu balik -10 dB saat overlay selesai.
- **Footstep / langkah kaki (Revisi 12–13):** `Scripts/Audio/FootstepMonitor.gd` (child dari autoload `SFX`) mencari pemain lewat group `player` lalu `AnimatedSprite2D`, polling tiap frame. Bunyi hanya saat animasi `walk_*` memutar frame tapakan: `walk_left`/`walk_right` frame **0 & 2**, `walk_front`/`walk_back` frame **0** (2 frame @5fps) → tempo 0,4 dtk di semua arah. Langkah pertama langsung bunyi saat mulai jalan; ganti arah tidak dobel (min gap 150 ms); idle, UI terbuka, dan animasi `fishing_*` otomatis diam. Variasi dari 1 file `sfx_walk.wav` (stereo 44,1 kHz, 0,548 dtk, 95 KB, peak -0,49 dBFS, dua transien tapakan 0,095 & 0,21 dtk = heel–toe dalam satu langkah; `start` 0,06 dtk, `gain_db` **-4,0 dB** → peak output ±-4,5 dBFS) + pitch acak **1,08–1,18** + volume -1,5..+0,5 dB lewat parameter `pitch` di `SFX.play(key, vol_db, from_position, pitch)`. **Tuning Revisi 13:** gain -13,5 → -4,0 dB (sebelumnya RMS aktif ±-33,6 dBFS, tenggelam di bawah BGM world RMS -25,3 dBFS @ -10 dB) dan pitch 0,94–1,06 → 1,08–1,18 supaya langkah lebih jelas di atas BGM. **`Player.gd`/`Player.tscn` tidak disentuh** — sinkronisasi murni dari layer audio.
- **Loop BGM world (Revisi 12):** user mengganti `bgm_world.wav` dengan **`bgm_world.ogg`** (Vorbis stereo 44,1 kHz, 125,44 dtk / 2,09 menit, 1,99 MB; peak ±0 dBFS, RMS -15,3 dBFS, senyap awal 39 ms, ekor ±0 dtk) → cukup `loop: true`; `_apply_loop` men-set `loop = true` (tanpa `loop_begin`, jadi loop penuh dari awal file, bukan lagi potong 0,05–10,57 dtk seperti versi WAV 10,71 dtk). Dengan durasi 2 menit, lagu tidak lagi terasa berulang tiap 10 dtk. BGM world **loop terus** selama game jalan (mulai di `SFX._ready()`), termasuk saat toko dibuka; yang berubah hanya saat minigame (duck) lalu pulih. Catatan: loop OGG memutar ulang dari awal file tanpa crossfade — kalau awal & ujung track tidak nyambung secara musikal, sambungan bisa terdengar tiap ±2 menit (secara data tidak ada senyap awal/ekor yang mengganggu).
- **BGM toko = BGM world (Revisi 11):** `ShopUI.open()` tetap memanggil `bgm_overlay("bgm_shop")`, tapi karena `bgm_shop.ogg` belum ada, panggilan itu no-op — lagu world lanjut mulus tanpa restart/duck. Kalau nanti mau lagu toko terpisah: taruh `bgm_shop.ogg` → otomatis jadi overlay (world duck -20 dB + fade-in lagu toko), tanpa ubah kode.
- **VO toko diganti (Revisi 11):** `shop_welcome.wav` & `shop_comeback.wav` versi bebas copyright dari user (2026-12-21) — diukur ulang: hello 0,89 dtk peak -5,87 dBFS (senyap 0,05 dtk) → gain +1,9 dB / start 0,05; bye 1,11 dtk peak -4,25 dBFS (senyap 0,02 dtk) → gain +0,3 dB / start 0,02. Semua VO kini sejajar peak ±-4 dBFS (buy +7,2, sell +6,6).
- **BGM overlay mekanisme:** `SFX.bgm_overlay(key)` → world di-duck ke -20 dB (tidak di-stop, posisi lagu lanjut) + overlay fade-in -60 → -10 dB (0,4 dtk); `SFX.clear_bgm_overlay()` → overlay fade-out 0,35 dtk lalu stop, world balik -10 dB. Dipanggil dari `MinigameUI` dan `ShopUI` (tidak menyentuh HUD/map).
- **Bite vs splash:** `splash` dulu dipakai untuk lempar & gigitan; sekarang `cast` (lempar) + `splash` (mendarat) + `bite` (gigitan) terpisah.
- **Catatan BGM minigame:** track 160,23 dtk, ekor 2 dtk terakhir fade-out → tidak loop mulus secara musikal, tapi `TIME_LIMIT` minigame 20 dtk sehingga ekor tidak pernah tercapai. Format final `bgm_fishing_memento.ogg` (2,94 MB, ±147 kbps, OGG di-stream jadi tidak di-load penuh ke RAM); versi WAV 27 MB sudah dihapus. Untuk BGM lain pakai OGG juga. **Catatan BGM world:** sudah OGG (`bgm_world.ogg`, 125,44 dtk, 1,99 MB) — untuk mengganti lagu, timpa file dengan nama sama lalu `--import` (gain/loop di `TRACKS` tetap); kalau nama/format beda, ubah `file` di `TRACKS`.
- **Tambah SFX baru:** tambah entry di `TRACKS`, taruh file di `Assets/Audios/`, jalankan `godot --headless --path . --import`, lalu `SFX.play("key")`. Untuk SFX baru, ukur peak file dan set `gain_db` supaya targetnya ±-3 dB (gameplay) / -9 dB (UI).
- **Tes audio headless:** driver audio `Dummy` (default `--headless`) tidak memproses playback sehingga saat quit muncul warning `AudioStreamPlaybackWAV` leak (tidak berbahaya). Sejak BGM world selalu diputar (Revisi 11), quit paksa (`--quit-after`/tutup jendela saat lagu jalan) bisa memunculkan `ObjectDB instances leaked` / `resources still in use` karena thread audio belum sempat melepas stream — hanya pesan saat keluar, tidak memengaruhi gameplay. `smoke.gd` sudah bersih: `SFX.stop_all()` lalu tunggu 1 frame + 0,1 dtk sebelum quit (pakai `--headless --audio-driver WASAPI`).

### Struktur yang sudah jadi (tidak perlu diubah)
- **Autoload (8):** `SignalBus`, `DataManager`, `GameManager`, `SettingsManager`, `SaveManager`, `SFX`, `GameUI`, `MenuUI` — terdaftar di `project.godot`. Urutan penting: `SettingsManager` **sebelum** `SFX` (bus `Music`/`SFX` harus sudah dibuat waktu player audio lahir), `SaveManager` setelah `GameManager` tapi sebelum `SFX`/`GameUI` (load terjadi sebelum HUD dibuat), dan `MenuUI` paling akhir (input `Esc` sampai ke dia hanya kalau `Player`/`GameUI` tidak memakainya).
- **Input:** 11 action (`move_up/down/left/right`, `interact`, `toggle_bag`, `equip_toggle`, `minigame_reel`, `cancel_fishing`, `zoom_in`, `zoom_out`, `shop_tab_buy`, `shop_tab_sell`, `shop_action`) di `project.godot` sesuai §2. `equip_toggle` (`E`) = pasang/lepas umpan saat tas terbuka; `cancel_fishing` (`Esc`) = menu jeda/tutup UI. `[X]` (batal mancing / buang item) bukan action InputMap — ditangani `MenuUI` dan `BagUI`. `[F5]`/`[F9]` sudah dihapus.
- **Zona interaksi:** taruh `Area2D` + `CollisionShape2D` (Rectangle) di map, lalu attach script `FishingZone.gd` / `ShopZone.gd` / `UnlockBooth.gd`. Set `map_id` (`map_1`/`map_2`/`map_3`) di Inspector. Player otomatis deteksi lewat `collision_layer = 2`.
- **Main scene:** `Scenes/UI/HomeScreen.tscn` — judul + info save + tombol Lanjut/Mulai Baru (pop-up pilih 3 slot)/Pengaturan/Bantuan/Keluar di atas background map auto-pan + `HomePlayback`; tombol masuk game pindah ke `Scene/Map/map_main.tscn`.
- **Uji logika:** `godot --headless --path . res://tools/smoke.tscn` → harus cetak `SMOKE PASS`.
- **Validasi map:** `godot --headless --path . res://tools/validate_map.tscn` → harus cetak `MAP VALID`.

---

## 10. Checklist Edit Map (`Scene/Map/map_main.tscn`)

Map adalah **satu scene** yang terus diedit di editor. Saat menambah kolam/objek baru, sesuaikan yang berikut:

### A. Zona mancing (WAJIB)
1. Geser/resize node `FishingZone` supaya menutup kolam baru.
2. Kolam lebih dari satu? Copy-paste node `FishingZone` — bisa banyak, Player mendeteksi otomatis.
3. **Bentuk collision = bentuk kolam.** `FishingZone.cast_point_from()` membaca `CollisionPolygon2D` / `CollisionShape2D` (Rectangle/Circle) anak zona untuk menentukan arah hadap karakter + titik lempar bobber: pemain di luar kolam → titik air terdekat (masuk `AIM_MARGIN = 22 px`), pemain sudah di dalam → menjauhi tepi terdekat. Setelah itu arahnya dicek ke tile air map (`MapMain.is_water_at`): kalau arah dari bentuk zona menghadap darat sementara sisi sebaliknya berair (pita zona memanjang di pesisir, tepi terdekat bisa di sisi darat), arah dibalik ke sisi berair dan titik lempar dicari di air sejauh `AIM_TARGET = 26 px`. Zona tanpa collision shape jatuh ke `global_position` (perilaku lama). Jadi kalau poligon kolam digeser/diubah bentuknya, arah mancing ikut benar tanpa edit kode.
4. **`map_id` di Inspector = loot table area itu** (paling penting):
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

> **Arsip.** Entri di bawah adalah log historis Revisi 1–16 dan tabel ringkasan Revisi 5–17; detail lama (mis. `save.json`, `[F5]`/`[F9]`) sengaja tidak ditulis ulang. Kondisi game sekarang ada di bagian 1–10 di atas, dan log lengkap Revisi 17–36 ada di `update_ime.md`.

### Ringkasan cepat revisi terbaru
| Revisi | Inti perubahan |
| :--- | :--- |
| **5** | Tas gaya Stardew 640×404 (15 slot, stack ikan 10 / umpan 99), tombol `Buang 1`, HUD koin berikon, minigame hold-win 5 dtk + bar waktu 20 dtk. |
| **6** | Pancingan otomatis (`active_rod()`), umpan aktif tunggal opsional (`active_bait`), `E`/equip lama dihapus, ikan minigame liar lagi tapi turun diperlambat (`FISH_DOWN_FACTOR 0.5`), koin profil diperbesar. |
| **7** | Toko ditulis ulang: 2 tab `Beli`/`Jual` + list scroll + panel detail + stepper `[-] N [+]`/`Maks`, dialog keeper reaktif (default `"welcomeeee!!"`, balik default 3,5 dtk) + hook VO, `Esc`/`F` menutup toko, `GameManager.bag_room_for()`. |
| **8** | Shortcut pakai `[...]`: `[E]` pasang/lepas umpan di tas, `[Q]` Beli / `[R]` Jual, `[↑↓]` pilih item, `[Enter]` aksi di toko; label `Kekayaan` + `GameManager.wealth()` dihapus; ikon koin & baris umpan rata kiri (x=14), angka koin font 20. |
| **9** | (dari branch map/mancing) Alur gigitan 3 tahap kembali (`CAST_IDLE → NIBBLE_WARNING → STRIKE_MINIGAME`) + minigame bar stamina 100% dengan timer 20 dtk. |
| **10** | Audio aktif: `SFX.gd` jadi tabel `TRACKS` (path, `gain_db`, `start`, `loop`) + BGM overlay duck/fade; 9 SFX (cast/splash/bite/reel/catch/catch_junk/escape/ui/coin), VO toko, BGM minigame; Can pakai `catch_junk`; `UI`/`coin`/VO dikompensasi levelnya di kode. |
| **11** | BGM world aktif (`bgm_world.wav`, loop 0,05–10,57 dtk lewat `loop_begin`/`loop_end`, volume -10 dB efektif) dipakai juga di toko (tanpa overlay); VO `shop_welcome`/`shop_comeback` diganti versi bebas copyright + gain diukur ulang (+1,9/+0,3 dB). |
| **12** | Footstep SFX lewat `FootstepMonitor` (child autoload `SFX`): ngikut frame tapakan `AnimatedSprite2D` pemain (`walk_left/right` frame 0 & 2, `walk_front/back` frame 0) → 0,4 dtk per langkah; 1 file `sfx_walk.wav` + pitch/volume acak; `SFX.play()` dapat parameter pitch. BGM world diganti user ke `bgm_world.ogg` (125 dtk, loop penuh). `Player.gd`/`Player.tscn`/logic mancing tidak disentuh. |
| **13** | Tuning audibilitas footstep: `step.gain_db` -13,5 → **-4,0 dB** (peak output ±-4,5 dBFS) dan pitch acak 0,94–1,06 → **1,08–1,18** supaya langkah terdengar di atas BGM world (-10 dB). Save/load tetap ditunda. |
| **14** | Sistem save lewat autoload baru `SaveManager` (`user://save.json`): simpan `coins`/`bag`/`active_bait`/`unlocked_maps`, autosave per frame + `[F5]`/`[F9]` + simpan saat keluar, load tervalidasi + backup `.bak` kalau rusak; `GameManager.gd`/`GameUI.gd`/logic/map/HUD tidak disentuh. |
| **15** | Menu jeda `[Esc]` + panel Pengaturan & Bantuan: autoload baru `MenuUI` (pause tree, BGM tetap jalan, isi Lanjut/Pengaturan/Bantuan/Simpan/Kembali ke Home/Keluar) dan `SettingsManager` (bus `Music`/`SFX` dibuat runtime + `user://settings.cfg` volume Musik/SFX & fullscreen; Master tidak diekspos biar tidak dobel); `SFX.gd` cuma ditambah routing bus. Map/Player/HUD/`GameManager`/logic mancing tidak disentuh. |
| **16** | Home screen sebagai main scene (`Scenes/UI/HomeScreen.tscn`): judul + Lanjut/Mulai Baru (konfirmasi)/Pengaturan/Bantuan/Keluar, background `map_main.tscn` di-instance tanpa `Player` + `HomeCamera` auto-pan; HUD disembunyikan lewat `GameUI.hud.visible`; `SaveManager.has_progress` untuk status tombol Lanjut. Map/Player/HUD/logic tidak diedit. |
| **17** | HUD dirapikan: tombol menu `≡` di kiri-atas (→ `MenuUI.open()`), pill koin pindah ke kanan-atas dan bisa diklik untuk buka/tutup tas, 2 slot equip pindah ke pinggir kanan (tengah vertikal) dan berubah dari label teks jadi kotak berborder berisi ikon pancingan/umpan aktif + badge jumlah umpan. Klik koin/slot = buka tas (diblok saat mancing/toko/minigame). Hanya `HUD.gd`, `tools/smoke.gd`, dan dokumen ini yang berubah. |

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

### Revisi 5 — 2026-12-20 (terakhir 10:37) — UI tas gaya Stardew, tampilan koin, kapasitas stack, ringkasan kekayaan/umpan & minigame lebih kalem (belum di-commit)
- **Tas (`Scripts/UI/BagUI.gd`, tulis ulang)**:
  - Panel **640×404** terbagi 2: **kiri** kartu profil 168×350 — portrait `Walk front (1).png`, nama "Pemancing", ikon koin diperbesar (34×34) + total koin, `Kekayaan: N` (koin + nilai jual semua ikan di tas, `GameManager.wealth()`), ringkasan umpan yang dimiliki (tiap jenis = 1 baris ikon + `Nama xN`, border emas + `(E)` kalau terpasang, **klik baris = pasang/lepas**), `Slot: N / 15`. Tanpa judul bagian; pancingan tidak ditampilkan di profil; **kanan** grid 5×3 = 15 slot **72×72** (ikon 44×44 nearest, border warna rarity, badge `xN`, badge `E` emas kalau terpasang) + strip detail item terpilih (nama, rarity/harga jual atau efek umpan, hint `E: pasang/lepas`) + tombol **`Buang 1`** (Can bisa dibuang).
  - Navigasi **tombol panah / WASD** saat tas terbuka (`BagUI.move_selection`, `GameUI._unhandled_input`) untuk pindah item terpilih; `B` buka/tutup, `E` pasang/lepas, `Esc` tutup.
- **HUD koin (`Scripts/UI/HUD.gd`)**: label polos `Koin: 50` diganti pill rounded (ikon `coin.png` 22×22 + angka, border emas) dengan animasi pulse saat koin berubah. `coins_label.text` sekarang hanya angkanya (`"50"`). Slot equip memakai `GameManager.item_count()` (total semua stack).
- **Kapasitas stack (`Scripts/Autoload/GameManager.gd`)**: **ikan maks 10 per slot** (`MAX_FISH_STACK = 10`), **umpan maks 99 per slot** (`MAX_STACK = 99`), pancingan 1 unit per slot. `add_item` mengisi stack yang belum penuh dulu lalu slot baru; `remove_item` memotong lintas stack; helper baru `stack_limit()`, `item_count()`; `bag_full_for()` memperhitungkan stack yang masih punya ruang. `ShopUI` tab Jual mengelompokkan per `item_id` (pakai `item_count`). **Jumlah slot tetap 15** (5×3).
- **Ikon (`Scripts/Autoload/DataManager.gd`)**: `bait_bobber` → `bobber-red.png`, `bait_worm` → `worm.png`, `rod_basic` → `rod-wood.png`, `rod_pro` → `hook.png`; `item_icon()` mendukung `RODS`; helper baru `coin_icon()`. `.import` untuk semua PNG di `Tools/` digenerate via `godot --headless --path . --import`.
- **Minigame (`Scripts/UI/MinigameUI.gd`)**:
  - Menang instan: `_hold_time` bertambah selama ikan di dalam bar hijau; di luar bar berkurang pelan (`HOLD_DECAY_RATE = 0.5`). Begitu `_hold_time >= HOLD_WIN_TIME` (**5.0 detik**) → `_end(true)`.
  - Bar progres kiri sekarang **penanda waktu keseluruhan**: `_progress` mulai 100 dan turun tetap `100 / TIME_LIMIT` per detik (`TIME_LIMIT = 20.0`); habis → `_end(false)` (ikan kabur).
  - Hint bawah 2 baris: `Tahan F / Spasi / Klik` + `X.X / 5.0 dtk`; panel jadi 150×396.
  - **Fisika dilunakkan:** `REEL_ACCEL = 420`, `GRAVITY_ACCEL = 480`, `BAR_MAX_SPEED = 220` px/s (dulu 420); ikan `40 + 110 × difficulty` px/s (dulu `60 + 180 × difficulty`), ganti target tiap `rand(0.5–1.1)/(0.5 + 0.5 × difficulty)` dtk, jarak target maks `70 + 60 × difficulty` px dari posisi ikan (tidak lompat ke ujung track).
- **Tes (`tools/smoke.gd`)**: start kit tetap; tes baru: stack 100 Worm → 2 slot (99+1), stack 12 ikan → 2 slot (10+2), `item_count`, `remove_item` habiskan semua stack, rod 1/slot; ikon koin & semua item ada; tas 15 slot, grid 5 kolom, panel di dalam layar; label koin HUD sinkron; klik slot Can → detail terisi → `Buang 1` menghapus Can; panah kanan/bawah pindah pilihan; `Esc` menutup tas; klik baris Bobber di ringkasan umpan = pasang/lepas, label `Kekayaan` sesuai `GameManager.wealth()`; baris umpan Bobber tampil; kecepatan bar hijau ≤ `BAR_MAX_SPEED` dan gerak ikan ≤ batas per 0,1 dtk; minigame: tahan 5 dtk di bar hijau langsung menang, 2,5 dtk belum menang & bar waktu turun, waktu habis saat di luar bar = kalah.
- **Dokumentasi**: `game_guide.md` §2 (panah saat tas terbuka), §4.A (layout tas, stack 10/99, Buang, HUD koin), §4.B (aturan minigame baru), §9 baris #4 (ikon), changelog revisi 5; `README.md` (kontrol, fitur, stack).

### Revisi 6 — 2026-12-20 (11:00) — Pancingan otomatis, umpan aktif tunggal, koin profil lebih besar & ikan minigame liar lagi (belum di-commit)
- **Equip otomatis (`Scripts/Autoload/GameManager.gd`)**:
  - `equipped` array, `is_equipped`, `equip_item`, `unequip_item`, `toggle_equip`, `_sync_equipped_flags` **dihapus**; entry tas sekarang cukup `{ "item_id", "quantity" }`.
  - **Pancingan otomatis:** `active_rod()` = rod yang dimiliki dengan `bar_bonus` tertinggi (`rod_basic` → `rod_pro` otomatis begitu dimiliki). `has_rod_equipped()` / `rod_bar_bonus()` sekarang memakai `active_rod()`.
  - **Umpan aktif tunggal:** `active_bait: String = ""` (boleh kosong), `equipped_bait()` mengembalikan `active_bait`, helper baru `is_bait_active(id)`, `toggle_bait(id)` (hanya `DataManager.BAITS` yang punya stok). `remove_item()` mengosongkan `active_bait` otomatis kalau stok umpan aktif habis.
  - `_ready()` tidak lagi meng-equip rod_basic manual; umpan awal tetap belum aktif.
- **Tas (`Scripts/UI/BagUI.gd`)**:
  - Ikon koin profil **34×34 → 48×48** (angka koin font 26 → 28); `Kekayaan`, divider, daftar umpan & `Slot: N / 15` digeser menyesuaikan.
  - Baris ringkasan umpan: penanda `(aktif)` + border emas, klik = `toggle_bait`. **Badge `E` di grid dihapus**, diganti titik emas `•` hanya di slot umpan aktif.
  - Detail item: **hanya umpan** yang punya tombol **`Pakai` / `Lepas`** (`_bait_btn` → `_on_bait_action`); ikan & pancingan tanpa logika equip (pancingan cuma info `Bar +N px` + "aktif otomatis"). `equip_selected()` dihapus, teks hint header jadi `Klik umpan = pakai/lepas`.
- **HUD / input / mancing**:
  - `HUD._refresh_equip()`: slot 1 = `GameManager.active_rod()` (`Nama` + `x1`), slot 2 = `active_bait` (`Nama` + `xN` atau `[ kosong ]`).
  - `GameUI._unhandled_input`: cabang `equip_toggle` dihapus (panah/WASD, `B`, `Esc` tetap). Action `equip_toggle` di `project.godot` dibiarkan tidak terpakai.
  - `FishingMachine.gd`: pesan tanpa rod jadi "Butuh pancingan — beli pancingan dulu di toko".
- **Minigame (`Scripts/UI/MinigameUI.gd`)**:
  - Ikan kembali liar seperti versi awal: `60 + 180 × difficulty` px/s, ganti target `rand(0.3–0.9) / (0.5 + difficulty)` dtk, target ke seluruh track (`8 .. TRACK_H-8`); konstanta `FISH_STEP_*` dihapus.
  - Baru `FISH_DOWN_FACTOR = 0.5`: kalau target di bawah posisi ikan, kecepatan turun dikali 0,5 supaya tidak langsung drop. Naik tetap kecepatan penuh.
  - Bar hijau tetap kalem (`REEL_ACCEL 420`, `GRAVITY_ACCEL 480`, `BAR_MAX_SPEED 220`), hold-win 5 dtk + bar waktu 20 dtk tetap.
- **Tes (`tools/smoke.gd`)**: tes equip lama diganti — `has_rod_equipped()` false tanpa rod, `toggle_bait` pasang/lepas, id non-umpan ditolak, konsumsi umpan sampai habis mengosongkan `active_bait`, `remove_item` habis juga mengosongkan, `active_rod()`/`rod_bar_bonus()` otomatis naik ke `rod_pro` lalu balik ke `rod_basic` saat rod_pro dibuang; UI: tombol `Pakai`/`Lepas` hanya muncul untuk umpan (teks berubah Pakai→Lepas→Pakai), pancingan/ikan tidak punya tombol itu; minigame: kecepatan turun = 0,5× kecepatan penuh, naik = penuh, interval target `0.3–0.9/(0.5+difficulty)` & target di dalam track.
- **Dokumentasi**: `game_guide.md` §2 (`equip_toggle` tidak dipakai), §4.A (layout Revisi 6, HUD 2 slot otomatis + umpan opsional), §4.B (fisika ikan), §7.A/§7.C (umpan aktivasi lewat tas, state `active_bait`), §8 #1 (struktur data tanpa `is_equipped`), §9; `README.md` (kontrol & fitur).

### Revisi 7 — 2026-12-20 (11:44) — Toko 2 tab (Beli/Jual) dengan list + panel detail, stepper jumlah, dialog reaktif + hook VO (belum di-commit)
- **Toko ditulis ulang (`Scripts/UI/ShopUI.gd`)**:
  - Panel 640×420: header `TOKO BLATER` + hint + pill koin `coin.png`; kiri portrait `shopkeeper.png` + nama + kotak dialog; kanan 2 tab **Beli | Jual** gaya Hogwarts Legacy + list scroll (baris 34 px: ikon 24 + nama + harga / `xN` + total) + panel detail (ikon 48, nama berwarna rarity, meta efek/rarity, `Punya/Total`).
  - **Stepper jumlah** `[-] [N] [+]` + `Maks` + `Total: N koin` + satu tombol aksi `Beli`/`Jual`. Beli: `maks = min(bag_room_for(id), coins/price)`, pancingan maks 1 dan hilang dari daftar setelah dimiliki. Jual: `maks = item_count(id)`; ikan dikelompokkan per jenis. Qty reset ke 1 saat ganti item/tab/transaksi; `maks == 0` → tombol disabled + alasan (`Koin kurang` / `Tas penuh`).
  - Hover baris = preview detail, klik = pilih; pilihan dipertahankan setelah rebuild; list kosong → placeholder (`( belum ada ikan )` / `( sudah punya semua pancingan )`). Tombol baris pakai `ButtonGroup` sendiri (`_row_group`) supaya tidak meng-unpress tab.
  - `_buy(id, qty)` / `_sell(id, qty)`; hapus `_row()` lama; tambah `_select`, `_refresh_detail`, `_max_qty`, `_on_minus/_on_plus/_on_max_qty/_on_action`.
- **Dialog keeper + VO hook**:
  - `ShopZone.gd`: default jadi satu baris — `hello_lines = ["welcomeeee!!"]`, `buy_lines = ["mantep, beli lagi ya ntar"]`, `sell_lines = ["bagus nih tangkepannya"]`; `random_line(kind)` tetap ada.
  - `ShopUI`: default saat `open()`; beli/jual berhasil → line transien; pindah tab **tidak** mengubah dialog; `_revert_timer` (`LINE_HOLD_TIME = 3.5` dtk) di `_process` → balik default; tutup toko langsung tanpa dialog perpisahan; `open()` selalu reset ke default.
  - `SFX.gd`: key baru `vo_shop_hello`, `vo_shop_buy`, `vo_shop_sell` (`Assets/Audio/vo_shop_*.wav`, silent kalau file belum ada); diputar hanya saat dialog berubah dari default (anti-spam, volume -4 dB).
- **Lain-lain**:
  - `GameManager.bag_room_for(item_id)` = sisa ruang stack + slot kosong × `stack_limit`.
  - `GameUI._unhandled_input`: `Esc` (`cancel_fishing`) menutup toko selain menutup tas; `F` tetap menutup toko lewat `Player.gd`.
  - `Player.gd`: prompt tanpa rod diperbaiki `"Butuh pancingan — beli di toko"` (sisa `B -> E` dihapus).
- **Tes (`tools/smoke.gd`)**: baris beli memuat 3 umpan + rod_pro (rod_basic dimiliki tidak dijual); detail/stepper (`+`, `-`, `Maks`, clamp, reset qty); beli 5 Bobber (koin 50→25, stok +5, dialog beli, timer aktif); pindah tab tidak ubah dialog; tab Jual kosong = placeholder; jual 1 & jual semua fish_waderes (koin 25→35→65, dialog jual); `_process(3.6)` → dialog balik `"welcomeeee!!"`; rod_pro saat koin kurang → tombol disabled + `Koin kurang`; setelah koin cukup → beli rod_pro masuk tas, otomatis rod aktif, baris hilang; `Esc` menutup toko; buka lagi = default; `F` menutup toko; `bag_room_for` umpan = 14×99.
- **Dokumentasi**: `game_guide.md` §2 (`Esc` juga menutup toko), §7 (UI Toko ditulis ulang: 2 tab, list+detail, stepper, dialog + VO), §9 audio (file VO opsional), changelog Revisi 7; `README.md` (kontrol, fitur toko, status).

### Revisi 8 — 2026-12-20 (11:59) — Shortcut `[E]` umpan di tas, seluruh shortcut pakai `[...]`, navigasi keyboard toko (`[Q]`/`[R]`/`[↑↓]`/`[Enter]`), profil tas dirapikan (belum di-commit)
- **Tas (`Scripts/UI/BagUI.gd`, `Scripts/UI/GameUI.gd`)**:
  - `E` (`equip_toggle`) aktif lagi **khusus umpan**: saat tas terbuka, `GameUI._unhandled_input` → `BagUI.toggle_selected_bait()` (pasang/lepas umpan di slot terpilih; ikan & pancingan diabaikan). Klik baris umpan & tombol `Pakai`/`Lepas` tetap ada (`_on_bait_action` memanggil helper yang sama).
  - Badge slot umpan aktif di grid: kembali huruf emas **`E`** (sebelumnya `•`). Hint header: `[B/Esc] tutup | [E] pakai umpan | [Panah] pilih`; detail umpan menampilkan `[E] pasang / lepas`.
  - **Label `Kekayaan` dihapus** dari kartu profil; `GameManager.wealth()` dihapus (tidak dipakai lagi). Daftar umpan langsung di bawah koin (mulai y=194).
  - **Koin profil:** ikon `coin.png` 48×48 di **x=14 (rata kiri dengan kotak baris umpan)**, angka koin **font 20** (dari 28) di x=70, rata vertikal tengah dengan ikon.
- **Toko (`Scripts/UI/ShopUI.gd`, `project.godot`)**:
  - Action baru di `project.godot`: `shop_tab_buy` (`Q`), `shop_tab_sell` (`R`), `shop_action` (`Enter`/`KP Enter`).
  - `ShopUI._unhandled_input`: `Q` → tab Beli, `R` → tab Jual, panah atas/bawah (`move_up`/`move_down`, juga `W`/`S`) → `_move_selection(dir)` (clamp di ujung, qty reset 1, list ikut scroll `ensure_control_visible`), `Enter` → `_on_action()` kalau tombol aksi tidak disabled.
  - Klik baris list tetap **hanya memilih** — aksi beli/jual hanya lewat tombol `Beli [Enter]`/`Jual [Enter]` atau `Enter`.
  - Teks UI pakai bracket: tab `Beli [Q]` / `Jual [R]`, tombol aksi `Beli [Enter]` / `Jual [Enter]`, hint header `[Q] Beli · [R] Jual · [↑↓] pilih · [Enter] aksi · [F/Esc] tutup`, detail hint `Klik baris / [↑↓] ganti item`.
- **Tes (`tools/smoke.gd`)**: cek profil tanpa `_wealth_label`, font koin 20, ikon koin & baris umpan sama-sama x=14; `E` di tas memasang/menlepas umpan slot terpilih, badge `E` emas muncul/hilang, `E` pada ikan/pancingan diabaikan; toko: `Q`→Beli / `R`→Jual, panah bawah/atas pindah item + clamp ujung, `Enter` membeli 5 Bobber, `Enter` saat `Koin kurang` tidak berefek.
- **Dokumentasi**: `game_guide.md` §2 (`equip_toggle` aktif lagi, action toko baru), §4.A (layout profil Revisi 8, badge `E`), §7 (shortcut toko + klik baris = pilih), §7.A/§7.C (teks aktivasi umpan via `E`), §9 (11 action input), changelog Revisi 8; `README.md` (kontrol `[E]`/`[Q]`/`[R]`/`[↑↓]`/`[Enter]`, fitur tas & toko).

### Revisi 9 — 2026-12-20 — Alur gigitan 3 tahap kembali + minigame bar stamina 100% dengan timer (belum di-commit)
- **Mancing (`Scripts/Fishing/FishingMachine.gd`)**: state machine kembali **3 tahap**. `CAST_IDLE` (tunggu acak **2.0-3.0 detik**) → `NIBBLE_WARNING` (tanda `!` + SFX splash, jendela reaksi **1.0-1.5 detik** via `NIBBLE_MIN`/`NIBBLE_MAX`, pemain harus tekan `F`) → `STRIKE_MINIGAME` (hook berhasil). Gagal menekan `F` saat tanda `!` = ikan lepas, kembali `IDLE`, **umpan tidak terpotong**. Umpan tetap dikonsumsi 1 unit saat Stage 3 mulai.
- **Minigame (`Scripts/UI/MinigameUI.gd`)**: skema lama (auto-minigame + hold-time) dihapus. Bar stamina mulai **100%** dan turun saat ikan di luar bar hijau (`PROGRESS_LOSS_BASE + PROGRESS_LOSS_DIFFICULTY × difficulty` per detik), pulih saat ikan ditahan di dalam (`PROGRESS_GAIN = 15%/detik`, maks 100%).
  - **Menang:** bar sempat turun di bawah 100% lalu **dikembalikan ke 100% dan tahan `WIN_HOLD_TIME = 1.0` detik** (`_full_hold`, syarat `_was_dropped` mencegah menang instan di awal).
  - **Kalah:** bar **0%** (ikan lepas) **atau** `TIME_LIMIT = 20` detik habis sebelum syarat menang tercapai.
  - Hint bawah menampilkan `Bar % | Waktu`.
- **Tes (`tools/smoke.gd`)**: transisi `CAST → NIBBLE → F → STRIKE` (otomatis & interaktif), umpan tidak terpotong saat Nibble, menang = kembali ke 100% + tahan 1 detik, kalah = bar habis / timer habis.
- **Dokumentasi**: `game_guide.md` §4.B (judul 3-Stage Bite + Timed Minigame, aturan menang/kalah baru), changelog Revisi 9; `README.md` (deskripsi minigame bar stamina).

### Revisi 10 — 2026-12-20 (22:28) — Audio aktif: 9 SFX + VO toko + BGM minigame, kompensasi level & offset senyap, BGM overlay duck/fade
- **`Scripts/Autoload/SFX.gd` (ditulis ulang)**:
  - `const TRACKS` = tabel key → `{file, gain_db, start, loop}` dengan path asli di `Assets/Audios/` (folder dari user, nama `sfx_*` tidak diubah). `bgm_world`/`bgm_shop` belum ada filenya (silent/no-op).
  - `play(key, vol_db := 0.0, from_position := -1.0)` → `volume_db = gain_db + vol_db`, mulai di `start` (lewati senyap awal). `has_sound(key)`, `stream_for(key)`, `last_played` (untuk tes).
  - `gain_db` diukur dari peak tiap file: `ui` +11,7 dB (-20,7 → ±-9), `coin` +13,2 dB (-19,2 → ±-6), `catch` -3 dB (0 → -3), `escape` -2,5 dB, `cast` +2,7, `splash` +1,4, `bite` +5,7, `reel` +3,3, `catch_junk` +1,6, BGM minigame -2 dB (clipping 2.733 sample), VO toko -3,9/+7,2/+6,6 dB.
  - `start` offset: `cast` 0,27 s, `reel` 0,28 s, `splash` 0,16 s, `bite` 0,04 s, VO 0,11–0,17 s (senyap awal 110–280 ms).
  - **BGM world + overlay:** `_world` (loop, -8 dB) dan `_overlay`; `bgm_overlay(key)` → world di-duck ke -20 dB (tidak di-stop supaya posisi lagu lanjut) + overlay fade-in -60 → -8 dB (0,4 dtk, tween lama di-kill); `clear_bgm_overlay()` → overlay fade-out 0,35 dtk lalu stop, world balik -8 dB. Loop penuh: `AudioStreamWAV.loop_mode = LOOP_FORWARD`, `loop_begin = 0`, `loop_end = panjang stream`; OGG/MP3 pakai `stream.loop = true`.
  - **BGM minigame pakai OGG:** `bgm_fishing_memento.wav` (27 MB) dikonversi user → `bgm_fishing_memento.ogg` (2,94 MB, 160,23 dtk); WAV + `.import` + cache `.godot/imported` dihapus, `TRACKS` menunjuk `.ogg`. Helper baru `SFX.is_looping(key)` mengecek loop lintas format (WAV `loop_mode`, Ogg/MP3 properti `loop`).
  - `stop_all()` dipanggil di `_exit_tree` (hindari playback nyangkut saat keluar).
- **Hook (hanya file kita)**:
  - `Scripts/Fishing/FishingMachine.gd`: `start_fishing` → `cast` + `splash` dijadwalkan ±0,6 dtk (guard `state == CAST_IDLE` + `_splash_serial` supaya splash lama tidak muncul setelah batal/cast ulang; tidak dijadwalkan kalau node di luar tree); `CAST_IDLE → NIBBLE_WARNING` → `bite` (sebelumnya `splash`); telat tekan `[F]` di `NIBBLE_WARNING` (ikan lepas) → `escape`.
  - `Scripts/UI/MinigameUI.gd`: `open()` → `bgm_overlay("bgm_minigame")`; `_end(true)` → `catch_junk` kalau rarity `Trash` (`trash_can`/Can) selain itu `catch`; `_end(false)` → `escape`; `_end` & `force_close` → `clear_bgm_overlay()`.
  - `Scripts/UI/ShopUI.gd`: `open()` → `bgm_overlay("bgm_shop")` (no-op karena file belum ada), `close()` → `clear_bgm_overlay()`; volume VO dipindah ke tabel gain (`-4.0` dihapus), tick pilih baris `ui` -6 dB.
  - **SFX toko tambahan:** pindah tab `[Q]`/`[R]` (juga klik tab) → `ui` (hanya kalau tab benar-benar berubah). Tutup toko → VO `vo_shop_bye` dari `shop_comeback.wav` (2,28 dtk, peak -9,2 dBFS → gain +5,2 dB, start 0,17 s) setelah `SFX.stop()` memotong `vo_shop_hello/buy/sell` yang masih jalan; `close()` jadi satu-satunya sumber suara tutup (tick `ui` -6 dB), duplikat `SFX.play("ui")` di `GameUI` cabang Esc dihapus, dan `close()` saat toko tidak visible tidak memutar apa pun. `SFX.stop(key)` = helper baru.
  - **Tidak menyentuh** `HUD.gd`, `Scene/Map/*`, `Scenes/*`, `Scripts/World/*`, `Player.gd`.
- **Tes (`tools/smoke.gd`)**: semua key ada di `TRACKS` + `has_sound` (file asli terdeteksi), `play` key tak dikenal tidak mengubah `last_played`, `bgm_overlay` tanpa file = no-op, overlay minigame aktif + `is_looping()` true + durasi > 1 dtk, `clear_bgm_overlay` mengosongkan; `start_fishing` → `cast`, gigitan → `bite`, hook → `reel`, telat tekan `F` saat gigitan → `escape` (state `IDLE`, umpan utuh, minigame tidak terbuka); toko: pindah tab `[Q]`/`[R]` → `ui`, tekan tab yang sama tidak bersuara, tutup toko (Esc & F) → `vo_shop_bye` + overlay bersih, `close()` saat sudah tertutup tidak bersuara; `_end` Can → `catch_junk`, ikan → `catch`, kalah → `escape`, overlay bersih setelah selesai. `SFX.stop_all()` sebelum quit, lalu tunggu 1 frame + 0,1 dtk supaya audio thread melepas playback (output WASAPI bersih tanpa warning leak).
- **Dokumentasi**: `game_guide.md` §4.B (SFX cast/splash/bite), §7 (VO hook + path asli), §9 (baris audio + bagian **Audio (Revisi 10)**: tabel file/gain/start, catatan duck/fade, catatan BGM 28 MB, catatan driver Dummy saat tes), changelog Revisi 10; `README.md` (audio aktif + kontrol terkait tetap).
- **Catatan map**: `validate_map.tscn` pada state repo saat ini mencetak `MAP INVALID (6 error)` karena map sedang dirombak di branch lain (`FishingZone_Map1` margin 1 px, `FishingZone_Map2/3` belum punya daratan) — bukan dari perubahan audio/UI ini; map tidak disentuh.

### Revisi 11 — 2026-12-21 (00:06) — BGM world aktif + loop range, BGM toko = BGM world, VO toko versi baru
- **`Scripts/Autoload/SFX.gd`**:
  - `bgm_world` → `Assets/Audios/bgm_world.wav` (stereo 44,1 kHz, 10,71 dtk, 1,80 MB, peak 0,0 dBFS / 4 sample clipping → `gain_db` -2,0 supaya tidak clipping). `TRACKS` dapat field opsional `loop_begin` / `loop_end` (detik): `bgm_world` loop 0,05 → 10,57 dtk untuk memotong senyap awal (52 ms) dan ekor (138 ms). `_apply_loop(stream, key)` sekarang baca field itu (clamp ke panjang file, fallback 0..panjang). Catatan: track ini punya fade-out, jadi loop belum seamless secara musikal (butuh track yang memang didesain loop).
  - Volume efektif BGM = `BGM_BASE_DB + gain_db` lewat helper `_bgm_base(key)`: world = **-10 dB** (sebelumnya `gain_db` hanya dipakai overlay & `play`, tidak untuk `_world`), overlay minigame juga -10 dB, duck world -20 dB, restore -10 dB. Helper baru `is_world_playing()` (untuk tes).
  - **BGM toko = BGM world:** tidak ada file `bgm_shop.ogg` → `ShopUI.open()` yang memanggil `bgm_overlay("bgm_shop")` tetap no-op; lagu world lanjut terus (loop di `_ready()`), tidak restart/duck saat toko dibuka. Kalau nanti `bgm_shop.ogg` ditambahkan, perilaku overlay otomatis aktif tanpa ubah kode.
  - **VO toko versi bebas copyright** (file diganti user 2026-12-21): `shop_welcome.wav` 0,89 dtk peak -5,87 dBFS senyap 0,05 dtk → `gain_db` +1,9, `start` 0,05; `shop_comeback.wav` 1,11 dtk peak -4,25 dBFS senyap 0,024 dtk → `gain_db` +0,3, `start` 0,02. Nama key & file tidak berubah.
- **Tes (`tools/smoke.gd`)**: `bgm_world` wajib `has_sound` + `is_looping`, durasi > 5 dtk, loop range terpotong (`loop_begin > 0`, `loop_end > loop_begin`), `is_world_playing()` true saat start, volume world -10 dB. `bgm_shop` tetap tidak wajib ada (no-op). Catatan: BGM world yang selalu jalan membuat quit paksa bisa mencetak `ObjectDB/resources leaked` (race thread audio, hanya saat keluar); tes tetap `SMOKE PASS` bersih karena cleanup `stop_all()` + await.
- **Dokumentasi**: `game_guide.md` §9 (tabel audio + catatan volume/loop/BGM toko/VO baru), ringkasan cepat + changelog Revisi 11; `README.md` (status + tabel audio). **Tidak menyentuh** map, HUD, World, Scenes, `Player.gd`.
- **Belum dikerjakan (disepakati nanti):** save/load — rencana final: autosave tiap mutasi + save saat keluar + manual `[F5]`/`[F9]`, posisi pemain tidak disimpan; file terdampak hanya `GameManager.gd`, `GameUI.gd`, `project.godot`, `tools/smoke.gd`, dokumentasi (map/HUD/World/Scenes tidak disentuh).

### Revisi 12 — 2026-12-21 (01:08) — Footstep SFX ngikut sprite (`FootstepMonitor`) + BGM world diganti OGG 125 dtk
- **`Scripts/Audio/FootstepMonitor.gd` (baru):** child autoload `SFX` (dibuat di `SFX._ready()`, tanpa ubah `project.godot`). Mencari pemain lewat group `player` + `AnimatedSprite2D`, polling tiap frame; bunyi hanya saat `walk_*` memutar frame tapakan: `walk_left`/`walk_right` frame **0 & 2**, `walk_front`/`walk_back` frame **0** → 0,4 dtk per langkah di semua arah; langkah pertama langsung bunyi saat mulai jalan; min gap 150 ms mencegah dobel saat ganti arah; idle, UI terbuka, dan animasi `fishing_*` otomatis diam tanpa membaca state `FishingMachine`.
- **`Scripts/Autoload/SFX.gd`:**
  - `step` → `sfx_walk.wav` (stereo 44,1 kHz, 0,548 dtk, 95 KB, peak -0,49 dBFS, 2 transien 0,095 & 0,21 dtk = heel–toe dalam satu langkah) → `gain_db` -13,5 (peak output ±-14 dBFS), `start` 0,06.
  - `play(key, vol_db, from_position, pitch := 1.0)` — parameter pitch opsional → `pitch_scale`; panggilan lama tetap kompatibel.
  - `bgm_world` → `bgm_world.ogg` (Vorbis stereo 44,1 kHz, 125,44 dtk / 2,09 menit, 1,99 MB; peak ±0 dBFS, RMS -15,3 dBFS, senyap awal 39 ms, ekor ±0) → `gain_db` -2,0 (efektif -10 dB, sama dengan Revisi 11) + `loop: true`; `loop_begin`/`loop_end` versi WAV dihapus karena OGG loop penuh.
- **`tools/smoke.gd`:** `step` dicek di `TRACKS` + `has_sound`; tes parameter pitch (1,25 lalu default balik 1,0); `_test_footsteps()` dengan sprite palsu — frame non-tapakan diam, frame tapakan memicu `step`, `walk_front` hanya frame 0, animasi `fishing_*` diam, min gap 150 ms menahan dobel; tes Player asli memastikan `_find_sprite()` menemukan `AnimatedSprite2D` lewat group. `bgm_world` OGG dicek `loop == true` (bukan loop range WAV lagi).
- **Aset user:** `sfx_walk.wav` (95 KB) dan `bgm_world.ogg` (1,99 MB, menggantikan `bgm_world.wav` 1,80 MB yang dihapus) + `.import` di `Assets/Audios/`.
- **Tidak menyentuh** `Player.gd`, `Player.tscn`, logic mancing (`FishingMachine.gd`, `MinigameUI.gd`), map, HUD, `Scripts/World`, `Scenes`, dan `project.godot`.
- **Dokumentasi:** `game_guide.md` §9 (tabel audio + catatan footstep/volume/loop) dan ringkasan cepat; `README.md` (status, tabel audio, struktur `Scripts/Audio/`).
- **Tes:** `--import` tanpa error, `godot --headless --audio-driver WASAPI --path . res://tools/smoke.tscn` → `SMOKE PASS` (2026-12-21 01:06).
- **Catatan commit:** `tools/_measure_ogg.gd`/`.tscn` (script ukur sementara) terlanjur ikut commit `a00a5fd`; sudah dihapus dari working tree, tinggal di-commit penghapusannya.

### Revisi 13 — 2026-12-21 (01:17) — Tuning audibilitas footstep (volume + pitch)
- **Masalah:** `step` di `gain_db` -13,5 menghasilkan peak output ±-14 dBFS dan RMS aktif (0,06–0,30 dtk) ±-33,6 dBFS — sekitar 8 dB di bawah RMS BGM world (-25,3 dBFS pada volume -10 dB), jadi langkah tenggelam.
- **`Scripts/Autoload/SFX.gd`:** `step.gain_db` **-13,5 → -4,0 dB** (peak output ±-4,5 dBFS, sejajar VO ±-4 dBFS; +9,5 dB dari sebelumnya). `start` tetap 0,06 dtk.
- **`Scripts/Audio/FootstepMonitor.gd`:** `PITCH_MIN`/`PITCH_MAX` **0,94–1,06 → 1,08–1,18** (±+1,3..+2,9 semitone; durasi klip 0,488 dtk jadi ±0,41–0,45 dtk, masih di dalam tempo 0,4 dtk; ekor yang terpotong sudah di bawah -45 dBFS). Jitter volume tetap -1,5..+0,5 dB, min gap 150 ms, guard idle/UI/`fishing_*` tetap.
- **`tools/smoke.gd`:** tambah assertion pitch langkah harus di dalam `PITCH_MIN..PITCH_MAX` setelah frame tapakan memicu `step`.
- **Tidak menyentuh** `Player.gd`, `Player.tscn`, logic mancing, map, HUD, `Scripts/World`, `Scenes`, `project.godot`.
- **Save/load:** tetap ditunda sesuai permintaan (belum ada perubahan).
- **Tes:** `godot --headless --audio-driver WASAPI --path . res://tools/smoke.tscn` → `SMOKE PASS` (2026-12-21 01:17).
- **Dokumentasi:** `game_guide.md` §9 (tabel `step` + catatan tuning) dan ringkasan cepat Revisi 13.

### Revisi 14 — 2026-12-21 (01:52) — Sistem save/load (autoload `SaveManager`)
- **File baru:** `Scripts/Autoload/SaveManager.gd` (+ `.uid`). Semua logika save ada di sini; tidak ada satu baris pun di `GameManager.gd`, `GameUI.gd`, `Player.gd`, `FishingMachine.gd`, `ShopUI.gd`, `BagUI.gd`, `MinigameUI.gd`, `HUD.gd`, map, `Scenes/`, `Scripts/World/`, maupun `SFX.gd` yang berubah.
- **`project.godot`:** autoload `SaveManager="*res://Scripts/Autoload/SaveManager.gd"` di antara `GameManager` dan `SFX` (load terjadi sebelum `GameUI`/HUD dibuat) + 2 input action baru: `save_manual` (`F5`), `load_manual` (`F9`).
- **Yang disimpan:** `version` (1), `coins`, `bag` (`[{item_id, quantity}]`), `active_bait`, `unlocked_maps`. **Tidak** disimpan: posisi pemain, `current_map_id`, state mancing/minigame, dialog toko.
- **Autosave:** dengar `coins_updated`/`bag_updated`/`equipped_slots_updated`/`map_unlocked` -> flag dirty -> tulis **sekali per frame** di `_process` (beli 5 Bobber = koin+tas+VO = 1 kali tulis). Flag `_loading` mencegah load/reset memicu autosave balik.
- **Startup:** `GameManager._ready()` tetap memberi start kit, lalu `SaveManager._ready()` memuat save dan menimpa state. Tanpa file = start kit + tulis save awal. File rusak / versi tak dikenal = backup ke `save.json.bak`, mulai dari start kit (tanpa crash).
- **Manual:** `[F5]` simpan + toast "Game tersimpan"; `[F9]` muat + toast "Game dimuat", ditolak dengan toast "Tutup tas/toko & selesaikan mancing dulu" saat `GameManager.fishing_active` atau `GameManager.ui_open` (bobber/state `FishingMachine` tidak nyangkut). Setelah load, `coins_updated`/`bag_updated`/`equipped_slots_updated` dipancarkan ulang supaya HUD & tas segar.
- **Keluar:** `NOTIFICATION_WM_CLOSE_REQUEST` menyimpan; `_exit_tree` menyimpan kalau masih ada perubahan yang belum ditulis.
- **Aman dari korup:** tulis ke `save.json.tmp` lalu rename. **Validasi load:** versi harus 1, koin angka ≥ 0, `bag` array dict dengan `item_id` yang dikenal `DataManager` + `quantity` > 0 dimasukkan lewat `GameManager.add_item()` (stack & 15 slot dirapikan otomatis), `active_bait` harus umpan valid yang stoknya > 0 (kalau tidak jadi `""`), `unlocked_maps` hanya key `DataManager.MAPS` dan `map_1` dipaksa true. Field asing diabaikan.
- **API siap menu Home nanti:** `save_game(manual)`, `load_game(manual)`, `has_save()`, `delete_save()`, `reset_to_new_game()`.
- **Isolasi tes:** run **headless** (atau `-- --smoke-save`) otomatis memakai `user://save_smoke_test.json` + autosave mati, jadi smoke test tidak pernah membaca/menulis save pemain asli (`save.json` di userdata tidak tersentuh).
- **`tools/smoke.gd`:** isolasi save + `reset_to_new_game()` di awal; cek keybind `save_manual`=`F5` / `load_manual`=`F9`; tes round-trip (koin/tas/umpan aktif/unlock peta), cek field runtime tidak ikut tersimpan, `[F5]` + toast, `[F9]` ditolak saat mancing/UI lalu berhasil saat senggang, autosave (koin & unlock peta), file rusak (JSON invalid / versi 99 / koin negatif / item asing / umpan tanpa stok / map asing) tidak crash + backup `.bak` + state utuh, `NOTIFICATION_WM_CLOSE_REQUEST` menyimpan state terakhir; file tes dibersihkan di akhir.
- **Tes:** `godot --headless --audio-driver WASAPI --path . res://tools/smoke.tscn` -> `SMOKE PASS` (2026-12-21 01:52); `--import` bersih; folder userdata tidak berisi `save.json`/file tes setelah run (isolasi terbukti).
- **Dokumentasi:** `game_guide.md` §2 (2 action baru), §7.C (bullet save) + §7.D (tabel sistem save), §9 "Struktur yang sudah jadi" (autoload & 13 input action), ringkasan cepat Revisi 14; `README.md` (kontrol, ekonomi, autoload, status).

### Revisi 15 — 2026-12-21 (03:00) — Menu jeda `[Esc]` + Pengaturan & Bantuan
- **File baru:** `Scripts/Autoload/SettingsManager.gd`, `Scripts/UI/MenuUI.gd` (+ masing-masing `.uid`).
- **`project.godot`:** autoload `SettingsManager` di antara `GameManager` dan `SaveManager` (bus `Music`/`SFX` harus sudah ada sebelum `SFX` membuat player-nya), `MenuUI` paling akhir setelah `GameUI`. **Tidak ada input action baru** — `cancel_fishing` (`Esc`) dipakai ulang.
- **`Scripts/Autoload/SFX.gd` (edit kecil, tidak ada perubahan tabel/volume):** konstanta `BUS_SFX`/`BUS_MUSIC`, one-shot/VO/langkah → bus `SFX`, BGM → bus `Music`, helper `bus_of(key)`; `process_mode = PROCESS_MODE_ALWAYS` di `_ready()` supaya BGM tidak mati saat tree di-pause.
- **`MenuUI`:** CanvasLayer layer 10, `PROCESS_MODE_ALWAYS`. `[Esc]` saat senggang → `get_tree().paused = true` + panel `Lanjut` · `Pengaturan` · `Bantuan` · `Simpan [F5]` · `Kembali ke Home` · `Keluar Game`. Guard: `GameManager.fishing_active`, `GameManager.ui_open`, `GameUI.bag/shop/minigame.visible` → input **tidak** ditandai handled supaya handler lama tetap jalan (mancing batal, tas/toko tutup, minigame tidak bisa membuka menu). Di sub-panel, `[Esc]`/`Kembali` balik ke panel jeda.
- **Pengaturan:** slider Musik/SFX (0–100) + toggle layar penuh, apply langsung lewat `SettingsManager` dan langsung tersimpan. **Master sengaja dihapus dari UI** karena kalau Master + Musik/SFX dua-duanya diturunkan volumenya jadi dobel. **Bantuan:** konstanta `HELP_LINES` (kontrol `[WASD]` `[F]` `[B]` `[E]` `[Q]`/`[R]` `[Enter]` `[F5]`/`[F9]` `[Esc]` + 4 langkah mancing/minigame).
- **`SettingsManager`:** membuat bus `Music` + `SFX` saat runtime (idempotent, send ke `Master`, tidak perlu file bus layout), baca/tulis `user://settings.cfg` (`[audio] music/sfx` 0..1 + `[display] fullscreen`, default **Musik 85% / SFX 90%** + windowed, Master selalu 0 dB), volume 0 = mute bus, `linear_to_db` dengan batas bawah 0,001 biar tidak `-inf`, load memvalidasi tipe & clamp nilai aneh + mengabaikan field `master` lama, `reset_defaults()`, `delete_settings_file()`; fullscreen tidak diterapkan di headless.
- **`Simpan`** → `SaveManager.save_game(true)` + status "Game tersimpan"; **`Keluar Game`** → `save_game(false)` lalu `get_tree().quit()` (`MenuUI.quit_allowed = false` dipakai tes supaya run otomatis tidak ikut keluar).
- **`tools/smoke.gd`:** path cfg tes, 3 bus ada, routing `bus_of` (SFX/BGM/key tak dikenal), volume → dB bus + mute di 0 + clamp 0..1, `set_volume("Master")` diabaikan + `settings.cfg` tidak menyimpan master, `load_settings` dari cfg buatan (field master lama + tipe salah), fullscreen tidak mengubah window di headless, `reset_defaults`, `[Esc]` diblok saat mancing/`ui_open`/bag/minigame, buka-tutup + `paused`, **BGM world tetap jalan saat pause**, isi tombol + teks bantuan, sinkron slider & perubahan volume lewat slider, toggle fullscreen, `[Esc]` balik dari sub-panel, tombol Simpan menulis koin terbaru, `quit_game` menyimpan tanpa quit, layout panel tiap view muat di layar, cleanup cfg + save tes.
- **Tes:** `godot --headless --audio-driver WASAPI --path . res://tools/smoke.tscn` → `SMOKE PASS` (2026-12-21 03:00); `--import` bersih; boot normal tanpa error; userdata tidak dapat file tes tambahan.
- **Dokumentasi:** `game_guide.md` §2 (`Esc` → menu saat senggang), §7.E (tabel menu/pengaturan/bantuan), §9 daftar autoload, ringkasan cepat Revisi 15; `README.md` (kontrol, menu & pengaturan, autoload, struktur, status, audio bus).

### Revisi 16 — 2026-12-21 (03:14) — Home screen + background auto-pan
- **File baru:** `Scenes/UI/HomeScreen.tscn`, `Scripts/UI/HomeScreen.gd`, `Scripts/UI/HomeCamera.gd` (+ `.uid`). Tidak ada file map, `Scripts/World/*`, `Player.gd/.tscn`, `HUD.gd`, `GameUI.gd`, `GameManager.gd`, maupun logic mancing/toko/tas yang berubah.
- **`project.godot`:** `run/main_scene` → `res://Scenes/UI/HomeScreen.tscn` (boot sekarang lewat Home, bukan langsung map). Tidak ada autoload/input baru.
- **Isi Home:** judul `MANCING MANIA` + subjudul, info save (`Progress tersimpan: N koin · N item` / `Belum ada progress`), tombol **Lanjut · Mulai Baru · Pengaturan · Bantuan · Keluar**. `Lanjut` nonaktif kalau belum ada progress; `Mulai Baru` pakai `ConfirmationDialog` lalu `delete_save()` + `reset_to_new_game()` + `save_game(false)`; `Keluar` menyimpan dulu.
- **Background hidup:** `map_main.tscn` di-`instantiate()` apa adanya, lalu node `Player` **dibuang sebelum masuk tree** (tidak ada `_ready`/grup/input/fisika pemain di Home). `HomeCamera` (Camera2D) membaca `MapMain.get_world_rect()` via grup `map_bounds` lalu pan diagonal ping-pong: `ZOOM_LEVEL` 2.0, `TRAVEL_SECONDS` 32 dtk sekali jalan, `MARGIN` 56 px; `clamp_inside()` menahan tampilan di dalam map (kalau map lebih kecil dari layar, kamera ditaruh di tengah). `sample_position(t)` fungsi murni supaya bisa dites tanpa frame.
- **HUD:** `GameUI.hud.visible = false` selama Home, dipulihkan di `_exit_tree()` → HUD/`GameUI` dipakai ulang saat masuk map tanpa edit `HUD.gd`.
- **`MenuUI`:** tambah `home_mode` (di Home `[Esc]` tidak membuka menu jeda, tapi tetap menutup panel Pengaturan/Bantuan), `change_scene_allowed` untuk tes, tombol **`Kembali ke Home`** di menu jeda (`go_home()`: simpan → tutup menu + unpause → ganti scene).
- **`SaveManager`:** tambah `has_progress` (true kalau save sudah ada saat boot / `mark_started()` / save-load setelah boot; `delete_save()` mengembalikannya ke false) supaya tombol `Lanjut` tahu kapan harus aktif dan save awal otomatis tidak dihitung progress. Tidak ada perubahan format save.
- **Pembersihan volume:** slider **Master dihapus** dari Pengaturan (hanya Musik & SFX). `SettingsManager` selalu menahan Master di 0 dB dan tidak menulis `master` ke cfg (field lama diabaikan) — memperbaiki volume yang turun dobel.
- **`tools/smoke.gd`:** tes `HomeCamera` (pan cukup jauh, semua `sample_position` di dalam bounds, ping-pong balik ke titik awal, `clamp_inside` menahan di map), tes Home tanpa background (HUD tersembunyi, 5 tombol, `Lanjut` nonaktif tanpa progress & aktif setelah save, `[Esc]` Home tidak membuka menu jeda, Pengaturan/Bantuan Home + `[Esc]` menutup tanpa pause, `Mulai Baru` tidak reset sebelum konfirmasi & reset setelahnya, `Lanjut` tidak reset state, `Keluar` menyimpan, HUD & `home_mode` pulih), tes Home dengan background (map terpasang, `Player` benar-benar tidak ada, kamera dapat bounds dan mulai di dalamnya), tes menu `Kembali ke Home` + `go_home` menyimpan/menutup tanpa ganti scene.
- **Tes:** `godot --headless --audio-driver WASAPI --path . res://tools/smoke.tscn` → `SMOKE PASS` (2026-12-21 03:14); `--import` bersih; boot normal (main scene Home) tanpa error.
- **Dokumentasi:** `game_guide.md` §2 (`[Esc]` di Home), §7.E (isi menu + Kembali ke Home, volume Musik/SFX), §7.F (tabel Home/background/kamera), §9 daftar autoload, ringkasan cepat + detail Revisi 15/16; `README.md` (kontrol, menu home, struktur, status, audio bus).
