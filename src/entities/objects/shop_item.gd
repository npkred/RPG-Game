class_name ShopItem
extends Area2D
## Something for sale, with its price below it. Touching it buys it when the
## hero has enough coins (and enough alien scrap, at Hedda the smith's forge;
## with a Price of 0 it costs only scrap, like the coins Hedda gives for it).
## While the hero stands near it, or the mouse points at it, a tip tells what
## it is, what it does and what it costs (src/ui/hud/world_tip.gd).

## The colour of the tip's last line when the hero cannot pay.
const SHORT_COLOR := Color(1.0, 0.45, 0.4)

## The item sold: an id from src/core/items.gd, such as &"potion".
@export var item_id: StringName = &"potion"
## How many the hero gets for the price (coins, keys, potions).
@export_range(1, 99) var amount: int = 1
## Coins asked. 0: none (then set a Scrap Price).
@export_range(0, 999) var price: int = 20
## Alien scrap asked as well as the coins (Hedda the smith). 0: none.
@export_range(0, 99) var scrap_price: int = 0
## Empty: it can be bought again and again. A name (no other chest or door
## uses it): it is sold only once, and stays gone.
@export var sold_id: StringName = &""
## Only for sale once this has happened (an item id or a flag); until then it
## is not there. Empty: always.
@export var shown_if: StringName = &""
## And only once this has happened too (like Shown If). Empty: nothing more.
@export var also_shown_if: StringName = &""
## The picture above it. Empty: the item's own icon.
@export var picture: Texture2D = null
## The name in its tip. Empty: the item's name in data/world/items.json.
@export var tip_name: String = ""
## What its tip says it does. Empty: the item's words in
## data/world/items.json.
@export_multiline var tip_text: String = ""

var _age: float = 0.0
# True while waiting for Shown If: unseen, and touching it does nothing.
var _waiting: bool = false

@onready var _icon: Sprite2D = $Icon
@onready var _price: PixelText = $Price


func _ready() -> void:
	if sold_id != &"" and GameState.has_flag(sold_id):
		queue_free()
		return
	_icon.texture = picture if picture != null else Items.icon(item_id)
	_price.text = _cost().replace(" + ", "\n").replace(" COINS", "")
	_waiting = not _is_shown()
	visible = not _waiting
	add_to_group(WorldTip.GROUP)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _waiting:
		if not _is_shown():
			return
		_waiting = false
		visible = true
		var poof := Villager.POOF_SCENE.instantiate() as Node2D
		poof.position = position + Vector2(0, -16)
		get_parent().add_child(poof)
	_age += delta
	_icon.position.y = roundf(sin(_age * 3.0) * 2.0) - 22.0


## True once it is for sale (Shown If has happened).
func is_for_sale() -> bool:
	return not _waiting


## Where it is in the room, for its tip: the picture and the price.
func tip_area() -> Rect2:
	return Rect2(global_position + Vector2(-12, -34), Vector2(24, 44))


## Its tip: the picture, the name (and how many), what it does, the price,
## and whether the hero can pay it.
func world_tip() -> Dictionary:
	var entry := ItemsPage.item(item_id)
	# Hedda's tempering sells the better kind of an item the hero has.
	var later := sold_id != &"" and str(entry.get("later_if", "")) == str(sold_id)
	var prefix := "later_" if later else ""
	var title := tip_name if tip_name != "" else str(entry.get(prefix + "name", ""))
	if Items.is_counted(item_id):
		title += " X%d" % amount
	var words := tip_text if tip_text != "" else str(entry.get(prefix + "text", ""))
	var tip := {
		"icon": _icon.texture,
		"title": title,
		"text": Controls.fill_in(words + " PRICE: " + _cost() + "."),
		"color": ScreenPage.GOLD,
		"hint": "WALK INTO IT TO BUY IT",
	}
	var missing := _missing()
	if missing != "":
		tip["hint"] = "YOU NEED " + missing
		tip["hint_color"] = SHORT_COLOR
	return tip


func _is_shown() -> bool:
	return Journal.has_happened(str(shown_if)) and Journal.has_happened(str(also_shown_if))


func _on_body_entered(body: Node2D) -> void:
	if _waiting or not body.is_in_group(&"player"):
		return
	if GameState.coins < price or GameState.scrap < scrap_price:
		Sound.play(&"locked", 0.0)
		GameState.show_message(_short_message())
		return
	GameState.spend_coins(price)
	if scrap_price > 0:
		GameState.scrap -= scrap_price
		GameState.counters_changed.emit()
		Sound.play(&"anvil", 0.0)
	# Before the item: something sold once (Hedda's tempering) can change what
	# the item gives and says.
	if sold_id != &"":
		GameState.set_flag(sold_id)
	GameState.give_item(item_id, amount, false)
	Sound.play(&"purchase", 0.0)
	if Items.is_counted(item_id):
		GameState.show_message(_thanks())
	else:
		# Something kept for good: say what it does.
		Sound.play(&"item_get", 0.0)
		GameState.show_message("THANK YOU!\n" + Items.found_message(item_id, amount))
	if sold_id != &"":
		queue_free()


# The price in words: "50 COINS", "5 SCRAP" or "50 COINS + 5 SCRAP".
func _cost() -> String:
	if scrap_price <= 0:
		return "%d COINS" % price
	if price <= 0:
		return "%d SCRAP" % scrap_price
	return "%d COINS + %d SCRAP" % [price, scrap_price]


# What the hero still needs to pay the price ("12 MORE COINS AND 3 MORE
# SCRAP"), or "" when the hero can pay it.
func _missing() -> String:
	var parts := PackedStringArray()
	if GameState.coins < price:
		parts.append("%d MORE COINS" % (price - GameState.coins))
	if GameState.scrap < scrap_price:
		parts.append("%d MORE SCRAP" % (scrap_price - GameState.scrap))
	return " AND ".join(parts)


# What the hero is told after buying something counted (coins, keys...).
func _thanks() -> String:
	if scrap_price <= 0:
		return "THANK YOU! YOU PAID %s." % _cost()
	if price <= 0 and item_id == Items.COINS:
		return "A DEAL: %d SCRAP\nFOR %d COINS!" % [scrap_price, amount]
	return "THANK YOU!\nYOU PAID %s." % _cost()


# What the hero is told when the coins (or the scrap) are not enough.
func _short_message() -> String:
	if scrap_price <= 0:
		return (
			"THAT COSTS %d COINS.\nYOU HAVE %d. ENEMIES DROP\nCOINS, AND CHESTS HOLD THEM."
			% [price, GameState.coins]
		)
	var have := str(GameState.scrap)
	if price > 0:
		have = "%d AND %d" % [GameState.coins, GameState.scrap]
	return "THAT COSTS %s.\nYOU HAVE %s. BEATEN\nALIENS DROP SCRAP." % [_cost(), have]
