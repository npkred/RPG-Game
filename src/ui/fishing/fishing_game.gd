class_name FishingGame
extends CanvasLayer
## The fishing mini-game. With the rod, the sword button opens it by any
## water (src/entities/objects/fishing_line.gd) or at a fishing spot
## (src/entities/objects/fishing_spot.gd); the world waits while it is open.
## What bites depends on the water (water_kind, from the room).
##
## How it plays:
## - WAIT: the line is out and the float bobs while a fish makes up its mind.
##   Now and then a fish only nibbles: the float twitches but stays up.
##   Pressing the sword button before the float goes under scares the fish.
## - BITE: the float is pulled under. Press the sword button quickly to hook
##   the fish (a fast fish gives less time). Hooked within PERFECT_HOOK
##   seconds is a PERFECT HOOK: the catch bar starts fuller.
## - REEL: a balance game. The fish swims to and fro along a bar; hold the
##   sword button and the green part moves right, let go and it slides back.
##   While the fish is in the green the catch bar (on the right) fills, while
##   it is out the bar drains. Full: the fish is landed. Empty: it gets away.
##   The golden hook fills the bar faster, the sturdy line drains it slower.
## - RUN: a strong fish (speed RUN_SPEED or more) makes a dash for it now and
##   then: mash the sword button presses_needed() times before the time runs
##   out to hold it (the catch bar jumps up), or it pulls a lot of line.
## - CAUGHT or LOST: press again to cast once more.
## The cancel button (Esc) puts the rod away at any time.
##
## data/items/fish.json lists the fish: what each is worth, in which waters
## it bites, how often (in the rain and at night too) and how hard it pulls.
## A fish landed goes into the hero's bag (src/core/fish_bag.gd) to be sold;
## one worth nothing is tossed back. Each kind caught is remembered with the
## flag caught_ and its id (caught_perch ...), so the golden carp can wait
## until the others have been caught. Once the fish log holds
## Items.FISH_LOG_FOR_LINE kinds, Items.FISH_LOG_FLAG is set (Captain Corwin
## then gives the sturdy line). With the shiny lure
## fish bite sooner and the rarest ones more often. A fish with an "if" bites
## only once that flag is set (the moonray: once the Sunstone lamp of the
## lighthouse burns again).
## Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The rod was put away: the game goes on.
signal finished

enum State { WAIT, BITE, REEL, RUN, CAUGHT, LOST }

