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

## Revisi 18 — 2026-12-21 (19:48) — Tutorial mancing beranimasi di menu Bantuan

- **Panel Bantuan (`Scripts/UI/MenuUI.gd`, view `help` saja):** sekarang punya 2 tab:
  - **Tutorial Mancing** (default saat Bantuan dibuka dari Home maupun menu jeda): animasi demo + 6 langkah teks; langkah aktif menyala emas mengikuti fase animasi.
  - **Kontrol**: tabel `HELP_LINES` lama tetap ada (tidak dihapus), `help_text()` tidak berubah.
  - Tombol **Putar ulang**, `Esc`/Kembali tetap seperti sebelumnya.
- **Demo animasi in-engine (`Scripts/UI/FishingTutorialDemo.gd` + `.uid`, baru):** tanpa file video/ffmpeg. Sprite diambil dari clone `Player.tscn` (hanya `AnimatedSprite2D`; script Player/FishingMachine, kamera, collision, `InteractArea` dibuang sebelum masuk tree); kolam, garis pancing, pelampung, tanda `"!"`, bar minigame, dan ikan digambar sendiri. Fase berulang: `SIAP → LEMPAR → TUNGGU → GIGIT! → MINIGAME → DAPAT! → SIAP` (total ±10,3 dtk). **Senyap**: tidak memanggil SFX; tidak menyentuh `GameManager`/state game, input, map, HUD, atau `GameUI`. `process_mode = ALWAYS` supaya tetap jalan saat menu jeda mem-pause tree; otomatis berhenti saat panel Bantuan ditutup / pindah tab Kontrol.
- **Tes (`tools/smoke.gd`):** cek Bantuan dari pause & Home membuka tab Tutorial Mancing, jumlah langkah = fase demo, sprite Player terpasang, teks menyebut `[F]`, simulasi `advance()` melewati semua 6 fase, tidak memutar SFX, tab Kontrol tetap berisi kontrol lama, panel muat di layar, dan animasi berhenti saat Bantuan ditutup.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, sprite sheet, `Scripts/UI/HUD.gd`/HUD milik teammate, `ShopUI`/`BagUI`/`MinigameUI`/`GameUI`, `SettingsManager`, `game_guide.md`, `README.md`.
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, boot normal 0 error. (Catatan: error `validate_map` soal FishingZone/UnlockBooth berasal dari perubahan map teammate `172d03c` dan tidak disentuh.)

## Revisi 19 — 2026-12-21 (20:11) — Tutorial animasi untuk semua mekanik inti di panel Bantuan

