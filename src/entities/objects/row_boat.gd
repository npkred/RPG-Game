class_name RowBoat
extends Villager
## A rowing boat tied up at a dock. The sword button next to it rows the hero
## across the water to Target Room: the boat at the end of Meadow Harbor's
## first dock goes to Lighthouse Isle, the isle's boat goes back. The screen
## fades as for any way out of a room. The boat itself is drawn by the room's
## tiles: this node only marks where it is, by its side.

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