const DATA := "res://data/items/fish.json"
const FLOAT_PICTURE: Texture2D = preload("res://assets/ui/menus/fishing_float.png")
## Seconds a fish takes to bite, at least and at most.
const WAIT_MIN := 1.2
const WAIT_MAX := 3.5
## Seconds between the nibbles while waiting, at least and at most, and how
## long the float twitches.
const NIBBLE_MIN := 0.5
const NIBBLE_MAX := 1.4
const NIBBLE_TIME := 0.22
## Seconds to hook a fish once the float goes under (a fish of speed 1; a
## faster fish gives less time, never less than BITE_SHORTEST).
const BITE_TIME := 0.8
const BITE_SHORTEST := 0.45
## Hooked this quickly (seconds): a perfect hook.
const PERFECT_HOOK := 0.28
## How full the catch bar is at the start (0 to 1), and after a perfect hook.
const START_CATCH := 0.3
const PERFECT_CATCH := 0.5
## How fast the catch bar fills while the fish is in the green, and drains
## while it is out (bars per second).
const FILL_RATE := 0.3
const DRAIN_RATE := 0.2
## The golden hook fills it this many times as fast; the sturdy line drains
## it this many times as fast.
const GOLDEN_HOOK_FILL := 1.35
const STURDY_LINE_DRAIN := 0.6
## The green part: how much longer it is than the fish's "zone" in fish.json,
## how fast it speeds up while the button is held (to the right) and when let
## go (back to the left), its top speed (bars per second) and how much of its
## speed it keeps when it bumps into an end.
const ZONE_GROWTH := 1.3
const ZONE_PUSH := 3.2
const ZONE_FALL := 2.4
const ZONE_TOP_SPEED := 1.1
const ZONE_BOUNCE := 0.25
## How fast the fish swims along the bar: at least, plus this much for each
## point of its speed (bars per second).
const SWIM_BASE := 0.18
const SWIM_PER_SPEED := 0.3
## Fish of at least this speed make runs: the first after RUN_FIRST seconds
## of reeling (at least and at most), then every RUN_AGAIN seconds.
const RUN_SPEED := 1.0
const RUN_FIRST := Vector2(1.6, 3.0)
const RUN_AGAIN := Vector2(2.6, 4.5)
## Seconds to mash during a run; presses needed: RUN_PRESSES plus this many
## for each point of the fish's speed above 1.
const RUN_TIME := 1.7
const RUN_PRESSES := 6
const RUN_PRESSES_PER_SPEED := 4.0
## A run held: the catch bar jumps up this much. Lost: it drops this much.
const RUN_BONUS := 0.12
const RUN_PENALTY := 0.3
## In deep water and on the reef the fish of the sea bite this much as often
## as there.
const DEEP_SEA_SHARE := 1.0 / 3.0
## The waters where the fish of the sea bite too (DEEP_SEA_SHARE as often).
const SEA_LIKE: Array[String] = ["deep", "reef"]
## With the shiny lure the wait for a bite is this part of the usual, and
## fish worth coins that bite at most this often (their weight) bite twice
## as often.
const LURE_WAIT := 0.6
const LURE_RARE_WEIGHT := 15.0
## Seconds after opening, and after a catch, before a button press counts.
const START_DELAY := 0.3
## Every kind of fish caught sets a flag: this, then the fish's id.
const CAUGHT_PREFIX := "caught_"
## The water window on the left of the box (on the 320 x 180 grid).
const WINDOW := Rect2(12, 118, 72, 50)
## How far the box moves up with At Top on (on the 320 x 180 grid).
const TOP_SHIFT := 100.0
## The size of the reel bar (its frame is drawn in the scene, Box/Bar) and
## where the catch bar stands, from the reel bar's top left corner.
const BAR_WIDTH := 200.0
const BAR_HEIGHT := 6.0
const METER := Rect2(205, -33, 5, 48)
## The colours of the water in the window for each kind of water: deep,
## the top, and the waves.
const WATER_COLORS: Dictionary[String, Array] = {
	"fresh": [Color(0.12, 0.3, 0.32), Color(0.2, 0.46, 0.44), Color(0.56, 0.82, 0.74)],
	"sea": [Color(0.1, 0.27, 0.45), Color(0.16, 0.42, 0.62), Color(0.5, 0.78, 0.9)],
	"lagoon": [Color(0.08, 0.36, 0.4), Color(0.14, 0.6, 0.6), Color(0.7, 1.0, 0.86)],
	"deep": [Color(0.04, 0.12, 0.28), Color(0.08, 0.22, 0.44), Color(0.4, 0.62, 0.9)],
	"reef": [Color(0.04, 0.32, 0.38), Color(0.1, 0.56, 0.58), Color(0.62, 0.95, 0.88)],
}
## What the box is called for each kind of water.
const WATER_TITLES: Dictionary[String, String] = {
	"fresh": "POND FISHING",
	"sea": "SEA FISHING",
	"lagoon": "LAGOON FISHING",
	"deep": "DEEP SEA",
	"reef": "REEF FISHING",
}
const LINE_COLOR := Color(0.92, 0.92, 0.85, 0.8)
const ZONE_COLOR := Color(0.25, 0.7, 0.32)
const ZONE_LIT := Color(0.45, 0.95, 0.45)
const FISH_IN := Color(1, 0.97, 0.75)
const FISH_OUT := Color(1, 0.55, 0.3)
const RUN_COLOR := Color(1, 0.6, 0.2)
const METER_BACK := Color(0.12, 0.09, 0.2)
const METER_LOW := Color(0.95, 0.3, 0.3)
const METER_MID := Color(1, 0.85, 0.3)
const METER_HIGH := Color(0.4, 0.95, 0.45)
const GOOD_COLOR := Color(1, 0.99, 0.25)
const BAD_COLOR := Color(1, 0.45, 0.4)

