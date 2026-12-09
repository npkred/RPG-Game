class_name BossFall
extends Node2D
## The last moments of a beaten boss. Its picture stays where it fell for a
## moment, shaking and flashing white while blood spurts out of it (puffs of
## smoke for a boss without blood), and the screen trembles; then it bursts.
## With FLASHING off in OPTIONS it glows brighter and brighter instead of
## flashing.
##
## Only the picture: the boss itself is gone at once, so its heart, its
## message and whatever it opens come straight away. Enemy.die() makes one
## for every enemy with a Boss Name (the Overmind has an end of its own).

## Seconds before it bursts.
const TIME := 1.3
## Seconds between two spurts of blood.
const SPURT_GAP := 0.11
## Pixels it shakes by, at most.
const SHAKE := 2.0
## Seconds between two white flashes, getting shorter towards the end.
const FLASH_GAP := 0.16
const WHITE := Color(2.6, 2.6, 2.6)

var _picture: Sprite2D = null
var _home: Vector2 = Vector2.ZERO
var _frame: Rect2 = Rect2()
var _color: Color = Gore.RED
var _size: float = 32.0
# The middle of the picture and the feet, from this node.
var _centre: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _next_spurt: float = 0.0


## Leaves the picture of boss (its sprite, showing frame) where it fell.
static func leave(boss: Enemy, sprite: Sprite2D, frame: Rect2) -> BossFall:
	var fall := BossFall.new()
	fall.name = "BossFall"
	fall.position = boss.position
	fall.scale = boss.scale
	fall._picture = sprite.duplicate(0) as Sprite2D
	fall._picture.modulate = Color.WHITE
	fall._home = sprite.position
	fall._frame = frame
	fall._color = boss.blood_color
	fall._size = boss.body_size()
	fall._centre = boss.to_local(boss.body_centre())
	fall.add_child(fall._picture)
	boss.get_parent().add_child(fall)
	var hero := boss.find_player()
	if hero != null:
		hero.shake_camera(2.0, TIME)
	return fall


## The picture left behind (the tests read it).
func picture() -> Sprite2D:
	return _picture


func _process(delta: float) -> void:
	_time += delta
	if _time >= TIME:
		_burst()
		return
	var shake := SHAKE * (0.5 + _time / TIME)
	_picture.position = _home + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_picture.position = _picture.position.round()
	# Flashes white more and more often.
	var gap := FLASH_GAP * (1.0 - 0.6 * _time / TIME)
	_picture.modulate = WHITE if fmod(_time, gap) < gap * 0.45 else Color.WHITE
	if not Settings.flashing:
		_picture.modulate = Color.WHITE.lerp(WHITE, 0.35 * _time / TIME)
	_next_spurt -= delta
	if _next_spurt <= 0.0:
		_next_spurt = SPURT_GAP
		_spurt()


# Blood out of a random spot of the body (a puff of smoke without blood).
func _spurt() -> void:
	var reach := _size * 0.3
	var spot := to_global(_centre + Vector2(randf_range(-reach, reach), randf_range(-reach, reach)))
	if Gore.shows(_color):
		var away := Vector2.from_angle(randf() * TAU)
		Gore.spurt(self, spot, global_position, away, _color, 10)
	else:
		var puff := Gore.POOF_SCENE.instantiate() as Poof
		puff.end_scale = 1.5
		puff.position = get_parent().to_local(spot)
		add_sibling(puff)
	Sound.play(&"enemy_hurt", 0.25, -6.0)


func _burst() -> void:
	var spot := to_global(_centre)
	if Gore.shows(_color):
		Gore.burst(self, spot, global_position, _color, _size * 1.3, _picture.texture, _frame)
	else:
		var poof := Gore.POOF_SCENE.instantiate() as Poof
		poof.end_scale = 6.0
		poof.position = get_parent().to_local(spot)
		add_sibling(poof)
	Sound.play(&"boss_stomp", 0.0)
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero != null:
		hero.shake_camera(6.0, 0.35)
	queue_free()
