class_name TrialGong
extends StaticBody2D
## A bronze gong that starts a trial of strength. Strike it (sword, arrow or
## bomb) and the doors listed in Doors shut, then the waves of foes come one
## after another. Once the last foe of the last wave falls, the Trial Id is
## set for good: doors and gates that list it in their Opened By open, such
## as the one in front of the prize.
##
## How to build a trial in a room (see src/world/overworld/ring_top.tscn):
## - Put each wave's enemies under their own Node2D in Actors (Y Sort on),
##   and list those nodes in Waves, in order. They sleep, hidden, until their
##   turn.
## - Put energy gates in the doorways, with the Trial Id in Opened By, and
##   list them in Doors: they stay away until the trial starts.
## Leaving the room (or falling) before the end starts the trial over.
##
## Appears After keeps a gong away until something has happened (the silver
## gong of the Champion's Trial waits for ship_escaped, the end of the
## adventure). Music plays while the trial is on, and Prize Item is given
## when it is won. Only one trial in a room can run at a time. A boss in a
## wave needs an empty Boss Id, so that it can be fought again.

const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
## Pause between one wave falling and the next one coming, in seconds.
const NEXT_WAVE_DELAY := 1.4
const START_DELAY := 1.0
const RING_TIME := 0.7
const FLASH_TIME := 0.15
const RING_COLOR := Color(1.0, 0.86, 0.5)
const DISC_CENTRE := Vector2(0, -30)
const WAVE_MESSAGE := "WAVE %d OF %d!"
const DONE_MESSAGE := "THE GONG RINGS OUT.\nYOU HAVE ALREADY WON THIS TRIAL."
const BUSY_MESSAGE := "ANOTHER TRIAL IS ON!\nWIN IT FIRST."

## A name no other gong, chest or gate uses, such as &"ring_trial".
@export var trial_id: StringName = &""
## The nodes holding each wave's enemies, in the order they come.
@export var waves: Array[NodePath] = []
## Gates that shut while the trial is on.
@export var doors: Array[NodePath] = []
## What the screen says when the trial starts; {waves} is the number of waves.
@export_multiline var start_message: String = "THE TRIAL BEGINS!\nBEAT {waves} WAVES OF FOES."
## What the screen says when it is won (unless a Prize Item says it instead).
@export_multiline var won_message: String = "THE TRIAL IS WON!\nTHE GATES OPEN."
## The gong is away until this has happened (an item id or a saved flag).
@export var appears_after: StringName = &""
## Played while the trial is on (empty: the room's own music goes on).
@export var music: AudioStream = null
## Given when the trial is won (an item id from src/core/items.gd), and how
## many.
@export var prize_item: StringName = &""
@export var prize_amount: int = 1

## -1 before the trial starts; then the number of the wave that is fighting.
var wave_index: int = -1

var _wave_nodes: Array[Node2D] = []
var _door_nodes: Array[Node2D] = []
var _next_wave_timer: float = -1.0
var _ring_time: float = 0.0
var _hint_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"trial_gongs")
	for path: NodePath in waves:
		var wave := get_node_or_null(path) as Node2D
		if wave != null:
			_wave_nodes.append(wave)
	for path: NodePath in doors:
		var door := get_node_or_null(path) as Node2D
		if door != null:
			_door_nodes.append(door)
	if is_won():
		for wave: Node2D in _wave_nodes:
			wave.queue_free()
		_wave_nodes.clear()
		return
	for node: Node2D in _wave_nodes + _door_nodes:
		_sleep(node, true)
	if not has_appeared():
		_sleep(self, true)


func _process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _ring_time > 0.0:
		_ring_time = maxf(_ring_time - delta, 0.0)
		_sprite.frame = 1 if _ring_time > RING_TIME - FLASH_TIME else 0
		_sprite.position.x = roundf(sin(_ring_time * 70.0) * 2.0 * _ring_time / RING_TIME)
		queue_redraw()
	if not is_running():
		return
	if _next_wave_timer > 0.0:
		_next_wave_timer -= delta
		if _next_wave_timer <= 0.0:
			_release_wave(wave_index)
	elif foes_left() == 0:
		if wave_index + 1 < _wave_nodes.size():
			wave_index += 1
			_next_wave_timer = NEXT_WAVE_DELAY
		else:
			_win()


