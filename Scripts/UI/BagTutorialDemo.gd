extends TutorialDemoBase
class_name BagTutorialDemo
## Demo tutorial tas & umpan: buka tas, pilih slot, pasang umpan [E], stack, buang.

const STEP_TEXTS := [
	"1. Tekan [B] untuk membuka atau menutup tas (15 slot).",
	"2. Pindah slot dengan panah / [WASD]; detail item muncul di bawah.",
	"3. Pilih umpan lalu tekan [E] untuk memasang / melepasnya.",
	"4. Hanya 1 umpan aktif; pancingan terpasang otomatis.",
	"5. Ikan hasil tangkapan menumpuk di slot yang sama.",
	"6. Tombol \"Buang 1\" membuang item; [B] / [Esc] menutup tas.",
]
const PHASE_LABELS := ["BUKA [B]", "PILIH", "PASANG [E]", "UMPAN AKTIF", "MENUMPUK", "BUANG / TUTUP"]
const PHASE_SECONDS := [1.6, 2.0, 2.2, 1.8, 1.8, 1.9]

const TEX_FISH := preload("res://Assets/Sprites/Fish/common_carp.png")
const TEX_FISH_RARE := preload("res://Assets/Sprites/Fish/napoleon_fish.png")
const TEX_WORM := preload("res://Assets/Sprites/Tools/worm.png")
const TEX_BOBBER := preload("res://Assets/Sprites/Tools/bobber-red.png")
const TEX_SEAWEED := preload("res://Assets/Sprites/Tools/seaweed.png")
const TEX_ROD := preload("res://Assets/Sprites/Tools/rod-wood.png")
const TEX_COIN := preload("res://Assets/Sprites/Tools/coin.png")

const ITEMS := [
	{"name": "Waderes Fish", "meta": "Common · Jual 10", "qty": 3, "tex": TEX_FISH, "bait": false},
	{"name": "Worm", "id": "bait_worm", "meta": "Umpan · Harga 10", "qty": 4, "tex": TEX_WORM, "bait": true},
	{"name": "Bobber", "id": "bait_bobber", "meta": "Umpan · Harga 2", "qty": 2, "tex": TEX_BOBBER, "bait": true},
	{"name": "Pancingan Dasar", "meta": "Pancingan · auto", "qty": 1, "tex": TEX_ROD, "bait": false},
	{"name": "Nilowoh Fish", "meta": "Uncommon · Jual 50", "qty": 1, "tex": TEX_FISH_RARE, "bait": false},
	{"name": "Seaweed", "id": "bait_seaweed", "meta": "Umpan · Harga 5", "qty": 3, "tex": TEX_SEAWEED, "bait": true},
]

## Meta baris demo; umpan ambil harga terbaru dari DataManager (bukan hardcode).
func _item_meta(item: Dictionary) -> String:
	var id := str(item.get("id", ""))
	if id != "" and DataManager.BAITS.has(id):
		return "Umpan · Harga %d" % DataManager.price_of(id)
	return str(item["meta"])

func step_texts() -> Array:
	return STEP_TEXTS

func phase_seconds() -> Array:
	return PHASE_SECONDS

func phase_labels() -> Array:
	return PHASE_LABELS

func _apply_anim() -> void:
	_play_anim("idle_right", true)

func _player_pos() -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2(86, 142)
	var left_x := 20.0
	return Vector2(left_x + 66.0, size.y * 0.525)

func _selected_index() -> int:
	match _phase:
		0:
			return 0 if phase_progress() > 0.55 else -1
		1:
			return 0 if phase_progress() < 0.5 else 1
		2, 3:
			return 1
		4:
			return 0
		5:
			return 4
	return -1

func _qty_for(i: int) -> int:
	if i == 0 and _phase == 4 and phase_progress() > 0.5:
		return 5
	return int(ITEMS[i]["qty"])

func _active_bait() -> String:
	if _phase >= 3:
		return "Worm"
	if _phase == 2 and phase_progress() >= 0.45:
		return "Worm"
	return ""

