class_name RowBoat
extends Villager
## A rowing boat tied up at a pier. The sword button next to it rows the hero
## across the water to Target Room: the boats at the ends of the Sunhaven
## piers go out to the other islands, and each island has a boat back. The
## screen fades as for any way out of a room. Its Picture is the boat
## (assets/sprites/objects/row_boat.png); a boat with a Shown If waits until
## that has happened (the next island opens as the story goes on).

## The room the boat rows to, and the Marker2D under its "Entries" where the
## hero steps ashore.
@export_file("*.tscn") var target_room: String = ""
@export var target_entry: StringName = &""


func start_talking() -> void:
	if target_room == "" or get_tree().paused:
		return
	_talk_cooldown = 2.0
	Sound.play(&"splash", 0.05)
	RoomManager.go_to(target_room, target_entry)
