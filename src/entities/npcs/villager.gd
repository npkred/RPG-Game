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
## doors and bosses (thornmaw ...).
## Write {attack}, {jump}, {move} ... to name the player's buttons.
##
## A villager with a lot to say over the story uses a Dialogue File instead
## (a .json file in data/dialogue/, such as elder_wren.json): a list of
## stages, each with an "if" and its "lines". The last stage whose "if" has
## happened is said; its "if" can be a list (all of them must have happened),
## and a stage can set a flag when it is said ("sets"). Talk, Later Talk and
## Last Talk are then not used.
##
## A villager with Buys Catch on buys the fish the hero has caught.
##
## Small quests use the Quest settings: talking to someone can set a flag
## (Sets Flag), a villager can appear or leave once something has happened
## (Shown If, Hidden If: one that is not there yet appears in a puff when it
## happens, even while the hero is in the room), a villager with Night Only
## comes only at night (src/core/day_night.gd), appearing in a puff as night
## falls and leaving in one at dawn, and a villager can hand over
## a gift once (Gift If,
## Gift Item, Gift Amount, Gift Id). Say what the gift is in the lines the
## villager speaks then: it comes without a message of its own.
##
## The dialogue box shows the villager's portrait (Portrait). Left empty, the
## portrait in assets/ui/portraits/ with the picture's file name is used
## (elder.png for the elder), drawn by raw_assets/ui/make_portraits.py.

## How close (pixels, feet to feet) the hero must be to talk, as a rule
## (Talk Reach).
const TALK_RANGE := 46.0
## The word in the hint above a fish buyer's head while the hero has fish.
const SELL_WORD := "SELL FISH"
## Seconds per picture of the breathing animation.
const BREATH_TIME := 0.7
const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
## Where the portraits named after the villagers' pictures are.
const PORTRAIT_FOLDER := "res://assets/ui/portraits/"

## Shown above the text in the dialogue box.
@export var speaker_name: String = "VILLAGER"
## Two pictures side by side (48 x 80 each), as in assets/sprites/npcs/.
@export var picture: Texture2D = null:
	set(value):
		picture = value
		if is_node_ready():
			_sprite.texture = value
## Three 96 x 96 frames side by side (mouth shut, talking, blinking), shown in
## the dialogue box. Empty: the one named after the picture, if there is one.
@export var portrait: Texture2D = null
@export var talk: PackedStringArray = PackedStringArray(["HELLO!"])
@export var later_if: StringName = &""
@export var later_talk: PackedStringArray = PackedStringArray()
@export var last_if: StringName = &""
@export var last_talk: PackedStringArray = PackedStringArray()
## Everything this villager says, in stages (see above). Empty: Talk is used.
@export_file("*.json") var dialogue_file: String = ""
## The word in the hint above the head (the button's name comes first).
@export var prompt_word: String = "TALK"
## Turns to look at the hero standing near.
@export var faces_hero: bool = true
## How close (pixels, feet to feet) the hero must be to talk. Bosun Wren,
## behind the bars of a cell, is heard from a little further off.
@export var talk_reach: float = TALK_RANGE
## On: the villager buys fish (src/core/fish_bag.gd). While the hero's bag
## holds fish, talking sells them all, and the villager says what they paid
## instead of the usual lines. Last, they name the catch of the day.
@export var buys_catch: bool = false
@export_group("Quest")
## Talking to this villager sets this flag (for example &"goat_found").
@export var sets_flag: StringName = &""
## Only here once this has happened (an item id or a flag). Empty: always.
@export var shown_if: StringName = &""
## Leaves (in a puff) once this has happened, after the conversation ends.
@export var hidden_if: StringName = &""
## Only here at night (outdoors it grows dark; see src/core/day_night.gd).
@export var night_only: bool = false
## The gift is handed over in the first conversation after this happened.
@export var gift_if: StringName = &""
## An item id from src/core/items.gd (coins, potion ...) and how many.
@export var gift_item: StringName = &""
@export var gift_amount: int = 1
## The name GameState remembers the gift by. No chest or other gift may use it.
@export var gift_id: StringName = &""

var _age: float = 0.0
var _talk_cooldown: float = 0.0
var _stages: Array[Dictionary] = []
# True while waiting for Shown If: unseen, and nothing bumps into it.
var _waiting: bool = false
var _layer: int = 0

@onready var _sprite: Sprite2D = $Sprite
@onready var _prompt: PixelText = $Prompt


func _ready() -> void:
	if hidden_if != &"" and _has_happened(hidden_if):
		queue_free()
		return
	if (shown_if != &"" and not _has_happened(shown_if)) or not _is_their_time():
		_waiting = true
		visible = false
		_layer = collision_layer
		collision_layer = 0
	else:
		add_to_group(&"villagers")
	if dialogue_file != "":
		_stages = load_stages(dialogue_file)
	if picture != null:
		_sprite.texture = picture
	# Not every villager breathes in step.
	_age = fmod(position.x * 0.013, BREATH_TIME * 2.0)
	_prompt.visible = false


