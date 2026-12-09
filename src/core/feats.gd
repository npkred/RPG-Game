class_name Feats
extends RefCounted
## The feats: goals to earn over an adventure, such as beating 100 creatures
## or catching every kind of fish (data/world/feats.json). The Game checks
## them twice a second (check()); a feat earned is saved as the flag "feat_"
## and its id, the HUD shows a banner for it (src/ui/hud/feat_banner.gd), and
## the FEATS page of the HERO screen (src/ui/menus/feats_page.gd) lists them.

const DATA := "res://data/world/feats.json"
const FLAG_PREFIX := "feat_"
## The kinds of feat feats.json can use.
const KINDS: Array[String] = [
	"defeated",
	"elites",
	"level",
	"bounties",
	"fish",
	"heart_pieces",
	"secrets",
	"creatures",
	"kingstones",
	"flag",
	"item",
	"hero_win",
]

## Off: the Game earns no feats (the screenshot maker, so that no banner shows
## up in its pictures).
static var enabled := true


## Every feat of the data, in order, each a Dictionary with "id", "name",
## "text", "kind" and maybe "goal".
static func all() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("Feats: cannot read " + DATA)
		return list
	for entry: Variant in (json.data as Dictionary).get("feats", []):
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list


## The flag set once this feat is earned.
static func flag(feat: Dictionary) -> StringName:
	return StringName(FLAG_PREFIX + str(feat.get("id", "")))


## True once this feat has been earned (and saved).
static func is_done(feat: Dictionary) -> bool:
	return GameState.has_flag(flag(feat))


## How many feats are earned, and how many there are.
static func count() -> Vector2i:
	var feats := all()
	var done := feats.filter(func(feat: Dictionary) -> bool: return is_done(feat))
	return Vector2i(done.size(), feats.size())


## How far along a feat is, as (now, goal); (0, 0) for a feat that is simply
## done or not (a flag, an item).
static func progress(feat: Dictionary) -> Vector2i:
	var goal := int(feat.get("goal", 0)) if feat.get("goal") is float else 0
	match str(feat.get("kind", "")):
		"defeated":
			return Vector2i(GameState.foes_defeated, goal)
		"elites":
			return Vector2i(GameState.elites_defeated, goal)
		"level":
			return Vector2i(HeroStats.level, goal)
		"bounties":
			var bounties := Bounties.all()
			var paid := bounties.filter(func(b: Dictionary) -> bool: return Bounties.is_paid(b))
			return Vector2i(paid.size(), bounties.size())
		"fish":
			var fish := FishingGame.load_fish()
			var caught := fish.filter(
				func(f: Dictionary) -> bool: return FishingGame.has_caught(str(f.get("id", "")))
			)
			return Vector2i(caught.size(), fish.size())
		"heart_pieces":
			return Journal.count("heart_pieces")
		"secrets":
			return Journal.count("secrets")
		"creatures":
			return Bestiary.count()
		"kingstones":
			var stones := Items.KINGSTONES.filter(
				func(id: StringName) -> bool: return GameState.has_item(id)
			)
			return Vector2i(stones.size(), Items.KINGSTONES.size())
	return Vector2i.ZERO


## True when what the feat asks for has happened (earned or not yet saved).
static func is_earned(feat: Dictionary) -> bool:
	var goal := str(feat.get("goal", ""))
	match str(feat.get("kind", "")):
		"flag":
			return GameState.has_flag(StringName(goal))
		"item":
			return GameState.has_item(StringName(goal))
		"hero_win":
			return HeroMode.is_on() and GameState.has_flag(Game.FINAL_BOSS)
	var now := progress(feat)
	return now.y > 0 and now.x >= now.y


## Saves every feat just earned and returns them (the Game shows a banner
## for each).
static func check() -> Array[Dictionary]:
	var earned: Array[Dictionary] = []
	for feat: Dictionary in all():
		if not is_done(feat) and is_earned(feat):
			GameState.set_flag(flag(feat))
			earned.append(feat)
	return earned