func _bait_row_active() -> bool:
	return _phase >= 2

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Latar dunia redup supaya panel tas tetap menonjol.
	draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.18, 0.12))
	draw_rect(Rect2(w * 0.60, h * 0.06, w * 0.38, h * 0.88), Color(0.12, 0.28, 0.40))
	for i in 4:
		var wy := h * (0.16 + 0.18 * i)
		draw_line(Vector2(w * 0.63, wy), Vector2(w * 0.95, wy), Color(0.3, 0.5, 0.62, 0.35), 1.0)

	var panel := Rect2(12, 36, w - 24, h - 44)
	_draw_panel(panel, Color(0.13, 0.11, 0.09, 0.97), COL_BORDER)

	var left := Rect2(20, 44, 132, h - 60)
	_draw_panel(left, Color(0.19, 0.16, 0.13, 0.98), Color(0.42, 0.33, 0.22))
	_draw_profile(left)

	var area_x := left.end.x + 14.0
	var area_w := panel.end.x - area_x - 10.0
	var slot := 48.0
	var gap := 4.0
	var grid_w := 5.0 * slot + 4.0 * gap
	var grid_x := area_x + (area_w - grid_w) * 0.5
	var grid_y := panel.position.y + 10.0
	var selected := _selected_index()
	_draw_grid(grid_x, grid_y, slot, gap, selected)
	var detail_y := grid_y + 3.0 * (slot + gap) + 6.0
	var detail := Rect2(area_x, detail_y, area_w, panel.end.y - 8.0 - detail_y)
	_draw_detail(detail, selected)

	_draw_top_hints(w)

func _draw_profile(left: Rect2) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(left.position.x + 10, left.position.y + 19), "TAS",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD)
	draw_texture_rect(TEX_COIN, Rect2(left.position.x + 10, left.position.y + 28, 16, 16), false)
	draw_string(font, Vector2(left.position.x + 31, left.position.y + 41), "1.250",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_TEXT)

	# Bayangan pijakan sprite profil.
	draw_circle(Vector2(left.position.x + 66, size.y * 0.525 + 24.0), 20.0,
		Color(0.1, 0.08, 0.06, 0.55))

	var row1 := Rect2(left.position.x + 6, left.end.y - 56, left.size.x - 12, 24)
	_draw_equip_row(row1, TEX_ROD, "Pancingan (auto)", false, false)
	var row2 := Rect2(left.position.x + 6, left.end.y - 28, left.size.x - 12, 24)
	var bait := _active_bait()
	if bait != "":
		_draw_equip_row(row2, TEX_WORM, "Umpan: " + bait, _bait_row_active(), true)
	else:
		_draw_equip_row(row2, null, "Umpan: —", _bait_row_active(), false)

func _draw_equip_row(row: Rect2, tex: Texture2D, label: String, hot: bool, filled: bool) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(row, Color(0.15, 0.13, 0.11, 0.96) if not filled else Color(0.2, 0.25, 0.15, 0.96))
	draw_rect(row, COL_GOLD if hot else Color(0.42, 0.33, 0.22), false, 2.0 if hot else 1.0)
	if tex != null:
		_draw_tex(tex, Rect2(row.position.x + 4, row.position.y + 2, 20, 20))
	else:
		draw_line(Vector2(row.position.x + 14, row.position.y + 12),
			Vector2(row.position.x + 22, row.position.y + 12), Color(1, 1, 1, 0.5), 1.5)
	draw_string(font, Vector2(row.position.x + 28, row.position.y + 16), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, COL_GOLD if hot else COL_TEXT)