- **Panel Bantuan (`Scripts/UI/MenuUI.gd`, view `help` saja):** sekarang punya 6 tab: **Tutorial Mancing** (default), **Dasar**, **Tas & Umpan**, **Toko**, **Loket**, dan **Kontrol** (tabel `HELP_LINES` lama tetap dipertahankan; `help_text()` tidak berubah). Tiap tab tutorial punya halaman sendiri berisi demo animasi + 6 langkah teks (langkah aktif menyala emas mengikuti fase demo) + tombol **Putar ulang**. Hanya demo tab aktif yang berjalan; pindah tab / tutup panel menghentikan demo lain, dan semua demo berhenti saat Bantuan ditutup dari pause maupun Home. Panel tetap muat lebar 560 px dan tinggi viewport. Konstanta baru `HELP_TAB_BASICS`, `HELP_TAB_BAG`, `HELP_TAB_SHOP`, `HELP_TAB_UNLOCK`; helper baru `tutorial_tabs()`, `tutorial_demo(tab)`, `tutorial_text_for(tab)`.
- **Mesin demo bersama (`Scripts/UI/TutorialDemoBase.gd` + `.uid`, baru):** `advance()` deterministik, `restart()`, `set_running()`, `active_step()`, `phase_progress()`, `phase_label()`, sprite Player dari clone `Player.tscn` (hanya `AnimatedSprite2D`; script Player, kamera, collision, `InteractArea` dibuang sebelum masuk tree), helper gambar. `process_mode = ALWAYS` supaya animasi tetap jalan saat tree di-pause; **senyap**: tanpa SFX, tanpa input, tanpa perubahan `GameManager`/state game. `FishingTutorialDemo.gd` direfaktor memakai basis ini tanpa mengubah 6 fase `SIAP → LEMPAR → TUNGGU → GIGIT! → MINIGAME → DAPAT!`.
- **Demo baru (semua in-engine, tanpa file video):**
  - **`BasicsTutorialDemo.gd`** — 6 fase: gerak `[WASD]`/panah, dekati toko/kolam/loket sampai muncul prompt `[F]`, tekan `[F]` untuk mancing/buka toko/loket, `[B]` buka tas (overlay 5×3), zoom scroll/`[=]`/`[-]`, `[Esc]` buka menu jeda.
  - **`BagTutorialDemo.gd`** — 6 fase: buka `[B]`, pilih slot panah/WASD + detail item, pasang/lepas umpan `[E]`, 1 umpan aktif + pancingan otomatis, ikan tertangkap menumpuk di slot, tombol `Buang 1` dan tutup `[B]`/`[Esc]`. Grid 5×3 dengan ikon asli.
  - **`ShopTutorialDemo.gd`** — 6 fase: dekati toko `[F]`, tab `Beli [Q]` / `Jual [R]`, pilih item, atur jumlah `[-]`/`[+]`/`Maks`, aksi `[Enter]` (contoh beli 3 Worm: koin 1.240 → 1.180), tutup `[F]`/`[Esc]`.
  - **`UnlockTutorialDemo.gd`** — 6 fase: kumpulkan koin dari jual ikan, cari loket ungu, prompt `[F]`, buka area (koin 2.240 → 240 + animasi `-2.000 koin`), kartu harga Map 2 `2.000` / Map 3 `5.000`, alur koin kurang (240) → jual ikan dulu.
- **Tes (`tools/smoke.gd`):** semua tab tutorial diuji: label langkah = fase demo, teks berisi token kunci tiap tutorial, sprite Player terpasang, `advance()` melewati semua fase, tidak memutar SFX/mengubah state, pindah tab hanya menjalankan demo aktif, tab Kontrol tetap berisi tabel lama, semua demo berhenti saat Bantuan ditutup (Home & pause), serta panel dan demo muat di viewport untuk tiap tab.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `ShopUI.gd`, `BagUI.gd`, `FishingMachine.gd`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, boot normal 0 error, preview visual tiap fase sudah dicek. Kalau nama class baru belum terbaca di editor, lakukan **Reload Current Project**; silakan review perubahan lalu commit sendiri.

## Revisi 20 - 2026-12-21 (21:44) - UI Tas gaya tutorial + bersihkan info tombol di Shop/Bag & menu jeda

- **`Scripts/UI/BagUI.gd` (redesain gaya demo tutorial):**
  - Kartu profil kiri 190×376: judul `TAS` + hitungan slot (`7 / 15`), koin ringkas (ikon 20×20 + angka font 15), sprite pemancing `Walk front (1).png` 80×80 di tengah kartu dengan bayangan pijakan, lalu 2 baris equip di bawah: `Pancingan (auto)` dan `Umpan: <nama>` / `Umpan: —` (baris umpan aktif menyala emas + background hijau gelap).
  - Grid 5×3 tetap 72 px di kanan (terpusat), slot terpilih border emas 3 px, latar slot seragam gaya tutorial; strip detail di bawah berisi ikon 48×48 + nama emas + meta (rarity/harga/stat umpan/bar), tombol `Pakai`/`Lepas` (khusus umpan) dan `Buang 1` bertumpuk di kanan.
  - Daftar baris umpan lama + badge huruf `E` di slot + hint `[E] pasang / lepas` dihapus. Navigasi panah/WASD, `E` pasang/lepas umpan, klik slot, tombol Pakai/Lepas & Buang 1, dan sinkronisasi sinyal tetap jalan.
