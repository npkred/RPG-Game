class_name HudTips
extends RefCounted
## The tips of the HUD (src/ui/hud/hud.gd): point the mouse at the hearts,
## the plates, a counter, the level, a bar, the sun or moon, an item slot or
## a Sun Shard socket, and a tip tells what it is and how many the hero has
## (src/ui/hud/world_tip.gd shows it, below the thing pointed at). Each spot
## is a box on the HUD's 320 x 180 grid with a tip (a Dictionary, as
## src/ui/menus/screen_page.gd says).

const GOLD := Color(1.0, 0.82, 0.3)
const STAMINA_ICON := "res://assets/ui/icons/icon_stamina.png"
const LEVEL_ICON := "res://assets/ui/icons/icon_star.png"
const CLOCK_ICON := "res://assets/ui/icons/icon_clock.png"
## How wide each counter's box is (its picture and its number), from its
## picture. The coins have room for five numbers.
const COUNTER_WIDTH := 22.0
const COIN_WIDTH := 40.0
const SCRAP_TEXT := (
	"BEATEN FOES DROP IT. HEDDA THE SMITH IN SUNHAVEN FORGES IT INTO MAIL"
	+ " AND BLADES, AND BUYS WHAT YOU DO NOT NEED."
)
const HEART_TEXT := (
	"A BLOW TAKES ONE. WITH NONE LEFT, A POTION FILLS THEM ALL AGAIN; WITHOUT ONE"
	+ " YOU FALL AND TRY AGAIN WITH FULL HEARTS. FOES DROP SMALL HEARTS."
)
const STAMINA_TEXT := (
	"A DASH AND A SPIN ATTACK USE IT, AND IT FILLS UP AGAIN BY ITSELF. RANKS OF"
	+ " STAMINA MAKE THE BAR LONGER."
)
const CLOCK_TEXT := (
	"THE TIME OF DAY. NIGHT DARKENS THE OUTDOOR AREAS AND BRINGS OTHER CREATURES."
	+ " SLEEP IN THE COTTAGE BED TO WAIT FOR MORNING OR NIGHT."
)


## The spot of the HUD at this point (HUD pixels): a Dictionary with "area"
## (Rect2) and "tip", or an empty one where there is nothing to tell about.
static func spot_at(hud: Hud, point: Vector2) -> Dictionary:
	for spot: Dictionary in spots(hud):
		if (spot["area"] as Rect2).has_point(point):
			return spot
	return {}


## Every spot of the HUD shown now, each a Dictionary with "area" and "tip".
static func spots(hud: Hud) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append_array(_heart_spots())
	list.append_array(_counter_spots(hud))
	list.append_array(_stat_spots(hud))
	list.append_array(_slot_spots(hud.get_node(^"Bar") as HudBar))
	return list


static func _heart_spots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var hearts := HudBar.hearts_shown()
	var words := HEART_TEXT
	if GameState.heart_pieces > 0:
		words += (
			" PIECES OF HEART: %d OF %d FOR ONE MORE."
			% [GameState.heart_pieces, GameState.PIECES_PER_HEART]
		)
	var tip := {
		"icon": HudBar.HEART_FULL,
		"title": "HEARTS %d OF %d" % [GameState.health, GameState.max_health],
		"text": words,
		"color": GOLD,
	}
	list.append({"area": _row_box(0, hearts), "tip": tip})
	var plates := Armor.max_plates()
	if plates > 0:
		var entry := ItemsPage.item(Items.MAIL)
		var prefix := "later_" if GameState.has_flag(Armor.TEMPERED_FLAG) else ""
		var plate_tip := {
			"icon": HudBar.PLATE_FULL,
			"title": "STEEL PLATES %d OF %d" % [GameState.armor_plates, plates],
			"text": str(entry.get(prefix + "text", "")),
			"color": GOLD,
		}
		list.append({"area": _row_box(hearts, plates), "tip": plate_tip})
	return list


# The box round count hearts (or plates) from heart number first on.
static func _row_box(first: int, count: int) -> Rect2:
	var box := Rect2(HudBar.heart_spot(first), Vector2(HudBar.HEART_SPACING, 8))
	for i: int in range(first + 1, first + count):
		box = box.merge(Rect2(HudBar.heart_spot(i), Vector2(HudBar.HEART_SPACING, 8)))
	return box


