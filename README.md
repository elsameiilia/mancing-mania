# Mancing Mania

2D top-down cozy fishing & progression RPG. Dibuat dengan **Godot 4.8** (GDScript, Forward Plus).

## Tentang Game

Game memancing santai bergaya Stardew Valley. Loop utama:

```
Lempar Pancingan (F) -> Tunggu 2-3 Detik -> Tanda ! Muncul -> Kait (F) -> Minigame ->
Simpan di Tas 15 Slot -> Jual di Toko untuk Koin -> Beli Umpan / Upgrade Alat / Buka Area Baru
```

Peta utama (`Scene/Map/map_main.tscn`) berisi 3 area mancing (Blater River, Mas Edi Blater Fishing Pond, Blater Sea), satu bangunan toko, dan loket unlock untuk area berbayar. Area berbayar dibuka lewat loket (`UnlockBooth`) di map, bukan di toko.

Game dibuka lewat **Home** (`Scenes/UI/HomeScreen.tscn`, main scene): judul + info save + tombol **Lanjut / Mulai Baru / Pengaturan / Bantuan / Keluar** di atas background peta yang bergerak pelan otomatis. `Lanjut` dan `Mulai Baru` sama-sama membuka pop-up **Pilih Slot** berisi 3 slot save (nama bisa diganti, ada waktu terakhir dimainkan, koin, total waktu main, dan tombol hapus + konfirmasi): `Lanjut` memuat slot terpilih, `Mulai Baru` menimpa slot terpilih setelah konfirmasi (slot kosong langsung mulai).

## Ekonomi & Start Kit