- **`Scripts/UI/ShopUI.gd`:** hint bar atas `[Q] Beli · [R] Jual · [↑↓] pilih · [Enter] aksi · [F/Esc] tutup` dihapus; label tab jadi `Beli` / `Jual`, tombol aksi jadi `Beli` / `Jual`, dan `_detail_hint` (hint hover / `[↑↓]` / `[Enter]`) dihapus. Shortcut Q/R/panah/Enter/F/Esc tetap berfungsi.
- **`Scripts/UI/MenuUI.gd`:** tombol `Simpan [F5]`, label status simpan, dan hint `[Esc] lanjut bermain` dihapus dari panel jeda. Autosave, shortcut F5/F9, serta panel Pengaturan/Bantuan (termasuk tabel Kontrol) tidak berubah.
- **Tutorial:** `BagTutorialDemo.gd` dkk tidak diubah; layout demo Tas & Umpan sekarang jadi acuan tampilan `BagUI` asli.
- **Tes (`tools/smoke.gd`):** cek layout & isi kartu profil baru (koin 20×20 font 15, sprite di tengah, baris Pancingan/Umpan aktif, tanpa `_bait_rows`/`_slot_badges`/`_detail_hint`), cek UI Toko & Tas tidak memuat teks berkurung `[...]`, cek tab/tombol toko tanpa label tombol, cek menu jeda tanpa tombol Simpan/status/hint Esc, serta helper `_collect_ui_texts()`. Tes F5/F9 & autosave tetap jalan.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, sprite/tileset, `game_guide.md`, `README.md`. (`project.godot` yang sudah berubah lokal sebelum revisi ini dibiarkan apa adanya.)
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, preview visual BagUI & ShopUI dicek (pakai Godot 4.7.2 yang tersedia di mesin; binary 4.8 belum ditemukan).

## Revisi 21 - 2026-12-21 (22:40) - BagUI disamakan skala tutorial + label shortcut aksi & tombol buang X

- **`Scripts/UI/BagUI.gd`:**
  - Layout disamakan dengan demo tutorial pada skala 1,5x: panel `684×339`, kartu profil kiri `198×315` di `(12,12)`, grid 5×3 slot `72px` + gap `6px` di `(258,15)`, strip detail `438×69` di `(231,258)`. Palet & border memakai warna tutorial (panel `0.13/0.11/0.09`, border `0.55/0.40/0.25`, kartu `0.19/0.16/0.13`, slot kosong/isi, emas `1, 0.85, 0.4`).
  - Isi kartu kiri dipertahankan: `TAS` + hitungan slot, ikon koin `24×24` di `(15,42)` + angka font `17`, sprite pemancing 80×80 di tengah kartu dengan bayangan, serta baris `Pancingan (auto)` dan `Umpan: <nama|—>` (aktif menyala emas + latar hijau gelap).
  - Strip detail: ikon item `40×40`, nama emas font 15, meta font 12, tombol aksi `96×27` bertumpuk di kanan.
  - Tombol aksi kini memuat shortcut: `Pakai [E]` / `Lepas [E]` untuk umpan, dan `Buang 1 [X]` untuk buang. Shortcut `X` saat tas terbuka menghapus 1 item terpilih (handler `_unhandled_input` di `BagUI`, tanpa mengubah `GameUI.gd`/`project.godot`).
  - Tidak ada hint baris tombol / teks `[Esc]` di panel tas; placeholder detail tanpa pilihan hanya `Pilih slot`.
- **`Scripts/UI/MenuUI.gd`:** baris `[F5] / [F9] : simpan / muat` di tabel Kontrol bantuan juga dihapus, jadi tidak ada lagi teks menu simpan di UI menu jeda/Bantuan. Shortcut F5/F9, `SaveManager`, autosave, dan tesnya tetap berjalan.
- **Tutorial (`BagTutorialDemo.gd` dkk):** tidak diubah; tetap jadi acuan tampilan tas.
- **Tes (`tools/smoke.gd`):** assertion layout baru (grid/detail/kartu/koin 24×24 font 17), cek label tombol `Pakai [E]`/`Lepas [E]`/`Buang 1 [X]`, tes shortcut `X` membuang item, cek tidak ada teks `[...]` di UI tas selain dua tombol aksi (helper `_collect_ui_texts(node, skip)`), dan update daftar teks bantuan tanpa `[F5]`.
- **Verifikasi:** `--import` bersih, `SMOKE PASS`, preview visual BagUI baru dicek (panel lebih ramping & proporsi kanan sama dengan tutorial), boot normal tanpa script error. Perubahan ini sudah diterapkan di working copy `mancing-mania` ini; restart/reload project bila UI lama masih tampil.

