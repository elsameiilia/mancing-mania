extends CanvasLayer
## GameUI — akar UI global (autoload). Input B + panah tas + roda equip HUD
## (pilih pancingan/umpan) + sinkron GameManager.ui_open.

var hud: HUD
var bag: BagUI
var wheel: EquipWheelUI
var shop: ShopUI
var minigame: MinigameUI

var catch_popup: CatchPopup

func _ready() -> void:
	hud = HUD.new()
	add_child(hud)
	bag = BagUI.new()
	add_child(bag)
	wheel = EquipWheelUI.new()
	add_child(wheel)
	shop = ShopUI.new()
	add_child(shop)
	minigame = MinigameUI.new()
	add_child(minigame)
	catch_popup = CatchPopup.new()
	add_child(catch_popup)
	SignalBus.minigame_start.connect(open_minigame)

func _process(_delta: float) -> void:
	GameManager.ui_open = bag.visible or shop.visible or minigame.visible or wheel.visible

func _unhandled_input(event: InputEvent) -> void:
	if wheel.visible:
		if event.is_action_pressed("toggle_bag") or event.is_action_pressed("cancel_fishing"):
			wheel.close_with_sfx()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_bag"):
		if GameManager.fishing_active or shop.visible or minigame.visible:
			return
		toggle_bag()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel_fishing") and bag.visible:
		bag.close()
		SFX.play("ui")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel_fishing") and shop.visible:
		shop.close()
		get_viewport().set_input_as_handled()
	elif bag.visible:
		if event.is_action_pressed("equip_toggle"):
			bag.toggle_selected_bait()
			get_viewport().set_input_as_handled()
			return
		var dir := Vector2i.ZERO
		if event.is_action_pressed("move_left"):
			dir.x = -1
		elif event.is_action_pressed("move_right"):
			dir.x = 1
		elif event.is_action_pressed("move_up"):
			dir.y = -1
		elif event.is_action_pressed("move_down"):
			dir.y = 1
		if dir != Vector2i.ZERO:
			bag.move_selection(dir.x, dir.y)
			get_viewport().set_input_as_handled()

func toggle_bag() -> void:
	if wheel.visible:
		wheel.close_with_sfx()
		return
	if bag.visible:
		bag.close()
	else:
		bag.open()
	SFX.play("ui")

## Klik slot equip HUD: roda pilihan khusus pancingan ("rod") atau umpan ("bait").
func open_equip_wheel(kind: String) -> void:
	if bag.visible:
		bag.close()
	wheel.toggle(kind)
	SFX.play("ui")

func shop_visible() -> bool:
	return shop.visible

func open_shop(zone: Node = null) -> void:
	shop.open(zone)
	SFX.play("ui")

func close_shop() -> void:
	shop.close()

func open_minigame(item_id: String) -> void:
	minigame.open(item_id)

func cancel_minigame() -> void:
	minigame.force_close()
