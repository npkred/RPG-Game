class_name HintSign
extends StaticBody2D
## A wooden sign. Shows its message when the hero walks up to it, or its
## later message once the story has moved on.
## {move}, {jump}, {attack} and the other action names in braces are shown
## as the player's buttons (see src/core/controls.gd).

@export_multiline var message: String = "HELLO!"
## Once Later If has happened (an item id, or the id of a boss, chest, door or
## any other saved flag, like ship_escaped), the sign says Later Message.
@export var later_if: StringName = &""
@export_multiline var later_message: String = ""

@onready var _read_zone: Area2D = $ReadZone


func _ready() -> void:
	_read_zone.body_entered.connect(_on_read_zone_body_entered)


## What the sign says now.
func current_message() -> String:
	if later_if != &"" and later_message != "" and Journal.has_happened(str(later_if)):
		return later_message
	return message


func _on_read_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		GameState.show_message(Controls.fill_in(current_message()))
