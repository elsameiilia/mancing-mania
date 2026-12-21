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

## Lanjutan Revisi 17 — 2026-12-21 (13:56) — Pulihkan Home setelah `git pull`, aktor Home patuh collision map & animasi 4 arah

- **Kenapa Home "ilang" setelah pull:** commit teammate (`cb8bb7a`) menimpa `project.godot`, mengembalikan `run/main_scene` ke `res://Scene/Map/map_main.tscn`, menghapus autoload `SettingsManager`, `SaveManager`, `MenuUI`, dan menghapus input action `save_manual` / `load_manual`. Semua dipulihkan (main scene kembali ke `res://Scenes/UI/HomeScreen.tscn`; autoload & 16 input action lengkap; `config/features` kembali `4.7`). File Home sendiri tidak hilang.
- **Adaptasi map baru (`172d03c`):** layout & collision map berubah (pohon/pagar/bangunan toko `ShopBuilding/Blocker`). Rute aktor di `HomePlayback.gd` disesuaikan agar selalu di darat dan tidak menembus collision:
  - Walker lewat prelude dari spawn `(142,55)` → koridor `(152,56)` → `(152,248)` → `(328,248)` → `(328,168)`, lalu berputar lewat depan toko, kolam kiri, jembatan `(136,328)`, dan kolam kanan-bawah.
  - Fisher dipindah ke bibir **timur** kolam kiri `(552,184)` dan kolam kanan-bawah `(1080,440)`, menghadap kiri (mancing ke kolam).
  - Idler mondar-mandir di depan toko `(216,168)` ↔ `(200,168)`.
- **`HomeActor.gd`:** mendukung arah mancing 4 arah (kiri/kanan/depan/belakang) mengikuti sprite baru `Player.tscn`; animasi diam memakai `idle_*` (fallback `walk_*`); pelampung mengikuti arah hadap.
- **Kamera:** `HomeCamera.gd` tetap tidak diubah (user memilih "Biarkan seperti sekarang").
- **Tes (`tools/smoke.gd`):** helper `_home_pos_blocked()` mengecek air + collision tile semua `TileMapLayer` + bentuk `StaticBody2D`; semua titik & segmen jalur walker/idler diverifikasi bebas collision; simulasi playback 90 dtk juga memastikan posisi aktor tiap tick tidak pernah kena air/pohon/bangunan (selain cek state/SFX/UI/kamera yang sudah ada).
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, boot normal 0 error. Perubahan `*.import` hasil churn versi editor (4.8 → 4.7.2) di-restore agar working tree bersih. Kalau Home belum muncul di editor, lakukan **Reload Current Project** (atau tutup-buka project) supaya `project.godot` terbaca ulang.