## Revisi 22 - 2026-12-22 (08:16) - Toko gaya tutorial + shortcut kembali, navigasi keyboard Home, urutan tab Bantuan mulai dari Dasar

- **`Scripts/UI/ShopUI.gd` (redesain gaya demo tutorial):**
  - Panel `880×400` dengan potret keeper + nama di kiri dan box dialog keeper tetap dipertahankan (dialog default `welcomeeee!!`, balasan beli/jual, timer balik ke default, VO, dan seluruh transaksi tidak berubah).
  - Header `TOKO BLATER` + pill koin, tab `Beli [Q]` / `Jual [R]`, hint baris atas `Panah pilih · Enter aksi · [F]/[Esc] tutup`, daftar item scroll di tengah, dan panel detail kanan dengan stepper jumlah (`-`, `+`, `Maks`), total, serta tombol aksi `Beli [Enter]` / `Jual [Enter]`.
  - Layout & palet mengikuti `ShopTutorialDemo`; shortcut Q/R/panah atas-bawah/Enter/F/Esc tetap berfungsi seperti sebelumnya.
- **`Scripts/UI/HomeScreen.gd` (navigasi keyboard):**
  - Panah atas/bawah memindahkan fokus antar tombol Home (melewati tombol disabled seperti `Lanjut` saat belum ada progress, clamp di ujung), dengan SFX `ui`.
  - Enter menjalankan tombol yang sedang fokus; kalau tidak ada tombol Home yang fokus, tombol default pertama yang aktif difokuskan lalu dijalankan. Fokus awal otomatis ke tombol aktif pertama.
  - Panah kiri/kanan tidak lagi memindahkan fokus (mencegah lompatan fokus jauh); fokus dipulihkan setelah `ConfirmDialog` atau panel Pengaturan/Bantuan ditutup, dan handler tidak mengganggu input dialog/MenuUI.
- **`Scripts/UI/MenuUI.gd` (urutan tab Bantuan):**
  - Urutan tab sekarang `Dasar` → `Tas & Umpan` → `Toko` → `Tutorial Mancing` → `Loket` → `Kontrol`; `Loket` diletakkan setelah Mancing dan sebelum Kontrol.
  - Tab default saat Bantuan dibuka dari Home maupun menu jeda adalah `Dasar`, begitu juga fallback untuk id tab yang tidak dikenal.
- **Tes (`tools/smoke.gd`):** update assertion tab/tombol/hint toko (kembali ada `[Q]`/`[R]`/`[Enter]`/`[F]`/`[Esc]`, box keeper, ukuran panel), cek urutan tab Bantuan & tab pertama `Dasar` & tab terakhir `Kontrol`, cek Bantuan dari Home membuka `Dasar`, serta tes navigasi keyboard Home (fokus awal, panah atas/bawah, lewati disabled, clamp, panah kiri/kanan tidak melompat, Enter menjalankan tombol fokus/default, Esc menutup Pengaturan).
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, sprite/tileset, `game_guide.md`, `README.md`. (`project.godot` yang sudah berubah lokal dibiarkan apa adanya.)
- **Verifikasi:** `--import`/smoke Godot 4.8 bersih, `SMOKE PASS`, encoding UTF-8 (`·`) dicek, preview tidak error. Catatan: jika yang dimaksud "arrow kiri lompat jauh" adalah kamera yang loncat saat mulai bergerak di map (spawn dekat pojok map + `CameraZoom`), itu ada di file Player/CameraZoom milik teman yang belum disentuh.

