class_name House
extends StaticBody2D
## A house. Walking into its door takes the hero inside, to the room named in
## Interior Room. A locked house needs a key: the first touch with a key opens
## the door for good. At night a warm light shines by its door
## (src/effects/night.gd).
##
## house.tscn is the hero's cottage and storehouse.tscn the storehouse next to
## it, both in Meadow Village; general_store.tscn, tavern.tscn, inn.tscn,
## casino.tscn and furniture_shop.tscn are the buildings of Market Row, the
## village's west street, each with its own picture, walls and door (the
## Door node, at the bottom edge of the walls).

## The room inside the house, a scene in src/world/interiors/. Empty = the
## door stays shut.
@export_file("*.tscn") var interior_room: String = ""
## The Marker2D under "Entries" in the interior room where the hero appears.
@export var interior_entry: StringName = &"Door"
## On: the door needs a key.
@export var locked: bool = false
## A name no other chest, door or crystal uses. Remembers that the door was
## unlocked, so it stays open after leaving the room.
@export var door_id: StringName = &""

## The warm light by the door at night, in pixels (src/effects/darkness.gd).
var light_radius: float = 64.0
var light_offset: Vector2 = Vector2(-20, -24)
var light_warmth: float = 1.0

@onready var _door: Area2D = $Door
@onready var _padlock: Sprite2D = $Padlock


func _ready() -> void:
	add_to_group(&"lights")
	light_offset = _door.position + Vector2(0, -24)
	if locked and door_id != &"" and GameState.has_flag(door_id):
		locked = false
	_padlock.visible = locked
	_door.body_entered.connect(_on_door_body_entered)


## Opens the lock: the padlock jumps off and fades away.
func unlock() -> void:
	if not locked:
		return
	locked = false
	if door_id != &"":
		GameState.set_flag(door_id)
	Sound.play(&"door_unlock", 0.0)
	var tween := create_tween()
	tween.tween_property(_padlock, ^"position:y", _padlock.position.y - 16.0, 0.4)
	tween.parallel().tween_property(_padlock, ^"modulate:a", 0.0, 0.4)
	tween.tween_callback(_padlock.hide)
	# Then go in, if the hero still stands at the door.
	tween.tween_interval(0.3)
	tween.tween_callback(_enter_if_at_door)


func _go_inside() -> void:
	if interior_room != "":
		Sound.play(&"door")
		RoomManager.go_to(interior_room, interior_entry)


func _enter_if_at_door() -> void:
	for body: Node2D in _door.get_overlapping_bodies():
		if body.is_in_group(&"player"):
			_go_inside()
			return


func _on_door_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player") or interior_room == "":
		return
	if not locked:
		_go_inside()
	elif GameState.use_key():
		GameState.show_message("THE KEY OPENS THE DOOR!")
		unlock()
	else:
		Sound.play(&"locked", 0.0)
		GameState.show_message("THE DOOR IS LOCKED.\nFIND A KEY TO OPEN IT.")
