class_name AlienPod
extends StaticBody2D
## An alien pod on the mothership, with one of the captured knights asleep
## inside (docs/STORY.md). Hit it with the sword, an arrow or a bomb blast
## Hits times and the glass breaks: the knight is freed, hands over a gift
## (Gift Item and Gift Amount) with Freed Message, and goes to guard the
## portal: a villager there whose Shown If is this pod's Pod Id appears. A
## broken pod stays broken, saved by its Pod Id.
## Its picture (assets/sprites/objects/alien_pods.png) has a row for each
## knight (Knight) with three frames: whole, cracked and broken.

## Shown at the first crack, so the hero knows to keep hitting.
const CRACK_MESSAGE := "THE GLASS CRACKS! SOMEONE SLEEPS\nIN THE GREEN LIQUID. STRIKE AGAIN!"
const SHARD_COLOR := Color(0.6, 1.0, 0.75)
const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
## Frames in each knight's row of the picture.
const FRAMES := 3

## A name no other pod, chest or door uses, such as &"pod_cedric".
@export var pod_id: StringName = &""
## Which knight sleeps inside: the row of the picture (0 Cedric, 1 Isolde,
## 2 Gareth, 3 Brenna, 4 Osric).
@export_range(0, 4) var knight: int = 0:
	set(value):
		knight = value
		if is_node_ready():
			_show_frame()
## Hits it takes to break.
@export var hits: int = 3
## What the freed knight hands over: an item id from src/core/items.gd.
@export var gift_item: StringName = &""
@export var gift_amount: int = 1
## Shown when the pod breaks: who is free and what they give.
@export_multiline var freed_message: String = ""

var _hits_left: int = 0
var _shake: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"pods")
	_hits_left = hits
	_show_frame()


func _process(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake = maxf(_shake - delta, 0.0)
	_sprite.position.x = roundf(sin(_shake * 70.0) * 1.5) if _shake > 0.0 else 0.0


## True once the knight inside is free.
func is_broken() -> bool:
	return pod_id != &"" and GameState.has_flag(pod_id)


## Called by swords, arrows and bombs: each hit cracks the glass more.
func take_hit(_damage: int, _from_position: Vector2, _kind: StringName) -> void:
	if is_broken():
		return
	_hits_left -= 1
	_shake = 0.25
	if _hits_left > 0:
		Sound.play(&"crystal_clink", 0.1)
		if _hits_left == hits - 1:
			GameState.show_message(CRACK_MESSAGE)
		_show_frame()
		return
	_break_open()


func _break_open() -> void:
	GameState.set_flag(pod_id)
	var parent := get_parent()
	var shards := Debris.new()
	shards.color = SHARD_COLOR
	shards.pieces = 18
	shards.speed = 140.0
	shards.lifetime = 0.7
	shards.spread = Vector2(18, 30)
	shards.position = position + Vector2(0, -44)
	# Deferred: pods break in the middle of a swing or a blast.
	parent.add_child.call_deferred(shards)
	var poof := POOF_SCENE.instantiate() as Node2D
	poof.position = position + Vector2(0, -30)
	parent.add_child.call_deferred(poof)
	Sound.play(&"crystal_break", 0.0)
	if gift_item != &"":
		GameState.give_item(gift_item, gift_amount, false)
		Sound.play(&"item_get", 0.0)
	if freed_message != "":
		GameState.show_message(freed_message)
	_show_frame()


func _show_frame() -> void:
	var step := 2 if is_broken() else (1 if _hits_left < hits else 0)
	_sprite.frame = knight * FRAMES + step
