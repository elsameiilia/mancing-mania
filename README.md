# Mancing Mania 🎣

2D top-down cozy fishing & progression RPG. Dibuat dengan **Godot 4.7** (GDScript, Forward Plus).

## Tentang Game

Game memancing santai bergaya Stardew Valley. Loop utama:

```
Lempar Pancingan (F) → Sistem Gigitan 3 Tahap → Minigame Memancing →
Simpan di Tas 15 Slot → Jual di Toko untuk Koin → Beli Umpan / Upgrade Alat / Buka Area Baru
```

## Kontrol

| Aksi | Tombol | Fungsi |
| :--- | :--- | :--- |
| Bergerak | `W` `A` `S` `D` / Arrow Keys | Pergerakan 4 arah (nonaktif saat minigame/UI terbuka) |
| Interaksi | `F` | Lempar pancingan, tarik kail saat umpan, buka toko/booth |
| Buka Tas | `B` | Buka/tutup UI tas 15 slot |
| Equip Item | `E` | Equip/unequip item terpilih (saat tas terbuka) |
| Tarik Kail | `F` / `Space` / Klik Kiri | Tahan bar hijau saat minigame memancing |
| Zoom Kamera | Scroll / `-` `+` | Zoom in/out kamera |

## Cara Menjalankan

1. Install [Godot 4.7](https://godotengine.org/) (tidak perlu build, cukup binary).
2. Buka Godot → **Import** → pilih `project.godot` di folder ini.
3. Tekan **F5** (Run Project).

### Smoke test (headless)

```bash
godot --headless --path . res://tools/smoke.tscn
```

Harus cetak `SMOKE PASS`.

## Struktur Proyek

```text
res://
├── Assets/           # Sprites, tilemaps, font, audio
├── Scene/Map/        # map_main.tscn
├── Scenes/
│   ├── Entities/     # Player.tscn
│   ├── UI/           # GameUI.tscn (autoload)
│   └── Test/         # TestScene.tscn (main scene)
├── Scripts/
│   ├── Autoload/     # SignalBus, DataManager, GameManager, SFX
│   ├── Fishing/      # FishingMachine (state machine memancing)
│   ├── Player/       # Player, CameraZoom
│   ├── UI/           # HUD, GameUI, BagUI, ShopUI, MinigameUI
│   └── World/        # FishingZone, ShopZone, UnlockBooth
└── tools/            # smoke test, build_map
```

### Autoload (Singleton)

| Autoload | Fungsi |
| :--- | :--- |
| `SignalBus` | Global event bus |
| `DataManager` | Load/save data (umpan, ikan, koin) |
| `GameManager` | State global game |
| `SFX` | Audio manager (otomatis load `Assets/Audio/`) |
| `GameUI` | UI layer overlay |

## Status

Fitur inti (gerakan, zona memancing, minigame, tas, toko, save) sudah jalan. Belum ada: file audio (game masih silent), font pixel custom, map final.

Lihat `game_guide.md` untuk spesifikasi lengkap.

## License

Belum ditentukan.
