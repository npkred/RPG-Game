class_name UpgradesPage
extends ScreenPage
## The UPGRADES page of the HERO screen: a card for each piece of gear
## (SWORD, BOW, ARMOR, BOMBS, FISHING, EXPLORING; "upgrades" in
## data/world/items.json). A card shows its steps left to right, each a box
## with its picture; an arrow between two steps lights up once the first is
## found. The card's top line tells how many steps are found, or ALL FOUND.
## The tip of a step found tells what it does; the tip of one still missing
## tells where to look for it, so the player always knows what to do next.

## The cards: two in a row, the first top left, this far apart.
const FIRST_CARD := Rect2(8, 30, 148, 40)
const CARD_STEP := Vector2(156, 44)
## The steps of a card: the first box (inside the card), its size, and the
## space from one box to the next.
const FIRST_BOX := Vector2(6, 14)
const BOX_SIZE := Vector2(22, 22)
const BOX_STEP := 34.0
## What follows an item id in the data to mean its later step.
const LATER_MARK := "+"
## The pictures of the steps whose item changes picture once made better.
const FIRST_ICONS: Dictionary[StringName, String] = {
	Items.SWORD_UPGRADE: Items.SWORD_UPGRADE_ICON_PATH,
	Items.MAIL: Items.MAIL_ICON_PATH,
}
const LATER_ICONS: Dictionary[StringName, String] = {
	Items.SWORD_UPGRADE: Items.STAR_EDGE_ICON_PATH,
	Items.MAIL: Items.STAR_MAIL_ICON_PATH,
}
const CARD_COLOR := Color(0.12, 0.09, 0.21)
const DONE_EDGE := Color(0.85, 0.66, 0.24)

# Each card: "name", "chain", "steps" (the step names from the data).
var _cards: Array[Dictionary] = []
# Every step of every card, in order: "card", "slot", "id", "later",
# "picture" and "entry" (the item's data).
var _steps: Array[Dictionary] = []
var _names: Array[PixelText] = []
var _tallies: Array[PixelText] = []


func _ready() -> void:
	_cards = ItemsPage.upgrades()
	for c: int in _cards.size():
		var steps: Array = _cards[c].get("steps", [])
		for slot: int in mini(steps.size(), 4):
			_steps.append(_make_step(c, slot, str(steps[slot])))
		var card := card_rect(c)
		_names.append(_add_text(card.position + Vector2(6, 4), TEXT_COLOR, str(_cards[c]["name"])))
		_tallies.append(_add_text(card.position + Vector2(0, 4), MUTED))
	refresh()


## Where card number index is.
func card_rect(index: int) -> Rect2:
	var spot := FIRST_CARD.position
	spot += Vector2(index % 2, floorf(index / 2.0)) * CARD_STEP
	return Rect2(spot, FIRST_CARD.size)


## How many steps of card number index are found (x) out of how many (y).
func card_tally(index: int) -> Vector2i:
	var tally := Vector2i.ZERO
	for step: Dictionary in _steps:
		if int(step["card"]) == index:
			tally.y += 1
			if _is_found(step):
				tally.x += 1
	return tally


func spot_count() -> int:
	return _steps.size()


func spot_rect(index: int) -> Rect2:
	if index < 0 or index >= _steps.size():
		return Rect2()
	var step := _steps[index]
	var card := card_rect(int(step["card"]))
	var spot := card.position + FIRST_BOX + Vector2(int(step["slot"]) * BOX_STEP, 0)
	return Rect2(spot, BOX_SIZE)


func spot_id(index: int) -> StringName:
	if index < 0 or index >= _steps.size():
		return &""
	var step := _steps[index]
	return StringName(str(step["id"]) + (LATER_MARK if step["later"] else ""))


func tip(index: int) -> Dictionary:
	if index < 0 or index >= _steps.size():
		return {}
	var step := _steps[index]
	var entry: Dictionary = step["entry"]
	var found := _is_found(step)
	var shown: Dictionary
	if step["later"]:
		shown = _later_tip(entry, found)
	else:
		shown = ItemsPage.item_tip(entry, found, null)
		# A step made better since still tells what the first step was.
		if found and entry.has("later_if"):
			shown["title"] = str(entry.get("name", ""))
			shown["text"] = Controls.fill_in(str(entry.get("text", "")))
	shown["icon"] = step["picture"]
	if not found:
		shown["icon_tint"] = UNKNOWN_TINT
	var card := _cards[int(step["card"])]
	shown["title"] = "%s: %s" % [card["name"], shown["title"]]
	return shown


func refresh() -> void:
	for c: int in _cards.size():
		var tally := card_tally(c)
		var label := _tallies[c]
		label.text = "ALL FOUND" if tally.x == tally.y else "%d OF %d" % [tally.x, tally.y]
		label.color = GOLD if tally.x == tally.y else MUTED
		label.position.x = card_rect(c).end.x - 6.0 - label.get_text_size().x
	queue_redraw()


func shown_text() -> String:
	var lines := PackedStringArray()
	for c: int in _cards.size():
		lines.append("%s %s" % [_names[c].text, _tallies[c].text])
	return "\n".join(lines)


func _make_step(card: int, slot: int, name: String) -> Dictionary:
	var later := name.ends_with(LATER_MARK)
	var id := StringName(name.trim_suffix(LATER_MARK))
	var path := ""
	if later:
		path = LATER_ICONS.get(id, "")
	else:
		path = FIRST_ICONS.get(id, "")
	var picture := load(path) as Texture2D if path != "" else Items.icon(id)
	var step := {"card": card, "slot": slot, "id": id, "later": later, "picture": picture}
	step["entry"] = ItemsPage.item(id)
	return step


func _is_found(step: Dictionary) -> bool:
	var id: StringName = step["id"]
	if step["later"]:
		var entry: Dictionary = step["entry"]
		return Journal.has_happened(str(entry.get("later_if", "")))
	if id == Items.BOMBS:
		return GameState.has_item(id) or GameState.bombs > 0
	return GameState.has_item(id)


# The tip of a later step (the Starmetal Edge, starmetal mail).
func _later_tip(entry: Dictionary, found: bool) -> Dictionary:
	if found:
		return {
			"title": str(entry.get("later_name", "")),
			"text": Controls.fill_in(str(entry.get("later_text", ""))),
			"color": GOLD,
		}
	var where := str(entry.get("later_where", ""))
	return {
		"title": UNKNOWN_TITLE,
		"text": UNKNOWN_TEXT + (" HOW: " + where if where != "" else ""),
		"color": MUTED,
	}


func _draw() -> void:
	for c: int in _cards.size():
		var tally := card_tally(c)
		var done := tally.x == tally.y
		_draw_frame(card_rect(c), CARD_COLOR, DONE_EDGE if done else EDGE_COLOR.darkened(0.25))
	for i: int in _steps.size():
		var step := _steps[i]
		var box := spot_rect(i)
		_draw_picture_box(box, step["picture"], _is_found(step))
		var card := _cards[int(step["card"])]
		if int(step["slot"]) > 0 and card.get("chain", true):
			var lit := _is_found(_steps[i - 1])
			_draw_arrow(Vector2(box.position.x - 3, box.get_center().y), lit)
		elif int(step["slot"]) > 0:
			# Steps that do not build on each other: a dot between them.
			var dot := Vector2(box.position.x - 6, box.get_center().y - 1)
			draw_rect(Rect2(dot, Vector2(2, 2)), EDGE_COLOR)