func _draw_grid(grid_x: float, grid_y: float, slot: float, gap: float, selected: int) -> void:
	var font := ThemeDB.fallback_font
	for i in 15:
		var col := i % 5
		var row := i / 5
		var s := Rect2(grid_x + col * (slot + gap), grid_y + row * (slot + gap), slot, slot)
		var filled := i < ITEMS.size()
		draw_rect(s, Color(0.17, 0.15, 0.12, 0.98) if filled else Color(0.11, 0.10, 0.09, 0.9))
		var hot := i == selected
		draw_rect(s, COL_GOLD if hot else Color(0.3, 0.25, 0.19), false, 3.0 if hot else 1.0)
		if not filled:
			continue
		var item: Dictionary = ITEMS[i]
		var tex := item["tex"] as Texture2D
		_draw_tex(tex, s.grow(-9))
		var qty := _qty_for(i)
		draw_string(font, Vector2(s.position.x + 4, s.end.y - 5), "x%d" % qty,
			HORIZONTAL_ALIGNMENT_RIGHT, s.size.x - 8, 10, Color(0.97, 0.97, 0.9, 0.95))
		if i == 0 and _phase == 4 and phase_progress() > 0.5:
			var plus := s.position + Vector2(s.size.x - 10, 2)
			draw_circle(plus, 9.0, Color(0.2, 0.55, 0.25, 0.95))
			draw_string(font, plus + Vector2(-7, 4), "+2",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func _draw_detail(detail: Rect2, selected: int) -> void:
	var font := ThemeDB.fallback_font
	_draw_panel(detail, Color(0.19, 0.16, 0.13, 0.98), Color(0.42, 0.33, 0.22))
	if selected < 0:
		var msg := "Tekan [B] untuk membuka tas" if _phase == 0 else "Pilih slot dengan panah / [WASD]"
		draw_string(font, Vector2(detail.position.x + 10, detail.position.y + 26), msg,
			HORIZONTAL_ALIGNMENT_LEFT, detail.size.x - 20, 11, Color(1, 1, 1, 0.75))
		return

	var item: Dictionary = ITEMS[selected]
	var tex := item["tex"] as Texture2D
	_draw_tex(tex, Rect2(detail.position.x + 5, detail.position.y + 9, 26, 26))
	draw_string(font, Vector2(detail.position.x + 36, detail.position.y + 17), str(item["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD)
	draw_string(font, Vector2(detail.position.x + 36, detail.position.y + 33), _item_meta(item),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.75))

	if bool(item["bait"]):
		var active := _active_bait()
		var is_active := active != "" and selected == 1
		var bait_hot := _phase == 2 or _phase == 3
		var b1 := Rect2(detail.end.x - 62, detail.position.y + 4, 56, 18)
		_draw_mini_button(b1, "Lepas" if is_active else "Pakai", bait_hot)
	var discard_hot := _phase == 5
	var b2 := Rect2(detail.end.x - 62, detail.position.y + 25, 56, 18)
	_draw_mini_button(b2, "Buang 1", discard_hot)

func _draw_mini_button(rect: Rect2, text: String, hot: bool) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, Color(0.27, 0.22, 0.14, 0.98) if hot else Color(0.17, 0.15, 0.12, 0.98))
	draw_rect(rect, COL_GOLD if hot else Color(0.42, 0.33, 0.22), false, 2.0 if hot else 1.0)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, rect.position.y + 13),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE if hot else COL_TEXT)

func _draw_top_hints(w: float) -> void:
	var font := ThemeDB.fallback_font
	match _phase:
		0:
			_draw_key(Vector2(w - 48, 4), "B", Vector2(26, 26), 14)
		1:
			var hint := "PANAH / WASD"
			var tw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var r := Rect2(w - tw - 26, 6, tw + 16, 22)
			draw_rect(r, COL_DARK, true)
			draw_rect(r, Color(0.42, 0.33, 0.22), false, 1.0)
			draw_string(font, Vector2(r.position.x + 8, r.position.y + 15), hint,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)
		2:
			_draw_key(Vector2(w - 48, 4), "E", Vector2(26, 26), 14)
		3:
			_draw_chip(w, "1 umpan aktif")
		4:
			_draw_chip(w, "Tertangkap → menumpuk")
		5:
			_draw_key(Vector2(w - 84, 4), "Esc", Vector2(36, 26), 11)
			_draw_key(Vector2(w - 46, 4), "B", Vector2(26, 26), 14)

func _draw_chip(w: float, text: String) -> void:
	var font := ThemeDB.fallback_font
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var r := Rect2(w - tw - 26, 6, tw + 16, 22)
	draw_rect(r, COL_DARK, true)
	draw_rect(r, COL_GOLD, false, 1.0)
	draw_string(font, Vector2(r.position.x + 8, r.position.y + 15), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GOLD)
