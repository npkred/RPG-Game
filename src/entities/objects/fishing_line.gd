class_name FishingLine
extends Node2D
## Fishing by any water. With the fishing rod (Items.FISHING_ROD), standing
## at the edge of a pond, a river, the sea or an alien pool (or wading in it)
## and facing the water, the sword button casts a line: try_cast() puts a
## FishingLine into the room. It draws the rod and the line out to a bobbing
## float, and opens the fishing mini-game (src/ui/fishing/fishing_game.tscn)
## for the kind of water where the float lands (Room.water_kind_at(): the
## room's Water Kind, or deep water off a dock). The world waits until the rod
## is put away. A click on water near the hero casts there.
##
## While a cast is possible a hint ("J: FISH") shows over the hero
## (update_prompt(), which the hero calls every frame). Never with a creature
## close by: then the sword button swings the sword as ever.

const GAME_SCENE: PackedScene = preload("res://src/ui/fishing/fishing_game.tscn")
const FLOAT_PICTURE: Texture2D = preload("res://assets/ui/menus/fishing_float.png")
## How far ahead of the hero's feet the float can land (pixels): the nearest
## water at one of these.
const REACH: Array[float] = [26.0, 42.0, 58.0]
## In side-view rooms, how far below (or above) the feet to look for water.
const SIDE_DROPS: Array[float] = [-6.0, 14.0, 34.0, 54.0]
## With the mouse, a click on water this close to the hero casts there.
const MOUSE_REACH := 110.0
## No fishing while a creature is this close (pixels).
const SAFE_DISTANCE := 150.0
## A float lower than this on the screen (pixels) would hide behind the
## fishing box, so the box goes to the top of the screen instead.
const LOW_ON_SCREEN := 196.0
## The hint over the hero: its node's name and how high it floats.
const PROMPT_NAME := &"FishPrompt"
const PROMPT_HEIGHT := 88.0
const PROMPT_COLOR := Color(1, 0.99, 0.25)
const ROD_COLOR := Color(0.52, 0.34, 0.2)
const LINE_COLOR := Color(0.92, 0.92, 0.85, 0.85)
const RIPPLE_COLOR := Color(0.85, 0.95, 1.0, 0.7)

## The hero holding the rod, and where the float sits (global).
var hero: Player = null
var target: Vector2 = Vector2.ZERO

var _game: FishingGame = null
var _age: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"fishing_lines")
	global_position = target
	get_tree().paused = true
	_game = GAME_SCENE.instantiate() as FishingGame
	var room := Room.find_room(self)
	_game.water_kind = room.water_kind_at(target) if room != null else "fresh"
	_game.at_top = get_global_transform_with_canvas().origin.y > LOW_ON_SCREEN
	_game.finished.connect(_on_game_finished)
	add_child(_game)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


## Where the float would land if the hero cast now: the nearest water ahead
## of them, or (aim, a point the mouse clicked) that water if it is close
## enough. Vector2.INF when there is no water there.
static func water_spot(who: Player, aim: Vector2 = Vector2.INF) -> Vector2:
	var room := Room.find_room(who)
	if room == null:
		return Vector2.INF
	var feet := who.global_position
	if aim != Vector2.INF and aim.distance_to(feet) <= MOUSE_REACH:
		var clicked := _water_at(room, who, aim)
		if clicked != Vector2.INF:
			return clicked
	var ahead := who.facing
	if who.side_view:
		ahead = Vector2(-1.0 if who.facing.x < 0.0 else 1.0, 0.0)
	for reach: float in REACH:
		var point := feet + ahead * reach
		if not who.side_view:
			var spot := _water_at(room, who, point)
			if spot != Vector2.INF:
				return spot
			continue
		for drop: float in SIDE_DROPS:
			var spot := _water_at(room, who, point + Vector2(0.0, drop))
			if spot != Vector2.INF:
				return spot
	return Vector2.INF


## True when the hero may fish now: they have the rod, can move, and no
## creature (or boss) is close by.
static func can_fish(who: Player) -> bool:
	if not GameState.has_item(Items.FISHING_ROD) or not who.input_enabled or who.is_dead():
		return false
	var room := Room.find_room(who)
	if room == null or not room.living_bosses().is_empty():
		return false
	for enemy: Enemy in room.enemies():
		if enemy.global_position.distance_to(who.global_position) < SAFE_DISTANCE:
			return false
	return true