static func _counter_spots(hud: Hud) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var counters := hud.get_node(^"Counters") as Node2D
	var shown: Array[Array] = [
		["CoinIcon", Items.COINS, GameState.coins],
		["KeyIcon", Items.KEY, GameState.keys],
		["PotionIcon", Items.POTION, GameState.potions],
		["BombIcon", Items.BOMBS, GameState.bombs],
	]
	for row: Array in shown:
		var icon := counters.get_node(NodePath(str(row[0]))) as Sprite2D
		var entry := ItemsPage.item(row[1] as StringName)
		var tip := {
			"icon": Items.icon(row[1] as StringName),
			"title": "%s %d" % [str(entry.get("name", "")), int(row[2])],
			"text": Controls.fill_in(str(entry.get("text", ""))),
			"color": GOLD,
		}
		var width := COIN_WIDTH if row[1] == Items.COINS else COUNTER_WIDTH
		list.append({"area": _counter_box(counters, icon, width), "tip": tip})
	var scrap := counters.get_node(^"ScrapIcon") as Sprite2D
	if scrap.visible:
		var scrap_tip := {
			"icon": scrap.texture,
			"title": "SCRAP %d" % GameState.scrap,
			"text": SCRAP_TEXT,
			"color": GOLD,
		}
		list.append({"area": _counter_box(counters, scrap, COUNTER_WIDTH), "tip": scrap_tip})
	var clock := counters.get_node_or_null(^"DayClock") as Node2D
	if clock != null and clock.visible:
		var clock_tip := {
			"icon": load(CLOCK_ICON) as Texture2D,
			"title": "%s, DAY %d" % [DayNight.part_of_day(), DayNight.day()],
			"text": CLOCK_TEXT,
			"color": GOLD,
		}
		var corner := counters.position + clock.position
		list.append({"area": Rect2(corner, Vector2(9, 9)), "tip": clock_tip})
	return list


static func _counter_box(counters: Node2D, icon: Sprite2D, width: float) -> Rect2:
	return Rect2(counters.position + icon.position + Vector2(0, -1), Vector2(width, 10))


static func _stat_spots(hud: Hud) -> Array[Dictionary]:
	var corner := (hud.get_node(^"Stats") as Node2D).position
	var next := HeroStats.level + 1
	var words := "BEATEN FOES GIVE XP. EACH LEVEL GIVES A POINT TO SPEND."
	if HeroStats.level < HeroStats.MAX_LEVEL:
		words = (
			"%d OF %d XP TO LEVEL %d. " % [HeroStats.xp, HeroStats.xp_to_next_level(), next] + words
		)
	if HeroStats.points > 0:
		words += Controls.fill_in(" %d TO SPEND NOW: {bag} OPENS THE HERO PAGE." % HeroStats.points)
	var level_tip := {
		"icon": load(LEVEL_ICON) as Texture2D,
		"title": "LEVEL %d" % HeroStats.level,
		"text": words,
		"color": GOLD,
	}
	var longest := HeroStats.max_stamina()
	var width := roundf(HudStats.BAR_WIDTH * longest / HeroStats.BASE_STAMINA)
	var stamina_tip := {
		"icon": load(STAMINA_ICON) as Texture2D,
		"title": "STAMINA %d OF %d" % [roundi(HeroStats.stamina), roundi(longest)],
		"text": STAMINA_TEXT,
		"color": GOLD,
	}
	var bar_x := HudStats.BAR_X - 1.0
	var list: Array[Dictionary] = []
	list.append({"area": Rect2(corner + Vector2(-1, -1), Vector2(bar_x, 10)), "tip": level_tip})
	var stamina_box := Rect2(corner + Vector2(bar_x, 0), Vector2(width + 2, 5))
	list.append({"area": stamina_box, "tip": stamina_tip})
	var xp_box := Rect2(corner + Vector2(bar_x, 5), Vector2(HudStats.BAR_WIDTH + 2, 4))
	list.append({"area": xp_box, "tip": level_tip})
	return list


static func _slot_spots(bar: HudBar) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var golden := GameState.has_item(Items.SWORD) and GameState.has_item(Items.SWORD_UPGRADE)
	var steel := GameState.has_item(Items.BOW) and GameState.has_item(Items.BOW_UPGRADE)
	# The sword, the bow and the grapple: their slot and the button written
	# under it.
	var tall := Vector2(HudBar.SLOT_SIZE.x, 26)
	var sword := Items.SWORD_UPGRADE if golden else Items.SWORD
	list.append(_item_spot(Rect2(HudBar.SWORD_SLOT, tall), sword))
	list.append(_item_spot(Rect2(HudBar.BOW_SLOT, tall), Items.BOW_UPGRADE if steel else Items.BOW))
	if GameState.has_item(Items.GRAPPLE):
		list.append(_item_spot(Rect2(HudBar.GRAPPLE_SLOT, tall), Items.GRAPPLE))
	var corner := HudBar.first_passive_slot()
	for item_id: StringName in HudBar.PASSIVE_ITEMS:
		if GameState.has_item(item_id):
			corner.x -= HudBar.SLOT_STEP
			list.append(_item_spot(Rect2(corner, HudBar.SLOT_SIZE), item_id))
	if bar.shows_shards():
		for i: int in Items.SUN_SHARDS.size():
			var spot := HudBar.SHARD_SPOT + Vector2(i * HudBar.SHARD_STEP, 0)
			list.append(_item_spot(Rect2(spot, Vector2(10, 10)), Items.SUN_SHARDS[i]))
	return list


# An item's spot, with the tip the ITEMS page gives it (??? and where to look
# for one not found yet).
static func _item_spot(area: Rect2, item_id: StringName) -> Dictionary:
	var entry := ItemsPage.item(item_id)
	var tip := ItemsPage.item_tip(entry, GameState.has_item(item_id), Items.icon(item_id))
	return {"area": area, "tip": tip}
