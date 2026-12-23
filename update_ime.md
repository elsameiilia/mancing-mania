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

## Revisi 30 - 2026-12-22 (12:10) - Harga baru: rod_pro 150, Map 2 200, Map 3 500 (semua angka turunan dari DataManager)

- **`Scripts/Autoload/DataManager.gd`:** `rod_pro` 1000 -> 150, `map_2.unlock_cost` 2000 -> 200, `map_3.unlock_cost` 5000 -> 500. Sumber tunggal harga tetap `RODS`/`MAPS` (`price_of`, `try_unlock_map`, `ShopUI`, `UnlockBooth` sudah baca dari sini).
- **`Scripts/UI/UnlockTutorialDemo.gd`:** hapus konstanta harga hardcode (`MAP2_PRICE`, `MAP3_PRICE`, `START_COINS`). Teks langkah 5, prompt `[F] Buka Map 2`, kartu harga, koin demo, dan "Membayar ... koin" sekarang dihitung dari `UnlockTutorialDemo.map2_price()` / `map3_price()` / `start_coins()` (`map2_price() + AFTER_COINS` = 440, sisa 240). `step_texts()` merakit langkah 1-4 + langkah harga + langkah 6, jadi jumlah langkah tetap 6.
- **`Scripts/UI/ShopTutorialDemo.gd`:** baris Beli tidak lagi menyimpan harga hardcode; tiap baris punya `id` (`bait_bobber`, `bait_seaweed`, `bait_worm`, `rod_pro`) dan `row_price(row)` membaca `DataManager.price_of(id)`. Dipakai di daftar baris, detail, dan total. (`_coins_for_phase` 1240/1180 tetap karena demo beli umpan Worm 20 x 3, bukan rod_pro.)
- **`tools/smoke.gd`:** tes unlock peta sekarang menurunkan harga `map_2` dari `DataManager` (termasuk cek gagal saat koin kurang 1), token teks tab Loket Bantuan (`[F]`, harga berformat ribuan) dibaca dari `DataManager`, dan tes toko `rod_pro` memakai `DataManager.price_of("rod_pro")` (kasih koin kurang dulu, lalu tambah pas sampai harga).
- **Tidak disentuh:** `Scene/Map/map_main.tscn` (perubahan 1 baris di working tree milik teman), `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0).

## Revisi 31 - 2026-12-22 (12:15) - 3 slot save (Home): `save_slot_1..3.json` + `profile.cfg`, F5/F9 dihapus

- **`Scripts/Autoload/SaveManager.gd` (refactor ke slot):**
  - File per slot `user://save_slot_N.json` (N = 1..3), `user://profile.cfg` menyimpan `last_slot`; konstanta `SLOT_COUNT`, `SLOT_PREFIX`, `PROFILE_PATH`, `LEGACY_SAVE_PATH`; override tes `TEST_SLOT_PREFIX` / `TEST_PROFILE_PATH` / `TEST_LEGACY_PATH` (otomatis dipakai saat headless atau `-- --smoke-save`, jadi save pemain asli tak tersentuh).
  - State: `active_slot` (0 = belum ada), `autosave_enabled`, `save_on_exit`; guard `slot_active` di semua operasi tulis/baca.
  - API baru: `slot_path(slot)`, `slot_exists(slot)`, `slot_summary(slot)` -> `{exists, valid, coins, items}` (dibaca tanpa mengubah state), `set_active_slot`, `last_slot`, `delete_slot` (file + `.bak` + `.tmp` slot itu saja), `continue_game(slot)` (Lanjut), `new_game(slot)` (Mulai Baru: reset start kit lalu tulis slot). `save_game`/`load_game`/`has_save`/`reset_to_new_game` tetap, tapi bekerja pada slot aktif; `has_progress` & `mark_started` dihapus; `save_game` tetap toleran dipanggil `MenuUI`/Home (menolak bila belum ada slot aktif).
  - Tulis atomik `.tmp` -> rename (fallback hapus lalu rename); JSON rusak -> backup `slot_N.json.bak`, state game utuh. Autosave hanya menulis slot aktif (sekali per frame, deferred via sinyal state), `NOTIFICATION_WM_CLOSE_REQUEST` + `_exit_tree` menyimpan slot aktif.
  - Migrasi sekali: `user://save.json` lama dipindah ke slot 1 (tidak menimpa slot 1 yang sudah ada), lalu file lama dihapus; profile diisi `last_slot=1` kalau belum ada.
  - `_unhandled_input` F5/F9 dihapus.
