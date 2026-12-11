class_name EnergyGate
extends StaticBody2D
## A wall of old temple magic across a doorway. It shuts down for good once
## everything named in Opened By has happened (for example two power crystals
## shattered with arrows), and each time one more happens it tells the hero
## how many are left. Nothing else gets through it.
##
## The node's position is the bottom middle of the gate. The field is drawn by
## this script, so there is no picture to change; Size sets how big it is.

## A name no other gate, chest or door uses, so it stays open.
@export var gate_id: StringName = &""
## The ids of crystals, chests, walls or bosses it waits for.
@export var opened_by: Array[StringName] = []
@export var size: Vector2 = Vector2(64, 32)
@export var color: Color = Color(0.4, 1.0, 0.85)
## What the messages call it, and what they say when it is hit.
@export var label: String = "ENERGY GATE"
@export_multiline var hint: String = "NOTHING GETS THROUGH THE GATE.\nWHAT POWERS IT?"
## Off: it shuts down without a message of its own (when something else
## already says why, such as a boss falling).
@export var announce: bool = true

var _age: float = 0.0
var _done: int = 0
var _opening: bool = false
var _hint_cooldown: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group(&"energy_gates")
	if gate_id != &"" and GameState.has_flag(gate_id):
		queue_free()
		return
	_done = count_done()
	if not opened_by.is_empty() and _done >= opened_by.size():
		# Everything it waits for happened before the hero came in (for
		# example in a save from before this gate was added): no gate.
		if gate_id != &"":
			GameState.set_flag(gate_id)
		queue_free()
		return
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = Vector2(0, -size.y / 2.0)


func _process(delta: float) -> void:
	_age += delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	queue_redraw()
	if _opening:
		return
	var done := count_done()
	if done == _done:
		return
	_done = done
	if done >= opened_by.size():
		open()
	else:
		var left := opened_by.size() - done
		GameState.show_message("THE %s FLICKERS.\n%d MORE TO GO." % [label, left])


## How many of the things in Opened By have happened.
func count_done() -> int:
	var done := 0
	for id: StringName in opened_by:
		if GameState.has_flag(id):
			done += 1
	return done


## Shuts the gate down for good.
func open() -> void:
	if _opening:
		return
	_opening = true
	if gate_id != &"":
		GameState.set_flag(gate_id)
	_shape.set_deferred(&"disabled", true)
	Sound.play(&"door_unlock", 0.0)
	Sound.play(&"secret", 0.0)
	if announce:
		GameState.show_message("THE %s SHUTS DOWN!" % label)
	var tween := create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, 0.8)
	tween.tween_callback(queue_free)


## True once the gate has started to shut down.
func is_open() -> bool:
	return _opening


## Called by swords, arrows and bombs: they only fizzle.
func take_hit(_damage: int, _from_position: Vector2, _kind: StringName) -> void:
	Sound.play(&"crystal_clink", 0.1, -4.0)
	if _hint_cooldown <= 0.0:
		_hint_cooldown = 4.0
		GameState.show_message(hint)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var top := -h - 12.0
	# The glowing field, with bright lines running up through it.
	var glow := 0.35 + 0.1 * sin(_age * 5.0)
	draw_rect(Rect2(-w / 2.0, top, w, h + 12.0), Color(color, glow))
	for i: int in 9:
		var x := -w / 2.0 + 6.0 + fmod(i * 7.3 + _age * 22.0, w - 12.0)
		var alpha := 0.5 + 0.4 * sin(_age * 9.0 + i)
		draw_line(Vector2(x, top + 2.0), Vector2(x, -2.0), Color(color, alpha), 1.0)
	# Two bright bands sweeping down, and a crackle of white sparks.
	for k: int in 2:
		var y := top + fmod(_age * 30.0 + k * (h + 12.0) / 2.0, h + 10.0)
		draw_rect(Rect2(-w / 2.0, y, w, 2.0), Color(1, 1, 1, 0.45))
	for i: int in 4:
		var spark := Vector2(
			-w / 2.0 + fmod(i * 23.0 + floorf(_age * 12.0) * 13.0, w),
			top + fmod(i * 11.0 + floorf(_age * 12.0) * 7.0, h + 12.0)
		)
		draw_rect(Rect2(spark.round(), Vector2(2, 2)), Color(1, 1, 1, 0.9))
	draw_rect(Rect2(-w / 2.0, top, w, h + 12.0), Color(color, 0.9), false, 1.0)
	# A pylon at each end.
	for side: float in [-1.0, 1.0]:
		var x := side * (w / 2.0) - 4.0
		draw_rect(Rect2(x, top - 4.0, 8.0, h + 16.0), Color(0.16, 0.12, 0.24))
		draw_rect(Rect2(x + 2.0, top - 2.0, 4.0, 4.0), Color(color, 0.6 + glow))
