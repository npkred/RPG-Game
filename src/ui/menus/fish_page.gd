class_name FishPage
extends ScreenPage
## The FISH page of the HERO screen: the fish the hero carries
## (src/core/fish_bag.gd) and the fish log. There is a box for every kind of
## fish in data/items/fish.json: a kind caught at least once shows its
## picture and how many are in the bag; one never caught is only a dark
## shape with a "?". The tip of a box tells what that fish is worth and
## where it bites (for one never caught, only where it bites). The box of
## the catch of the day (FishBag.catch_of_the_day()) has a 3X badge: it
## sells for three times as much today. Below the boxes four pictures add it
## all up: the coins, what the whole catch is worth, the fish log and the
## catch of the day, each with a tip of its own.

const FISH_PICTURES: Texture2D = preload("res://assets/ui/menus/fishing_fish.png")
const COINS_ICON: Texture2D = preload("res://assets/ui/icons/icon_coins.png")
const BAG_ICON: Texture2D = preload("res://assets/ui/icons/icon_tab_items.png")
const LOG_ICON: Texture2D = preload("res://assets/ui/icons/icon_menu_quests.png")
const DAY_ICON: Texture2D = preload("res://assets/ui/icons/icon_star.png")
## The most boxes in a row.
const COLUMNS := 7
## Where the first box is, the space each box takes and the gap between two.
const ORIGIN := Vector2(15, 30)
const CELL := Vector2(42, 28)
const GAP := 4.0
## The size of one fish picture.
const PICTURE_SIZE := Vector2(32, 16)
## The four totals under the boxes: where the first is, its size, the step.
const FIRST_TOTAL := Rect2(15, 122, 68, 16)
const TOTAL_STEP := 74.0
const TOTALS: Array[StringName] = [&"coins", &"worth", &"log", &"day"]
const DAY_COLOR := Color(1.0, 0.78, 0.2)

var _fish: Array[Dictionary] = []
var _pictures: Array[AtlasTexture] = []
var _counts: Array[PixelText] = []
var _total_texts: Array[PixelText] = []
var _badge: PixelText = null


func _ready() -> void:
	_fish = FishBag.all_fish()
	for i: int in _fish.size():
		var picture := AtlasTexture.new()
		picture.atlas = FISH_PICTURES
		picture.region = Rect2(Vector2(i * PICTURE_SIZE.x, 0), PICTURE_SIZE)
		_pictures.append(picture)
		_counts.append(_add_text(Vector2.ZERO, COUNT_COLOR))
	for i: int in TOTALS.size():
		var box := spot_rect(_fish.size() + i)
		_total_texts.append(_add_text(box.position + Vector2(15, 4), TEXT_COLOR))
	_badge = _add_text(Vector2.ZERO, DAY_COLOR, "%dX" % FishBag.DAY_BONUS)
	_badge.name = "DayBadge"
	refresh()


## How many kinds of fish have been caught (x) out of how many there are (y).
static func caught_kinds() -> Vector2i:
	var count := Vector2i.ZERO
	for entry: Dictionary in FishBag.all_fish():
		count.y += 1
		if FishingGame.has_caught(str(entry.get("id", ""))):
			count.x += 1
	return count


func spot_count() -> int:
	return _fish.size() + TOTALS.size()


func spot_rect(index: int) -> Rect2:
	if index >= _fish.size():
		var total := FIRST_TOTAL
		total.position.x += (index - _fish.size()) * TOTAL_STEP
		return total
	var spot := ORIGIN + Vector2(index % COLUMNS, floorf(index / float(COLUMNS))) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func spot_id(index: int) -> StringName:
	if index < 0 or index >= spot_count():
		return &""
	if index >= _fish.size():
		return TOTALS[index - _fish.size()]
	return _id(index)


func tip(index: int) -> Dictionary:
	if index < 0 or index >= spot_count():
		return {}
	if index >= _fish.size():
		return _total_tip(TOTALS[index - _fish.size()])
	var fish := _fish[index]
	var id := _id(index)
	var waters := "BITES IN: " + FishBag.waters_text(fish)
	if not FishingGame.has_caught(str(id)):
		return {
			"icon": _pictures[index],
			"icon_tint": UNKNOWN_TINT,
			"title": UNKNOWN_TITLE,
			"text": "NOT CAUGHT YET. " + waters,
			"color": MUTED,
		}
	var amount := FishBag.count(id)
	var value := FishBag.price_of(id)
	var title := str(fish.get("name", ""))
	if amount > 0:
		title += "   %d IN THE BAG" % amount
	var worth := "NOT WORTH KEEPING: TOSSED BACK."
	if value > 0:
		worth = "WORTH %d %s EACH." % [value, "COIN" if value == 1 else "COINS"]
		if amount > 1:
			worth += " ALL %d: %d COINS." % [amount, amount * value]
	if id == FishBag.catch_of_the_day():
		worth = "CATCH OF THE DAY! %d COINS EACH TODAY." % value
	return {"icon": _pictures[index], "title": title, "text": worth + " " + waters, "color": GOLD}


