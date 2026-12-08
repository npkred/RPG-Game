class_name Weather
extends RefCounted
## The weather: now and then a shower of rain passes over the kingdom. While
## it rains, every room with Outdoors on (in the Inspector of the room's top
## node) shows the rain (src/effects/rain.gd): falling streaks, splashes, a
## darker sky, lightning and thunder. Caves, houses and dungeons stay dry.
## The Game moves the weather on while the world runs; it is not saved, so
## an adventure always goes on under a dry sky.

## Seconds between two chances of rain, at least and at most.
const CHECK_TIME := Vector2(100.0, 200.0)
## The chance (0 to 1) that a shower starts when its time comes.
const RAIN_CHANCE := 0.4
## How long a shower lasts, in seconds, at least and at most.
const RAIN_TIME := Vector2(70.0, 150.0)

## Off: no showers start by themselves (the screenshot script turns it off;
## start_rain() still works).
static var enabled: bool = true
static var _raining: bool = false
static var _left: float = 0.0
static var _next: float = -1.0


## True while it rains.
static func is_raining() -> bool:
	return _raining


## Starts a shower that lasts this many seconds.
static func start_rain(seconds: float) -> void:
	_raining = true
	_left = seconds


## Ends the shower (and waits a while before the next chance of one).
static func stop_rain() -> void:
	_raining = false
	_left = 0.0
	_next = randf_range(CHECK_TIME.x, CHECK_TIME.y)


## Moves the weather on by delta seconds of the world running.
static func pass_time(delta: float) -> void:
	if _raining:
		_left -= delta
		if _left <= 0.0:
			stop_rain()
		return
	if _next < 0.0:
		_next = randf_range(CHECK_TIME.x, CHECK_TIME.y)
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(CHECK_TIME.x, CHECK_TIME.y)
		if enabled and randf() < RAIN_CHANCE:
			start_rain(randf_range(RAIN_TIME.x, RAIN_TIME.y))
