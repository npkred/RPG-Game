class_name Journal
extends RefCounted
## The quest journal: reads data/world/journal.json and works out which quests
## the hero knows about, what to do next in each and which are done. Also
## counts the secrets and pieces of heart found, and how much of the
## adventure is done. Used by the QUESTS page of the pause menu and by the
## victory screen.

const DATA := "res://data/world/journal.json"
## The text of a step is cut into lines this many letters long.
const LINE_LENGTH := 46


## The data from data/world/journal.json, or {} when it cannot be read.
static func load_data() -> Dictionary:
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("Journal: cannot read " + DATA)
		return {}
	return json.data as Dictionary


## True once the hero has the item or the flag is set. "" counts as happened.
static func has_happened(id: String) -> bool:
	if id == "":
		return true
	return GameState.has_item(StringName(id)) or GameState.has_flag(StringName(id))


## The quests the hero knows about, the unfinished ones first, then the bounty
## up on the board in the village (src/core/bounties.gd), then the finished
## quests; each as {"id", "title", "text", "done", "where", "step", "steps"}:
## "step" is how many of the quest's "steps" are done (the bounty has
## neither).
static func entries() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	var finished: Array[Dictionary] = []
	for quest: Dictionary in load_data().get("quests", []):
		var entry := entry_for(quest)
		if entry.is_empty():
			continue
		if entry["done"]:
			finished.append(entry)
		else:
			shown.append(entry)
	var bounty := Bounties.journal_entry()
	if not bounty.is_empty():
		shown.append(bounty)
	shown.append_array(finished)
	return shown


## What the journal says about one quest of the data, or {} while the hero
## does not know about it.
static func entry_for(quest: Dictionary) -> Dictionary:
	var known := has_happened(str(quest.get("known_if", "")))
	var text := ""
	var where := ""
	var steps: Array = quest.get("steps", [])
	var step_now := steps.size()
	for i: int in steps.size():
		var step: Dictionary = steps[i]
		if all_happened(step.get("until", "")):
			known = true
		elif text == "":
			text = str(step.get("text", ""))
			where = str(step.get("where", ""))
			step_now = i
	if not known:
		return {}
	var done := text == ""
	if done:
		text = str(quest.get("done", ""))
	return {
		"id": str(quest.get("id", "")),
		"title": str(quest.get("title", "")),
		"text": text,
		"done": done,
		"where": where,
		"step": step_now,
		"steps": steps.size(),
	}


## Where each quest the hero knows about goes on: the quest's id, then the id
## of the place on the map (data/world/world_map.json) of its next step. Only
## unfinished quests whose next step names a place.
static func goals() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for quest: Dictionary in load_data().get("quests", []):
		var entry := entry_for(quest)
		if not entry.is_empty() and str(entry["where"]) != "":
			found[str(entry["id"])] = str(entry["where"])
	return found


## True when the id, or every id of a list, has happened.
static func all_happened(until: Variant) -> bool:
	if until is Array:
		for id: Variant in until:
			if not has_happened(str(id)):
				return false
		return true
	return has_happened(str(until))


## How many of the ids listed under key ("secrets" or "heart_pieces") have
## happened, and how many there are, as Vector2i(found, total).
static func count(key: String) -> Vector2i:
	var ids: Array = load_data().get(key, [])
	var found := 0
	for id: Variant in ids:
		if has_happened(str(id)):
			found += 1
	return Vector2i(found, ids.size())


## True while the thing a hint (from the "hints" list) leads to is still
## hidden and can still be reached: not found yet, and its gone_after (if it
## has one) has not happened.
static func is_hint_open(hint: Dictionary) -> bool:
	if has_happened(str(hint.get("id", ""))):
		return false
	var gone := str(hint.get("gone_after", ""))
	return gone == "" or not has_happened(gone)


## The places on the map where a piece of heart or a secret is still hidden
## and can be reached: place id -> how many (the "where" of each hint).
static func hidden_places() -> Dictionary[String, int]:
	var places: Dictionary[String, int] = {}
	for hint: Variant in load_data().get("hints", []):
		if hint is Dictionary and is_hint_open(hint as Dictionary):
			var where := str((hint as Dictionary).get("where", ""))
			if where != "":
				places[where] = places.get(where, 0) + 1
	return places


## How many quests are done, and how many there are, as Vector2i(done, total).
static func count_quests() -> Vector2i:
	var quests: Array = load_data().get("quests", [])
	var done := 0
	for quest: Dictionary in quests:
		var entry := entry_for(quest)
		if not entry.is_empty() and entry["done"]:
			done += 1
	return Vector2i(done, quests.size())


## How much of the adventure is done, from 0 to 100: every quest, secret and
## piece of heart counts the same. 100 only once all of them are done.
static func completion() -> int:
	var parts: Array[Vector2i] = [count_quests(), count("secrets"), count("heart_pieces")]
	var found := 0
	var total := 0
	for part: Vector2i in parts:
		found += part.x
		total += part.y
	if total == 0:
		return 0
	return floori(100.0 * found / total)


## The text cut into lines of at most length letters, at the spaces.
static func wrap(text: String, length: int = LINE_LENGTH) -> String:
	var lines := PackedStringArray()
	var line := ""
	for word: String in text.split(" ", false):
		if line == "":
			line = word
		elif line.length() + 1 + word.length() <= length:
			line += " " + word
		else:
			lines.append(line)
			line = word
	if line != "":
		lines.append(line)
	return "\n".join(lines)
