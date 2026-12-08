class_name Armor
extends RefCounted
## The mail Hedda the smith forges at her forge in Meadow Village (two shop
## items there sell it, src/world/overworld/village_top.tscn): steel plates,
## drawn after the hearts in the HUD (src/ui/hud/hud_bar.gd). A plate takes a
## heart's worth of a blow for the hero before any heart is lost, with a
## clang instead of blood. A plate knocked away mends by itself after
## MEND_TIME seconds in which nothing hurt the hero, one plate at a time.
##
## Iron mail (Items.MAIL) has IRON_PLATES plates; once Hedda has tempered it
## with alien scrap (TEMPERED_FLAG), STARMETAL_PLATES. GameState.armor_plates
## holds the plates in place now. It is not saved: every plate is back in
## place when a saved game is loaded, and when the hero gets up after GAME
## OVER.

## Set when Hedda tempers the iron mail into starmetal mail.
const TEMPERED_FLAG := &"mail_tempered"
const IRON_PLATES := 1
const STARMETAL_PLATES := 2
## Seconds without a blow before a knocked-away plate mends.
const MEND_TIME := 8.0
## The colour of the words over the hero when a plate takes a blow or mends.
const STEEL_COLOR := Color(0.75, 0.84, 1.0)
## Where those words rise, from the hero's feet.
const WORDS_OFFSET := Vector2(0, -82)

static var _mend_timer: float = MEND_TIME


## How many plates the hero's mail has (0 without mail).
static func max_plates() -> int:
	if not GameState.has_item(Items.MAIL):
		return 0
	return STARMETAL_PLATES if GameState.has_flag(TEMPERED_FLAG) else IRON_PLATES


## Puts every plate back in place (new mail, a loaded game, after GAME OVER).
static func fill() -> void:
	GameState.armor_plates = max_plates()
	_mend_timer = MEND_TIME
	_changed()


## A blow of hearts hearts at hero: the plates in place take what they can.
## Returns the hearts the hero still loses.
static func soak(hero: Node2D, hearts: int) -> int:
	_mend_timer = MEND_TIME
	var taken := mini(hearts, GameState.armor_plates)
	if taken <= 0:
		return hearts
	GameState.armor_plates -= taken
	Sound.play(&"armor_clang", 0.06)
	FloatText.spawn(hero, hero.global_position + WORDS_OFFSET, "CLANG!", STEEL_COLOR)
	_changed()
	return hearts - taken


## Counts down to the next plate mending; HeroStats calls it every frame
## while the game goes on. hero: the hero, or null when there is none.
static func mend(delta: float, hero: Node2D) -> void:
	var most := max_plates()
	if GameState.armor_plates > most:
		GameState.armor_plates = most
		_changed()
	if hero == null or GameState.armor_plates >= most or GameState.health <= 0:
		_mend_timer = MEND_TIME
		return
	_mend_timer -= delta
	if _mend_timer > 0.0:
		return
	_mend_timer = MEND_TIME
	GameState.armor_plates += 1
	Sound.play(&"plate_mend", 0.0, -4.0)
	FloatText.spawn(hero, hero.global_position + WORDS_OFFSET, "+1", STEEL_COLOR)
	_changed()


# The HUD redraws the hearts (and the plates after them).
static func _changed() -> void:
	GameState.health_changed.emit(GameState.health, GameState.max_health)
