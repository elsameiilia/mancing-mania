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

- **Mulai baru:** 50 koin + 10 Bobber di tas, `rod_basic` langsung terpasang. Umpan dipasang sendiri lewat tas (`B` → pilih umpan → `E`).
- **Harga umpan:** Bobber 5, Seaweed 12, Worm 20 koin (1 umpan = 1 lemparan). Efeknya menurunkan peluang Can dan menaikkan peluang Rare/Super Rare.
- **Peluang Map 1 tanpa umpan:** Can ~39%, Common ~36%, Uncommon ~14%, Rare ~7%, Super Rare ~3.6%, Legendary ~0.0007%. Pakai Worm: Can turun ke ~4.5%.
- **Belum ada save/load** — semua state (koin, tas, equip, unlock peta) hanya di memori, jadi tiap game dijalankan ulang kembali ke start kit.

## Kontrol

| Aksi | Tombol | Fungsi |
| :--- | :--- | :--- |
| Bergerak | `W` `A` `S` `D` / Arrow Keys | Pergerakan 4 arah (nonaktif saat memancing atau UI terbuka) |
| Interaksi | `F` | Lempar pancingan (di zona mancing), buka toko/loket (minigame muncul otomatis setelah lempar) |
| Batal Mancing | `Esc` | Batalkan lemparan / menunggu / minigame (umpan hanya terpakai saat minigame mulai) |
| Buka Tas | `B` | Buka/tutup UI tas 15 slot (diblok saat memancing) |
| Equip Item | `E` | Equip/unequip item terpilih (hanya saat tas terbuka) |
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
| `GameManager` | State global game (koin, tas, equip, unlock map) |
| `SFX` | Audio manager (otomatis load `Assets/Audio/`) |
| `GameUI` | UI layer overlay |

## Status

Fitur inti sudah jalan: gerakan, 3 area mancing + loket unlock, lempar pancing lalu minigame muncul otomatis (2-3 detik, bisa dibatalkan `Esc`), minigame, tas 15 slot, equip 2 slot, toko (tab Beli/Jual + dialog), ekonomi koin + start kit (50 koin, 10 Bobber), dan unlock area berbayar. Belum ada: file audio (game masih silent), font pixel custom, save/load, dan penyempurnaan HUD/art final.

Lihat `game_guide.md` untuk spesifikasi lengkap.

## License

Belum ditentukan.
