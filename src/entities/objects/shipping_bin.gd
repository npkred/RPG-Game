class_name ShippingBin
extends StaticBody2D
## The shipping bin of Hydra's farm (src/core/farm.gd). Walking up to it drops
## every crop the hero carries in, and each is paid for at once with its
## coins in data/items/crops.json. Its tip (pointing at it, or standing
## near) tells what it does and how many crops have been shipped.

const COIN_COLOR := Color(1.0, 0.86, 0.3)
const ICON: Texture2D = preload("res://assets/sprites/objects/shipping_bin.png")

@onready var _zone: Area2D = $Drop


func _ready() -> void:
	add_to_group(WorldTip.GROUP)
	_zone.body_entered.connect(_on_body_entered)


## Where it is in the room, for its tip.
func tip_area() -> Rect2:
	return Rect2(global_position + Vector2(-20, -36), Vector2(40, 40))


## Its tip: what it does and what has been shipped.
func world_tip() -> Dictionary:
	var carried := Farm.basket_count()
	var text := "DROP YOUR CROPS IN TO SELL THEM. SHIPPED SO FAR: %d." % Farm.shipped
	return {
		"icon": ICON,
		"title": "SHIPPING BIN",
		"text": text,
		"color": ScreenPage.GOLD,
		"hint": "WALK UP TO IT WITH %d CROPS" % carried if carried > 0 else "YOU CARRY NO CROPS",
	}


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	var count := Farm.basket_count()
	if count <= 0:
		return
	var coins := Farm.ship_all()
	Sound.play(&"coin")
	Sound.play(&"purchase", 0.0)
	FloatText.spawn(self, global_position + Vector2(0, -44), "+%d" % coins, COIN_COLOR, true)
	var crops := "1 CROP" if count == 1 else "%d CROPS" % count
	GameState.show_message("SHIPPED %s FOR %d COINS!" % [crops, coins])