func _draw() -> void:
	if _ring_time <= 0.0:
		return
	# Rings of sound spreading out from the disc.
	var t := 1.0 - _ring_time / RING_TIME
	for i: int in 2:
		var spread := t - i * 0.25
		if spread <= 0.0:
			continue
		var color := Color(RING_COLOR, 0.8 * (1.0 - spread))
		draw_arc(DISC_CENTRE, 18.0 + spread * 40.0, 0.0, TAU, 32, color, 2.0)


## True once the trial has been won (saved in GameState).
func is_won() -> bool:
	return trial_id != &"" and GameState.has_flag(trial_id)


## True once Appears After has happened (always, when it is empty).
func has_appeared() -> bool:
	return Journal.has_happened(str(appears_after))


## True while the waves are coming.
func is_running() -> bool:
	return wave_index >= 0 and not is_won()


## How many waves the trial has.
func wave_count() -> int:
	return _wave_nodes.size()


## The foes of the fighting wave still standing (0 between waves).
func foes_left() -> int:
	if wave_index < 0 or wave_index >= _wave_nodes.size() or _next_wave_timer > 0.0:
		return 0
	var wave := _wave_nodes[wave_index]
	if not is_instance_valid(wave):
		return 0
	var left := 0
	for child: Node in wave.get_children():
		var enemy := child as Enemy
		if enemy != null and enemy.is_alive():
			left += 1
	return left


## Called by swords, arrows and bombs: the gong rings, and the first strike
## starts the trial.
func take_hit(_damage: int, _from_position: Vector2, _kind: StringName) -> void:
	_ring_time = RING_TIME
	Sound.play(&"gong", 0.05)
	if is_won():
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 4.0
			GameState.show_message(DONE_MESSAGE)
	elif not is_running():
		if _other_trial_running():
			GameState.show_message(BUSY_MESSAGE)
			return
		start()


## Starts the trial: the doors shut and the first wave comes soon after.
func start() -> void:
	if is_running() or is_won() or _wave_nodes.is_empty():
		return
	wave_index = 0
	_next_wave_timer = START_DELAY
	for door: Node2D in _door_nodes:
		if is_instance_valid(door):
			_sleep(door, false)
	Sound.play(&"door", 0.0)
	if music != null:
		Sound.play_music(music)
	GameState.show_message(start_message.replace("{waves}", str(_wave_nodes.size())))


func _release_wave(index: int) -> void:
	var wave := _wave_nodes[index]
	if not is_instance_valid(wave):
		return
	_sleep(wave, false)
	Sound.play(&"waystone_travel", 0.1)
	if index > 0:
		GameState.show_message(WAVE_MESSAGE % [index + 1, _wave_nodes.size()])
	for child: Node in wave.get_children():
		var enemy := child as Enemy
		if enemy == null:
			continue
		var poof := POOF_SCENE.instantiate() as Node2D
		poof.position = enemy.position + Vector2(0, -24)
		wave.add_child(poof)


func _win() -> void:
	GameState.set_flag(trial_id)
	wave_index = -1
	Sound.play(&"fanfare", 0.0)
	var room := Room.find_room(self)
	if music != null and room != null:
		Sound.play_music(Night.music_for(room))
	if prize_item != &"":
		GameState.give_item(prize_item, prize_amount)
	else:
		GameState.show_message(won_message)


func _other_trial_running() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"trial_gongs"):
		var gong := node as TrialGong
		if gong != null and gong != self and gong.is_running():
			return true
	return false


## Puts a wave or a door to sleep (hidden, and out of the game) or wakes it.
static func _sleep(node: Node2D, asleep: bool) -> void:
	node.visible = not asleep
	node.process_mode = Node.PROCESS_MODE_DISABLED if asleep else Node.PROCESS_MODE_INHERIT
