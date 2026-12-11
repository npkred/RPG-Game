class_name Swooper
extends Enemy
## A cinder bat of Ember Isle. Hangs still until the hero comes close,
## shivers and glows red for a moment, swoops at the hero, then flutters back
## to its perch.
## Its picture has 4 frames of its wings flapping (faster in a swoop).

@export var swoop_speed: float = 160.0
@export var return_speed: float = 85.0
## Swoops once the hero is closer than this many pixels.
@export var notice_distance: float = 190.0
@export var swoop_time: float = 1.2
## Seconds it shivers before a swoop.
@export var wind_time: float = 0.35

var _home: Vector2 = Vector2.ZERO
var _swoop_timer: float = 0.0
var _rest_timer: float = 0.0
var _wind_timer: float = 0.0
var _age: float = 0.0


func _enemy_ready() -> void:
	_home = global_position


func _move(delta: float) -> void:
	_age += delta
	_rest_timer = maxf(_rest_timer - delta, 0.0)
	var player := find_player()
	if _wind_timer > 0.0:
		_wind_timer -= delta
		wind_up = 1.0 - maxf(_wind_timer, 0.0) / wind_time
		velocity = Vector2.ZERO
		if _wind_timer <= 0.0:
			wind_up = 0.0
			_swoop_timer = swoop_time
	elif _swoop_timer > 0.0:
		_swoop_timer -= delta
		if player != null:
			var target := player.global_position + Vector2(0, -36)
			velocity = global_position.direction_to(target) * swoop_speed
		if _swoop_timer <= 0.0:
			_rest_timer = 1.0
	elif player != null and _rest_timer <= 0.0 and _is_close(player):
		_wind_timer = wind_time
	else:
		var to_home := _home - global_position
		if to_home.length() > 2.0:
			velocity = to_home.normalized() * return_speed
		else:
			velocity = Vector2(0.0, sin(_age * 6.0) * 10.0)
	move_and_slide()
	if velocity.x != 0.0:
		_sprite.flip_h = velocity.x > 0.0
	_sprite.frame = int(_age * (16.0 if _swoop_timer > 0.0 else 10.0)) % 4


func _is_close(player: Player) -> bool:
	return global_position.distance_to(player.global_position) < notice_distance
