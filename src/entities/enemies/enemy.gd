class_name Enemy
extends CharacterBody2D
## Shared code for every enemy: health, getting hit, knockback, flashing,
## bleeding, dropping hearts, coins or scrap iron and dying (in a burst of blood and
## gore, see src/effects/gore.gd), which gives the hero experience (XP, see
## src/autoload/hero_stats.gd).
##
## Each enemy type extends this script and only writes how it moves, in
## _move(). An enemy scene needs a Sprite2D called "Sprite" and a collision
## shape, and sits on the "enemies" collision layer (layer 3).
##
## The hero's grapple dazes a creature for a moment (see daze()).
##
## Now and then a room has an elite: one of its ordinary creatures is tougher
## than the rest of its kind and glows gold (see make_elite()).

## Sent when the enemy dies.
signal died(enemy: Enemy)

const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
## XP for each heart of Max Health, for a normal enemy and for a boss.
const XP_PER_HEART := 5
const XP_PER_BOSS_HEART := 10
const XP_COLOR := Color(0.6, 1.0, 0.55)
## The chance (0 to 1) that a room has an elite when the hero comes in.
const ELITE_CHANCE := 0.15
## The chance outdoors at night (src/core/day_night.gd): elites like the dark.
const ELITE_NIGHT_CHANCE := 0.3
## An elite has this many times the health of its kind, and gives this many
## times the XP.
const ELITE_HEALTH := 3
const ELITE_XP := 4
## The coins a beaten elite leaves, each worth twice its Coin Value.
const ELITE_COINS := 4
## The pieces of scrap iron a beaten elite leaves, if its kind leaves scrap.
const ELITE_SCRAP := 3
const ELITE_COLOR := Color(1.0, 0.82, 0.25)
## Hearts a creature loses when the hero's finisher slams it into a wall.
const SLAM_DAMAGE := 1
## How high (pixels) a thrown creature flies at the top of its arc.
const THROW_HEIGHT := 12.0
const SLAM_COLOR := Color(1.0, 0.75, 0.3)
const ELITE_SHADER: Shader = preload("res://assets/shaders/elite_outline.gdshader")
## A dazed creature is tinted this colour and sways this far (radians).
const DAZED_COLOR := Color(0.75, 0.8, 1.25)
const DAZED_SWAY := 0.18
const DAZED_STAR := Color(1.0, 0.92, 0.45)

## Off: no elites appear by themselves (the tests and the screenshots switch
## it off; make_elite() still works).
static var elites_appear: bool = true
## Off: beaten foes leave no scrap iron (the tests and the screenshots
## switch it off, so no message about it pops up where it is not expected).
static var scrap_drops: bool = true

@export var max_health: int = 2
## Hearts the hero loses when touching this enemy.
@export var contact_damage: int = 1
## How hard a hit pushes the enemy back. 0 = it does not move when hit.
@export var knockback_speed: float = 200.0
## Chance (0 to 1) of leaving a small heart behind.
@export_range(0.0, 1.0) var heart_drop_chance: float = 0.3
## Chance (0 to 1) of leaving a coin behind when no heart drops.
@export_range(0.0, 1.0) var coin_drop_chance: float = 0.5
## Coins the dropped coin is worth.
@export var coin_value: int = 1
## The colour of its blood (red for most creatures, green sap for plants
## and slimes). Alpha 0: it does not bleed (a machine), and it vanishes in a puff.
@export var blood_color: Color = Gore.RED
## Bosses only: the name over the health bar at the top of the screen. An
## enemy with a Boss Name gets that bar; leave it empty for normal enemies.
@export var boss_name: String = ""
## Bosses only: a few words about it, under its name on the title card shown
## when the fight starts (src/ui/hud/boss_intro.gd).
@export var boss_title: String = ""
## XP the hero gets for beating it. -1: worked out from Max Health (5 for
## each heart, 10 for a boss).
@export var xp_reward: int = -1
## Off: this creature is never picked as an elite (an egg, for example).
## Bosses never are.
@export var can_be_elite: bool = true
## On: always an elite (such as the guards of the smugglers' hoard).
@export var always_elite: bool = false
## Chance (0 to 1) of leaving a piece of scrap iron (corsairs and their kit; Hedda the
## smith forges it, src/core/armor.gd). An elite of a kind with a chance
## leaves ELITE_SCRAP pieces. 0: never.
@export_range(0.0, 1.0) var scrap_chance: float = 0.0

