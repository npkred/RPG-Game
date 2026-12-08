class_name HeroMode
extends RefCounted
## Hero Mode: a harder way to play the adventure again. Once an adventure has
## been won (a save slot with a star), NEW GAME on the title screen asks
## NORMAL or HERO MODE after a slot is picked. In Hero Mode foes have half as
## much health again (and give half as much XP again), every blow costs the
## hero twice the hearts, and foes, plants and pots leave hearts half as often.
##
## The choice is saved with the adventure as the flag FLAG, and the title
## shows "(HERO)" in that slot's line.

## The saved flag of an adventure played in Hero Mode.
const FLAG := &"hero_mode"
## Foes' health is multiplied by this (rounded up).
const HEALTH_FACTOR := 1.5
## The hearts each blow costs the hero are multiplied by this.
const DAMAGE_FACTOR := 2
## The chance of a dropped heart is multiplied by this.
const HEART_FACTOR := 0.5

## Set by the title screen: the next new game is played in Hero Mode.
static var chosen: bool = false


## True while the adventure being played is in Hero Mode.
static func is_on() -> bool:
	return GameState.has_flag(FLAG)


## True once Hero Mode can be chosen: some save slot holds a won adventure.
static func is_unlocked() -> bool:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		if SaveSlots.is_won(slot):
			return true
	return false


## Called when a new game starts: marks it as Hero Mode if that was chosen.
static func start_game() -> void:
	if chosen:
		GameState.set_flag(FLAG)
	chosen = false


## A foe's health in the adventure being played.
static func foe_health(health: int) -> int:
	return ceili(health * HEALTH_FACTOR) if is_on() else health


## The hearts a blow of amount costs the hero in the adventure being played.
static func blow(amount: int) -> int:
	return amount * DAMAGE_FACTOR if is_on() else amount


## The chance of a dropped heart whose usual chance is chance.
static func heart_chance(chance: float) -> float:
	return chance * HEART_FACTOR if is_on() else chance
