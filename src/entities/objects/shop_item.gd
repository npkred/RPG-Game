class_name ShopItem
extends Area2D
## Something for sale, with its price below it. Touching it buys it when the
## hero has enough coins.

## The item sold: an id from src/core/items.gd, such as &"potion".
@export var item_id: StringName = &"potion"
## How many the hero gets for the price (coins, keys, potions).
@export_range(1, 99) var amount: int = 1
@export_range(1, 999) var price: int = 20
## Empty: it can be bought again and again. A name (no other chest or door
## uses it): it is sold only once, and stays gone.
@export var sold_id: StringName = &""

var _age: float = 0.0

@onready var _icon: Sprite2D = $Icon
@onready var _price: PixelText = $Price


func _ready() -> void:
	if sold_id != &"" and GameState.has_flag(sold_id):
		queue_free()
		return
	_icon.texture = Items.icon(item_id)
	_price.text = str(price)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_icon.position.y = roundf(sin(_age * 3.0) * 2.0) - 22.0


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	if not GameState.spend_coins(price):
		Sound.play(&"locked", 0.0)
		GameState.show_message(
			(
				"THAT COSTS %d COINS.\nYOU HAVE %d. ENEMIES DROP\nCOINS, AND CHESTS HOLD THEM."
				% [price, GameState.coins]
			)
		)
		return
	GameState.give_item(item_id, amount, false)
	Sound.play(&"purchase", 0.0)
	if Items.is_counted(item_id):
		GameState.show_message("THANK YOU! YOU PAID %d COINS." % price)
	else:
		# Something kept for good: say what it does.
		Sound.play(&"item_get", 0.0)
		GameState.show_message("THANK YOU!\n" + Items.found_message(item_id, amount))
	if sold_id != &"":
		GameState.set_flag(sold_id)
		queue_free()
