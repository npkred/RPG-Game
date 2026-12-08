class_name FortuneTeller
extends Villager
## A seer who sells hints. For Price coins her crystal ball shows where the
## next secret or piece of heart the hero has not found yet is hidden. The
## hints, easiest first, are the "hints" list in data/world/journal.json:
## one per secret and per piece of heart. Each hint is paid for once; asking
## again repeats it for free until that thing is found. A hint for something
## that can no longer be reached (its gone_after has happened) is left out.
##
## The first talk is free and says First Talk. Later, Talk is said before the
## hint, Poor Talk when the hero has too few coins, and Done Talk once every
## secret and piece of heart is found. Write {price} for the price. With a
## Dialogue File (data/dialogue/orla_seer.json), its stage for the story so
## far is said in place of Talk.

## Coins for one hint.
@export var price: int = 10
@export var first_talk: PackedStringArray = PackedStringArray()
@export var poor_talk: PackedStringArray = PackedStringArray()
@export var done_talk: PackedStringArray = PackedStringArray()
## Set by the first talk, so it is said only once.
@export var met_flag: StringName = &"seer_met"


## The next hint the crystal shows, as {"id", "text"}, or {} when every
## secret and piece of heart has been found.
static func next_hint() -> Dictionary:
	for hint: Variant in Journal.load_data().get("hints", []):
		if hint is Dictionary and Journal.is_hint_open(hint as Dictionary):
			return hint
	return {}


## The flag that remembers this hint was paid for.
static func paid_flag(hint: Dictionary) -> StringName:
	return StringName("seer_paid_" + str(hint.get("id", "")))


func current_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var hint := next_hint()
	if not GameState.has_flag(met_flag) and not first_talk.is_empty():
		lines = first_talk.duplicate()
	elif hint.is_empty():
		lines = done_talk.duplicate()
	elif GameState.has_flag(paid_flag(hint)):
		lines = talk.duplicate()
		if not _stages.is_empty():
			lines = PackedStringArray(_current_stage().get("lines", []))
		lines.append(str(hint.get("text", "")))
	else:
		lines = poor_talk.duplicate()
	for i: int in lines.size():
		lines[i] = lines[i].replace("{price}", str(price))
	return lines


func start_talking() -> void:
	var hint := next_hint()
	var met := GameState.has_flag(met_flag) or first_talk.is_empty()
	if met and not hint.is_empty() and not GameState.has_flag(paid_flag(hint)):
		if GameState.spend_coins(price):
			GameState.set_flag(paid_flag(hint))
			Sound.play(&"coin", 0.0)
	super.start_talking()
	GameState.set_flag(met_flag)
