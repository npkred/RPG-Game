class_name FishingGame
extends CanvasLayer
## The fishing mini-game. A fishing spot (src/entities/objects/fishing_spot.gd)
## opens it once the hero has the rod; the world waits while it is open.
##
## How it plays:
## - WAIT: the line is out and the float bobs while a fish makes up its mind.
##   Pressing the sword button now pulls the float out too soon.
## - BITE: the float is pulled under. Press the sword button quickly to hook
##   the fish, or it gets away.
## - REEL: a marker runs to and fro along a bar. Press when it is inside the
##   green part: PULLS_NEEDED good pulls land the fish, MISSES_ALLOWED misses
##   snap the line.
## - CAUGHT or LOST: press again to cast once more.
## The cancel button (Esc) puts the rod away at any time.
##
## data/items/fish.json lists the fish: what each is worth, how often it
## bites (in the rain too) and how hard it pulls. Each kind caught is remembered with the flag
## caught_ and its id (caught_perch ...), so the golden carp can wait until
## the others have been caught.
## Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The rod was put away: the game goes on.
signal finished

enum State { WAIT, BITE, REEL, CAUGHT, LOST }

const DATA := "res://data/items/fish.json"
const FLOAT_PICTURE: Texture2D = preload("res://assets/ui/menus/fishing_float.png")
## Seconds a fish takes to bite, at least and at most.
const WAIT_MIN := 1.2
const WAIT_MAX := 3.5
## Seconds to hook a fish once the float goes under.
const BITE_TIME := 0.75
## Good pulls that land a fish, and misses that lose it.
const PULLS_NEEDED := 3
const MISSES_ALLOWED := 2
## Seconds after opening, and after a catch, before a button press counts.
const START_DELAY := 0.3
## Every kind of fish caught sets a flag: this, then the fish's id.
const CAUGHT_PREFIX := "caught_"
## The water window on the left of the box (on the 320 x 180 grid).
const WINDOW := Rect2(12, 118, 72, 50)
## The length of the reel bar (it is drawn in the scene, Box/Bar).
const BAR_WIDTH := 200.0
const WATER_DEEP := Color(0.1, 0.27, 0.45)
const WATER := Color(0.16, 0.42, 0.62)
const WAVE := Color(0.5, 0.78, 0.9)
const LINE_COLOR := Color(0.92, 0.92, 0.85, 0.8)
const ZONE_COLOR := Color(0.3, 0.86, 0.36)
const GOOD_COLOR := Color(1, 0.99, 0.25)
const BAD_COLOR := Color(1, 0.45, 0.4)

## What is happening now (the tests read it).
var state: State = State.WAIT
## Seconds left to wait for the bite (WAIT), or to hook the fish (BITE).
var time_left: float = 0.0
## The fish on the line (its entry in data/items/fish.json); {} before a bite.
var fish: Dictionary = {}
## Where the reel marker is along the bar, from 0 to 1 (the tests set it).
var marker: float = 0.0
## Where the green part of the bar starts, and how long it is (0 to 1).
var zone_start: float = 0.0
var zone_size: float = 0.3
## Good pulls and misses while reeling this fish in.
var pulls: int = 0
var misses: int = 0

var _all_fish: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _age: float = 0.0
var _calm: float = 0.0
var _marker_dir: float = 1.0

@onready var _window: Node2D = $Box/Window
@onready var _fish_picture: Sprite2D = $Box/Fish
@onready var _title: PixelText = $Box/Title
@onready var _info: PixelText = $Box/Info
@onready var _hint: PixelText = $Box/Hint
@onready var _log: PixelText = $Box/Log
@onready var _bar: Node2D = $Box/Bar
@onready var _zone: ColorRect = $Box/Bar/Zone
@onready var _marker: ColorRect = $Box/Bar/Marker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_all_fish = load_fish()
	_window.draw.connect(_draw_window)
	cast()


func _process(delta: float) -> void:
	_age += delta
	_calm = maxf(_calm - delta, 0.0)
	match state:
		State.WAIT:
			time_left -= delta
			if time_left <= 0.0:
				_bite()
		State.BITE:
			time_left -= delta
			if time_left <= 0.0:
				_lose("IT GOT AWAY...", "THE FISH TOOK THE BAIT AND SWAM OFF.")
		State.REEL:
			marker += _marker_dir * float(fish.get("speed", 1.0)) * delta
			if marker >= 1.0 or marker <= 0.0:
				marker = clampf(marker, 0.0, 1.0)
				_marker_dir = -_marker_dir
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
	var clicked := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	for action: StringName in [&"attack", &"ui_accept", &"jump"]:
		if event.is_action_pressed(action):
			clicked = true
	if clicked and _calm <= 0.0:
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
	fish = {}
	_calm = START_DELAY
	Sound.play(&"cast", 0.05)


## What the sword button does now: hook, pull, or cast again.
func press() -> void:
	match state:
		State.WAIT:
			_lose("TOO SOON!", "THE FLOAT WAS STILL UP. THE FISH FLED.")
		State.BITE:
			_hook()
		State.REEL:
			if marker_in_zone():
				pulls += 1
				Sound.play(&"reel", 0.05)
				if pulls >= PULLS_NEEDED:
					_land()
				else:
					_move_zone()
			else:
				misses += 1
				if misses >= MISSES_ALLOWED:
					_lose(
						"THE LINE SNAPPED!", "PRESS WHEN THE MARKER IS IN THE GREEN.", &"line_snap"
					)
				else:
					Sound.play(&"locked", 0.05)
		State.CAUGHT, State.LOST:
			cast()


## Puts the rod away and closes the box.
func stop() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	finished.emit()
	queue_free()