## The kind of water fished in (see WATER_TITLES); set it before the game
## is added to the tree.
var water_kind: String = "fresh"
## On: the box sits at the top of the screen instead of the bottom (so it
## does not hide a float low on the screen). Set it before the game is added.
var at_top: bool = false
## What is happening now (the tests read it).
var state: State = State.WAIT
## Seconds left to wait for the bite (WAIT), to hook the fish (BITE) or to
## mash (RUN).
var time_left: float = 0.0
## The fish on the line (its entry in data/items/fish.json); {} before a bite.
var fish: Dictionary = {}
## True while the sword button is held (the tests set it).
var holding: bool = false
## Where the fish is along the reel bar, from 0 to 1.
var fish_at: float = 0.5
## Where the green part starts along the bar, and how long it is (0 to 1).
var zone_start: float = 0.0
var zone_size: float = 0.3
## How full the catch bar is, from 0 to 1.
var catch_bar: float = 0.0
## Seconds until the fish's next run (the tests set it to 0 for a run now),
## and the presses made during a run.
var run_in: float = 0.0
var mashed: int = 0
## True when this fish was hooked perfectly.
var perfect: bool = false

var _all_fish: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _age: float = 0.0
var _calm: float = 0.0
var _zone_speed: float = 0.0
var _swim_to: float = 0.5
var _swim_timer: float = 0.0
var _swim_dir: float = 1.0
var _nibble_in: float = 0.0
var _nibble: float = 0.0
var _flash: float = 0.0
var _flash_text: String = ""

@onready var _window: Node2D = $Box/Window
@onready var _fish_picture: Sprite2D = $Box/Fish
@onready var _title: PixelText = $Box/Title
@onready var _info: PixelText = $Box/Info
@onready var _hint: PixelText = $Box/Hint
@onready var _log: PixelText = $Box/Log
@onready var _name: PixelText = $Box/Name
@onready var _name_back: ColorRect = $Box/NameBack
@onready var _bar: Node2D = $Box/Bar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_all_fish = load_fish()
	_fish_picture.hframes = maxi(_all_fish.size(), 1)
	if not water_kind in WATER_TITLES:
		water_kind = "fresh"
	_name.text = WATER_TITLES[water_kind]
	_name_back.size.x = _name.get_text_size().x + 8.0
	if at_top:
		($Box as Node2D).position.y = -TOP_SHIFT
	_window.draw.connect(_draw_window)
	_bar.draw.connect(_draw_bar)
	cast()


