# Mancing Mania

2D top-down cozy fishing & progression RPG. Dibuat dengan **Godot 4.7** (GDScript, Forward Plus).

## Tentang Game

Game memancing santai bergaya Stardew Valley. Loop utama:

```
Lempar Pancingan (F) -> Tunggu 2-3 Detik -> Minigame Memancing ->
Simpan di Tas 15 Slot -> Jual di Toko untuk Koin -> Beli Umpan / Upgrade Alat / Buka Area Baru
```

Peta utama (`Scene/Map/map_main.tscn`) berisi 3 area mancing (Blater River, Mas Edi Blater Fishing Pond, Blater Sea), satu bangunan toko, dan loket unlock untuk area berbayar. Area berbayar dibuka lewat loket (`UnlockBooth`) di map, bukan di toko.

## Ekonomi & Start Kit

- **Mulai baru:** 50 koin + 10 Bobber di tas, `rod_basic` otomatis aktif (pancingan tidak perlu equip — rod terbaik yang dimiliki langsung dipakai). Umpan opsional: pasang lewat tas (`B` → `[E]` pada slot umpan, klik baris umpan di kiri, atau tombol `Pakai`).
- **Harga umpan:** Bobber 5, Seaweed 12, Worm 20 koin (1 umpan = 1 lemparan). Efeknya menurunkan peluang Can dan menaikkan peluang Rare/Super Rare.
- **Peluang Map 1 tanpa umpan:** Can ~39%, Common ~36%, Uncommon ~14%, Rare ~7%, Super Rare ~3.6%, Legendary ~0.0007%. Pakai Worm: Can turun ke ~4.5%.
- **Save otomatis** — koin, isi tas, umpan aktif, dan unlock peta tersimpan di `user://save.json` lewat autoload `SaveManager` (Windows: `%APPDATA%\Godot\app_userdata\mancing-mania\save.json`). Autosave tiap perubahan state, plus `[F5]` simpan manual / `[F9]` muat; save juga ditulis saat game ditutup. Posisi pemain tidak disimpan (mulai dari spawn). File rusak dibackup ke `save.json.bak` lalu mulai dari start kit.
- **Tas 15 slot (grid 5×3):** ikan stack maks 10 per slot, umpan maks 99 per slot, pancingan 1 unit per slot. HUD koin pakai ikon `coin.png`.
- **Minigame:** tahan ikan di dalam bar hijau total **5 detik** untuk langsung menang; bar kiri adalah penanda waktu keseluruhan (20 detik). Ikan bergerak liar seperti versi awal, hanya kecepatan turunnya yang diperlambat (0,5×); bar hijau tetap kalem.
- **Ringkasan umpan di tas:** di bawah koin langsung ada daftar umpan yang dimiliki (ikon + nama xN; aktif = border emas + `(aktif)`) — klik baris umpan atau tekan `[E]` pada slot umpan untuk pasang/lepas. Hanya umpan yang punya logika pasang/lepas; ikan & pancingan tidak.
- **Toko (2 tab gaya Hogwarts Legacy):** tab **Beli `[Q]`** (umpan + pancingan) dan **Jual `[R]`** (ikan di tas). Tiap tab punya list scroll + panel detail di kanan; hover baris = preview, `[↑↓]` pilih baris, atur jumlah dengan stepper `[-] N [+]` + tombol `Maks`, lalu `[Enter]` / tombol `Beli`-`Jual` (klik baris hanya memilih). Koin kurang/tas penuh → tombol nonaktif. Dialog keeper default `"welcomeeee!!"`, berubah saat beli/jual lalu balik default setelah 3,5 detik; pindah tab tidak mengubah dialog.

## Kontrol

