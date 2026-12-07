class_name Enemy
extends CharacterBody2D
## Shared code for every enemy: health, getting hit, knockback, flashing,
## dropping hearts or coins and dying.
##
## Each enemy type extends this script and only writes how it moves, in
## _move(). An enemy scene needs a Sprite2D called "Sprite" and a collision
## shape, and sits on the "enemies" collision layer (layer 3).

## Sent when the enemy dies.
signal died(enemy: Enemy)

## Pull of gravity in side-view rooms (pixels per second, per second).
const GRAVITY := 1100.0
const MAX_FALL_SPEED := 520.0
const HEART_SCENE: PackedScene = preload("res://src/entities/pickups/heart_pickup.tscn")
const COIN_SCENE: PackedScene = preload("res://src/entities/pickups/coin_pickup.tscn")
const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")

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
## On: ignores gravity in side-view rooms (bats, ghosts).
@export var flying: bool = false
## Bosses only: the name over the health bar at the top of the screen. An
## enemy with a Boss Name gets that bar; leave it empty for normal enemies.
@export var boss_name: String = ""

var health: int = 0
## True in side-view rooms. Read from the room when the enemy appears.
var side_view: bool = false

var _knockback: Vector2 = Vector2.ZERO
var _knockback_timer: float = 0.0
var _flash_timer: float = 0.0
var _dead: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	health = max_health
	add_to_group(&"enemies")
	if boss_name != "":
		add_to_group(&"bosses")
	var room := Room.find_room(self)
	if room != null:
		side_view = room.side_view
	# Walkers in side-view rooms need floors; everything else floats freely.
	if side_view and not flying:
		motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	else:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_enemy_ready()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_sprite.modulate = Color(2.5, 2.5, 2.5) if _flash_timer > 0.0 else Color.WHITE
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		velocity.x = _knockback.x
		if side_view and not flying:
			velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
		else:
			velocity.y = _knockback.y
		move_and_slide()
		return
	_move(delta)


## Called by swords and arrows. kind is &"sword" or &"arrow".
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if _dead:
		return
	health -= damage
	_flash_timer = 0.15
	var away := from_position.direction_to(global_position)
	if away == Vector2.ZERO:
		away = Vector2.UP
	_knockback = away * knockback_speed
	if side_view and not flying:
		velocity.y = -knockback_speed * 0.4
	_knockback_timer = 0.12
	_on_hit(kind)
	if health <= 0:
		die()
	else:
		Sound.play(&"enemy_hurt")


## False once the enemy is dying, so it cannot hurt the hero any more.
func is_harmful() -> bool:
	return not _dead


func die() -> void:
	if _dead:
		return
	_dead = true
	GameState.foes_defeated += 1
	Sound.play(&"enemy_die")
	died.emit(self)
	_on_death()
	var parent := get_parent()
	var poof := POOF_SCENE.instantiate() as Node2D
	poof.position = position + Vector2(0, -24)
	# Deferred: die() can run in the middle of a physics step, when new
	# collision areas (the heart) must not be added yet.
	parent.add_child.call_deferred(poof)
	if randf() < heart_drop_chance:
		var heart := HEART_SCENE.instantiate() as HeartPickup
		heart.position = position + Vector2(0, -4)
		heart.lifetime = 8.0
		parent.add_child.call_deferred(heart)
	elif randf() < coin_drop_chance:
		var coin := COIN_SCENE.instantiate() as CoinPickup
		coin.position = position + Vector2(0, -4)
		coin.value = coin_value
		coin.lifetime = 10.0
		parent.add_child.call_deferred(coin)
	queue_free()


## The hero, or null when there is none.
func find_player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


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
