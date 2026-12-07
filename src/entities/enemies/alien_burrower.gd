class_name AlienBurrower
extends Enemy
## An alien worm that tunnels under the forest floor. While buried it is only
## a heap of dirt creeping towards the hero: nothing can hit it and it does
## not hurt. Near the hero it bursts out, opens its glowing mouth and spits a
## glob at the hero, then digs back down. Strike it while it is up: a hit
## sends it back underground at once, so it takes a visit or two to beat.

enum State { BURIED, RISING, UP, SINKING }

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
## Where the spit comes from: the mouth, from the burrower's feet.
const MOUTH := Vector2(0, -38)
## The collision layer it is on while it is out of the ground (enemies).
const OUT_LAYER := 4
const DIRT_COLOR := Color(0.47, 0.33, 0.21)

## How fast it tunnels towards the hero (pixels per second).
@export var tunnel_speed: float = 55.0
## It only comes up when the hero is closer than this many pixels...
@export var surface_range: float = 130.0
## ...and stops tunnelling this close, so it never comes up under the hero.
@export var keep_away: float = 52.0
## Seconds at least spent underground between two visits.
@export var buried_time: float = 1.6
## Seconds it stays up. It spits halfway.
@export var up_time: float = 1.8
## Seconds it takes to rise out of the ground or sink into it.
@export var dig_time: float = 0.35
@export var shot_speed: float = 140.0

## What it is doing now (the tests read it).
var state: State = State.BURIED
## Globs spat so far (the tests read it).
var shots_fired: int = 0

var _timer: float = 0.0
var _spat: bool = false
var _wobble: float = 0.0
var _room: Room = null


func _enemy_ready() -> void:
	_room = Room.find_room(self)
	_set_state(State.BURIED)


func _move(delta: float) -> void:
	_timer -= delta
	velocity = Vector2.ZERO
	match state:
		State.BURIED:
			_tunnel(delta)
		State.RISING:
			if _timer <= 0.0:
				_set_state(State.UP)
		State.UP:
			# The mouth glows open just before and after the spit.
			var to_spit := _timer - up_time * 0.5
			_sprite.frame = 3 if to_spit < 0.3 and to_spit > -0.2 else 2
			if not _spat and to_spit <= 0.0:
				_spit()
			if _timer <= 0.0:
				_set_state(State.SINKING)
		State.SINKING:
			if _timer <= 0.0:
				_set_state(State.BURIED)


## Nothing can hit it while it is under the ground.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if state == State.BURIED:
		return
	super.take_hit(damage, from_position, kind)


## Touching the heap of dirt does not hurt.
func is_harmful() -> bool:
	return super.is_harmful() and state != State.BURIED


## Makes it come up now, wherever it is (the tests use it).
func surface() -> void:
	if state == State.BURIED:
		_set_state(State.RISING)


func _on_hit(_kind: StringName) -> void:
	# A hit scares it back under the ground.
	if state != State.SINKING:
		_set_state(State.SINKING)


func _tunnel(delta: float) -> void:
	var hero := find_player()
	if hero != null:
		var to_hero := hero.global_position - global_position
		var distance := to_hero.length()
		if distance > keep_away:
			velocity = to_hero / distance * tunnel_speed
		if _timer <= 0.0 and distance <= surface_range and _can_surface():
			_set_state(State.RISING)
			return
	move_and_slide()
	# The heap of dirt shivers while it moves.
	_wobble += delta
	var moving := velocity.length() > 1.0
	_sprite.position.x = roundf(sin(_wobble * 24.0)) if moving else 0.0


# Not in water or lava.
func _can_surface() -> bool:
	if _room == null:
		return true
	return not _room.is_water_at(global_position) and not _room.is_hazard_at(global_position)


func _set_state(next: State) -> void:
	state = next
	_sprite.position.x = 0.0
	match next:
		State.BURIED:
			_timer = buried_time
			collision_layer = 0
			_sprite.frame = 0
		State.RISING:
			_timer = dig_time
			collision_layer = OUT_LAYER
			_sprite.frame = 1
			_kick_up_dirt()
		State.UP:
			_timer = up_time
			_spat = false
			_sprite.frame = 2
		State.SINKING:
			_timer = dig_time
			_sprite.frame = 1
			_kick_up_dirt()


func _spit() -> void:
	_spat = true
	var hero := find_player()
	if hero == null:
		return
	var aim := (global_position + MOUTH).direction_to(hero.global_position + Vector2(0, -20))
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = aim
	shot.speed = shot_speed
	shot.position = position + MOUTH + aim * 8.0
	get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.15, -4.0)
	shots_fired += 1


func _kick_up_dirt() -> void:
	Sound.play(&"burrow", 0.15)
	var dirt := Debris.new()
	dirt.color = DIRT_COLOR
	dirt.pieces = 8
	dirt.speed = 90.0
	dirt.lifetime = 0.45
	dirt.spread = Vector2(10, 3)
	dirt.position = position + Vector2(0, -4)
	get_parent().add_child(dirt)