var health: int = 0
## True for an elite (see make_elite()).
var elite: bool = false
## How far into an attack's wind-up it is, from 0 (none) to 1 (about to
## strike). A creature's script sets it while getting ready to strike; the
## creature then crouches, shakes and glows red, so the hero sees it coming.
var wind_up: float = 0.0

var _knockback: Vector2 = Vector2.ZERO
var _knockback_timer: float = 0.0
var _flash_timer: float = 0.0
var _dead: bool = false
var _elite_xp: int = 0
var _launched: bool = false
var _launch_time: float = 0.0
var _sprite_scale: Vector2 = Vector2.ONE
var _winding: bool = false
var _daze_timer: float = 0.0
var _daze_stars: Node2D = null

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	# Tougher in Hero Mode (src/core/hero_mode.gd).
	max_health = HeroMode.foe_health(max_health)
	health = max_health
	add_to_group(&"enemies")
	if boss_name != "":
		add_to_group(&"bosses")
	var room := Room.find_room(self)
	if room != null:
		room.track_enemy(self)
	_sprite_scale = _sprite.scale
	if boss_name == "":
		add_child(FoeHealthBar.new())
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_enemy_ready()
	if always_elite:
		make_elite.call_deferred()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_sprite.modulate = Color(2.5, 2.5, 2.5) if _flash_timer > 0.0 else Color.WHITE
	_show_wind_up()
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		velocity = _knockback
		move_and_slide()
		if _launched:
			_fly(_knockback_timer <= 0.0 or _hit_something())
		return
	if _daze_timer > 0.0:
		_dazed(delta)
		return
	_move(delta)


## Called by swords and arrows. kind is &"sword" or &"arrow".
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if _dead:
		return
	health -= damage
	# Above the "+10 XP" of a beaten creature, under the "CRIT!" of a critical hit.
	FloatText.spawn_damage(self, body_centre() + Vector2(0, -22), damage)
	_flash_timer = 0.15
	var away := from_position.direction_to(global_position)
	if away == Vector2.ZERO:
		away = Vector2.UP
	_knockback = away * knockback_speed
	_knockback_timer = 0.12
	Gore.spurt(
		self, body_centre(), global_position, away, blood_color, 16 if kind == &"sword" else 12
	)
	_on_hit(kind)
	if health <= 0:
		die()
	else:
		Sound.play(&"enemy_hurt")


## Thrown back from from_position, factor times as hard as by a plain hit,
## for seconds (the hero's finisher). A boss, and a creature that no hit
## moves, stays where it is.
func launch(from_position: Vector2, factor: float, seconds: float) -> void:
	if _dead or boss_name != "" or knockback_speed <= 0.0:
		return
	var away := from_position.direction_to(global_position)
	if away == Vector2.ZERO:
		away = Vector2.UP
	_knockback = away * knockback_speed * factor
	_knockback_timer = seconds
	_launch_time = seconds
	_launched = true


## Dazed by the grapple for seconds: the creature stands still and sways,
## and touching it does not hurt the hero (see is_dazed()). Bosses shrug it
## off.
func daze(seconds: float) -> void:
	if _dead or boss_name != "":
		return
	_daze_timer = maxf(_daze_timer, seconds)
	wind_up = 0.0
	if _daze_stars == null:
		_daze_stars = Node2D.new()
		_daze_stars.z_index = 2
		_daze_stars.draw.connect(_draw_daze_stars)
		add_child(_daze_stars)
	_daze_stars.position = Vector2(0, body_centre().y - global_position.y - body_size() * 0.5 - 7)
	_daze_stars.show()


## True while dazed by the grapple.
func is_dazed() -> bool:
	return _daze_timer > 0.0 and not _dead


## False once the enemy is dying, so it cannot hurt the hero any more.
func is_harmful() -> bool:
	return not _dead


## False once the enemy has been beaten.
func is_alive() -> bool:
	return not _dead