## True while the reel marker is inside the green part of the bar.
func marker_in_zone() -> bool:
	return marker >= zone_start and marker <= zone_start + zone_size


## The fish that bites now, by chance (as data/items/fish.json says). While it
## rains (src/core/weather.gd) a fish's "rain" and "rain_chance" are used.
func pick_fish() -> Dictionary:
	var wet := Weather.is_raining()
	var dark := DayNight.is_night()
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	var total := 0.0
	for entry: Dictionary in _all_fish:
		if bool(entry.get("once", false)) and has_caught(str(entry.get("id", ""))):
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
		var weight := float(entry.get("weight", 0.0))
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


## How many kinds of fish have been caught, and how many there are.
func kinds_caught() -> Vector2i:
	var caught := 0
	for entry: Dictionary in _all_fish:
		if has_caught(str(entry.get("id", ""))):
			caught += 1
	return Vector2i(caught, _all_fish.size())


func _bite() -> void:
	fish = pick_fish()
	state = State.BITE
	time_left = BITE_TIME
	Sound.play(&"bite", 0.05)


func _hook() -> void:
	state = State.REEL
	pulls = 0
	misses = 0
	marker = 0.0
	_marker_dir = 1.0
	zone_size = float(fish.get("zone", 0.3))
	_move_zone()
	Sound.play(&"reel", 0.05)


# The green part jumps somewhere else along the bar, away from the marker.
func _move_zone() -> void:
	var start := _rng.randf_range(0.0, 1.0 - zone_size)
	if absf(start + zone_size / 2.0 - marker) < zone_size:
		start = fmod(start + 0.5, 1.0 - zone_size)
	zone_start = start


func _land() -> void:
	state = State.CAUGHT
	_calm = START_DELAY
	var id := str(fish.get("id", ""))
	var first := not has_caught(id)
	GameState.set_flag(StringName(CAUGHT_PREFIX + id))
	var coins := int(fish.get("coins", 0))
	if coins > 0:
		GameState.add_coins(coins)
	if bool(fish.get("once", false)):
		Sound.play(&"fanfare", 0.0)
	else:
		Sound.play(&"item_get" if first else &"coin", 0.0)
	_title.text = "%s!%s" % [str(fish.get("name", "A FISH")), "  NEW!" if first else ""]
	var worth := "+%d COINS" % coins if coins > 0 else "WORTH NOTHING"
	_info.text = "%s\n%s" % [str(fish.get("says", "")), worth]


func _lose(title: String, why: String, sound: StringName = &"splash") -> void:
	state = State.LOST
	_calm = START_DELAY
	Sound.play(sound, 0.05, -6.0 if sound == &"splash" else 0.0)
	_title.text = title
	_info.text = Journal.wrap(why, 34)


func _show() -> void:
	var sword := Controls.describe_short(&"attack", 1)
	var stop_key := Controls.describe_short(&"pause", 1)
	_bar.visible = state == State.REEL
	_fish_picture.visible = state == State.CAUGHT
	if state == State.CAUGHT:
		_fish_picture.frame = maxi(_all_fish.find(fish), 0)
	match state:
		State.WAIT:
			_title.text = "WAITING FOR A BITE" + ".".repeat(int(_age * 2.0) % 4)
			_info.text = "WAIT FOR THE FLOAT TO GO UNDER,\nTHEN PRESS %s." % sword
		State.BITE:
			_title.text = "A BITE! PRESS %s!" % sword
			_info.text = ""
		State.REEL:
			_title.text = "REEL IT IN!"
			_info.text = (
				"PULLS %d OF %d   MISSES %d OF %d" % [pulls, PULLS_NEEDED, misses, MISSES_ALLOWED]
			)
			_zone.position.x = zone_start * BAR_WIDTH
			_zone.size.x = zone_size * BAR_WIDTH
			_marker.position.x = marker * BAR_WIDTH - 1.0
	_title.color = BAD_COLOR if state == State.LOST else GOOD_COLOR
	var again := state == State.CAUGHT or state == State.LOST
	_hint.text = "%s: %s   %s: STOP" % [sword, "CAST AGAIN" if again else "PULL", stop_key]
	var kinds := kinds_caught()
	_log.text = "FISH LOG %d OF %d" % [kinds.x, kinds.y]
	_window.queue_redraw()


# The water in the window: waves, the line and the float (or the catch).
func _draw_window() -> void:
	_window.draw_rect(WINDOW, WATER_DEEP)
	_window.draw_rect(Rect2(WINDOW.position, Vector2(WINDOW.size.x, 14)), WATER)
	for row: int in 4:
		var y := WINDOW.position.y + 8.0 + row * 11.0
		var shift := fmod(_age * (6.0 + row * 2.0) + row * 13.0, 12.0)
		for x: int in range(int(WINDOW.position.x - 12.0 + shift), int(WINDOW.end.x), 12):
			if x >= WINDOW.position.x and x + 4 <= WINDOW.end.x:
				_window.draw_rect(Rect2(x, y, 4, 1), WAVE)
	if state == State.CAUGHT:
		return
	var center := WINDOW.get_center() + Vector2(0, 2)
	var under := state == State.BITE or state == State.REEL
	var bob := 0.0 if under else roundf(sin(_age * 4.0))
	if state == State.REEL:
		# The fish pulls the float to and fro.
		center.x += roundf(sin(_age * 9.0) * 6.0)
	_window.draw_line(
		Vector2(WINDOW.end.x - 2.0, WINDOW.position.y), center + Vector2(0, bob - 4), LINE_COLOR
	)
	var frame := Rect2(8 if under else 0, 0, 8, 12)
	_window.draw_texture_rect_region(
		FLOAT_PICTURE, Rect2(center + Vector2(-4, bob - 6), Vector2(8, 12)), frame
	)