## Revisi 23 - 2026-12-22 (08:28) - Home: semua panah ganti tombol + fix error Enter di Lanjut

- **`Scripts/UI/HomeScreen.gd`:**
  - Semua panah sekarang dipakai untuk ganti tombol Home: panah atas/kiri = tombol sebelumnya, panah bawah/kanan = tombol berikutnya (satu langkah, melewati tombol disabled, clamp di ujung). Jadi tombol `Lanjut`, `Mulai Baru`, `Pengaturan`, `Bantuan`, dan `Keluar` bisa dipilih bergantian pakai panah.
  - Fix `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value` saat Enter di `Lanjut`: event ditandai handled (`vp.set_input_as_handled()`) **sebelum** `owner.pressed.emit()`, karena aksi `Lanjut` memanggil `change_scene_to_file()` sehingga Home keluar dari tree dan `get_viewport()` menjadi null. Penandaan lebih awal juga mencegah aksi tombol terpanggil dua kali.
- **Tes (`tools/smoke.gd`):** update assertion panah kiri/kanan Home (pindah satu langkah + clamp di ujung), cek Enter memicu aksi tombol tepat sekali dan event sudah handled sebelum aksi dijalankan, tes Enter di `Lanjut` lewat `_input`, serta sembunyikan `ConfirmDialog` di tes `Mulai Baru` agar fokus kembali ke `Lanjut`.
- **Verifikasi:** `SMOKE PASS`; simulasi headless Home → Enter di `Lanjut` mengganti scene ke map tanpa script error.

## Revisi 24 - 2026-12-22 (08:30) - Dialog toko disamakan ke set aktif (ShopZone map), hapus set lama di ShopUI

- **`Scripts/UI/ShopUI.gd`:** fallback dialog `DEFAULT_HELLO` / `DEFAULT_BUY` / `DEFAULT_SELL` diganti dari set lama (`welcomeeee!!` / `mantep, beli lagi ya ntar` / `bagus nih tangkepannya`) menjadi set yang dipakai in-game dari node `ShopZone` di `Scene/Map/map_main.tscn`: `Selamat datang!` / `Mantap, mampir lagi mas!` / `Loh ya boleh lah wong ditawarin.`. Tidak ada lagi dua set dialog berbeda di `ShopUI.gd`.
- **`tools/smoke.gd`:** `ShopZone` tes diisi dialog aktif yang sama dengan map, assertion dialog default/beli/jual/balik-default diupdate ke set baru, plus cek konstanta fallback `ShopUI` sama dengan dialog aktif.
- **Catatan:** dialog in-game tetap diatur di node `ShopZone` pada `Scene/Map/map_main.tscn` (Inspector: `hello_lines`, `buy_lines`, `sell_lines`, `shopkeeper_name`). Default lama di `Scripts/World/ShopZone.gd` (file `Scripts/World/*` milik teman) belum diubah; di game nilainya tertimpa override map. UI toko sepenuhnya dibuat dari kode di `Scripts/UI/ShopUI.gd` (tidak ada `ShopUI.tscn`).
- **Verifikasi:** `SMOKE PASS`.

## Revisi 25 - 2026-12-22 (08:38) - Home: hilangkan "double highlight" tombol (Lanjut + tombol fokus)

- **`Assets/UI/ui_theme.tres`:** `PrimaryButton/styles/normal` (dipakai tombol `Lanjut`) sebelumnya punya border **2 px gold** yang sama dengan `Button/styles/focus`, jadi saat fokus pindah ke tombol lain (mis. `Pengaturan`) dua tombol terlihat ter-highlight bersamaan. Border normal `PrimaryButton` diubah jadi **1 px** warna muted (`0.62, 0.5, 0.32`), sehingga hanya tombol yang sedang fokus yang punya outline gold 2 px. Latar `PrimaryButton` tetap lebih terang dari tombol biasa supaya `Lanjut` tetap terlihat sebagai aksi utama.
- **`tools/smoke.gd`:** tambah assertion agar border normal `PrimaryButton` tidak sama dengan stylebox `focus` (mencegah double highlight kembali).
- **Verifikasi:** `SMOKE PASS`.
- **Catatan:** pertanyaan soal Esc saat mancing (pause tanpa 2x Esc) masih didiskusikan, belum diubah.