func die() -> void:
	if _dead:
		return
	_dead = true
	if _daze_stars != null:
		_daze_stars.hide()
	GameState.foes_defeated += 1
	if elite:
		GameState.elites_defeated += 1
	Bestiary.note_defeat(self)
	var xp := experience()
	if xp > 0:
		HeroStats.add_xp(xp)
		FloatText.spawn(self, body_centre() + Vector2(0, -10), "+%d XP" % xp, XP_COLOR)
	Sound.play(&"enemy_die")
	died.emit(self)
	_on_death()
	var parent := get_parent()
	if boss_name != "":
		# A boss shakes, flashes and bleeds for a moment before it bursts.
		BossFall.leave(self, _sprite, _frame_rect())
	elif Gore.shows(blood_color):
		_burst()
	else:
		var poof := POOF_SCENE.instantiate() as Node2D
		poof.position = position + Vector2(0, -24)
		# Deferred: die() can run in the middle of a physics step, when new
		# collision areas (the heart) must not be added yet.
		parent.add_child.call_deferred(poof)
	Loot.drop(parent, position + Vector2(0, -4), heart_drop_chance, coin_drop_chance, coin_value)
	if elite:
		# A ring of coins round where it fell.
		for i: int in ELITE_COINS:
			var spot := position + Vector2.from_angle(TAU * i / ELITE_COINS) * 16.0
			Loot.drop(parent, spot + Vector2(0, -4), 0.0, 1.0, coin_value * 2)
	if scrap_chance > 0.0 and scrap_drops:
		var scrap := ELITE_SCRAP if elite else (1 if randf() < scrap_chance else 0)
		Loot.drop_scrap(parent, position + Vector2(8, -2), scrap)
	queue_free()


## The XP the hero gets for beating it.
func experience() -> int:
	if elite:
		return _elite_xp
	if xp_reward >= 0:
		return xp_reward
	return max_health * (XP_PER_BOSS_HEART if boss_name != "" else XP_PER_HEART)


## Now and then (chance, from 0 to 1) makes one of these creatures an elite,
## never a boss or one with Can Be Elite off. Room calls this when the hero
## comes in. Returns the elite, or null.
static func pick_elite(foes: Array[Enemy], chance: float = ELITE_CHANCE) -> Enemy:
	if not elites_appear or randf() >= chance:
		return null
	var picks: Array[Enemy] = []
	for foe: Enemy in foes:
		if foe.can_be_elite and not foe.elite and foe.boss_name == "" and foe.is_alive():
			picks.append(foe)
	if picks.is_empty():
		return null
	var chosen := picks[randi() % picks.size()]
	chosen.make_elite()
	return chosen


## Makes this creature an elite of its kind: three times the health, a heart
## more damage, harder to push back, four times the XP and a ring of coins
## when beaten. It glows gold and sparkles, and says "ELITE!" as it appears.
func make_elite() -> void:
	if elite or boss_name != "" or _dead:
		return
	_elite_xp = experience() * ELITE_XP
	elite = true
	max_health *= ELITE_HEALTH
	health = max_health
	contact_damage += 1
	knockback_speed *= 0.6
	var glow := ShaderMaterial.new()
	glow.shader = ELITE_SHADER
	_sprite.material = glow
	add_child(EliteGlow.new())
	FloatText.spawn(self, body_centre() + Vector2(0, -30), "ELITE!", ELITE_COLOR, true)


## The top middle of its picture, in its own coordinates: where its health
## bar goes.
func head_top() -> Vector2:
	var rect := _sprite.get_rect()
	var top := _sprite.to_global(Vector2(rect.get_center().x, rect.position.y))
	return to_local(top)


## The middle of its picture, in the room: where blood spurts from.
func body_centre() -> Vector2:
	return _sprite.to_global(_sprite.get_rect().get_center())


## How big it looks, in pixels (the longer side of its picture).
func body_size() -> float:
	var size := _sprite.get_rect().size * _sprite.global_scale.abs()
	return maxf(size.x, size.y)


## The hero, or null when there is none.
func find_player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


# Thrown by the hero's finisher (launch()): its picture rises and comes down
# in an arc while it flies (its shadow stays on the ground), and lands when
# the throw is over.
func _fly(landed: bool) -> void:
	if landed or _launch_time <= 0.0:
		_launched = false
		_sprite.position.y = 0.0
		return
	var flown := 1.0 - _knockback_timer / _launch_time
	_sprite.position.y = -roundf(THROW_HEIGHT * sin(PI * clampf(flown, 0.0, 1.0)))