- **`project.godot`:** input action `save_manual` (F5) dan `load_manual` (F9) dihapus.
- **`Scenes/UI/HomeScreen.tscn`:** `SlotBar` (HBoxContainer) di `Content` sebelum `SaveInfo` berisi `Slot1`/`Slot2`/`Slot3` (Button toggle 108x32, `unique_name_in_owner`, berbagi satu `ButtonGroup`).
- **`Scripts/UI/HomeScreen.gd`:**
  - `_slot_buttons`, `_selected_slot`, `_select_slot(slot)`, `_on_slot_pressed(slot)` (SFX `ui`); `_refresh_save_info()` menampilkan `Slot N · X koin · Y item di tas` / `Slot N kosong — pilih Mulai Baru` / `rusak`, menyalakan `Lanjut` hanya bila slot valid, dan mengisi tooltip tiap tombol slot.
  - `start_game(new_game)`: `new_game=true` -> `SaveManager.new_game(slot)`, `false` -> `SaveManager.continue_game(slot)` (ganti scene hanya kalau berhasil).
  - `Mulai Baru`: slot kosong langsung mulai; slot berisi/rusak muncul `ConfirmDialog` berisi nomor slot + koin; batal mengembalikan fokus ke `Mulai Baru`.
  - Navigasi keyboard: slot 1..3 masuk `_nav_buttons` sebelum 5 tombol menu; `_default_button()` tetap memilih tombol aksi dulu (`Lanjut`, `Mulai Baru`, ...). `quit_game()` menyimpan ke slot aktif.
- **`tools/smoke.gd`:** `_test_save` ditulis ulang untuk 3 slot (path unik, `new_game` slot 2 tidak menyentuh slot lain, round-trip, `continue_game` slot kosong ditolak, save tanpa slot aktif ditolak, autosave hanya slot aktif, file rusak + `.bak`, `delete_slot`, clamp `last_slot`, migrasi `save.json` -> slot 1 sekali & tidak menimpa); cek `save_manual`/`load_manual` sudah tidak ada di InputMap; `_test_menu` quit/go_home memakai slot aktif 3; `_test_home` menguji 3 tombol slot + ButtonGroup, info per slot, klik slot, navigasi panah termasuk slot & melewati `Lanjut` disabled, Mulai Baru tanpa/ dengan konfirmasi per slot (slot lain tetap), Lanjut lewat Enter memuat slot terpilih, Keluar menyimpan ke slot aktif; helper baru `_read_slot`, `_clear_test_save`; pembersihan akhir tidak menyisakan file tes.
- **Tidak disentuh:** `Scene/Map/map_main.tscn` (perubahan 1 baris di working tree milik teman), `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, `MenuUI.gd`, sprite/tileset, `game_guide.md`, `README.md` (masih menyebut F5/F9 & harga lama, perlu update pemilik file).
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0); boot headless 180 frame exit 0; boot normal 150 frame exit 0 dan migrasi asli jalan (`save.json` lama -> `save_slot_1.json`, `profile.cfg` `last_slot=1`). Warning audio Ogg saat `--quit-after` paksa sudah ada sebelumnya (bukan dari save/slot).

## Revisi 32 - 2026-12-22 (12:22) - Slot save jadi pop-up (Lanjut/Mulai Baru -> pilih slot), bukan bar di dalam menu

- **Alur baru:** tombol `Lanjut` / `Mulai Baru` di Home membuka pop-up `SlotPicker` berisi 3 slot. Tidak ada lagi bar slot di panel menu. Tiap tombol slot menampilkan isi: `Slot N · X koin · dimainkan dd-mm-yyyy hh:mm`, `Slot N · kosong`, atau `Slot N · save rusak`.
- **`Scripts/Autoload/SaveManager.gd`:** save sekarang menyimpan `saved_at` (unix time ditulis); `slot_summary()` mengembalikan `saved_at` (fallback mtime file untuk save lama tanpa `saved_at`), plus helper `has_any_save()`.
- **`Scenes/UI/HomeScreen.tscn`:** `SlotBar`/`Slot1..3`/`ButtonGroup_slots` dihapus dari panel menu; ditambah `SlotPicker` (Control full-screen, child `UI` CanvasLayer supaya dim menutup seluruh layar termasuk area atas, pakai theme yang sama) berisi `Dim` (ColorRect 0.55), `Center/PickerPanel` (PanelContainer 560 px), `PickerTitle`, `SlotButton1..3` (500x42), `PickerCancel` (`Batal [Esc]`).
- **`Scripts/UI/HomeScreen.gd`:**
  - `_selected_slot`/`_slot_buttons`/`_select_slot`/`_on_slot_pressed` dihapus; diganti `_open_slot_picker(mode)` (`continue`/`new`), `_close_slot_picker()`, `_refresh_slot_picker()`, `_picker_default_index()`, `_slot_picker_nav()`, `_handle_slot_picker_input()`, `_on_slot_chosen(slot)`.
  - Lanjut: slot kosong/rusak nonaktif, fokus awal di slot terakhir dimainkan (`last_slot`) atau slot valid pertama, pilih slot -> `continue_game(slot)` -> masuk map. Esc/`Batal [Esc]` menutup pop-up tanpa memuat apa pun dan fokus balik ke `Lanjut`.
  - Mulai Baru: semua slot aktif; slot kosong langsung `new_game(slot)`; slot berisi/rusak menutup pop-up lalu minta konfirmasi `ConfirmDialog` (menyebut nomor slot, koin, tanggal) sebelum menimpa. Batal mengembalikan fokus ke `Mulai Baru` dan mereset `_pending_new_slot`.
  - `start_game(new_game, slot := 0)` (slot <= 0 -> `last_slot()`), `_go_to_game()`.
  - `_save_info` sekarang menampilkan `Slot N · X koin · terakhir dd-mm-yyyy hh:mm` (slot terakhir valid / slot valid pertama), `Lanjut` nonaktif kalau belum ada save valid; `_format_played_at()` pakai `Time.get_time_zone_from_system()`.
  - Navigasi keyboard pop-up: panah atas/bawah/kiri/kanan lewat slot yang aktif lalu Batal, Enter menjalankan, Esc menutup.
- **`tools/smoke.gd`:** tes slot di Home ditulis ulang untuk pop-up: cek tidak ada `SlotBar` di panel, pop-up ada & tertutup saat Home dibuka, Lanjut membuka pop-up mode Lanjut (slot berisi aktif + koin 777 + tanggal `dd-mm-yyyy hh:mm`, slot kosong nonaktif + `kosong`), navigasi panah melewati slot nonaktif ke Batal, Esc menutup & fokus balik ke Lanjut, pilih slot 2 memuat koin 321 & slot aktif 2; Mulai Baru membuka pop-up mode Mulai Baru (semua slot aktif), pilih slot kosong 3 langsung mulai tanpa dialog, pilih slot berisi 2 minta konfirmasi (teks menyebut Slot 2 & 321, batal tidak menimpa), konfirmasi menulis ulang slot 2; Lanjut via keyboard: fokus default di slot terakhir dipakai, panah bawah ke Slot 3/Batal (clamp), Enter memuat koin 60 & slot aktif 3; Keluar menyimpan ke slot aktif 3 tanpa menimpa slot 1/2.
- **Tidak disentuh:** `Scene/Map/map_main.tscn` (perubahan 1 baris di working tree milik teman), `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, `MenuUI.gd`, `DataManager.gd` (harga Revisi 30 tetap), `UnlockTutorialDemo.gd`, `ShopTutorialDemo.gd`, `project.godot`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0); boot headless 180 frame exit 0 + log bersih; cek rect runtime: `SlotPicker` full viewport 1280x1280, panel 560x276 di tengah, tombol 514x42, font 16, theme terpasang; save asli di user:// tetap utuh (`save_slot_1.json` koin 95, `profile.cfg` `last_slot=1`).
- **Catatan:** `README.md` & `game_guide.md` masih menyebut F5/F9 + slot bar (file teman). Commit/push di tangan pemain.