## Revisi 26 - 2026-12-22 (09:10) - Home: fokus balik ke tombol yang membuka panel, Esc saat mancing/minigame = jeda, batalkan mancing pindah ke [X]

- **`Scripts/UI/HomeScreen.gd` (fokus balik ke tombol pembuka):**
  - Tambah `_focus_return` yang diisi saat tombol membuka overlay: `Pengaturan` di `_on_settings()`, `Bantuan` di `_on_help()`, `Mulai Baru` di `_on_new_game_pressed()`.
  - Tambah `_restore_focus()`: mengembalikan fokus ke tombol pembuka (fallback ke tombol default aktif kalau tombol itu disabled/tidak valid). Dipanggil saat `ConfirmDialog` tertutup, saat panel `MenuUI` (Pengaturan/Bantuan) ditutup, dan saat `Mulai Baru` dibatalkan. Jadi setelah menutup Pengaturan, fokus kembali ke `Pengaturan`, bukan selalu `Lanjut`.
- **`Scripts/UI/MenuUI.gd` (Esc = jeda termasuk saat mancing, [X] = batalkan mancing):**
  - Handler Esc dipindah ke `_input()` (fallback `_unhandled_input()` tetap ada untuk tes lama), supaya Esc ditangkap sebelum `Player._unhandled_input()` yang lama membatalkan mancing.
  - `_blocked()` sekarang hanya true saat tas/toko terbuka (Esc tetap menutup tas/toko lewat `GameUI`). Saat mancing atau minigame, Esc membuka menu jeda dan mem-pause `SceneTree` (state mancing/minigame dibekukan), Esc kedua menutup menu dan melanjutkan.
  - `[X]` membatalkan mancing (termasuk saat minigame) lewat `FishingMachine.cancel_fishing()` pada player aktif, tanpa mengubah `Scripts/Player/*`/`project.godot`. Saat tas/toko terbuka `[X]` tidak dikonsumsi MenuUI, jadi `Buang 1 [X]` di tas tetap jalan.
  - `HELP_LINES` diupdate: `[X] : batalkan mancing`, `[Esc] : buka-tutup menu jeda`.
  - `go_home()` membatalkan mancing/minigame dulu sebelum pindah scene, supaya `MinigameUI` (autoload) tidak tertinggal menutupi Home.
- **`Scripts/UI/BasicsTutorialDemo.gd`:** teks langkah 6 jadi `[Esc] membuka menu jeda; [X] membatalkan mancing.`
- **Tes (`tools/smoke.gd`):** update tes menu (Esc saat mancing/minigame membuka jeda + pause, Esc kedua lanjut; Esc tetap menutup tas/toko; helper `_press_key()`), update tes zona mancing (Esc tidak membatalkan, `[X]` membatalkan tanpa memotong umpan), update tes minigame (`[X]` menutup minigame + reset state), serta cek fokus Home balik ke `Pengaturan`/`Bantuan`/`Mulai Baru` setelah overlay ditutup.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, sprite/tileset, `game_guide.md`, `README.md`. (`project.godot` & `.import` yang sudah berubah lokal dibiarkan apa adanya.)
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless), log bersih tanpa `SCRIPT ERROR`.

## Revisi 27 - 2026-12-22 (09:33) - Fokus balik ke tombol pembuka di menu jeda, hover tidak nyangkut di Home/menu, [X] batal mancing pakai SFX gagal

- **`Scripts/UI/MenuUI.gd` (fokus panel jeda):**
  - Tombol `Pengaturan`/`Bantuan` di panel jeda sekarang mengingat dirinya (`_pause_focus_return`) sebelum membuka sub-panel. Saat sub-panel ditutup (`Kembali`/`[Esc]`), fokus kembali ke tombol yang membuka (bukan selalu `Lanjut`). `open_settings`/`open_help` yang dipanggil langsung juga mengingat tombol yang sedang fokus.
  - `_focus()` sekarang langsung `grab_focus()` (tidak deferred), jadi fokus panel langsung terpasang dan tidak ada deferred call yang menimpa fokus Home saat panel ditutup.
  - `open()` mereset target fokus ke `Lanjut` untuk pembukaan menu baru dari map.