| Aksi | Tombol | Fungsi |
| :--- | :--- | :--- |
| Bergerak | `W` `A` `S` `D` / Arrow Keys | Pergerakan 4 arah (nonaktif saat memancing atau UI terbuka) |
| Interaksi | `F` | Lempar pancingan (di zona mancing), buka toko/loket (minigame muncul otomatis setelah lempar); saat toko terbuka = tutup toko |
| Batal Mancing | `Esc` | Batalkan lemparan / menunggu / minigame (umpan hanya terpakai saat minigame mulai); saat tas atau toko terbuka = tutup UI |
| Buka Tas | `B` | Buka/tutup UI tas: profil (portrait, koin, daftar umpan, slot) di kiri + grid 5×3 15 slot + detail item di kanan (diblok saat memancing) |
| Pilih Item | Panah / `WASD` / Klik | Pindah pilihan slot di tas saat tas terbuka |
| Pakai/Lepas Umpan | `[E]` / klik baris umpan / tombol `Pakai`-`Lepas` | Hanya umpan yang punya logika pasang/lepas (boleh kosong); pancingan otomatis |
| Tab Toko | `[Q]` Beli / `[R]` Jual | Pindah tab Beli/Jual saat toko terbuka |
| Pilih Item Toko | `[↑↓]` / `W` `S` / hover-klik | Pindah baris terpilih di list toko (list ikut scroll) |
| Aksi Toko | `[Enter]` / tombol `Beli`-`Jual` | Beli/Jual sesuai jumlah stepper `[-] N [+]` + `Maks` |
| Buang Item | Klik `Buang 1` | Hapus 1 unit item terpilih di strip detail tas (mis. Can yang harga jualnya 0) |
| Tarik Kail | `F` / `Space` / Klik Kiri | Tahan bar hijau saat minigame memancing |
| Zoom Kamera | Scroll / `-` `=` | Zoom out/in kamera (default 2x, rentang 1.5x-3x) |
| Simpan / Muat | `[F5]` / `[F9]` | Simpan manual / muat save (autosave tetap jalan sendiri). `[F9]` ditolak saat memancing atau tas/toko/minigame terbuka |

## Cara Menjalankan

