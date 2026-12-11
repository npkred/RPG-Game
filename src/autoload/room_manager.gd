extends Node
## Knows which room the hero is in and where a new game begins.
##
## Exits call RoomManager.go_to(); the Game scene (src/main/game.gd) listens
## and swaps the rooms. This script is an autoload, like GameState.

## An exit asked to move the hero to another room.
signal room_change_requested(room_path: String, entry_name: StringName)

## The room and entry point where a new game starts.
const FIRST_ROOM := "res://src/world/overworld/sunhaven_top.tscn"
const FIRST_ENTRY := &"Start"

## The room the hero is in, and the entry point used to get there.
## After a game over the hero starts again from this entry point.
var current_room_path: String = FIRST_ROOM
var current_entry: StringName = FIRST_ENTRY


func new_game() -> void:
	current_room_path = FIRST_ROOM
	current_entry = FIRST_ENTRY


func go_to(room_path: String, entry_name: StringName) -> void:
	room_change_requested.emit(room_path, entry_name)