- **`Scripts/UI/MenuUI.gd` + `Assets/UI/ui_theme.tres` (hover tidak dobel highlight):**
  - Style `hover` tidak lagi memakai border lebih terang: tombol hover hanya menaikkan latar sedikit (border sama dengan normal), `font_hover_color` sedikit emas. `PrimaryButton` (tombol `Lanjut`) dapat `styles/hover` sendiri supaya tidak ikut menggelap.
  - Saat navigasi keyboard, hover mouse tiap tombol dibuat sama dengan style normal (`_set_hover_suppressed(true)`); gerakan mouse mengembalikannya. Jadi kalau kursor masih di `Lanjut` tapi fokus pindah ke `Pengaturan`, hanya `Pengaturan` yang ter-highlight.
- **`Scripts/UI/HomeScreen.gd`:** logika yang sama untuk 5 tombol Home: panah/Enter menyembunyikan hover, `InputEventMouseMotion` mengaktifkan lagi.
- **`MenuUI._try_cancel_fishing()`:** `[X]` batal mancing sekarang memutar SFX `escape` (bunyi gagal yang sama dengan ikan lepas / kalah minigame). Timeout gigitan (`ikan lepas`) sudah memutar SFX itu dari `FishingMachine`.
- **Tes (`tools/smoke.gd`):** cek fokus awal panel jeda di `Lanjut`, buka `Pengaturan`/`Bantuan` dari panel jeda lalu `[Esc]` balik fokus ke tombol pembuka (termasuk `open_settings()` yang dipanggil langsung saat fokus di tombol lain), cek hover = normal saat navigasi keyboard & pulih setelah mouse bergerak (Home + menu jeda), cek `[X]` batal mancing/minigame memutar `escape`, serta update tes Enter tanpa fokus (fokus tombol default dicek lewat `focus_entered`, karena panel Pengaturan langsung memfokuskan slider Musik).
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, sprite/tileset, `game_guide.md`, `README.md`. (`project.godot` & `.import` yang sudah berubah lokal dibiarkan apa adanya.)
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless), boot normal Home bersih tanpa `SCRIPT ERROR`.

## Revisi 28 - 2026-12-22 (09:58) - UI Home disamakan stabilitasnya dengan menu pause (panel opaque, tombol tidak ada highlight kedua)

- **Diagnosis dari screenshot Home vs pause:** panel menu Home memakai `PanelContainer/styles/panel` dengan alpha `0.96`, jadi map yang terus bergerak di belakangnya bocor ~4% ke dalam panel (warna panel berubah dari `(37,32,28)` di atas sampai `(44,36,27)`/`(48,39,30)` di bawah mengikuti warna map). Panel menu pause memakai alpha `0.98` di atas background yang di-pause + di-dim, jadi seragam. Selain itu tombol `Lanjut` di Home memakai style `PrimaryButton` dengan latar & border lebih terang daripada tombol lain, sehingga saat fokus ada di tombol lain (`Bantuan`), `Lanjut` tetap terlihat seperti tombol aktif kedua.
- **`Assets/UI/ui_theme.tres`:**
  - `PanelContainer/styles/panel` (`StyleBoxFlat_rj3by`) alpha `0.96` -> `1` (opaque), supaya map yang bergerak tidak tembus ke panel Home.
  - Style `PrimaryButton` normal & hover sekarang memakai stylebox yang sama dengan `Button` (`StyleBoxFlat_kdv0r` / `StyleBoxFlat_jcm6l`); subresource `StyleBoxFlat_8dyqa` dan `StyleBoxFlat_pbhover` dihapus. `Lanjut` tampil sama seperti tombol Home lain saat idle/hover; hanya tombol yang fokus yang punya outline gold 2px, sama seperti menu pause. Variasi `PrimaryButton` tetap ada.