## Revisi 33 - 2026-12-22 (12:35) - Gaya visual pop-up slot mengikuti referensi (kartu parchment + daftar save)

- **Tujuan:** pop-up `SlotPicker` tidak lagi berisi 3 tombol kotak polos; tiap slot sekarang tampil sebagai baris besar bergaya daftar save (parchment krem, border coklat-emas, badge nomor, ikon, judul, detail, chevron), tetap memakai `Button` supaya hover/focus/disabled dari theme jalan.
- **`Scenes/UI/HomeScreen.tscn`:**
  - Struktur `SlotPicker` diubah: `Dim` (0.72) -> `Center/Stack` (VBox) berisi `PickerTitle` (judul besar serif 34), `PickerSubtitle` (15), `PickerPanel` (PanelContainer 700 px, stylebox parchment `#ffd68a` + border 4 px `#7a3c0e` + radius 10 + shadow), `PickerHint` (`[↑↓] Pilih    [Enter] Pilih    [Esc] Batal`), `PickerCancel` (`Batal [Esc]`, 220x40).
  - Di dalam panel: `Margin` 12 -> `Rows` (VBox) berisi `SlotButton1..3` (tinggi 84, stylebox row: normal transparan, hover krem lebih tua, pressed lebih tua, focus outline coklat, disabled transparan) + pemisah `DividerN` (3 px `#843806`) & `DividerNb` (1 px `#ffdab9`) antar baris.
  - Isi tiap baris: `Badge` nomor (`1.`/`2.`/`3.`, serif 26), `Icon` (Panel ungu `#6b2fa8` radius 8, `IconTex` = `common_carp.png`), `NameCol` (nama `Slot N` serif 24 + detail `Terakhir dd-mm-yyyy hh:mm` / `Kosong` / `Save rusak` 14), `RightCol` (kanan: `X koin` serif 20 + `Y item` 13, rata kanan), `Chevron` (`>` serif 28).
  - Semua label/ikon di dalam baris `mouse_filter = 2` sehingga klik di mana pun dalam baris tetap mengenai tombolnya.
  - Resource baru: `SystemFont` serif (Georgia/Times New Roman/DejaVu Serif fallback), 6 `StyleBoxFlat` (parchment, row hover/pressed/focus/empty, icon), `common_carp.png` untuk ikon.