func refresh() -> void:
	var today := FishBag.catch_of_the_day()
	_badge.visible = false
	for i: int in _fish.size():
		var amount := FishBag.count(_id(i))
		var label := _counts[i]
		label.text = "X%d" % amount if amount > 0 else ""
		label.position = spot_rect(i).end - label.get_text_size() - Vector2(2, 1)
		if _id(i) == today:
			_badge.visible = true
			_badge.position = spot_rect(i).position + Vector2(3, 2)
	var kinds := caught_kinds()
	_total_texts[0].text = str(GameState.coins)
	_total_texts[1].text = str(FishBag.worth())
	_total_texts[2].text = "%d/%d" % [kinds.x, kinds.y]
	_total_texts[3].text = "3X"
	_total_texts[3].color = DAY_COLOR
	queue_redraw()


## The totals (the tests read them): "COINS 12   THE CATCH IS WORTH 9
## FISH LOG 1 OF 20".
func shown_text() -> String:
	var kinds := caught_kinds()
	return (
		"COINS %d   THE CATCH IS WORTH %d   FISH LOG %d OF %d"
		% [GameState.coins, FishBag.worth(), kinds.x, kinds.y]
	)


func _id(index: int) -> StringName:
	return StringName(str(_fish[index].get("id", "")))


func _total_tip(total: StringName) -> Dictionary:
	match total:
		&"coins":
			return {
				"icon": COINS_ICON,
				"title": "COINS   %d" % GameState.coins,
				"text": "SELL YOUR FISH TO TOBIN IN MEADOW HARBOR FOR COINS.",
				"color": GOLD,
			}
		&"worth":
			return {
				"icon": BAG_ICON,
				"title": "THE CATCH IS WORTH %d" % FishBag.worth(),
				"text": "WHAT ALL THE FISH IN YOUR BAG FETCH TOGETHER, TODAY.",
				"color": GOLD,
			}
		&"log":
			var kinds := caught_kinds()
			return {
				"icon": LOG_ICON,
				"title": "FISH LOG   %d OF %d" % [kinds.x, kinds.y],
				"text": "EVERY KIND OF FISH YOU HAVE CAUGHT AT LEAST ONCE.",
				"color": GOLD,
			}
	var today := FishBag.fish_data(FishBag.catch_of_the_day())
	return {
		"icon": DAY_ICON,
		"title": "CATCH OF THE DAY: " + str(today.get("name", "")),
		"text": "IT SELLS FOR THREE TIMES ITS WORTH TODAY. TOMORROW IT IS ANOTHER FISH.",
		"color": DAY_COLOR,
	}


func _draw() -> void:
	for i: int in _fish.size():
		var box := spot_rect(i)
		var known := FishingGame.has_caught(str(_id(i)))
		draw_rect(box.grow(1.0), DARK_EDGE)
		draw_rect(box, BOX_COLOR if known else BOX_COLOR.darkened(0.35))
		draw_rect(box.grow(-0.5), EDGE_COLOR if known else EDGE_COLOR.darkened(0.4), false, 1.0)
		var spot := (box.position + Vector2((box.size.x - PICTURE_SIZE.x) / 2.0, 2.0)).round()
		draw_texture_rect(
			_pictures[i], Rect2(spot, PICTURE_SIZE), false, Color.WHITE if known else SHADOW_COLOR
		)
		if not known:
			_draw_question(box.position + Vector2(box.size.x - 6, 2))
	var icons: Array[Texture2D] = [COINS_ICON, BAG_ICON, LOG_ICON, DAY_ICON]
	for i: int in TOTALS.size():
		var box := spot_rect(_fish.size() + i)
		_draw_frame(box, PANEL_COLOR, EDGE_COLOR.darkened(0.2))
		draw_texture(icons[i], box.position + Vector2(3, 3))
