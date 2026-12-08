class_name ShipEscape
extends Node
## The escape from the falling mothership (docs/STORY.md). src/main/game.gd
## starts it when the Overmind falls, and again when a saved game stopped in
## the middle of it. A clock at the top counts down Escape Time; the ship
## shakes, pieces of its ceiling crash down round the hero
## (src/effects/falling_wreck.gd), and the aliens still on board flee. In the
## great hall, heaps of wreckage (src/entities/objects/ship_wreck.tscn) block
## the straight way. The portal home ends the adventure; when the clock runs
## out, the ship goes down with the hero, who tries again from the core with
## the full time.

## The clock ran out.
signal time_up

## Saved once the hero has leapt through the portal from the falling ship.
const ESCAPED_FLAG := &"ship_escaped"
## The rooms of the ship: going anywhere else ends the escape.
const SHIP_ROOMS: Array[String] = [
	"res://src/world/dungeons/dungeon_02_mothership_top.tscn",
	"res://src/world/dungeons/dungeon_03_core_top.tscn",
]
## Where a saved game goes on after the escape: home in the village.
const HOME_ROOM := "res://src/world/overworld/village_top.tscn"
const HOME_ENTRY := &"Start"
## Where the hero tries again when the clock runs out.
const RETRY_ROOM := "res://src/world/dungeons/dungeon_03_core_top.tscn"
const RETRY_ENTRY := &"South"
const START_MESSAGE := (
	"THE MOTHERSHIP IS FALLING! RUN\nBACK TO THE PORTAL BEFORE IT\n" + "CRASHES INTO THE SEA!"
)
const TIME_UP_TEXT := "TOO LATE!"
const ESCAPED_TEXT := "ESCAPED!"
const MUSIC: AudioStream = preload("res://assets/audio/music/final_boss_theme.ogg")
const CLOCK_COLOR := Color(1.0, 0.45, 0.35)
## Seconds left when the clock starts to tick.
const TICK_FROM := 10

## Seconds the hero has to reach the portal.
@export var escape_time: float = 40.0
## Seconds between two pieces of the ceiling crashing down, and how far from
## the hero (pixels) they may land.
@export var wreck_gap: float = 0.55
@export var wreck_spread: float = 90.0
## Seconds between two big shakes of the ship.
@export var shake_gap: float = 2.2

## Seconds left on the clock.
var time_left: float = 0.0

var _wreck_timer: float = 1.0
var _shake_timer: float = 0.0
var _last_tick: int = -1
var _clock: PixelText = null
var _strip: ColorRect = null


func _ready() -> void:
	add_to_group(&"ship_escape")
	# The clock stops in the pause menu and while someone talks.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	time_left = escape_time
	var layer := CanvasLayer.new()
	layer.layer = 2
	layer.scale = Vector2(2, 2)
	add_child(layer)
	# A dark strip behind the clock, so it reads over any floor.
	_strip = ColorRect.new()
	_strip.color = Color(0.0, 0.0, 0.0, 0.6)
	_strip.position = Vector2(96, 27)
	_strip.size = Vector2(128, 13)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_strip)
	_clock = PixelText.new()
	_clock.centered = true
	_clock.color = CLOCK_COLOR
	_clock.position = Vector2(160, 30)
	layer.add_child(_clock)
	_show_clock()


func _process(delta: float) -> void:
	var hero := _hero()
	if hero == null or hero.is_dead():
		return
	if not is_running():
		# Said again each frame until the game sends the hero back.
		time_up.emit()
		return
	time_left = maxf(time_left - delta, 0.0)
	var seconds := ceili(time_left)
	if seconds <= TICK_FROM and seconds != _last_tick and seconds > 0:
		_last_tick = seconds
		Sound.play(&"menu_move", 0.0)
	_show_clock()
	if time_left <= 0.0:
		time_up.emit()
		return
	_shake_timer -= delta
	if _shake_timer <= 0.0:
		_shake_timer = shake_gap
		hero.shake_camera(4.0, 0.6)
		Sound.play(&"boss_stomp", 0.2, -8.0)
	_wreck_timer -= delta
	if _wreck_timer <= 0.0:
		_wreck_timer = wreck_gap * randf_range(0.7, 1.3)
		# Aimed a little ahead of a running hero.
		var ahead := hero.velocity * 0.4
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(0.0, wreck_spread)
		drop_wreck(hero.global_position + ahead + offset)


## The escape that is on now, or null.
static func find(tree: SceneTree) -> ShipEscape:
	return tree.get_first_node_in_group(&"ship_escape") as ShipEscape


## True once the Overmind is beaten while the hero is still on the ship.
static func is_due() -> bool:
	return GameState.has_flag(Game.FINAL_BOSS) and not GameState.has_flag(ESCAPED_FLAG)


## True while the clock runs.
func is_running() -> bool:
	return time_left > 0.0


## Starts the clock again with the full time (the hero tries again).
func restart() -> void:
	time_left = escape_time
	_last_tick = -1
	_wreck_timer = 1.0
	_show_clock()


## A room of the ship is entered: its aliens have fled, and the escape music
## plays.
func enter_room(room: Room) -> void:
	for node: Node in room.get_tree().get_nodes_in_group(&"enemies"):
		if room.is_ancestor_of(node):
			node.queue_free()
	Sound.play_music(MUSIC)
	_wreck_timer = 1.0


## Drops a piece of the ceiling at spot (a global position) and returns it.
func drop_wreck(spot: Vector2) -> FallingWreck:
	var hero := _hero()
	if hero == null:
		return null
	var wreck := FallingWreck.new()
	hero.get_parent().add_child(wreck)
	wreck.global_position = spot.round()
	return wreck


func _hero() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _show_clock() -> void:
	var seconds := ceili(time_left)
	_clock.text = "TO THE PORTAL! %d:%02d" % [floori(seconds / 60.0), seconds % 60]
	_clock.visible = is_running()
	_strip.visible = _clock.visible