## Casts a line if the hero can fish and faces water (or aim, a point the
## mouse clicked, is water close by). Returns true when the line went out.
static func try_cast(who: Player, aim: Vector2 = Vector2.INF) -> bool:
	if who.get_tree().paused or not can_fish(who):
		return false
	var spot := water_spot(who, aim)
	var room := Room.find_room(who)
	if spot == Vector2.INF or room == null:
		return false
	var toward := spot - who.global_position
	if who.side_view:
		who.facing = Vector2(-1.0 if toward.x < 0.0 else 1.0, 0.0)
	elif absf(toward.x) >= absf(toward.y):
		who.facing = Vector2(signf(toward.x), 0.0)
	else:
		who.facing = Vector2(0.0, signf(toward.y))
	var prompt := who.get_node_or_null(NodePath(PROMPT_NAME)) as PixelText
	if prompt != null:
		prompt.visible = false
	var line := FishingLine.new()
	line.hero = who
	line.target = spot
	room.add_actor(line)
	return true


## Shows the hint over the hero while a cast is possible, and hides it
## otherwise.
static func update_prompt(who: Player) -> void:
	var prompt := who.get_node_or_null(NodePath(PROMPT_NAME)) as PixelText
	var show := (
		GameState.has_item(Items.FISHING_ROD)
		and Villager.next_to(who) == null
		and can_fish(who)
		and water_spot(who) != Vector2.INF
	)
	if not show:
		if prompt != null:
			prompt.visible = false
		return
	if prompt == null:
		prompt = PixelText.new()
		prompt.name = PROMPT_NAME
		prompt.centered = true
		prompt.color = PROMPT_COLOR
		prompt.position = Vector2(0.0, -PROMPT_HEIGHT)
		who.add_child(prompt)
	prompt.text = "%s: FISH" % Controls.describe_short(&"attack")
	prompt.visible = true


## The fishing game while the line is out, or null.
func get_game() -> FishingGame:
	return _game if is_instance_valid(_game) else null


# The water at this point: the point itself (top-down) or the surface above
# it (side view), or Vector2.INF when it is not water.
static func _water_at(room: Room, who: Player, point: Vector2) -> Vector2:
	if who.side_view:
		var surface := room.water_surface_y(point)
		return Vector2(point.x, surface) if surface != INF else Vector2.INF
	return point if room.is_water_at(point) else Vector2.INF


func _on_game_finished() -> void:
	_game = null
	# A moment later, so the button that put the rod away does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		get_tree().paused = false
		queue_free()


# The rod in the hero's hands, the line, and the float on the water.
func _draw() -> void:
	if not is_instance_valid(hero):
		return
	var side := -1.0 if hero.facing.x < 0.0 else 1.0
	var hand := hero.global_position + Vector2(7.0 * side, -30.0)
	var tip := hand + Vector2(13.0 * side, -16.0)
	if not hero.side_view and hero.facing.y != 0.0:
		hand = hero.global_position + Vector2(9.0, -30.0)
		tip = hand + Vector2(4.0, -18.0 if hero.facing.y < 0.0 else -8.0)
	draw_line(to_local(hand), to_local(tip), ROD_COLOR, 2.0)
	var game := get_game()
	var under := (
		game != null
		and (game.state == FishingGame.State.BITE or game.state == FishingGame.State.REEL)
	)
	var bob := 0.0 if under else roundf(sin(_age * 4.0))
	var float_spot := Vector2(0.0, bob)
	if game != null and game.state == FishingGame.State.REEL:
		float_spot.x = roundf(sin(_age * 9.0) * 4.0)
	draw_line(to_local(tip), float_spot + Vector2(0, -4), LINE_COLOR, 1.0)
	var frame := Rect2(8 if under else 0, 0, 8, 12)
	draw_texture_rect_region(
		FLOAT_PICTURE, Rect2(float_spot + Vector2(-4, -8), Vector2(8, 12)), frame
	)
	# Rings spread round the float.
	var ring := fmod(_age * (2.0 if under else 0.8), 1.0)
	var flat := Vector2(1.0, 1.0 if hero.side_view else 0.5)
	draw_set_transform(float_spot, 0.0, flat)
	draw_arc(
		Vector2.ZERO, 3.0 + ring * 8.0, 0.0, TAU, 16, RIPPLE_COLOR * Color(1, 1, 1, 1.0 - ring)
	)
	draw_set_transform(Vector2.ZERO)