- **Mulai baru (slot kosong):** 50 koin + 10 Bobber di tas, `rod_basic` otomatis aktif (pancingan tidak perlu equip — rod terbaik yang dimiliki langsung dipakai). Umpan opsional: pasang lewat tas (`B` → `[E]` pada slot umpan, klik baris umpan di kiri, atau tombol `Pakai [E]`).
- **Harga umpan:** Bobber 2, Seaweed 5, Worm 10 koin (1 umpan = 1 lemparan). Efeknya menurunkan peluang Can dan menaikkan peluang Rare/Super Rare.
- **Peluang Map 1 tanpa umpan:** Can ~39%, Common ~36%, Uncommon ~14%, Rare ~7%, Super Rare ~3.6%, Legendary ~0.0007%. Pakai Worm: Can turun ke ~4.5%.
- **Save 3 slot:** tiap slot punya file sendiri, `user://save_slot_1.json` .. `save_slot_3.json`, plus `user://profile.cfg` yang mengingat slot terakhir (Windows: `%APPDATA%\Godot\app_userdata\mancing-mania\`). Yang disimpan: koin, isi tas, umpan aktif, unlock peta, nama slot, dan total waktu main; posisi pemain tidak disimpan (mulai dari spawn). Save ditulis otomatis tiap state berubah, tiap 20 detik selama bermain (supaya waktu main tidak hilang kalau game ditutup paksa), dan saat keluar. Save lama `save.json` dimigrasikan sekali ke slot 1. File rusak dicadangkan ke `<file>.bak` dan slotnya ditandai “Save rusak” (bisa ditimpa lewat `Mulai Baru`). Tidak ada tombol simpan manual — `[F5]`/`[F9]` sudah dihapus.
- **Tas 15 slot (grid 5×3):** ikan stack maks 10 per slot, umpan maks 99 per slot, pancingan 1 unit per slot. Tutup tas lewat `B`, `Esc`, tombol `×` pojok kanan-atas panel, atau klik area kosong di luar panel. HUD koin pakai ikon `coin.png`.
- **Minigame:** bar stamina mulai **100%**; ikan di dalam bar hijau memulihkan stamina (+15%/dtk), di luar bar stamina turun (`8 + 20 × difficulty` %/dtk). Menang kalau stamina sempat turun lalu kembali 100% dan ditahan **0,5 detik**; kalah kalau stamina habis atau waktu **20 detik** habis. Ikan bergerak `60 + 200 × difficulty` px/s dengan target acak tiap `rand(0.3–0.9) / (0.5 + difficulty)` detik, hanya gerak turunnya yang diperlambat (0,5×). Bar hijau tingginya 64 px + bonus pancingan (Pancingan Pro +20 px).
- **Ringkasan umpan di tas:** di bawah koin langsung ada daftar umpan yang dimiliki (ikon + nama xN; aktif = border emas + `(aktif)`) — klik baris umpan atau tekan `[E]` pada slot umpan untuk pasang/lepas. Hanya umpan yang punya logika pasang/lepas; ikan & pancingan tidak.
- **Toko (2 tab gaya Hogwarts Legacy):** tab **Beli `[Q]`** (umpan + pancingan) dan **Jual `[R]`** (ikan di tas). Tiap tab punya list scroll + panel detail di kanan; hover baris = preview, `[↑↓]` pilih baris, atur jumlah dengan stepper `[-] N [+]` + tombol `Maks`, lalu `[Enter]` / tombol `Beli`-`Jual` (klik baris hanya memilih). Koin kurang/tas penuh → tombol nonaktif. Dialog keeper default `"welcomeeee!!"`, berubah saat beli/jual lalu balik default setelah 3,5 detik; pindah tab tidak mengubah dialog. Tutup toko lewat `F`, `Esc`, tombol `×` pojok kanan-atas panel, atau klik area kosong di luar panel.

## Kontrol

| Aksi | Tombol | Fungsi |
| :--- | :--- | :--- |
| Bergerak | `W` `A` `S` `D` / Arrow Keys | Pergerakan 4 arah (nonaktif saat memancing atau UI terbuka) |
| Interaksi | `F` | Lempar pancingan (di zona mancing), buka toko/loket; saat toko terbuka = tutup toko. Setelah lempar: tunggu 2–3 detik, tanda `!` muncul, lalu tekan `F` dalam 1,0–1,5 detik untuk mengait ikan dan memulai minigame |
| Batalkan Mancing | `X` | Batalkan lemparan / menunggu / minigame (umpan hanya terpakai saat minigame mulai) dengan SFX `escape`; saat tas terbuka, `X` = buang 1 item |
| Menu Jeda / Tutup UI | `Esc` | Saat mancing atau minigame = buka menu jeda; saat tas/toko terbuka = tutup UI; saat senggang = buka/tutup menu jeda; di Home = tutup panel Pengaturan/Bantuan atau pop-up slot. Isi menu: Lanjut, Pengaturan, Bantuan, Kembali ke Home, Keluar Game (save otomatis) |
| Buka Tas | `B` | Buka/tutup UI tas: profil (portrait, koin, daftar umpan, slot) di kiri + grid 5×3 15 slot + detail item di kanan (diblok saat memancing). Tas juga ditutup lewat tombol `×` di pojok kanan-atas panel, `Esc`, atau klik area kosong di luar panel |
| Pilih Item | Panah / `WASD` / Klik | Pindah pilihan slot di tas saat tas terbuka |
| Pilih Pancingan / Umpan | Klik slot equip di kanan HUD | Buka **roda equip** (`EquipWheelUI`): menu lingkaran berisi semua pancingan (slot atas) atau semua umpan (slot bawah) — tidak pernah campur. Klik segmen = pakai item itu (umpan = pasang/lepas, pancingan = pilihan manual; klik lagi pancingan yang dipakai = balik ke otomatis). Segmen yang belum dimiliki **redup + ikon gembok**; klik segmen itu tidak menutup roda, tapi menampilkan **harga + cara mendapatkannya** di panel bawah. Tutup: klik area luar roda, `Esc`, atau `B` |
| Pakai/Lepas Umpan | `[E]` / klik baris umpan / tombol `Pakai [E]`-`Lepas [E]` | Hanya umpan yang punya logika pasang/lepas (boleh kosong); pancingan default otomatis (rod terbaik) dan bisa dipilih manual lewat roda equip HUD |
| Tab Toko | `[Q]` Beli / `[R]` Jual | Pindah tab Beli/Jual saat toko terbuka |
| Pilih Item Toko | `[↑↓]` / `W` `S` / hover-klik | Pindah baris terpilih di list toko (list ikut scroll) |
| Aksi Toko | `[Enter]` / tombol `Beli`-`Jual` | Beli/Jual sesuai jumlah stepper `[-] N [+]` + `Maks` |
| Buang Item | `X` / klik `Buang 1 [X]` | Hapus 1 unit item terpilih di strip detail tas (mis. Can yang harga jualnya 0) |
| Tarik Kail | `F` / `Space` / Klik Kiri | Tahan bar hijau saat minigame memancing |
| Zoom Kamera | Scroll / `-` `=` | Zoom out/in kamera (default 2x, rentang 1.5x-3x) |

## Menu Home

- Game start di **Home** (`Scenes/UI/HomeScreen.tscn`): judul + baris info save + tombol **Lanjut**, **Mulai Baru**, **Pengaturan**, **Bantuan**, **Keluar**.
- **Info save** menampilkan slot terakhir yang dipakai (`Nama slot · N koin · terakhir dd-mm-yyyy hh:mm`), atau `Belum ada save — pilih Mulai Baru`.
- **Pop-up Pilih Slot:** `Lanjut` dan `Mulai Baru` membuka pop-up berisi 3 baris slot. Tiap baris: nomor, ikon pancing, nama slot, `Terakhir kali akses: dd-mm-yyyy hh:mm`, ikon koin + jumlah koin, ikon jam + total waktu main (`45 dtk` / `15 mnt` / `1 jam 30 mnt`), dan tombol hapus 26×26 di pojok kanan atas yang hanya muncul kalau file slot ada. Nama slot bisa diganti lewat klik nama atau `[R]` (Enter/blur simpan, `[Esc]` batal, kosong = `Slot N`, maks 16 karakter). Navigasi panah/`WASD`, `[Enter]` pilih, `[Esc]` batal.
- **Lanjut** memuat slot terpilih; slot kosong/rusak tidak bisa dipilih (baris diredupkan). **Mulai Baru** membuka pop-up yang sama: slot kosong langsung mulai, slot berisi/rusak minta konfirmasi timpa dulu.
- **Hapus slot** minta konfirmasi dan hanya menghapus file slot itu (`.json`, `.bak`, `.tmp`); slot lain tidak tersentuh. **Keluar** menyimpan dulu.
- **Background hidup:** `map_main.tscn` di-instance sebagai dekorasi (node `Player` dibuang sebelum masuk tree), `HomeCamera` menyusuri peta bolak-balik otomatis (zoom 2×, pelan), plus aktor dekorasi (`HomePlayback`) yang berjalan dan memancing di tepi kolam. Map, player, dan logic tidak diubah.
- **Pengaturan/Bantuan** dari Home memakai panel yang sama dengan menu jeda; `[Esc]` menutup panel (tidak membuka menu jeda). HUD disembunyikan selama di Home dan dipulihkan saat masuk peta.
- Menu jeda punya tombol **Kembali ke Home** (menyimpan dulu).

## Menu Jeda & Pengaturan

- **Menu jeda (`[Esc]`)** dikelola autoload `MenuUI` (UI dibuat dari kode, tanpa menyentuh HUD/`GameUI`/map/`Player`/logic). Isinya: **Lanjut**, **Pengaturan**, **Bantuan**, **Kembali ke Home**, **Keluar Game**. Tidak ada tombol simpan manual — save berjalan otomatis dan `Kembali ke Home`/`Keluar Game` menyimpan dulu. `[Esc]` kedua (atau `Lanjut`) menutup menu dan lanjut bermain.
- **Urutan `[Esc]`:** saat tas/toko terbuka `Esc` menutupnya; saat mancing, minigame, atau senggang `Esc` membuka menu jeda (game ter-pause). Mancing dibatalkan dengan `[X]`, bukan `Esc`.
- **Pengaturan:** slider Volume **Musik** dan **SFX** (0–100, langsung terasa) + toggle layar penuh. Master sengaja tidak ditampilkan supaya volume tidak turun dua kali. Semua otomatis tersimpan di `user://settings.cfg` (default: Musik 85%, SFX 90%, windowed; Windows: `%APPDATA%\Godot\app_userdata\mancing-mania\settings.cfg`).
- **Bantuan:** 6 tab — **Dasar**, **Tas & Umpan**, **Toko**, **Tutorial Mancing**, **Loket**, **Kontrol**. Lima tab pertama berisi demo animasi langkah per langkah (pemain, kolam, tas, toko, loket), tab **Kontrol** berisi daftar tombol `[...]`.
- **Audio bus:** `Master` → `Music` (BGM) dan `SFX` (one-shot, VO toko, langkah kaki), dibuat otomatis oleh `SettingsManager` saat game mulai; slider Pengaturan mengatur bus Musik/SFX (Master tetap 0 dB).

## Cara Menjalankan

1. Install [Godot 4.8](https://godotengine.org/) (tidak perlu build, cukup binary).
2. Buka Godot -> **Import** -> pilih `project.godot` di folder ini.
3. Tekan **Run Project** (F5 di editor Godot).

### Smoke test & validasi map (headless)

```bash
godot --headless --path . res://tools/smoke.tscn
godot --headless --path . res://tools/validate_map.tscn
```

- `smoke.tscn` harus mencetak `SMOKE PASS`. Run headless otomatis memakai slot tes `user://save_smoke_test_slot_1..3.json` + `user://profile_smoke_test.cfg` + `user://settings_smoke_test.cfg` (autosave mati, window tidak disentuh) dan membersihkannya di akhir, jadi save slot asli / `profile.cfg` / `settings.cfg` milik pemain tidak pernah tersentuh.
- **Scene apa pun di `res://tools/`** (smoke, validate_map, scene screenshot sementara) juga otomatis dianggap mode tes walau dibuka dengan jendela biasa (`SaveManager._tools_scene_launched()`), dan autosave/`save_game()` menolak menulis kalau scene aktif ada di `res://tools/` sementara prefix masih prefix asli. Ini mencegah item tes nyasar ke save pemain seperti dulu (`rod_basic`/`bait_worm` bertambah sendiri).
- `validate_map.tscn` harus mencetak `MAP VALID` (cek 3 FishingZone + `map_id`, loket, toko, collision air, tepi daratan, non-overlap zona, spawn player).

## Struktur Proyek

```text
res://
  Assets/             # Sprites, tilemaps, Audios (SFX, BGM, VO toko)
  Scene/Map/          # map_main.tscn (satu peta berisi semua area)
  Scenes/
	Entities/         # Player.tscn
	UI/               # HomeScreen.tscn (main scene), GameUI.tscn (autoload)
  Scripts/
	Autoload/         # SignalBus, DataManager, GameManager, SettingsManager, SaveManager, SFX
	Audio/            # FootstepMonitor (SFX langkah, tanpa menyentuh Player)
	Fishing/          # FishingMachine (state machine memancing)
	Player/           # Player, CameraZoom
	UI/               # HUD, GameUI, BagUI, ShopUI, MinigameUI, CatchPopup, MenuUI, HomeScreen, HomeCamera, HomePlayback, PlaceholderIcon, demo tutorial (Basics/Bag/Shop/Fishing/Unlock + TutorialDemoBase)
	World/            # MapMain, FishingZone, ShopZone, UnlockBooth
  tools/              # smoke, validate_map, build_map (jangan dijalankan ulang)
```

### Autoload (Singleton)

| Autoload | Fungsi |
| :--- | :--- |
| `SignalBus` | Global event bus |
| `DataManager` | Data ikan, umpan, pancingan, peta, loot table |
| `GameManager` | State global game (koin, tas, umpan aktif, unlock map) |
| `SettingsManager` | Volume bus `Music`/`SFX` + fullscreen di `user://settings.cfg`; membuat bus `Music` & `SFX` saat runtime; Master tetap 0 dB (tidak diekspos) |
| `SaveManager` | Simpan/muat state `GameManager` ke 3 slot (`user://save_slot_1..3.json` + `user://profile.cfg`): autosave, simpan saat keluar, total waktu main, nama slot, hapus/rename slot, migrasi `save.json` lama, validasi + backup `.bak` kalau rusak; `slot_summary()` untuk pop-up slot di Home |
| `SFX` | Audio manager: `SFX.play("key")` (tabel `TRACKS`), BGM overlay `bgm_overlay()` / `clear_bgm_overlay()` — file di `Assets/Audios/`, belum ada = silent; BGM di bus `Music`, SFX/VO/langkah di bus `SFX` |
| `GameUI` | UI layer overlay |
| `MenuUI` | Menu jeda `[Esc]` (+ `Kembali ke Home`) + panel Pengaturan & Bantuan bertab dengan demo animasi (CanvasLayer, tetap jalan saat tree di-pause); `[X]` membatalkan mancing; `home_mode` mematikan buka-menu di Home |

## Status

Fitur inti sudah jalan: gerakan, 3 area mancing + loket unlock (Map 2 200 koin, Map 3 500 koin), lempar pancing (SFX `cast` → `splash` → `bite` → `reel`; karakter otomatis menghadap kolam lewat bentuk collision `FishingZone` + koreksi tile air (kalau arah bentuk zona menghadap darat, dibalik ke sisi berair) → animasi `fishing_front/back/left/right` + bobber searah) dengan alur 3 tahap (tanda `!` → tekan `F` → minigame), minigame stamina 100% + timer 20 detik, tas 15 slot, HUD 2 slot (pancingan otomatis + umpan aktif opsional), toko (2 tab Beli/Jual + list scroll + panel detail + stepper jumlah + dialog reaktif + VO), UI tas gaya Stardew (profil kiri + grid 5×3 + detail item + `Buang 1 [X]`), HUD koin berikon, ekonomi koin + start kit (50 koin, 10 Bobber; umpan Bobber 2 / Seaweed 5 / Worm 10, `rod_pro` 150), unlock area berbayar, **save 3 slot** (`save_slot_1..3.json` + `profile.cfg`, autosave + simpan saat keluar, nama slot, total waktu main, hapus slot, migrasi `save.json`; tanpa tombol simpan manual), dan **audio**: 9 SFX (`cast`, `splash`, `bite`, `reel`, `catch`, `catch_junk`, `escape`, `ui`, `coin`), langkah kaki (`step` — `sfx_walk.wav` lewat `FootstepMonitor`, ngikut frame tapakan sprite tanpa menyentuh `Player.gd`/`Player.tscn`), VO toko (`shop_welcome`/`shop_buy`/`shop_sell`/`shop_comeback`), BGM world (`bgm_world.ogg`, 125 dtk, loop penuh termasuk saat di toko) + overlay BGM minigame (`bgm_fishing_memento`), serta **menu jeda `[Esc]`** dengan panel **Pengaturan** (volume Musik/SFX + fullscreen, bus `Music`/`SFX`, tersimpan di `user://settings.cfg`; Master tidak diekspos) dan **Bantuan bertab** (Dasar, Tas & Umpan, Toko, Tutorial Mancing, Loket, Kontrol — demo animasi), dan **Home** (main scene: judul + info slot + Lanjut/Mulai Baru dengan pop-up pilih 3 slot + Pengaturan/Bantuan/Keluar, background peta auto-pan + diorama pemain, tanpa mengubah map/player/logic). Belum ada: BGM toko terpisah (opsional), font pixel custom, ikon jam/tong sampah final (masih digambar kode), dan penyempurnaan art final.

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
