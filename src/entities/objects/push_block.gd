class_name PushBlock
extends StaticBody2D
## A heavy stone block in a top-down room. Walk into it for a moment and it
## slides one tile the other way, unless a wall, water, lava or something
## else is in the way. Pushed onto a BlockSocket, it drops in for good.
## Blocks that were not dropped into a socket are back where they started
## the next time the hero enters the room, so a stuck block is never a
## problem: leave and come back.
##
## The node's position is the middle of its tile: place it on the grid.

## The size of one floor tile, and of one push.
const TILE := 32.0
## What a block cannot be pushed into: walls and objects, the hero, enemies.
const BLOCKED_BY := 1 | 2 | 4

## A name no other block, socket, chest or door uses, so a block that
## dropped into a socket stays gone.
@export var block_id: StringName = &""
## Seconds the hero must keep walking into the block before it moves.
@export var push_delay: float = 0.25
## Seconds one push takes.
@export var move_time: float = 0.22

var _moving: bool = false
var _sunk: bool = false
var _push_direction: Vector2 = Vector2.ZERO
var _push_time: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if block_id != &"" and GameState.has_flag(block_id):
		queue_free()


func _physics_process(delta: float) -> void:
	if _moving or _sunk:
		return
	var direction := _hero_push_direction()
	if direction == Vector2.ZERO or direction != _push_direction:
		_push_direction = direction
		_push_time = 0.0
		return
	_push_time += delta
	if _push_time >= push_delay:
		_push_time = 0.0
		push(direction)


## Slides the block one tile in direction (a step left, right, up or down).
## Returns false, and does not move, when the way is blocked.
func push(direction: Vector2) -> bool:
	if _moving or _sunk:
		return false
	var target := global_position + direction * TILE
	if not _is_free(target):
		return false
	_moving = true
	Sound.play(&"block_push", 0.05)
	var tween := create_tween()
	tween.tween_property(self, ^"global_position", target, move_time)
	tween.tween_callback(_after_move)
	return true


## True while the block slides, or once it has dropped into a socket.
func is_busy() -> bool:
	return _moving or _sunk


# The direction the hero pushes the block in, or ZERO when the hero is not
# walking into it.
func _hero_push_direction() -> Vector2:
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero == null or hero.side_view or not hero.input_enabled:
		return Vector2.ZERO
	var wanted := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if wanted.length() < 0.5:
		return Vector2.ZERO
	for i: int in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() != self:
			continue
		# The normal points from the block to the hero.
		var away := -hit.get_normal()
		var step := Vector2(signf(away.x), 0.0)
		if absf(away.y) > absf(away.x):
			step = Vector2(0.0, signf(away.y))
		if wanted.dot(step) > 0.7:
			return step
	return Vector2.ZERO


func _is_free(target: Vector2) -> bool:
	var room := Room.find_room(self)
	if room != null:
		if room.is_solid_at(target) or room.is_water_at(target) or room.is_hazard_at(target):
			return false
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE - 6.0, TILE - 6.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, target)
	query.collision_mask = BLOCKED_BY
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _after_move() -> void:
	_moving = false
	for node: Node in get_tree().get_nodes_in_group(&"block_sockets"):
		var socket := node as BlockSocket
		if socket != null and not socket.is_filled():
			if socket.centre().distance_to(global_position) < 4.0:
				_drop_into(socket)
				return


func _drop_into(socket: BlockSocket) -> void:
	_sunk = true
	if block_id != &"":
		GameState.set_flag(block_id)
	socket.fill()
	_shape.set_deferred(&"disabled", true)
	var tween := create_tween()
	tween.tween_property(_sprite, ^"position:y", 8.0, 0.25)
	tween.parallel().tween_property(self, ^"modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
