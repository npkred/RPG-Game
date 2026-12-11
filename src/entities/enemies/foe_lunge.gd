class_name FoeLunge
extends RefCounted
## The attack of a creature that rams or bites: when the hero comes within
## Reach it stops and winds up (it crouches, shakes and glows red, see
## Enemy.wind_up) for Wind Time seconds, then leaps at the hero, then rests a
## moment before it can do it again. A hit while it winds up stops the
## attack. A creature's script makes one and calls update() every frame.

enum Phase { READY, WIND, LUNGE, REST }

## How close (pixels) the hero must be before it attacks.
var reach: float = 72.0
var wind_time: float = 0.45
var lunge_time: float = 0.22
var lunge_speed: float = 300.0
var rest_time: float = 0.7
var phase: Phase = Phase.READY

var _timer: float = 0.0
var _direction: Vector2 = Vector2.ZERO


## While it winds up, lunges or rests: sets foe's velocity (only across in a
## side-view room) and returns true. Returns false when foe moves its own way.
func update(foe: Enemy, delta: float) -> bool:
	_timer -= delta
	match phase:
		Phase.READY:
			var hero := foe.find_player()
			if hero == null or hero.is_dead() or not _within_reach(foe, hero):
				return false
			phase = Phase.WIND
			_timer = wind_time
			Sound.play(&"growl", 0.15, -6.0)
		Phase.WIND:
			foe.wind_up = 1.0 - maxf(_timer, 0.0) / wind_time
			if _timer <= 0.0:
				foe.wind_up = 0.0
				phase = Phase.LUNGE
				_timer = lunge_time
				_direction = _aim(foe)
		Phase.LUNGE:
			if _timer <= 0.0:
				phase = Phase.REST
				_timer = rest_time
		Phase.REST:
			if _timer <= 0.0:
				phase = Phase.READY
	var speed := lunge_speed if phase == Phase.LUNGE else 0.0
	if foe.side_view:
		foe.velocity.x = _direction.x * speed
	else:
		foe.velocity = _direction * speed
	return true


## A blow lands: a wind-up is broken off (and the rest starts).
func interrupt(foe: Enemy) -> void:
	if phase == Phase.WIND:
		foe.wind_up = 0.0
		phase = Phase.REST
		_timer = rest_time


func _within_reach(foe: Enemy, hero: Player) -> bool:
	var gap := hero.global_position - foe.global_position
	if foe.side_view and absf(gap.y) > 40.0:
		return false
	return gap.length() < reach


func _aim(foe: Enemy) -> Vector2:
	var hero := foe.find_player()
	if hero == null:
		return Vector2.ZERO
	var towards := foe.global_position.direction_to(hero.global_position)
	if foe.side_view:
		return Vector2(signf(towards.x), 0.0)
	return towards
