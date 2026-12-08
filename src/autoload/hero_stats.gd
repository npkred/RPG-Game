extends Node
## The hero's experience, level and stats. Beaten creatures give experience
## (XP); enough XP raises the hero's level, and every new level gives one
## point to spend on the CHARACTER page of the pause menu, on one of four
## stats (each up to rank 5):
##
## - HEALTH: one more heart for each rank.
## - STAMINA: a longer stamina bar. Dashing and the spin attack use stamina;
##   it fills up again by itself a moment later.
## - ATTACK: a chance for each blow to be a critical hit (one more damage).
## - DEFENSE: a chance to block a blow and take no damage.
##
## A new level also fills every heart and the stamina bar. GameState saves
## and loads all of it with the adventure. With the Champion's Crest (the
## prize of the Champion's Trial), one heart mends every Mend Time seconds
## while no foe hurts the hero. This script is an autoload, so
## every other script can use it by its name, HeroStats.

## The XP, the level or the points to spend changed.
signal xp_changed
## The hero reached a new level.
signal leveled_up(new_level: int)
## A point was spent on a stat.
signal stats_changed
## The hero tried to dash or spin without enough stamina.
signal stamina_short

const HEALTH := &"health"
const STAMINA := &"stamina"
const ATTACK := &"attack"
const DEFENSE := &"defense"
## The four stats, in the order the CHARACTER page lists them.
const STATS: Array[StringName] = [HEALTH, STAMINA, ATTACK, DEFENSE]
const MAX_LEVEL := 21
const MAX_RANK := 5
## XP from level 1 to level 2; every level after that needs XP_STEP more.
const FIRST_LEVEL_XP := 25
const XP_STEP := 20
## The stamina bar at rank 0, and how much longer each STAMINA rank makes it.
const BASE_STAMINA := 100.0
const STAMINA_PER_RANK := 25.0
## Stamina filled per second, once STAMINA_REST seconds have passed since
## the hero last used some.
const STAMINA_REGEN := 45.0
const STAMINA_REST := 0.5
## Stamina used by a dash and by a spin attack.
const DASH_COST := 25.0
const SPIN_COST := 40.0
## Chance of a critical hit for each ATTACK rank, and of blocking a blow for
## each DEFENSE rank.
const CRITICAL_CHANCE := 0.2
const BLOCK_CHANCE := 0.1
const CRITICAL_COLOR := Color(1.0, 0.9, 0.3)
const BLOCK_COLOR := Color(0.7, 0.9, 1.0)
const MEND_COLOR := Color(0.55, 1.0, 0.55)

var level: int = 1
## XP gathered towards the next level.
var xp: int = 0
## Points not spent yet.
var points: int = 0
## The rank of each stat (0 to MAX_RANK), by stat.
var ranks: Dictionary[StringName, int] = {}
var stamina: float = BASE_STAMINA
## With the Champion's Crest: seconds without being hurt before a heart mends.
var mend_time: float = 8.0

var _rest_timer: float = 0.0
var _mend_timer: float = 0.0
var _last_health: int = 0


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	_rest_timer = maxf(_rest_timer - delta, 0.0)
	if _rest_timer <= 0.0 and stamina < max_stamina():
		stamina = minf(stamina + STAMINA_REGEN * delta, max_stamina())
	_mend(delta)
	# The plates of Hedda's mail mend too (src/core/armor.gd).
	Armor.mend(delta, get_tree().get_first_node_in_group(&"player") as Node2D)


## Back to level 1 with no points spent (a new game).
func reset() -> void:
	level = 1
	xp = 0
	points = 0
	for stat: StringName in STATS:
		ranks[stat] = 0
	stamina = max_stamina()
	_rest_timer = 0.0
	xp_changed.emit()
	stats_changed.emit()


## XP needed to go from the hero's level to the next one.
func xp_to_next_level() -> int:
	return FIRST_LEVEL_XP + XP_STEP * (level - 1)


## Gives XP. Enough of it raises the level, maybe more than once: each new
## level gives a point to spend and fills the hearts and the stamina bar.
func add_xp(amount: int) -> void:
	if amount <= 0 or level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= xp_to_next_level():
		xp -= xp_to_next_level()
		level += 1
		points += 1
		GameState.restore_full_health()
		stamina = max_stamina()
		leveled_up.emit(level)
	if level >= MAX_LEVEL:
		xp = 0
	xp_changed.emit()


