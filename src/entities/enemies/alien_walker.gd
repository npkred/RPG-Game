class_name AlienWalker
extends Enemy
## The crystal walker: a living alien crystal on foot (the scene keeps the
## old name, alien_walker, so saves and bounties still count it).
## Top-down rooms: wanders, and chases the hero who comes close.
## Side-view rooms: walks back and forth and turns at walls and ledges.
## Close to the hero it attacks: it stops, crouches and glows red for a
## moment, then rams the hero (see foe_lunge.gd). A hit stops the wind-up.
## A walker whose speeds are set to 0 stands still and never attacks.
## Its picture has 4 frames: a walk cycle, frame 0 standing.

## Pixels walked per frame of the walk cycle.
const STRIDE := 7.0

@export var wander_speed: float = 55.0
@export var chase_speed: float = 95.0
## The hero is chased once closer than this many pixels.
@export var chase_distance: float = 220.0

var _wander_direction: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _patrol_direction: float = -1.0
var _turn_cooldown: float = 0.0
var _walked: float = 0.0
var _lunge: FoeLunge = FoeLunge.new()


func _move(delta: float) -> void:
	if side_view:
		_patrol(delta)
	else:
		_roam(delta)
	move_and_slide()
	if _lunge.phase == FoeLunge.Phase.WIND:
		_sprite.frame = 0
		return
	if velocity.x != 0.0:
		_sprite.flip_h = velocity.x > 0.0
	_walk_cycle(delta)


func _walk_cycle(delta: float) -> void:
	var speed := absf(get_real_velocity().x) if side_view else get_real_velocity().length()
	if speed < 5.0:
		_sprite.frame = 0
		return
	_walked += speed * delta
	_sprite.frame = int(_walked / STRIDE) % 4


func _on_hit(_kind: StringName) -> void:
	_lunge.interrupt(self)


func _roam(delta: float) -> void:
	if chase_speed > 0.0 and _lunge.update(self, delta):
		return
	var player := find_player()
	if player != null and global_position.distance_to(player.global_position) < chase_distance:
		velocity = global_position.direction_to(player.global_position) * chase_speed
		return
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.0, 2.5)
		if randf() < 0.7:
			_wander_direction = Vector2.from_angle(randf() * TAU)
		else:
			_wander_direction = Vector2.ZERO
	velocity = _wander_direction * wander_speed


func _patrol(delta: float) -> void:
	_turn_cooldown = maxf(_turn_cooldown - delta, 0.0)
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if is_on_floor() and wander_speed > 0.0 and _lunge.update(self, delta):
		return
	if is_on_floor() and _turn_cooldown <= 0.0:
		var room := Room.find_room(self)
		var ahead := global_position + Vector2(_patrol_direction * 18.0, 6.0)
		var no_ground := room != null and not room.is_solid_at(ahead)
		if is_on_wall() or no_ground:
			_patrol_direction = -_patrol_direction
			_turn_cooldown = 0.3
	velocity.x = _patrol_direction * wander_speed