1. Install [Godot 4.7](https://godotengine.org/) (tidak perlu build, cukup binary).
2. Buka Godot -> **Import** -> pilih `project.godot` di folder ini.
3. Tekan **F5** (Run Project).

### Smoke test & validasi map (headless)

```bash
godot --headless --path . res://tools/smoke.tscn
godot --headless --path . res://tools/validate_map.tscn
```

- `smoke.tscn` harus mencetak `SMOKE PASS`. Run headless otomatis memakai `user://save_smoke_test.json` (autosave mati) dan membersihkannya di akhir, jadi `save.json` milik pemain tidak pernah tersentuh.
- `validate_map.tscn` harus mencetak `MAP VALID` (cek 3 FishingZone + `map_id`, loket, toko, collision air, tepi daratan, non-overlap zona, spawn player).

## Struktur Proyek

```text
res://
  Assets/             # Sprites, tilemaps, Audios (SFX, BGM, VO toko)
  Scene/Map/          # map_main.tscn (satu peta berisi semua area)
  Scenes/
    Entities/         # Player.tscn
    UI/               # GameUI.tscn (autoload)
  Scripts/
    Autoload/         # SignalBus, DataManager, GameManager, SaveManager, SFX
    Audio/            # FootstepMonitor (SFX langkah, tanpa menyentuh Player)
    Fishing/          # FishingMachine (state machine memancing)
    Player/           # Player, CameraZoom
    UI/               # HUD, GameUI, BagUI, ShopUI, MinigameUI, CatchPopup
    World/            # MapMain, FishingZone, ShopZone, UnlockBooth
  tools/              # smoke, validate_map, build_map (jangan dijalankan ulang)
```

### Autoload (Singleton)

| Autoload | Fungsi |
| :--- | :--- |
| `SignalBus` | Global event bus |
| `DataManager` | Data ikan, umpan, pancingan, peta, loot table |
| `GameManager` | State global game (koin, tas, umpan aktif, unlock map) |
| `SaveManager` | Simpan/muat state `GameManager` ke `user://save.json`: autosave per frame, `[F5]`/`[F9]`, simpan saat keluar, validasi + backup `.bak` kalau rusak |
| `SFX` | Audio manager: `SFX.play("key")` (tabel `TRACKS`), BGM overlay `bgm_overlay()` / `clear_bgm_overlay()` — file di `Assets/Audios/`, belum ada = silent |
| `GameUI` | UI layer overlay |

## Status

Fitur inti sudah jalan: gerakan, 3 area mancing + loket unlock, lempar pancing (SFX `cast` → `splash` → `bite` → `reel`) lalu minigame, minigame, tas 15 slot, HUD 2 slot (pancingan otomatis + umpan aktif opsional), toko (2 tab Beli/Jual + list scroll + panel detail + stepper jumlah + dialog reaktif + VO), UI tas gaya Stardew (profil kiri + grid 5×3 + detail item + Buang 1), HUD koin berikon, ekonomi koin + start kit (50 koin, 10 Bobber), unlock area berbayar, **save/load** (autoload `SaveManager`: `user://save.json`, autosave + `[F5]`/`[F9]` + simpan saat keluar; `coins`/`bag`/`active_bait`/`unlocked_maps`, tanpa posisi pemain; `GameManager.gd`/`GameUI.gd`/logic mancing/map/HUD tidak diubah), dan **audio**: 9 SFX (`cast`, `splash`, `bite`, `reel`, `catch`, `catch_junk`, `escape`, `ui`, `coin`), langkah kaki (`step` — `sfx_walk.wav` lewat `FootstepMonitor`, ngikut frame tapakan sprite tanpa menyentuh `Player.gd`/`Player.tscn`), VO toko (`shop_welcome`/`shop_buy`/`shop_sell`/`shop_comeback`), BGM world (`bgm_world.ogg`, 125 dtk, loop penuh termasuk saat di toko) + overlay BGM minigame (`bgm_fishing_memento`). Belum ada: BGM toko terpisah (opsional), font pixel custom, menu Home/Settings/Help, dan penyempurnaan HUD/art final.

### Audio (`Assets/Audios/`)

Semua level & offset diatur di `SFX.TRACKS` (`Scripts/Autoload/SFX.gd`), jadi tidak perlu ubah kode untuk mengganti file — cukup timpa dengan nama yang sama lalu `godot --headless --path . --import`.

| Key | File | Kapan |
| :--- | :--- | :--- |
| `cast` | `sfx_fishing_rod_cast.wav` | lempar pancing |
| `splash` | `sfx_splash.wav` | bobber mendarat (±0,6 dtk setelah cast) |
| `bite` | `sfx_bite.wav` | ikan menggigit / tanda `!` |
| `reel` | `sfx_reel.wav` | hook berhasil, minigame mulai |
| `catch` | `sfx_catch.wav` | menang minigame (ikan biasa) |
| `catch_junk` | `sfx_catch_junk.wav` | menang minigame (Can/rarity Trash) |
| `escape` | `sfx_escape.wav` | kalah minigame / telat `[F]` saat gigitan (ikan lepas) |
| `ui` | `sfx_ui.wav` | buka/tutup/pilih UI, pasang umpan |
| `coin` | `sfx_coin.wav` | beli, jual, buka area |
| `step` | `sfx_walk.wav` | langkah kaki (ngikut frame tapakan sprite lewat `FootstepMonitor`; 1 file + pitch/volume acak) |
| `vo_shop_hello/buy/sell` | `shop_welcome.wav`, `shop_buy.wav`, `shop_sell.wav` | dialog toko berubah (anti-spam) |
| `vo_shop_bye` | `shop_comeback.wav` | toko ditutup (VO toko yang masih jalan dipotong) |
| `bgm_minigame` | `bgm_fishing_memento.ogg` | BGM selama minigame (loop, duck world) |
| `bgm_world` | `bgm_world.ogg` | BGM utama world + toko, loop penuh (125 dtk; jalan terus, tidak restart saat buka toko) |
| `bgm_shop` | `bgm_shop.ogg` | opsional; kalau file ada, jadi overlay BGM khusus toko (sekarang no-op) |

Lihat `game_guide.md` untuk spesifikasi lengkap.

## License

Belum ditentukan.