func rank(stat: StringName) -> int:
	return ranks.get(stat, 0)


## True when a point can be spent on stat now.
func can_raise(stat: StringName) -> bool:
	return points > 0 and STATS.has(stat) and rank(stat) < MAX_RANK


## Spends a point on stat. Returns false (and spends nothing) when it cannot.
func raise(stat: StringName) -> bool:
	if not can_raise(stat):
		return false
	points -= 1
	ranks[stat] = rank(stat) + 1
	match stat:
		HEALTH:
			GameState.add_heart_container()
		STAMINA:
			stamina = max_stamina()
	stats_changed.emit()
	xp_changed.emit()
	return true


func max_stamina() -> float:
	return BASE_STAMINA + STAMINA_PER_RANK * rank(STAMINA)


## Uses up stamina (for a dash or a spin). Returns false, and uses nothing,
## when there is too little.
func use_stamina(cost: float) -> bool:
	if stamina < cost:
		stamina_short.emit()
		return false
	stamina -= cost
	_rest_timer = STAMINA_REST
	return true


## The chance (0 to 1) of a critical hit, from the ATTACK rank.
func critical_chance() -> float:
	return CRITICAL_CHANCE * rank(ATTACK)


## The chance (0 to 1) of blocking a blow, from the DEFENSE rank.
func block_chance() -> float:
	return BLOCK_CHANCE * rank(DEFENSE)


## The damage one of the hero's blows does to target: damage, or one more
## on a critical hit (ATTACK), which a creature shows with a word over it.
func strike(damage: int, target: Object) -> int:
	if randf() >= critical_chance():
		return damage
	if target is Enemy:
		var foe := target as Enemy
		FloatText.spawn(foe, foe.body_centre() + Vector2(0, -34), "CRIT!", CRITICAL_COLOR)
	return damage + 1


## Whether the hero blocks a blow (DEFENSE). hero: shows the word over them.
func blocks(hero: Node2D) -> bool:
	if randf() >= block_chance():
		return false
	FloatText.spawn(hero, hero.global_position + Vector2(0, -82), "BLOCK!", BLOCK_COLOR)
	return true


## Writes the level, the XP, the points and the ranks into a save file.
## (The hearts from HEALTH ranks are in GameState's own max_health.)
func save_into(file: ConfigFile) -> void:
	file.set_value("level", "level", level)
	file.set_value("level", "xp", xp)
	file.set_value("level", "points", points)
	for stat: StringName in STATS:
		file.set_value("level", String(stat), rank(stat))


## Reads what save_into() wrote (a save from before levels gives level 1).
func load_from(file: ConfigFile) -> void:
	reset()
	level = clampi(_number(file.get_value("level", "level", 1), 1), 1, MAX_LEVEL)
	xp = clampi(_number(file.get_value("level", "xp", 0), 0), 0, xp_to_next_level() - 1)
	points = maxi(_number(file.get_value("level", "points", 0), 0), 0)
	for stat: StringName in STATS:
		ranks[stat] = clampi(_number(file.get_value("level", String(stat), 0), 0), 0, MAX_RANK)
	stamina = max_stamina()
	xp_changed.emit()
	stats_changed.emit()


# The Champion's Crest at work: a heart mends after Mend Time seconds in which
# no foe hurt the hero, then another, until every heart is full.
func _mend(delta: float) -> void:
	var health := GameState.health
	# A blow starts the wait for the next heart all over again.
	if health < _last_health:
		_mend_timer = mend_time
	_last_health = health
	if not GameState.has_item(Items.CHAMPION_CREST) or health <= 0:
		return
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null or health >= GameState.max_health:
		_mend_timer = mend_time
		return
	_mend_timer -= delta
	if _mend_timer <= 0.0:
		_mend_timer = mend_time
		GameState.heal(1)
		FloatText.spawn(hero, hero.global_position + Vector2(0, -82), "+1", MEND_COLOR)


# A whole number from the save file, or fallback when it holds something else.
func _number(value: Variant, fallback: int) -> int:
	return value as int if value is int else fallback
