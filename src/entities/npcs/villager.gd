class_name Villager
extends StaticBody2D
## Someone to talk to. When the hero stands next to a villager, a hint shows
## above their head; the sword button (or a click) then talks instead of
## swinging. Each line of Talk fills the dialogue box once.
##
## A villager can say something else later in the adventure: when the hero has
## the item (or the thing has happened) named in Later If, Later Talk is said
## instead; Last If and Last Talk work the same and win over both. The names
## are item ids from src/core/items.gd (sword, bow ...) or the ids of chests,
## doors and bosses (horned_brute ...).
## Write {attack}, {jump}, {move} ... to name the player's buttons.

## How close (pixels, feet to feet) the hero must be to talk.
const TALK_RANGE := 46.0
## Seconds per picture of the breathing animation.
const BREATH_TIME := 0.7

## Shown above the text in the dialogue box.
@export var speaker_name: String = "VILLAGER"
## Two pictures side by side (48 x 80 each), as in assets/sprites/npcs/.
@export var picture: Texture2D = null:
	set(value):
		picture = value
		if is_node_ready():
			_sprite.texture = value
@export var talk: PackedStringArray = PackedStringArray(["HELLO!"])
@export var later_if: StringName = &""
@export var later_talk: PackedStringArray = PackedStringArray()
@export var last_if: StringName = &""
@export var last_talk: PackedStringArray = PackedStringArray()

var _age: float = 0.0
var _talk_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _prompt: PixelText = $Prompt


func _ready() -> void:
	add_to_group(&"villagers")
	if picture != null:
		_sprite.texture = picture
	# Not every villager breathes in step.
	_age = fmod(position.x * 0.013, BREATH_TIME * 2.0)
	_prompt.visible = false


func _process(delta: float) -> void:
	_age += delta
	_talk_cooldown = maxf(_talk_cooldown - delta, 0.0)
	_sprite.frame = int(_age / BREATH_TIME) % 2
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	var near := hero != null and can_talk_with(hero)
	_prompt.visible = near
	if near:
		_prompt.text = "%s: TALK" % Controls.describe_short(&"attack")
		# Look towards the hero.
		_sprite.flip_h = hero.global_position.x < global_position.x - 4.0


## True when the hero is close enough to talk.
func can_talk_with(hero: Node2D) -> bool:
	return _talk_cooldown <= 0.0 and global_position.distance_to(hero.global_position) <= TALK_RANGE


## What the villager says now (it depends on Later If and Last If).
func current_lines() -> PackedStringArray:
	if last_if != &"" and not last_talk.is_empty() and _has_happened(last_if):
		return last_talk
	if later_if != &"" and not later_talk.is_empty() and _has_happened(later_if):
		return later_talk
	return talk


## Starts the conversation.
func start_talking() -> void:
	_talk_cooldown = 0.6
	var lines := PackedStringArray()
	for line: String in current_lines():
		lines.append(Controls.fill_in(line))
	GameState.start_dialogue(speaker_name, lines)


## The villager next to the hero, or null when there is none.
static func next_to(hero: Node2D) -> Villager:
	var nearest: Villager = null
	var best := INF
	for node: Node in hero.get_tree().get_nodes_in_group(&"villagers"):
		var villager := node as Villager
		if villager == null or not villager.can_talk_with(hero):
			continue
		var distance := villager.global_position.distance_to(hero.global_position)
		if distance < best:
			best = distance
			nearest = villager
	return nearest


func _has_happened(id: StringName) -> bool:
	return GameState.has_item(id) or GameState.has_flag(id)
