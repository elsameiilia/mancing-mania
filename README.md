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
- **Belum ada save/load** — semua state (koin, tas, umpan aktif, unlock peta) hanya di memori, jadi tiap game dijalankan ulang kembali ke start kit.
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

## Cara Menjalankan

1. Install [Godot 4.7](https://godotengine.org/) (tidak perlu build, cukup binary).
2. Buka Godot -> **Import** -> pilih `project.godot` di folder ini.
3. Tekan **F5** (Run Project).

### Smoke test & validasi map (headless)

```bash
godot --headless --path . res://tools/smoke.tscn
godot --headless --path . res://tools/validate_map.tscn
```

- `smoke.tscn` harus mencetak `SMOKE PASS`.
- `validate_map.tscn` harus mencetak `MAP VALID` (cek 3 FishingZone + `map_id`, loket, toko, collision air, tepi daratan, non-overlap zona, spawn player).

## Struktur Proyek

```text
res://
  Assets/             # Sprites, tilemaps, (font/audio menyusul)
  Scene/Map/          # map_main.tscn (satu peta berisi semua area)
  Scenes/
    Entities/         # Player.tscn
    UI/               # GameUI.tscn (autoload)
  Scripts/
    Autoload/         # SignalBus, DataManager, GameManager, SFX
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
| `SFX` | Audio manager (otomatis load `Assets/Audio/`) |
| `GameUI` | UI layer overlay |

## Status

Fitur inti sudah jalan: gerakan, 3 area mancing + loket unlock, lempar pancing lalu minigame muncul otomatis (2-3 detik, bisa dibatalkan `Esc`), minigame, tas 15 slot, HUD 2 slot (pancingan otomatis + umpan aktif opsional), toko (2 tab Beli/Jual + list scroll + panel detail + stepper jumlah + dialog reaktif), UI tas gaya Stardew (profil kiri + grid 5×3 + detail item + Buang 1), HUD koin berikon, ekonomi koin + start kit (50 koin, 10 Bobber), dan unlock area berbayar. Belum ada: file audio (game masih silent), font pixel custom, save/load, dan penyempurnaan HUD/art final.

Lihat `game_guide.md` untuk spesifikasi lengkap.

## License

Belum ditentukan.