# Thrown by the hero's finisher (launch()): did it slam into a wall? Then
# the slam takes one more heart.
func _hit_something() -> bool:
	if not is_on_wall() or get_wall_normal().dot(_knockback.normalized()) > -0.5:
		return false
	_knockback_timer = 0.0
	health -= SLAM_DAMAGE
	_flash_timer = 0.15
	FloatText.spawn(self, body_centre() + Vector2(0, -34), "SLAM!", SLAM_COLOR)
	FloatText.spawn_damage(self, body_centre() + Vector2(0, -22), SLAM_DAMAGE)
	Sound.play(&"heavy_hit", 0.08, -4.0)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(3.0, 0.15)
	if health <= 0:
		die()
	return true


# Getting ready to strike (wind_up above 0): squashed down, shaking and
# glowing red, more and more until the blow.
# Stands still and sways while dazed; looks itself again after.
func _dazed(delta: float) -> void:
	_daze_timer = maxf(_daze_timer - delta, 0.0)
	velocity = Vector2.ZERO
	if _daze_timer > 0.0:
		_sprite.rotation = sin(_daze_timer * 14.0) * DAZED_SWAY
		if _flash_timer <= 0.0:
			_sprite.modulate = DAZED_COLOR
		_daze_stars.queue_redraw()
	else:
		_sprite.rotation = 0.0
		_daze_stars.hide()


# Three little stars circle over a dazed creature's head.
func _draw_daze_stars() -> void:
	for i: int in 3:
		var angle := _daze_timer * 7.0 + TAU * i / 3.0
		var spot := Vector2(cos(angle) * 10.0, sin(angle) * 3.0).round()
		var star := DAZED_STAR if sin(angle) > 0.0 else DAZED_STAR.darkened(0.3)
		_daze_stars.draw_rect(Rect2(spot + Vector2(-1, -1), Vector2(3, 3)), star)
		_daze_stars.draw_rect(Rect2(spot + Vector2(-2, 0), Vector2(5, 1)), star)
		_daze_stars.draw_rect(Rect2(spot + Vector2(0, -2), Vector2(1, 5)), star)


func _show_wind_up() -> void:
	if wind_up <= 0.0:
		if _winding:
			_winding = false
			_sprite.scale = _sprite_scale
			_sprite.position.x = 0.0
		return
	_winding = true
	var amount := clampf(wind_up, 0.0, 1.0)
	_sprite.scale = _sprite_scale * Vector2(1.0 + 0.14 * amount, 1.0 - 0.14 * amount)
	_sprite.position.x = roundf(sin(Time.get_ticks_msec() * 0.06) * amount * 1.5)
	if _flash_timer <= 0.0:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
		_sprite.modulate = Color(
			1.0 + amount * (0.6 + 0.6 * pulse), 1.0 - 0.4 * amount, 1.0 - 0.4 * amount
		)


# Bursts in blood and gore, torn into pieces of its picture.
func _burst() -> void:
	var spot := body_centre()
	Gore.burst(
		self, spot, global_position, blood_color, body_size(), _sprite.texture, _frame_rect()
	)


# The part of its picture it shows now (Rect2() without a picture).
func _frame_rect() -> Rect2:
	if _sprite.texture == null:
		return Rect2()
	var whole := Rect2(Vector2.ZERO, _sprite.texture.get_size())
	if _sprite.region_enabled:
		whole = _sprite.region_rect
	var size := whole.size / Vector2(_sprite.hframes, _sprite.vframes)
	var row := floorf(float(_sprite.frame) / float(_sprite.hframes))
	var cell := Vector2(_sprite.frame - row * _sprite.hframes, row)
	return Rect2(whole.position + cell * size, size)


## Override in an enemy script: runs once when the enemy appears.
func _enemy_ready() -> void:
	pass


## Override in an enemy script: set velocity and call move_and_slide().
func _move(_delta: float) -> void:
	pass


## Override in an enemy script: runs on every hit (kind: &"sword" or &"arrow").
func _on_hit(_kind: StringName) -> void:
	pass


## Override in an enemy script: runs once when the enemy dies.
func _on_death() -> void:
	pass
