# Update Log — Mancing Mania

Catatan perubahan terbaru (pelengkap `game_guide.md`). Format: `Revisi N — tanggal (jam) — ringkasan`.

## Lanjutan Revisi 16 — 2026-12-21 — Home UI pindah ke scene + theme, master volume dihapus

- **UI Home jadi scene + theme resource:** `Scenes/UI/HomeScreen.tscn` sekarang berisi seluruh node UI (`UI/Root/TitleBox/...`, `UI/Root/MenuArea/MenuPanel/Margin/Content/*`, `ConfirmDialog`) dengan `unique_name_in_owner`; `Assets/UI/ui_theme.tres` menyimpan style `Button`, `PrimaryButton`, `PanelContainer`, `HomeTitle` (font 54), `HomeSubtitle`, `Caption` (12), `Hint` (11). Theme dipasang di `UI/Root` saja (tidak global). `Scripts/UI/HomeScreen.gd` tinggal logic + background; tampilan sama seperti sebelumnya. Posisi/ukuran/teks UI bisa diubah langsung di editor.
- **Master volume dihapus:** `SettingsManager` hanya mengatur bus `Music` + `SFX` (default 85% / 90%); Master selalu 0 dB & tidak di-mute. `MenuUI` hanya punya 2 slider (Musik, SFX). Key `master` lama di `settings.cfg` diabaikan dan dibuang saat simpan.
- **Tes:** `tools/smoke.gd` menambah cek struktur Home UI + theme (variasi, ukuran font, tombol 360×42, panel min 420, `PrimaryButton`, `Caption`, `HomeTitle`).

## Revisi 17 — 2026-12-21 (13:25) — Diorama kolam di Home (aktor dekorasi jalan & mancing)

- **File baru:** `Scripts/UI/HomeActor.gd`, `Scripts/UI/HomePlayback.gd` (+ `.uid`). Tidak ada perubahan di map, `Player.gd/.tscn`, sprite sheet/`SpriteFrames`, `Scripts/Player/*`, `Scripts/World/*`, `Scripts/Fishing/*`, `GameManager.gd`, `SaveManager.gd`, `GameUI.gd`, `HUD.gd`, `MenuUI.gd`, `SFX.gd`, maupun `HomeCamera.gd`.
- **Aktor dekorasi:** sprite diambil dari clone `Player.tscn` (hanya `AnimatedSprite2D` + `SpriteFrames` asli). Script `Player`, `FishingMachine`, `Camera2D`, `InteractArea`, dan collision dibuang **sebelum** masuk tree; aktor bukan `CharacterBody2D`, tidak masuk grup `"player"`, tanpa tint (`modulate` putih), dan tidak menyentuh input/state game.
- **Isi diorama (4 aktor):**
  - **Walker** — keliling: spawn `(142,55)` → depan toko `(248,168)` (diam 2,5 dtk) → bibir barat kolam kiri `(328,184)` (mancing 1 lemparan) → lewat `(136,184)` → `(136,328)` → `(728,328)` → bibir barat kolam kanan-bawah `(728,440)` (mancing 1 lemparan) → balik lewat jalur yang sama → ulang.
  - **Fisher 1** — diam mancing di bibir barat kolam kiri `(328,216)`, menghadap kanan (loop terus).
  - **Fisher 2** — diam mancing di bibir barat kolam kanan-bawah `(728,392)`, menghadap kanan (loop terus).
  - **Idler** — mondar-mandir kecil di depan toko antara `(216,152)` dan `(200,152)`, jeda acak 2,5–5 dtk.
- **Animasi & mancing:** `walk_front/back/left/right` + `fishing_left/right` asli. Saat mancing aktor menggambar sendiri garis pancing + pelampung + tanda `"!"` (gaya sama dengan `FishingMachine._draw`): cast → tunggu 2–3 dtk → `"!"` 1–1,5 dtk → ikan lepas → jeda 0,9–1,4 dtk → ulang. **Senyap**: tanpa SFX (langkah kaki juga tidak bunyi karena bukan grup `"player"`); BGM world yang sudah jalan tetap jalan.
- **Kamera & map:** `HomeCamera` tidak diubah — tetap pan diagonal ping-pong sendiri dan tidak mengikuti aktor. Semua titik & jalur aktor ada di darat; pelampung jatuh di tile air (diverifikasi `MapMain.is_water_at`).
- **`HomeScreen.gd`:** `_build_background()` tetap membuang `Player` asli lalu memasang `HomeCamera` + `HomePlayback.setup()`; `_exit_tree()` memanggil `_playback.stop()` sebelum memulihkan HUD/`home_mode`.
- **Tes (`tools/smoke.gd`):** cek 4 aktor & strukturnya (tanpa script Player/FishingMachine, tanpa kamera/fisika, bukan grup `"player"`, tanpa tint), semua titik/jalur di darat & pelampung di air, kamera aktif = `HomeCamera` dan tidak ikut bergerak karena aktor, simulasi playback 75 dtk (walker jalan/mampir toko/mancing di 2 kolam sampai `"!"`, 2 fisher sampai `"!"`, idler mondar-mandir, pelampung muncul) dengan `coins`, `bag`, `active_bait`, `fishing_active`, `ui_open`, `current_map_id`, `SFX.last_played` tidak berubah, tidak ada HUD/UI terbuka, `stop()` menghentikan aktor, dan aktor ikut terhapus saat Home ditutup.
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, boot normal 0 error. Titik rute/durasi gampang diatur di konstanta atas `HomePlayback.gd` / `HomeActor.gd`.
