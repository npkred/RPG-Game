class_name Loot
extends RefCounted
## Hearts and coins left behind: by a defeated enemy, a cut plant or a broken
## pot. Every one of them uses drop() so they all behave the same.

const HEART_SCENE: PackedScene = preload("res://src/entities/pickups/heart_pickup.tscn")
const COIN_SCENE: PackedScene = preload("res://src/entities/pickups/coin_pickup.tscn")
## Seconds a dropped heart or coin stays before it fades away.
const HEART_LIFETIME := 8.0
const COIN_LIFETIME := 10.0
## With Doran's lucky charm, hearts are left this many times as often...
const CHARM_FACTOR := 2.0
## ...but never with a chance above this.
const CHARM_MAX_CHANCE := 0.8


## Maybe leaves a heart (chance heart_chance, 0 to 1) or, if not, maybe a
## coin worth coin_value (chance coin_chance) at position in parent.
## Returns the heart or coin, or null when nothing was dropped. It is added
## to parent a moment later (deferred): drops often happen in the middle of
## a physics step, when new collision areas must not be added yet.
static func drop(
	parent: Node, position: Vector2, heart_chance: float, coin_chance: float, coin_value: int = 1
) -> Node2D:
	var dropped: Node2D = null
	if randf() < heart_chance_for(heart_chance):
		var heart := HEART_SCENE.instantiate() as HeartPickup
		heart.lifetime = HEART_LIFETIME
		dropped = heart
	elif randf() < coin_chance:
		var coin := COIN_SCENE.instantiate() as CoinPickup
		coin.value = coin_value
		coin.lifetime = COIN_LIFETIME
		dropped = coin
	if dropped != null:
		dropped.position = position
		parent.add_child.call_deferred(dropped)
	return dropped


## The chance of a heart for a drop whose own chance is base: higher once the
## hero has Doran's lucky charm, half as high in Hero Mode.
static func heart_chance_for(base: float) -> float:
	var chance := base
	if base > 0.0 and GameState.has_item(Items.LUCKY_CHARM):
		chance = minf(base * CHARM_FACTOR, maxf(base, CHARM_MAX_CHANCE))
	return HeroMode.heart_chance(chance)
