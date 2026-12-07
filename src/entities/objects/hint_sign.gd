class_name HintSign
extends StaticBody2D
## A wooden sign. Shows its message when the hero walks up to it.
## {move}, {jump}, {attack} and the other action names in braces are shown
## as the player's buttons (see src/core/controls.gd).

@export_multiline var message: String = "HELLO!"

@onready var _read_zone: Area2D = $ReadZone


func _ready() -> void:
	_read_zone.body_entered.connect(_on_read_zone_body_entered)


func _on_read_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		GameState.show_message(Controls.fill_in(message))