- **`Scripts/UI/HomeScreen.gd`:**
  - Ambil node label per baris saat `_ready` (`_slot_names`, `_slot_details`, `_slot_coins`, `_slot_metas`, `_slot_chevrons`) lewat path `RowMargin/Row/...`.
  - `_refresh_slot_picker()` mengisi tiap kolom terpisah: judul `Slot N`, detail (`Terakhir ...` untuk valid, `Kosong` untuk kosong, `Save rusak` untuk file rusak), kanan atas `%s koin` (format ribuan titik via `_format_number`), kanan bawah `%d item` / `Belum ada save` / `Tidak bisa dimuat`; mode Lanjut menonaktifkan slot kosong/rusak + meredupkan baris (`modulate` 0.45) + menyembunyikan chevron; tooltip berisi ringkasan baris.
  - Helper baru `_slot_row_text(i)` (gabungan teks satu baris, dipakai tooltip & tes) dan `_format_number(value)` (1234 -> `1.234`).
  - `_open_slot_picker()` sekarang mengisi `PickerTitle` polos (`Lanjut` / `Mulai Baru`) + `PickerSubtitle` (`Pilih save yang mau dilanjutkan` / `Pilih slot untuk game baru`).
- **`tools/smoke.gd`:** asersi baris slot diarahkan ke label per kolom (`_slot_row_text`, `_slot_names`, `_slot_chevrons`, `_picker_subtitle`), cek judul polos `Lanjut`/`Mulai Baru`, cek kepemilikan 3 label + 3 chevron, cek chevron tampil di baris yang bisa dipakai dan hilang di baris nonaktif; tes `Mulai Baru` cek teks `Kosong` dan koin slot berisi lewat ringkasan baris.
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `Scripts/UI/HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, `MenuUI.gd`, `DataManager.gd`, `UnlockTutorialDemo.gd`, `ShopTutorialDemo.gd`, `project.godot`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0); boot headless 180 frame exit 0 tanpa ERROR; screenshot windowed (1280x720) dicek: area parchment 690x363 di tengah, badge `1.`/`2.`/`3.` + baris detail + `Kosong` terbaca; rect runtime: panel 700 px, baris 668x84, ikon 46x46, nama 24 px; uji mouse nyata via `Viewport.push_input(..., in_local_coords=true)`: hover mengenai `SlotButton1`, klik menutup picker & memuat slot 1; file tes (`tools/_shot_slot.*`, `shot_*.png`, `profile_smoke_test.cfg`) sudah dihapus, save asli utuh.
- **Catatan:** `README.md` & `game_guide.md` masih menyebut F5/F9, slot bar, dan harga lama (file teman). Commit/push di tangan pemain.

## Revisi 34 - 2026-12-22 (12:52) - Harga umpan dimurahin: Bobber 2, Seaweed 5, Worm 10

- **`Scripts/Autoload/DataManager.gd`:** `BAITS` diturunkan harganya: `bait_bobber` 5 -> 2, `bait_seaweed` 12 -> 5, `bait_worm` 20 -> 10. Efek umpan (`trash_mult`/`rare_mult`), harga pancingan (`rod_pro` 150) dan harga peta (`map_2` 200, `map_3` 500) tidak berubah.
- **`Scripts/UI/BagTutorialDemo.gd`:** meta umpan di grid demo (`Umpan - Harga 20/5/12`) tidak lagi hardcode; baris umpan diberi `id` (`bait_worm`, `bait_bobber`, `bait_seaweed`) dan `_item_meta(item)` membaca `DataManager.price_of(id)` supaya teks demo ikut harga baru (`Harga 10/2/5`). Baris ikan tetap.
- **`tools/smoke.gd`:** cek harga umpan di awal tes jadi `2 / 5 / 10`; tes toko dibuat data-driven dari `DataManager` (maks beli Bobber = `koin / harga` -> 25 dengan 50 koin, tombol Maks mengisi qty ke angka itu, beli 5 Bobber memotong `5 * harga` = 10 koin, hasil jual Waderes dihitung dari `DataManager.sell_price`), tidak ada lagi angka 10/25/35/65 hardcode.
- **Tidak disentuh:** `Scene/Map/map_main.tscn` & `Scripts/World/*` (collision kolam dipegang teman), `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, `MenuUI.gd`, `UnlockTutorialDemo.gd`, `ShopTutorialDemo.gd`, `project.godot`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0); boot headless 180 frame exit 0 tanpa ERROR (MenuUI preload `BagTutorialDemo.gd` ikut terkompilasi).
- **Catatan:** `game_guide.md` & `README.md` (file teman) masih memuat harga umpan lama 5/12/20; perlu disesuaikan pemiliknya.

## Revisi 35 - 2026-12-22 (15:12) - Restyle pop-up slot: ikon pancing, nama bisa diganti, waktu main, tombol hapus

- **Saran nama slot:** nama slot dibuat **bisa diedit** (default tetap `Slot N`). Alasannya: 3 slot gampang tertukar kalau semuanya bernama "Slot 1/2/3"; nama BUKAN bagian validasi save (`slot_name` opsional, kalau kosong/nggak ada tetap dianggap sah), jadi aman. Edit lewat klik nama di baris atau tombol `[R]` saat baris difokus; kosongkan input = balik ke `Slot N`.
- **`Scripts/Autoload/SaveManager.gd`:**
  - Save sekarang menyimpan `slot_name` (maks 16 karakter, karakter kontrol dibuang) dan `play_seconds` (total detik main); `slot_summary()` ikut mengembalikan `name` + `play_seconds`.
  - API baru: `rename_slot(slot, name)` (slot aktif lewat `save_game`, slot lain cuma menulis ulang key `slot_name` tanpa menyentuh field lain), `add_play_time(seconds)`, `play_seconds()`.
  - Waktu main cuma dihitung saat scene `map_main.tscn` aktif & game tidak di-pause (`_is_playing()`), dan `_process` menandai dirty tiap `PLAY_FLUSH_SECONDS` (20 dtk) supaya `play_seconds` tidak hilang kalau game mati paksa.
  - `delete_slot()` sekarang juga menonaktifkan slot aktif (reset nama/waktu main) supaya autosave/`quit_game()` tidak menulis ulang file yang baru dihapus; `reset_to_new_game()` ikut mereset nama & waktu main.
  - Helper `_write_slot_key()` + `_write_atomic()` dipakai bersama (tulis lewat `.tmp` lalu rename seperti sebelumnya).
- **`Scenes/UI/HomeScreen.tscn`:** baris slot dirombak (bukan cuma ganti warna):
  - `Icon` sekarang bg **abu** `#737378` + border `#424247` (bukan ungu), isinya `rod-wood.png` (alat pancing).
  - `NameCol` = `Name` (serif 24, klik untuk ganti nama) + `NameEdit` (LineEdit krem 16 karakter, muncul saat edit) + `Detail` (`Terakhir kali akses: dd-mm-yyyy hh:mm`).
  - `Stats` kanan = `CoinRow` (ikon `coin.png` 16 px + jumlah koin, serif 18, rata kanan) dan `TimeRow` (ikon jam + lama main 13 px).
  - `DelCol/DeleteButton` (26x26) di **pojok kanan atas** tiap baris, isi ikon tong sampah; hover merah, `focus_mode = 0` supaya navigasi panah tetap cuma lewat baris + Batal.
  - `Chevron` & kolom `Y item` dihapus; `PickerHint` jadi `[↑↓] Pilih  [R] Ganti Nama  [Enter] Pilih  [Esc] Batal`; `ConfirmDialog` sekarang juga dihubungkan ke `canceled` dari scene (bukan connect di `_ready` lagi).
  - Resource baru: `StyleBoxFlat_icon` versi abu, `StyleBoxFlat_edit`/`edit_focus` (input nama), `StyleBoxFlat_del_hover`/`del_pressed` (tombol hapus).
- **`Scripts/UI/PlaceholderIcon.gd` (baru):** ikon jam & tong sampah digambar langsung (`_draw`) sebagai placeholder sampai aset PNG final dipilih; tinggal ganti node `TimeIcon`/`DeleteIcon` dengan `TextureRect` kalau asetnya sudah ada.
- **`Scripts/UI/HomeScreen.gd`:**
  - Ambil node per baris: `_slot_names`, `_slot_name_edits`, `_slot_details`, `_slot_coins`, `_slot_playtimes`, `_slot_deletes` (path `RowMargin/Row/...`).
  - `_refresh_slot_picker()`: nama kustom / `Slot N`, detail `Terakhir kali akses: ...` (`Kosong` / `Save rusak`), koin `1.250` tanpa kata "koin" (ikon sudah mewakili), lama main `0 mnt` / `45 dtk` / `1 jam 30 mnt` (`_format_playtime`), tombol hapus hanya tampil kalau file slot ada; nama cuma bisa diklik kalau slot valid (`mouse_filter` STOP/IGNORE).
  - Alur ganti nama: klik nama / `[R]` -> `_begin_slot_rename()` (LineEdit fokus + select all) -> Enter/klik luar simpan (`_submit_slot_rename`), `[Esc]` batal tanpa menyimpan & pop-up tetap terbuka; selama mode edit semua tombol milik LineEdit (panah tidak pindah fokus).
  - Alur hapus: ikon tong sampah -> `ConfirmDialog` ("Hapus Slot N", tombol `Hapus`) -> `_do_delete_slot()` (file + `.bak` + `.tmp` bersih, baris jadi `Kosong`, fokus pindah ke baris valid lain); batal = file utuh. Satu dialog dipakai bersama "Mulai Baru timpa slot" lewat `_on_confirm_dialog_confirmed()`.
  - `SaveInfo` Home memakai nama kustom slot (`Mancing Santai · 1.250 koin · terakhir ...`).
- **`tools/smoke.gd`:** asersi baris diarahkan ke field baru (nama, detail, koin, waktu main, tombol hapus), cek field lama benar-benar hilang; tes baru: format waktu main, `play_seconds` tersimpan + tampil, klik nama memunculkan input, `[Esc]` batal edit tidak menyimpan, `[R]` buka edit, simpan nama (label + JSON + koin slot lain utuh), nama dipotong 16 karakter, nama kosong balik `Slot N`, `rename_slot` slot aktif tidak mengubah koin & `SaveInfo` ikut nama, tombol hapus hanya ada di slot berisi, batal hapus = file utuh, OK hapus = file hilang + baris `Kosong` + slot lain & slot aktif tidak tersentuh, hapus slot aktif = `save_game` ditolak (tidak menulis ulang file) + Home jatuh ke slot valid lain. Dua tes lama disesuaikan karena `delete_slot` kini menonaktifkan slot aktif (quit_game/go_home tes memilih ulang slot 3).
- **Tidak disentuh:** `Scene/Map/map_main.tscn`, `Scripts/World/*`, `Player.tscn`, `Scripts/Player/*`, `Scripts/Autoload/GameManager.gd`, `HUD.gd`, `GameUI.gd`, `MinigameUI.gd`, `FishingMachine.gd`, `BagUI.gd`, `ShopUI.gd`, `MenuUI.gd`, `DataManager.gd`, `UnlockTutorialDemo.gd`, `ShopTutorialDemo.gd`, `project.godot`, sprite/tileset, `game_guide.md`, `README.md`.
- **Verifikasi:** `SMOKE PASS` (Godot 4.8 headless, exit 0); boot headless 180 frame exit 0 tanpa ERROR; screenshot windowed 1280x720: panel krem 711x283 di tengah, 3 baris 84 px; OCR membaca `Mancing Santai` / `Slot 2` / `Slot 3` / `Terakhir kali akses: 22-12-2026 15:10` / `1.250` / `15 mnt` / `4.200` / `1 jam 30 mnt` / `Kosong` / `[R] Ganti Nama`; piksel: kotak ikon abu `#737378` dengan rod diagonal, ikon koin + jam di kanan, tong sampah tergambar di pojok kanan atas baris 1 & 2 (tidak ada di baris kosong); LineEdit nama tampil saat edit (`StyleBoxFlat_edit_focus`); dialog hapus: judul `Hapus Slot 2`, teks `Hapus save "Slot 2" (4.200 koin)?...`, tombol `Hapus`/`Batal`. File tes (`tools/_shot_slot.*`, `shot_*.png`, save tes) sudah dihapus, save asli utuh.
- **Catatan:** ikon jam & tong sampah masih gambar placeholder di `PlaceholderIcon.gd` (mudah diganti PNG); `README.md` & `game_guide.md` (file teman) belum menyebut nama slot/waktu main. Commit/push di tangan pemain.

## Revisi 36 - 2026-12-22 (15:26) - Ikon koin diperbesar & disamakan dengan ikon jam

- **Masalah:** `coin.png` aslinya 16x16 tapi gambar koinnya cuma 6x6 di tengah, jadi waktu dipasang di kotak 24 px koinnya cuma kelihatan ~9 px — jauh lebih kecil dari ikon jam (lingkaran penuh) dan teks waktu main masih 13 px (teks koin 18 px). Hasilnya baris kanan terlihat timpang.
- **`Scenes/UI/HomeScreen.tscn`:**
  - Resource baru `AtlasTexture_coin` (`atlas = coin.png`, `region = Rect2(5, 5, 6, 6)`) dipakai ketiga `CoinIcon`, jadi gambar koin mengisi penuh kotak (6 px -> 24 px, 4x, tetap tajam karena `texture_filter = 1` nearest + `stretch_mode = 5` keep-aspect-centered).
  - `CoinIcon` & `TimeIcon` sama-sama `custom_minimum_size = Vector2(24, 24)` (sebelumnya 16x16); jarak ikon-teks `separation` 5 di `CoinRow`/`TimeRow`.
  - Label `Playtime` disamakan dengan `Coins`: serif, `font_size = 18`, warna `#7a3c12` (sebelumnya 13 px coklat muda) — koin & waktu main kini seukuran.
  - `DelCol` dikasih `custom_minimum_size = Vector2(26, 0)` supaya kolom tombol hapus tetap selebar 26 px walau tombolnya disembunyikan; ikon koin/jam di slot kosong tidak lagi bergeser 26 px ke kanan dibanding slot berisi.
- **`Scripts/UI/PlaceholderIcon.gd`:** tebal garis ikon jam/tong sampah ikut skala (`maxf(1.8, radius * 0.16)`, radius cincin dikurangi setengah tebal garis) supaya di 24 px tidak terlihat terlalu tebal/pecah.
- **`tools/smoke.gd`:** asersi baru — ikon koin & jam harus 24x24, tekstur koin harus sudah di-crop 6x6 (bukan 16x16 mentah), font koin = font waktu main dan minimal 18, `DelCol` lebar minimum 26.
- **Verifikasi:** `SMOKE PASS` (headless, exit 0) + boot headless 180 frame exit 0 tanpa ERROR; screenshot windowed 1280x720: kotak koin `847..870` (24 px, isi penuh) dan jam `846..871` di semua baris — sebelumnya koin cuma 9 px di dalam kotak; teks `1.250` / `15 mnt` / `4.200` / `1 jam 30 mnt` sama tinggi (18 px serif) dan rata kanan di x 930-931; slot kosong (`-`) tidak lagi menggeser kolom ikon.
- **Tidak disentuh:** file teman (map/pier/jembatan, Player, HUD/GameUI/MinigameUI, GameManager, FishingMachine, MenuUI, BagUI, ShopUI, DataManager, project.godot, sprite lain, `game_guide.md`, `README.md`).

## Revisi 37 - 2026-12-22 (15:40) - Dokumentasi `README.md` & `game_guide.md` disesuaikan dengan kondisi game sekarang

- **Permintaan:** pemain minta dua dokumen pedoman (`README.md`, `game_guide.md`) diedit langsung supaya melaporkan kondisi game yang sebenarnya — ditulis sebagai prosa/SPESIFIKASI (bukan tambahan log revisi). Hanya dua file dokumen ini yang diubah; tidak ada kode/scene/asset yang disentuh.
- **`README.md` (bagian yang dikoreksi):**
  - Versi engine `Godot 4.7` → `Godot 4.8`; loop utama ditambah tahap kait (`Tanda ! Muncul -> Kait (F)`).
  - Home: `Lanjut`/`Mulai Baru` membuka pop-up **Pilih Slot** (3 slot, nama bisa diganti, waktu terakhir, koin, waktu main, hapus + konfirmasi) — bukan lagi `Lanjut`/`Mulai Baru` langsung.
  - Ekonomi: harga umpan `5/12/20` → **Bobber 2, Seaweed 5, Worm 10**; start kit disebut untuk slot kosong.
  - Save: `save.json` + `[F5]`/`[F9]` diganti **3 slot** (`save_slot_1..3.json` + `profile.cfg`, autosave + flush 20 dtk + simpan saat keluar, nama slot, waktu main, migrasi `save.json`, tanpa simpan manual).
  - Minigame: deskripsi lama "tahan 5 detik" diganti skema stamina 100% (`+15%/dtk`, turun `8 + 20 × difficulty`, menang tahan 0,5 dtk setelah kembali 100%, timer 20 dtk, ikan `60 + 200 × difficulty`, bar `64 px + bonus rod`).
  - Tabel Kontrol: `Esc` = menu jeda/tutup UI (bukan batal mancing); tambah baris `X` batalkan mancing & `X` buang item; hapus baris `[F5]`/`[F9]`; tombol tas ditulis `Pakai [E]`/`Lepas [E]`/`Buang 1 [X]`; menu jeda tanpa tombol Simpan.
  - Menu Home & Menu Jeda: info save, pop-up slot (rename/`[R]`, hapus lewat dialog, format `dd-mm-yyyy hh:mm`, `45 dtk`/`15 mnt`/`1 jam 30 mnt`), `HomePlayback` diorama, Bantuan 6 tab dengan demo animasi, urutan `[Esc]` baru.
  - Smoke test: path isolasi `save_smoke_test_slot_*` + `profile_smoke_test.cfg` + `settings_smoke_test.cfg`; struktur `Scripts/UI` + tabel autoload `SaveManager`/`MenuUI`; paragraf Status ditulis ulang (harga baru, save 3 slot, Bantuan bertab, ikon placeholder).
- **`game_guide.md` (bagian yang dikoreksi):**
  - §2 Input: `interact` `F` menjelaskan 3 tahap (`!` → `F` 1,0–1,5 dtk → minigame); `cancel_fishing` `Esc` = tutup tas/toko atau menu jeda; tambah baris `[X]` (batal mancing / buang item, bukan action InputMap); baris `save_manual`/`load_manual` ditandai dihapus (`project.godot` 11 action).
  - §4.A Tas: label `Buang 1 [X]` (shortcut `X`), `Pakai [E]`/`Lepas [E]`; §4.B: pembatalan pakai `X`, `Esc` = jeda, `PROGRESS_GAIN` 15%/dtk, `WIN_HOLD_TIME` 0,5 dtk, kecepatan ikan `60 + 200 × difficulty`, tinggi bar `64 + rod_bar_bonus`.
  - §5 Unlock: `map_2` **200**, `map_3` **500**.
  - §7.A Bait: harga `2/5/10`, konsumsi dicatat `X` saat `CAST_IDLE` tidak memotong umpan; §7.B Pancingan: `rod_pro` **150 koin**, `+20 px`; §7.C: start kit/save 3 slot/harga baru.
  - §7.D ditulis ulang jadi **Save/Load 3 Slot**: file slot + `profile.cfg`, field baru (`saved_at`, `slot_name`, `play_seconds`), kapan ditulis/dibaca, migrasi `save.json` sekali, file rusak → `Save rusak` + `.bak`, validasi, hapus/nama slot, definisi waktu main, daftar API `SaveManager`, isolasi tes.
  - §7.E Menu: isi menu tanpa `Simpan [F5]`, urutan `[Esc]` baru, baris `[X]` batal mancing, Bantuan 6 tab (Dasar/Tas & Umpan/Toko/Tutorial Mancing/Loket/Kontrol); §7.F ditulis ulang jadi **Home Screen & Slot Picker** (info save, pop-up 3 slot, baris slot & rename, hapus + konfirmasi, navigasi, background + `HomePlayback`, hapus referensi `has_progress` yang sudah tidak ada).
  - §9 Placeholder: `AtlasTexture_coin` region `(5,5,6,6)`, main scene `HomeScreen.tscn`, tambah baris placeholder ikon jam/tong sampah (`PlaceholderIcon.gd`) & gaya pop-up slot; bagian "Struktur yang sudah jadi": 11 action + `[X]` non-action, main scene Home.
  - §11 Changelog diberi catatan **Arsip** (Revisi 1–16/17 historis; kondisi sekarang ada di §1–10; log lengkap Revisi 17–36 di `update_ime.md`).
- **Verifikasi:** grep `README.md` & `game_guide.md` — tidak ada sisa klaim aktif `save.json`/`F5`/`F9`/`has_progress`/harga lama/`Esc` batal mancing di bagian spesifikasi (sisa hanya di catatan arsip/sejarah); `D:\Godot_v4.8-stable_win64.exe --headless --audio-driver WASAPI --path . --quit-after 900 res://tools/smoke.tscn` → `SMOKE PASS`; commit/push di tangan pemain.

## Revisi 38 - 2026-12-22 (15:47) - Perbaiki konflik merge yang bikin game tidak bisa dibuka

- **Gejala:** setelah pull, Godot gagal total: `res://Scenes/UI/GameUI.tscn:5 - Parse Error: Expected '['`, autoload `GameUI` gagal di-instantiate (`node count is 0`), lalu `HomeScreen.gd:83` error `Invalid access to property or key 'hud' on a base object of type 'Nil'`. Game tidak bisa masuk sama sekali.
- **Penyebab:** merge commit `79ff834` (pull terakhir) meninggalkan **penanda konflik** (`<<<<<<< HEAD` / `=======` / `>>>>>>>`) di 5 file yang ikut ter-commit: `Scenes/UI/GameUI.tscn`, `Scenes/Test/TestScene.tscn`, `tools/smoke.gd`, `tools/smoke.tscn`, `tools/validate_map.tscn`. `GameUI.tscn` paling parah karena autoload wajib, jadi seluruh game mati sebelum Home jalan. Isi sebenarnya tidak bentrok logika — bedanya cuma `unique_id` node (noise dari sesi editor berbeda) dan versi `smoke.gd` lama vs baru.
- **Perbaikan:** kelima file dikembalikan ke versi pra-pull (`0b277d2` = kondisi Revisi 36) lewat `git checkout 0b277d2 -- <file>`, lalu di-stage. Tidak ada kode/scene/asset lain yang disentuh; map & file teman tidak diubah.
- **Verifikasi:** `git grep` penanda konflik = kosong; `git diff 0b277d2` = kosong (isi kembali persis ke kondisi Revisi 36); boot headless 120 frame exit 0 tanpa error; boot windowed (D3D12) 240 frame exit 0; `res://tools/smoke.tscn` → `SMOKE PASS` exit 0.
- **Catatan map:** `tools/validate_map.tscn` masih `MAP INVALID (16 error)` — ini **bukan** akibat konflik merge, tapi kondisi map teman yang masih WIP (`a5337de` "almost done", sudah ikut ter-merge sejak `38d02c7` pukul 10:10). Penyebab utamanya validator lama hanya mengenal `CollisionShape2D`/`RectangleShape2D`, sedangkan `FishingZone_Map1` & `FishingZone_Map3` sekarang memakai `CollisionPolygon2D`; sisanya temuan nyata di map (mis. `UnlockBooth_Map2` center kena air/collision, `FishingZone_Map2` beririsan ±3 px dengan booth). File map sengaja tidak disentuh (milik teman).
