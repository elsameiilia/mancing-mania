extends CanvasLayer
## GameUI — akar UI global (autoload). Input B/E + sinkron GameManager.ui_open.

var hud: HUD
var bag: BagUI
var shop: ShopUI
var minigame: MinigameUI

var catch_popup: CatchPopup

func _ready() -> void:
	hud = HUD.new()
	add_child(hud)
	bag = BagUI.new()
	add_child(bag)
	shop = ShopUI.new()
	add_child(shop)
	minigame = MinigameUI.new()
	add_child(minigame)
	catch_popup = CatchPopup.new()
	add_child(catch_popup)
	SignalBus.minigame_start.connect(open_minigame)

func _process(_delta: float) -> void:
	GameManager.ui_open = bag.visible or shop.visible or minigame.visible

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_bag"):
		if GameManager.fishing_active or shop.visible or minigame.visible:
			return
		toggle_bag()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("equip_toggle") and bag.visible:
		bag.equip_selected()
		get_viewport().set_input_as_handled()

func toggle_bag() -> void:
	if bag.visible:
		bag.close()
	else:
		bag.open()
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