func _process(delta: float) -> void:
	_age += delta
	_calm = maxf(_calm - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	match state:
		State.WAIT:
			_wait(delta)
		State.BITE:
			time_left -= delta
			if time_left <= 0.0:
				_lose("IT GOT AWAY...", "THE FISH TOOK THE BAIT AND SWAM OFF.")
		State.REEL:
			_reel(delta)
		State.RUN:
			time_left -= delta
			fish_at = clampf(fish_at + _swim_dir * 0.25 * delta, 0.0, 1.0)
			if time_left <= 0.0:
				_end_run(false)
	_show()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		stop()
		return
	var click := event as InputEventMouseButton
	var is_click := click != null and click.button_index == MOUSE_BUTTON_LEFT
	var down := is_click and click.pressed
	var up := is_click and not click.pressed
	for action: StringName in [&"attack", &"ui_accept", &"jump"]:
		down = down or event.is_action_pressed(action)
		up = up or event.is_action_released(action)
	if up:
		holding = false
	if down:
		holding = true
		if _calm <= 0.0:
			press()


## The fish of data/items/fish.json, in order.
static func load_fish() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("FishingGame: cannot read " + DATA)
		return found
	for entry: Variant in (json.data as Dictionary).get("fish", []):
		if entry is Dictionary:
			found.append(entry as Dictionary)
	return found


## True once a fish of this kind has been caught (an id from fish.json).
static func has_caught(fish_id: String) -> bool:
	return GameState.has_flag(StringName(CAUGHT_PREFIX + fish_id))


## Throws the line out again: a fish bites after a while.
func cast() -> void:
	state = State.WAIT
	time_left = _rng.randf_range(WAIT_MIN, WAIT_MAX)
	if GameState.has_item(Items.SHINY_LURE):
		time_left *= LURE_WAIT
	fish = {}
	_calm = START_DELAY
	_nibble_in = _rng.randf_range(NIBBLE_MIN, NIBBLE_MAX)
	_nibble = 0.0
	Sound.play(&"cast", 0.05)


## What a press of the sword button does now: hook, mash, or cast again.
## (While reeling, holding the button is what counts.)
func press() -> void:
	match state:
		State.WAIT:
			_lose("TOO SOON!", "THE FLOAT WAS STILL UP. THE FISH FLED.")
		State.BITE:
			_hook()
		State.RUN:
			mashed += 1
			var part := float(mashed) / float(presses_needed())
			Sound.play(&"reel", 0.0, -4.0, 0.9 + 0.5 * part)
			if mashed >= presses_needed():
				_end_run(true)
		State.CAUGHT, State.LOST:
			cast()


## Puts the rod away and closes the box.
func stop() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	finished.emit()
	queue_free()


## True while the fish is inside the green part of the bar.
func in_zone() -> bool:
	return fish_at >= zone_start and fish_at <= zone_start + zone_size


## How fast the catch bar fills while the fish is in the green (bars per
## second): faster with the golden hook.
static func fill_rate() -> float:
	return FILL_RATE * (GOLDEN_HOOK_FILL if GameState.has_item(Items.GOLDEN_HOOK) else 1.0)


## How fast it drains while the fish is out: slower with the sturdy line.
static func drain_rate() -> float:
	return DRAIN_RATE * (STURDY_LINE_DRAIN if GameState.has_item(Items.STURDY_LINE) else 1.0)


## Seconds to hook the fish on the line once the float goes under.
func bite_window() -> float:
	var speed := float(fish.get("speed", 1.0))
	return maxf(BITE_TIME - 0.25 * (speed - 1.0), BITE_SHORTEST)


## Presses that hold the fish on the line during a run.
func presses_needed() -> int:
	var speed := float(fish.get("speed", 1.0))
	return RUN_PRESSES + maxi(roundi((speed - 1.0) * RUN_PRESSES_PER_SPEED), 0)


## True if this fish bites in this kind of water (its "waters"; a fish
## without them bites anywhere). The fish of the sea bite in deep water and on
## the reef too (but not one that needs others caught first, like the golden
## carp).
static func bites_in(entry: Dictionary, water: String) -> bool:
	if not entry.has("waters"):
		return true
	var waters: Array = entry["waters"]
	var from_sea := water in SEA_LIKE and "sea" in waters and not entry.has("needs")
	return water in waters or from_sea


## The fish that bites now, by chance (as data/items/fish.json says): one of
## those that bite in this water. While it rains (src/core/weather.gd) a
## fish's "rain" and "rain_chance" are used, at night "night" and
## "night_chance".
func pick_fish() -> Dictionary:
	var wet := Weather.is_raining()
	var dark := DayNight.is_night()
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	var total := 0.0
	for entry: Dictionary in _all_fish:
		if not bites_in(entry, water_kind):
			continue
		if bool(entry.get("once", false)) and has_caught(str(entry.get("id", ""))):
			continue
		if entry.has("if") and not GameState.has_flag(StringName(str(entry["if"]))):
			continue
		if entry.has("needs"):
			var unlocked := true
			for id: Variant in entry["needs"]:
				unlocked = unlocked and has_caught(str(id))
			var chance := float(entry.get("chance", 0.0))
			if wet:
				chance = float(entry.get("rain_chance", chance))
			if dark:
				chance = float(entry.get("night_chance", chance))
			if unlocked and _rng.randf() < chance:
				return entry
			continue
		var weight := _weight_of(entry)
		if wet:
			weight *= float(entry.get("rain", 1.0))
		if dark:
			weight *= float(entry.get("night", 1.0))
		pool.append(entry)
		weights.append(weight)
		total += weight
	var roll := _rng.randf() * total
	for i: int in pool.size():
		roll -= weights[i]
		if roll < 0.0:
			return pool[i]
	return pool.back() if not pool.is_empty() else {}


# How often this fish bites here, before rain and night: a third as often
# for a sea fish in deep water or on the reef, twice as often for a rare fish
# with the lure (one worth coins that bites at most LURE_RARE_WEIGHT often;
# never junk).
func _weight_of(entry: Dictionary) -> float:
	var weight := float(entry.get("weight", 0.0))
	var rare := weight <= LURE_RARE_WEIGHT and int(entry.get("coins", 0)) > 0
	if water_kind in SEA_LIKE and not water_kind in (entry.get("waters", []) as Array):
		weight *= DEEP_SEA_SHARE
	if rare and GameState.has_item(Items.SHINY_LURE):
		weight *= 2.0
	return weight


## How many kinds of fish have been caught, and how many there are.
func kinds_caught() -> Vector2i:
	var caught := 0
	for entry: Dictionary in _all_fish:
		if has_caught(str(entry.get("id", ""))):
			caught += 1
	return Vector2i(caught, _all_fish.size())


func _wait(delta: float) -> void:
	time_left -= delta
	_nibble = maxf(_nibble - delta, 0.0)
	_nibble_in -= delta
	# No nibble just before the bite: the float must not seem to go under.
	if _nibble_in <= 0.0 and time_left > 0.5:
		_nibble = NIBBLE_TIME
		_nibble_in = _rng.randf_range(NIBBLE_MIN, NIBBLE_MAX)
		Sound.play(&"bite", 0.1, -14.0, 1.5)
	if time_left <= 0.0:
		_bite()


func _bite() -> void:
	fish = pick_fish()
	state = State.BITE
	time_left = bite_window()
	Sound.play(&"bite", 0.05)


func _hook() -> void:
	perfect = bite_window() - time_left <= PERFECT_HOOK
	state = State.REEL
	catch_bar = PERFECT_CATCH if perfect else START_CATCH
	zone_size = minf(float(fish.get("zone", 0.3)) * ZONE_GROWTH, 0.6)
	fish_at = 0.5
	zone_start = 0.5 - zone_size / 2.0
	_zone_speed = 0.0
	_swim_to = fish_at
	_swim_timer = 0.0
	var first := RUN_FIRST
	run_in = _rng.randf_range(first.x, first.y)
	if perfect:
		_say("PERFECT HOOK!")
	Sound.play(&"reel", 0.05, 0.0, 1.25 if perfect else 1.0)


func _reel(delta: float) -> void:
	_swim(delta)
	var push := ZONE_PUSH if holding else -ZONE_FALL
	_zone_speed = clampf(_zone_speed + push * delta, -ZONE_TOP_SPEED, ZONE_TOP_SPEED)
	zone_start += _zone_speed * delta
	if zone_start <= 0.0 or zone_start >= 1.0 - zone_size:
		zone_start = clampf(zone_start, 0.0, 1.0 - zone_size)
		_zone_speed *= -ZONE_BOUNCE
	if in_zone():
		catch_bar += fill_rate() * delta
	else:
		catch_bar -= drain_rate() * delta
	if catch_bar >= 1.0:
		catch_bar = 1.0
		_land()
		return
	if catch_bar <= 0.0:
		catch_bar = 0.0
		_lose("IT GOT AWAY!", "KEEP THE FISH IN THE GREEN TO REEL IT IN.")
		return
	if float(fish.get("speed", 1.0)) >= RUN_SPEED:
		run_in -= delta
		if run_in <= 0.0:
			_start_run()


# The fish swims to a spot along the bar, rests a moment, picks another.
func _swim(delta: float) -> void:
	var speed := float(fish.get("speed", 1.0))
	_swim_timer -= delta
	if _swim_timer <= 0.0 or absf(_swim_to - fish_at) < 0.01:
		_swim_to = _rng.randf_range(0.04, 0.96)
		_swim_timer = _rng.randf_range(0.5, 1.5) / maxf(speed, 0.3)
	var step := (SWIM_BASE + SWIM_PER_SPEED * speed) * delta
	var gap := _swim_to - fish_at
	if gap != 0.0:
		_swim_dir = signf(gap)
	fish_at += clampf(gap, -step, step)


func _start_run() -> void:
	state = State.RUN
	time_left = RUN_TIME
	mashed = 0
	holding = false
	_swim_dir = 1.0 if fish_at < 0.5 else -1.0
	Sound.play(&"splash", 0.1)


func _end_run(held: bool) -> void:
	var again := RUN_AGAIN
	run_in = _rng.randf_range(again.x, again.y)
	if held:
		catch_bar = minf(catch_bar + RUN_BONUS, 0.99)
		_say("HELD IT!")
		Sound.play(&"reel", 0.0, 0.0, 1.4)
		state = State.REEL
		return
	catch_bar -= RUN_PENALTY
	if catch_bar <= 0.0:
		catch_bar = 0.0
		_lose("THE LINE SNAPPED!", "MASH THE BUTTON WHEN A FISH RUNS.", &"line_snap")
		return
	_say("IT PULLED LINE!")
	Sound.play(&"line_snap", 0.05, -10.0, 1.4)
	state = State.REEL


# A word over the box for a moment (a perfect hook, a run held).
func _say(text: String) -> void:
	_flash_text = text
	_flash = 1.0


func _land() -> void:
	state = State.CAUGHT
	_calm = START_DELAY
	var id := str(fish.get("id", ""))
	var first := not has_caught(id)
	GameState.set_flag(StringName(CAUGHT_PREFIX + id))
	if kinds_caught().x >= Items.FISH_LOG_FOR_LINE:
		GameState.set_flag(Items.FISH_LOG_FLAG)
	var coins := FishBag.price_of(StringName(id))
	var kept := FishBag.add(StringName(id))
	if bool(fish.get("once", false)):
		Sound.play(&"fanfare", 0.0)
	else:
		Sound.play(&"item_get" if first else &"coin", 0.0)
	_title.text = "%s!%s" % [str(fish.get("name", "A FISH")), "  NEW!" if first else ""]
	var fate := "INTO THE BAG: WORTH %d COINS." % coins
	if StringName(id) == FishBag.catch_of_the_day():
		fate = "CATCH OF THE DAY! WORTH %d COINS." % coins
	if coins <= 0:
		fate = "NOT WORTH KEEPING. YOU TOSS IT BACK."
	elif not kept:
		fate = "BAG FULL OF THESE. YOU LET IT GO."
	_info.text = "%s\n%s" % [str(fish.get("says", "")), fate]


func _lose(title: String, why: String, sound: StringName = &"splash") -> void:
	state = State.LOST
	_calm = START_DELAY
	Sound.play(sound, 0.05, -6.0 if sound == &"splash" else 0.0)
	_title.text = title
	_info.text = Journal.wrap(why, 34)


func _show() -> void:
	var sword := Controls.describe_short(&"attack", 1)
	var stop_key := Controls.describe_short(&"pause", 1)
	var fighting := state == State.REEL or state == State.RUN
	_bar.visible = fighting
	_fish_picture.visible = state == State.CAUGHT
	if state == State.CAUGHT:
		_fish_picture.frame = maxi(_all_fish.find(fish), 0)
	match state:
		State.WAIT:
			_title.text = "WAITING FOR A BITE" + ".".repeat(int(_age * 2.0) % 4)
			_info.text = "WHEN THE FLOAT GOES UNDER, PRESS %s.\nA NIBBLE IS NOT A BITE!" % sword
		State.BITE:
			_title.text = "A BITE! PRESS %s!" % sword
			_info.text = ""
		State.REEL:
			_title.text = _flash_text if _flash > 0.0 else "REEL IT IN!"
			_info.text = "HOLD %s: THE GREEN MOVES RIGHT.\nKEEP THE FISH IN THE GREEN!" % sword
		State.RUN:
			_title.text = "IT'S RUNNING! MASH %s!" % sword
			_info.text = "PRESS %s FAST: %d OF %d" % [sword, mashed, presses_needed()]
	_title.color = BAD_COLOR if state == State.LOST else GOOD_COLOR
	if state == State.RUN:
		_title.color = RUN_COLOR if int(_age * 8.0) % 2 == 0 else GOOD_COLOR
	var again := state == State.CAUGHT or state == State.LOST
	var does := "CAST AGAIN" if again else "PULL"
	if state == State.REEL:
		does = "HOLD TO REEL"
	elif state == State.RUN:
		does = "MASH"
	_hint.text = "%s: %s   %s: STOP" % [sword, does, stop_key]
	var kinds := kinds_caught()
	_log.text = "FISH LOG %d OF %d" % [kinds.x, kinds.y]
	_window.queue_redraw()
	if fighting:
		_bar.queue_redraw()


# The reel bar: the green part, the fish, the mashing during a run, and the
# catch bar standing on the right.
func _draw_bar() -> void:
	var inside := in_zone()
	if state == State.RUN:
		var part := clampf(float(mashed) / float(presses_needed()), 0.0, 1.0)
		_bar.draw_rect(Rect2(0, 0, BAR_WIDTH, BAR_HEIGHT), Color(0.35, 0.1, 0.12))
		_bar.draw_rect(Rect2(0, 0, roundf(BAR_WIDTH * part), BAR_HEIGHT), RUN_COLOR)
	else:
		var zone := Rect2(roundf(zone_start * BAR_WIDTH), 0, roundf(zone_size * BAR_WIDTH), 6)
		_bar.draw_rect(zone, ZONE_LIT if inside else ZONE_COLOR)
		_bar.draw_rect(Rect2(zone.position, Vector2(zone.size.x, 1)), Color(1, 1, 1, 0.35))
	var shake := roundf(sin(_age * 40.0)) if state == State.RUN else 0.0
	var x := roundf(fish_at * BAR_WIDTH) + shake
	var color := FISH_IN if inside and state == State.REEL else FISH_OUT
	# A little fish: its body, its tail behind it, and an eye.
	_bar.draw_rect(Rect2(x - 3, 1, 7, 4), color)
	_bar.draw_rect(Rect2(x - 6 if _swim_dir > 0.0 else x + 4, 0, 2, 6), color)
	_bar.draw_rect(Rect2(x + 2 if _swim_dir > 0.0 else x - 2, 2, 1, 1), Color(0.1, 0.05, 0.15))
	_bar.draw_rect(METER.grow(1.0), Color(0.6, 0.6, 0.7))
	_bar.draw_rect(METER, METER_BACK)
	var fill := roundf(METER.size.y * catch_bar)
	var meter_color := METER_MID
	if catch_bar < 0.3:
		meter_color = METER_LOW
	elif catch_bar > 0.7:
		meter_color = METER_HIGH
	_bar.draw_rect(Rect2(METER.position.x, METER.end.y - fill, METER.size.x, fill), meter_color)


# The water in the window: waves, the line and the float (or the catch).
func _draw_window() -> void:
	var colors: Array = WATER_COLORS.get(water_kind, WATER_COLORS["fresh"])
	_window.draw_rect(WINDOW, colors[0])
	_window.draw_rect(Rect2(WINDOW.position, Vector2(WINDOW.size.x, 14)), colors[1])
	for row: int in 4:
		var y := WINDOW.position.y + 8.0 + row * 11.0
		var shift := fmod(_age * (6.0 + row * 2.0) + row * 13.0, 12.0)
		for x: int in range(int(WINDOW.position.x - 12.0 + shift), int(WINDOW.end.x), 12):
			if x >= WINDOW.position.x and x + 4 <= WINDOW.end.x:
				_window.draw_rect(Rect2(x, y, 4, 1), colors[2])
	if state == State.CAUGHT:
		return
	var center := WINDOW.get_center() + Vector2(0, 2)
	var under := state != State.WAIT and state != State.LOST
	var bob := 0.0 if under else roundf(sin(_age * 4.0))
	if _nibble > 0.0:
		# A nibble: the float dips and a ring spreads.
		bob = 2.0
		var ring := 4.0 + (1.0 - _nibble / NIBBLE_TIME) * 8.0
		_window.draw_arc(center + Vector2(0, 2), ring, 0.0, TAU, 16, colors[2], 1.0)
	if state == State.REEL or state == State.RUN:
		# The fish pulls the float along with it.
		center.x = WINDOW.position.x + 8.0 + fish_at * (WINDOW.size.x - 16.0)
		if state == State.RUN:
			center += Vector2(roundf(sin(_age * 37.0) * 2.0), roundf(cos(_age * 29.0)))
	_window.draw_line(
		Vector2(WINDOW.end.x - 2.0, WINDOW.position.y), center + Vector2(0, bob - 4), LINE_COLOR
	)
	var frame := Rect2(8 if under else 0, 0, 8, 12)
	_window.draw_texture_rect_region(
		FLOAT_PICTURE, Rect2(center + Vector2(-4, bob - 6), Vector2(8, 12)), frame
	)
