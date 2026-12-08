class_name DayNight
extends RefCounted
## The time of day. It follows the time played (GameState.play_time), so it is
## saved with the adventure and stands still in the pause menu: a new
## adventure starts at eight in the morning, and a whole day lasts DAY_LENGTH
## seconds of play (one hour of the day is one minute). Sleeping in the
## cottage bed moves it on (GameState.time_slept). Outdoor rooms grow dark at
## dusk and light again at dawn (src/effects/night.gd).

## Seconds of play for a whole day.
const DAY_LENGTH := 1440.0
## The hour a new adventure starts at.
const START_HOUR := 8.0
## The hours the dusk starts and ends at, and the dawn.
const DUSK := Vector2(18.0, 21.0)
const DAWN := Vector2(4.0, 6.5)

## Off: it is always day (the tests and the screenshot maker).
static var enabled := true


## The hour of the day: 0 is midnight, 13.5 half past one in the afternoon.
static func hour() -> float:
	var clock := GameState.play_time + GameState.time_slept
	return fposmod(START_HOUR + clock * 24.0 / DAY_LENGTH, 24.0)


## Which day of the adventure it is: 0 until the first midnight, then 1 ...
static func day() -> int:
	var clock := GameState.play_time + GameState.time_slept
	return floori((START_HOUR + clock * 24.0 / DAY_LENGTH) / 24.0)


## How dark it is outdoors: 0 by day, 1 at night, in between at dusk and dawn.
static func darkness() -> float:
	if not enabled:
		return 0.0
	var now := hour()
	if now >= DUSK.x:
		return smoothstep(DUSK.x, DUSK.y, now)
	if now < DAWN.x:
		return 1.0
	return 1.0 - smoothstep(DAWN.x, DAWN.y, now)


## True at night (half dark or more).
static func is_night() -> bool:
	return darkness() >= 0.5


## The part of the day, as the map shows it: MORNING, AFTERNOON, DUSK, NIGHT
## or DAWN.
static func part_of_day() -> String:
	var now := hour()
	if now >= DUSK.y or now < DAWN.x:
		return "NIGHT"
	if now >= DUSK.x:
		return "DUSK"
	if now < DAWN.y:
		return "DAWN"
	return "MORNING" if now < 12.0 else "AFTERNOON"


## The Moon Pendant's extra damage for a blow of the sword (src/core/items.gd):
## 1 at night in an outdoor room, else 0.
static func moon_bonus(node: Node) -> int:
	if not GameState.has_item(Items.MOON_PENDANT) or not is_night():
		return 0
	var room := Room.find_room(node)
	return 1 if room != null and room.outdoors else 0


## Moves the clock on (never back) to the next time it is this hour, as if
## the hero slept till then (the bed, the tests and the screenshot maker).
static func wait_until_hour(next_hour: float) -> void:
	var wait := fposmod(next_hour - hour(), 24.0)
	GameState.time_slept += wait * DAY_LENGTH / 24.0