- **Tes (`tools/smoke.gd`):** tambah cek panel `%MenuPanel` Home harus opaque (alpha >= 0.999), dan style `PrimaryButton` normal/hover harus sama dengan `Button` (bg, border, tebal border) serta border normal tetap beda dari focus.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless), boot normal Home 180 frame exit 0 + log bersih.


## Revisi 29 - 2026-12-22 (10:20) - Selesaikan konflik merge `git pull` (HUD teman + map baru) tanpa merusak tes

- **Konflik 4 scene (`Scenes/UI/GameUI.tscn`, `tools/smoke.tscn`, `tools/validate_map.tscn`, `Scenes/Test/TestScene.tscn`):** isinya cuma `unique_id` node yang ditulis ulang Godot 4.8 (super commit `f9d21ed`). Setelah `unique_id` dibuang, kedua sisi identik byte-per-byte. Diselesaikan dengan mengambil versi `origin/main` (`git checkout a5337de -- ...`) supaya tidak ada ID acak lokal yang bentrok.
- **Konflik `tools/smoke.gd`:** commit HUD teman (`1c8be2d`) menyisipkan cek HUD di tengah blok tes tas lama (`_on_bait_row`, `_bait_rows`, font koin 20) yang sudah ditulis ulang di Revisi 20-27 (gaya tutorial: `_bait_label`, `_bait_btn`, `_discard_btn`, font koin 17). Resolusi: pakai blok gaya tutorial (HEAD) dan buang tes API yang sudah tidak ada, lalu port 3 cek HUD umpan teman (`slot_icons[1]` ikon Bobber, `slot_counts[1]` badge jumlah, slot kosong setelah dilepas) memakai `GameManager.toggle_bait()` + `gui.bag._refresh()`. Cek HUD lain (tombol menu, pill koin, slot pancingan, klik koin buka tas) sudah auto-merge.
- **Push sempat ditolak (non-fast-forward)** karena merge belum di-commit saat itu; merge commit `6a6e799` ternyata sempat memuat conflict marker sehingga `GameUI.tscn` gagal di-parse, autoload GameUI mati, dan `HomeScreen` error `hud` pada `Nil`. Perbaikan di-`git commit --amend` supaya marker tidak pernah masuk riwayat.
- **`Scripts/UI/HomePlayback.gd` (penyesuaian map baru teman):** map sekarang 69x45 tile dengan danau bawah (fishing zone 2-3) yang tidak tersambung jalan kaki dari toko, jadi rute walker lama (`136,328` -> `728,328` -> `728,440`) menembus air. Rute baru bertahan di pulau atas + kolam kiri:
  - prelude tetap: `(152,56) -> (152,248) -> (328,248) -> (328,168)`.
  - loop: depan toko `(248,168)` -> mancing bibir barat `(328,184)` -> `(328,248)` -> `(152,248)` -> naik koridor x=9 `(152,56)` -> lorong atas `(472,56)` -> mancing bibir utara `(472,152)` -> balik lewat jalur yang sama -> `(328,168)` -> `(248,168)`.
  - `FISHER_SPOTS`: `(552,184)` hadap kiri (bibir timur kolam kiri) dan `(424,152)` hadap bawah (bibir utara kolam kiri), menggantikan titik `(1080,440)` yang sekarang di dalam area tak terjangkau.
- **`tools/smoke.gd` (tes Home playback):** waypoint `seen_walker_right_pond` `(728,440)` -> `seen_walker_north_pond` `(472,152)`; pesan gagal disesuaikan ("sampai bibir utara kolam kiri", "mancing di kolam kiri"). Tes tetap memeriksa setiap frame bahwa tidak ada aktor yang menyentuh air/collision.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0) dan boot normal 180 frame exit 0 + log bersih. Tidak ada file tim yang diubah (`HUD.gd`, `GameManager.gd`, `map_main.tscn`, `Player.tscn`, `Scripts/World/*` hanya ikut merge dari teman).
