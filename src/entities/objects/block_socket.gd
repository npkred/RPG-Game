class_name BlockSocket
extends Node2D
## A rune socket in the floor of an old temple. A PushBlock pushed onto it
## drops in and stays there for good: the socket's Socket Id is saved as
## done, which an EnergyGate can wait for (put the id in its Opened By).
##
## The node's position is the top middle of its tile, and the picture hangs
## below it. That way the hero and blocks on the tile are always drawn over
## it (the Actors node draws lower things in front).

## A name no other socket, block, chest or door uses, for example
## &"shrine_socket_west".
@export var socket_id: StringName = &""
## Shown when a block drops in, for example when the gate it opens is in
## another room. Empty: no message.
@export_multiline var message: String = ""

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"block_sockets")
	_sprite.frame = 1 if is_filled() else 0


## True once a block has dropped into this socket.
func is_filled() -> bool:
	return socket_id != &"" and GameState.has_flag(socket_id)


## The middle of the socket's tile, where a block must stand to drop in.
func centre() -> Vector2:
	return global_position + Vector2(0, 16)


## A block drops in: the socket is done for good.
func fill() -> void:
	if is_filled():
		return
	if socket_id != &"":
		GameState.set_flag(socket_id)
	_sprite.frame = 1
	Sound.play(&"block_lock", 0.0)
	if message != "":
		Sound.play(&"secret", 0.0)
		GameState.show_message(message)
