class_name Bounties
extends RefCounted
## The bounty board in Meadow Village (src/entities/objects/bounty_board.gd).
## It puts up one bounty at a time from data/world/bounties.json, in order:
## "beat so many of one kind of creature". A bounty goes up the first time the
## hero reads the board, and only creatures beaten after that count
## (GameState.bounty_marks remembers how many of the kind had been beaten
## then). Once enough are beaten, the board pays the coins and XP and puts up
## the next one. A paid bounty is the saved flag "bounty_" + its id.

const DATA := "res://data/world/bounties.json"
const PAID_PREFIX := "bounty_"
const ALL_PAID := "NO BOUNTIES LEFT. THE VILLAGE SLEEPS\nSOUNDLY, AND IT IS ALL THANKS TO YOU!"
const DONE_MESSAGE := "BOUNTY DONE! THE BOARD IN THE\nVILLAGE HAS YOUR REWARD."


## Every bounty of the data, in order, each a Dictionary with "id",
## "creature", "what", "count", "coins" and "xp".
static func all() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("Bounties: cannot read " + DATA)
		return list
	for entry: Variant in (json.data as Dictionary).get("bounties", []):
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list


## The bounty on the board now: the first one not paid yet ({} when every
## bounty is paid).
static func current() -> Dictionary:
	for bounty: Dictionary in all():
		if not is_paid(bounty):
			return bounty
	return {}


## The flag set once this bounty is paid.
static func paid_flag(bounty: Dictionary) -> StringName:
	return StringName(PAID_PREFIX + str(bounty.get("id", "")))


## True once this bounty has been paid.
static func is_paid(bounty: Dictionary) -> bool:
	return GameState.has_flag(paid_flag(bounty))


## True once this bounty has gone up on the board.
static func is_up(bounty: Dictionary) -> bool:
	return GameState.bounty_marks.has(_id(bounty))


## How many of its creatures were beaten since the bounty went up (no more
## than it asks for).
static func progress(bounty: Dictionary) -> int:
	if not is_up(bounty):
		return 0
	var beaten := Bestiary.defeated(_kind(bounty)) - GameState.bounty_marks[_id(bounty)]
	return clampi(beaten, 0, _goal(bounty))


## True when the board has something new: a bounty to put up or to pay.
static func has_news() -> bool:
	var bounty := current()
	return not bounty.is_empty() and (not is_up(bounty) or progress(bounty) >= _goal(bounty))


## What the board says when the hero reads it. Reading it puts up the bounty,
## or pays it (and puts up the next) once it is done.
static func read_board() -> String:
	var bounty := current()
	if bounty.is_empty():
		return ALL_PAID
	if not is_up(bounty):
		_put_up(bounty)
		return "A NEW BOUNTY! " + wanted(bounty)
	if progress(bounty) < _goal(bounty):
		return "BOUNTY: %sSO FAR: %d OF %d." % [wanted(bounty), progress(bounty), _goal(bounty)]
	return _pay(bounty)


## A bounty's words: what to beat, then the reward ("BEAT 10 CRYSTAL WALKERS.
## REWARD: 20 COINS AND 40 XP."), each ending with a new line.
static func wanted(bounty: Dictionary) -> String:
	return (
		"BEAT %d %s.\nREWARD: %d COINS AND %d XP.\n"
		% [_goal(bounty), str(bounty.get("what", "")), _coins(bounty), _xp(bounty)]
	)


## The bounty up on the board as a quest of the QUESTS page (Journal.entries()
## lists it after the open quests), or {} while none is up.
static func journal_entry() -> Dictionary:
	var bounty := current()
	if bounty.is_empty() or not is_up(bounty):
		return {}
	var what := "%d %s" % [_goal(bounty), str(bounty.get("what", ""))]
	var reward := "%d COINS AND %d XP" % [_coins(bounty), _xp(bounty)]
	var text := (
		"BEAT %s (%d OF %d). THE BOARD IN THE VILLAGE PAYS %s."
		% [what, progress(bounty), _goal(bounty), reward]
	)
	if progress(bounty) >= _goal(bounty):
		text = "ALL %s ARE BEATEN! THE BOARD IN THE VILLAGE HAS %s FOR YOU." % [what, reward]
	return {"id": "bounty", "title": "BOUNTY", "text": text, "done": false, "where": ""}


## Bestiary.note_defeat() calls this for every beaten creature: says so when
## the bounty on the board has just been done.
static func note_defeat(kind: StringName) -> void:
	var bounty := current()
	if bounty.is_empty() or not is_up(bounty) or _kind(bounty) != kind:
		return
	var beaten := Bestiary.defeated(kind) - GameState.bounty_marks[_id(bounty)]
	if beaten == _goal(bounty):
		GameState.show_message(DONE_MESSAGE)


static func _put_up(bounty: Dictionary) -> void:
	GameState.bounty_marks[_id(bounty)] = Bestiary.defeated(_kind(bounty))


# Pays a done bounty and puts up the next; returns what the board says.
static func _pay(bounty: Dictionary) -> String:
	GameState.set_flag(paid_flag(bounty))
	GameState.add_coins(_coins(bounty))
	Sound.play(&"purchase", 0.0)
	var level := HeroStats.level
	HeroStats.add_xp(_xp(bounty))
	var words := "BOUNTY DONE! +%d COINS, +%d XP.\n" % [_coins(bounty), _xp(bounty)]
	var next := current()
	if not next.is_empty():
		_put_up(next)
	if HeroStats.level > level:
		# (Said here, as this message takes the place of the level's own.)
		return words + "LEVEL %d! YOU HAVE A POINT TO SPEND." % HeroStats.level
	if next.is_empty():
		return words + "THAT WAS THE LAST ONE. THANK YOU!"
	return words + "NEXT: " + wanted(next).strip_edges()


static func _id(bounty: Dictionary) -> StringName:
	return StringName(str(bounty.get("id", "")))


static func _kind(bounty: Dictionary) -> StringName:
	return StringName(str(bounty.get("creature", "")))


static func _goal(bounty: Dictionary) -> int:
	return maxi(int(bounty.get("count", 1)), 1)


static func _coins(bounty: Dictionary) -> int:
	return int(bounty.get("coins", 0))


static func _xp(bounty: Dictionary) -> int:
	return int(bounty.get("xp", 0))
