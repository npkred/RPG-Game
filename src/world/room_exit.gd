class_name RoomExit
extends Area2D
## An invisible zone at the edge of a room. Walking into it takes the hero to
## another room. Give it a CollisionShape2D child that covers the way out, and
## put the target entry point at least two tiles away from the target room's
## own exits, so the hero does not bounce straight back.

## The room scene to go to.
@export_file("*.tscn") var target_room: String = ""
## The name of a Marker2D under "Entries" in the target room.
@export var target_entry: StringName = &""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player") and target_room != "":
		RoomManager.go_to(target_room, target_entry)