func _process(delta: float) -> void:
	if _waiting:
		if (shown_if == &"" or _has_happened(shown_if)) and _is_their_time():
			_appear()
		return
	# Runs only while the game goes on, so this waits for the end of the talk.
	if hidden_if != &"" and _has_happened(hidden_if):
		_leave()
		return
	if not _is_their_time():
		_go_away_for_now()
		return
	_age += delta
	_talk_cooldown = maxf(_talk_cooldown - delta, 0.0)
	_sprite.frame = int(_age / BREATH_TIME) % 2
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	var near := hero != null and can_talk_with(hero)
	_prompt.visible = near
	if near:
		var word := SELL_WORD if buys_catch and FishBag.total() > 0 else prompt_word
		_prompt.text = "%s: %s" % [Controls.describe_short(&"attack"), word]
		# Look towards the hero.
		if faces_hero:
			_sprite.flip_h = hero.global_position.x < global_position.x - 4.0


## True when the hero is close enough to talk.
func can_talk_with(hero: Node2D) -> bool:
	return _talk_cooldown <= 0.0 and global_position.distance_to(hero.global_position) <= talk_reach


## What the villager says now (it depends on Later If and Last If, or on the
## stages of the Dialogue File).
func current_lines() -> PackedStringArray:
	if not _stages.is_empty():
		return PackedStringArray(_current_stage().get("lines", []))
	if last_if != &"" and not last_talk.is_empty() and _has_happened(last_if):
		return last_talk
	if later_if != &"" and not later_talk.is_empty() and _has_happened(later_if):
		return later_talk
	return talk


## The portrait the dialogue box shows (see Portrait), or null.
func portrait_texture() -> Texture2D:
	if portrait != null:
		return portrait
	if picture == null or picture.resource_path == "":
		return null
	var path := PORTRAIT_FOLDER + picture.resource_path.get_file()
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Starts the conversation.
func start_talking() -> void:
	_talk_cooldown = 0.6
	var lines := PackedStringArray()
	var sale := FishBag.sell_all() if buys_catch else PackedStringArray()
	for line: String in sale if not sale.is_empty() else current_lines():
		lines.append(Controls.fill_in(line))
	if buys_catch and FishBag.day_line() != "":
		lines.append(FishBag.day_line())
	GameState.start_dialogue(speaker_name, lines, portrait_texture())
	if sets_flag != &"":
		GameState.set_flag(sets_flag)
	var stage_flag := str(_current_stage().get("sets", "")) if not _stages.is_empty() else ""
	if stage_flag != "":
		GameState.set_flag(StringName(stage_flag))
	var gift_ready := gift_if != &"" and _has_happened(gift_if)
	if gift_ready and gift_item != &"" and gift_id != &"" and not GameState.has_flag(gift_id):
		GameState.set_flag(gift_id)
		GameState.give_item(gift_item, gift_amount, false)
		Sound.play(&"item_get", 0.0)


## The stages of a Dialogue File, or an empty list when it cannot be read.
static func load_stages(path: String) -> Array[Dictionary]:
	var stages: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Villager: cannot open " + path)
		return stages
	var data: Variant = JSON.parse_string(file.get_as_text())
	var listed: Variant = (data as Dictionary).get("stages", []) if data is Dictionary else []
	for stage: Variant in listed as Array:
		if stage is Dictionary:
			stages.append(stage as Dictionary)
	return stages


## The ids a stage's "if" names (one, a list, or none).
static func stage_ids(stage: Dictionary) -> PackedStringArray:
	var wanted: Variant = stage.get("if", "")
	if wanted is Array:
		return PackedStringArray(wanted as Array)
	return PackedStringArray([str(wanted)]) if str(wanted) != "" else PackedStringArray()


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


## False while the villager waits for Shown If to happen.
func is_here() -> bool:
	return not _waiting


func _appear() -> void:
	_waiting = false
	visible = true
	collision_layer = _layer
	add_to_group(&"villagers")
	_poof()


func _leave() -> void:
	_poof()
	queue_free()


# Gone till night comes again (Night Only): hidden, not solid, not talked to.
func _go_away_for_now() -> void:
	_poof()
	_waiting = true
	visible = false
	_prompt.visible = false
	_layer = collision_layer
	collision_layer = 0
	remove_from_group(&"villagers")


func _is_their_time() -> bool:
	return not night_only or DayNight.is_night()


func _poof() -> void:
	var poof := POOF_SCENE.instantiate() as Node2D
	poof.position = position + Vector2(0, -20)
	get_parent().add_child(poof)


func _has_happened(id: StringName) -> bool:
	return GameState.has_item(id) or GameState.has_flag(id)


# The last stage of the Dialogue File whose "if" has happened.
func _current_stage() -> Dictionary:
	var chosen: Dictionary = _stages[0]
	for stage: Dictionary in _stages:
		var happened := true
		for id: String in stage_ids(stage):
			happened = happened and _has_happened(StringName(id))
		if happened:
			chosen = stage
	return chosen
