class_name Hud
extends CanvasLayer
## The on-screen display: hearts, items, room names, messages and fades.

## Seconds a message stays on screen.
const MESSAGE_TIME := 4.0
## Seconds the room name stays on screen.
const ROOM_NAME_TIME := 2.5

var _message_timer: float = 0.0
var _room_name_timer: float = 0.0

@onready var _bar: HudBar = $Bar
@onready var _room_name: PixelText = $RoomName
@onready var _message_box: ColorRect = $MessageBox
@onready var _message_text: PixelText = $MessageBox/Text
@onready var _big_text: PixelText = $BigText
@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	GameState.health_changed.connect(_on_health_changed)
	GameState.item_obtained.connect(_on_item_obtained)
	GameState.message_requested.connect(show_message)
	_message_box.visible = false
	_room_name.text = ""
	_big_text.text = ""
	_fade.color.a = 0.0


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message_box.visible = false
	if _room_name_timer > 0.0:
		_room_name_timer -= delta
		if _room_name_timer <= 0.0:
			_room_name.text = ""


func show_message(text: String) -> void:
	_message_text.text = text
	_message_box.visible = true
	_message_timer = MESSAGE_TIME


## The message on screen right now, or "" when there is none.
func current_message() -> String:
	return _message_text.text if _message_box.visible else ""


func show_room_name(room_name: String) -> void:
	_room_name.text = room_name
	_room_name_timer = ROOM_NAME_TIME


## Big text in the middle of the screen, such as GAME OVER or PAUSED.
func show_big_text(text: String) -> void:
	_big_text.text = text


func hide_big_text() -> void:
	_big_text.text = ""


func current_big_text() -> String:
	return _big_text.text


## Darkens the screen (to_alpha 1.0) or brightens it again (0.0).
func fade(to_alpha: float, duration: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", to_alpha, duration)
	return tween


func _on_health_changed(_health: int, _max_health: int) -> void:
	_bar.queue_redraw()


func _on_item_obtained(_item_id: StringName) -> void:
	_bar.queue_redraw()
