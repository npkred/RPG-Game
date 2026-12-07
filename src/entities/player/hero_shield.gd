class_name HeroShield
extends RefCounted
## The shield sold in the cottage. Once the hero owns it, an enemy shot that
## flies at the side the hero faces glances off with a clang instead of
## hurting, unless the hero is swinging the sword or charging a spin (the
## shield arm is busy then). Shots from behind or from the side still hurt.
## The hero's script asks try_block() before taking damage from a shot.

## A shot counts as coming at the front when its direction and the way the
## hero faces point against each other at least this much (1 = head on).
const FRONT := 0.4
## Where the shield is held, from the hero's feet.
const HOLD := Vector2(0, -22)
const SPARK_COLOR := Color(0.8, 0.92, 1.0)


## True when the hero's shield would stop this shot.
static func would_block(hero: Player, shot: HarmfulArea) -> bool:
	var enemy_shot := shot as EnemyShot
	if enemy_shot == null or not GameState.has_item(Items.SHIELD):
		return false
	if hero.is_attacking() or hero.is_charging():
		return false
	return enemy_shot.direction.dot(hero.facing) <= -FRONT


## Stops the shot if the shield can: it vanishes with a clang and a flash.
## Returns whether it was stopped.
static func try_block(hero: Player, shot: HarmfulArea) -> bool:
	if not would_block(hero, shot):
		return false
	var flash := ShieldFlash.new()
	flash.position = HOLD + hero.facing * 6.0
	flash.rotation = hero.facing.angle()
	hero.add_child(flash)
	var sparks := Debris.new()
	sparks.color = SPARK_COLOR
	sparks.pieces = 6
	sparks.speed = 110.0
	sparks.lifetime = 0.3
	sparks.spread = Vector2(3, 3)
	sparks.position = shot.position
	shot.get_parent().add_child(sparks)
	Sound.play(&"shield_block", 0.1)
	shot.queue_free()
	return true
