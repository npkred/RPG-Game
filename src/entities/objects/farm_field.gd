class_name FarmField
extends Node2D
## The field of Hydra's farm (src/core/farm.gd keeps what grows on it). It
## draws the tilled soil, the crops and the sprinklers over the grass of its
## Area, and a frame round the patch in front of the hero with what the
## sword button does there (TILL, PLANT, WATER or PICK). The player calls
## try_work() when that button is pressed. A small box at the top right of
## the screen shows the seeds and the crops the hero carries.
##
## Put it in a room at (0, 0), before Actors, so its cells are the room's
## tiles.

const GROUP := &"farm_field"
## No patch: the hero faces none of the field.
const NO_CELL := Vector2i(-9999, -9999)
const CELL := 32
const SOIL: Texture2D = preload("res://assets/sprites/objects/farm_soil.png")
const CROPS: Texture2D = preload("res://assets/sprites/objects/farm_crops.png")
const SPRINKLER: Texture2D = preload("res://assets/sprites/objects/sprinkler.png")
const FRAME_COLOR := Color(1.0, 0.96, 0.7, 0.85)
const PROMPT_COLOR := Color(1.0, 0.95, 0.6)
const NO_SEEDS_COLOR := Color(1.0, 0.55, 0.45)
const SOIL_DUST := Color(0.55, 0.38, 0.24, 0.9)
const EDGE_COLOR := Color(0.24, 0.15, 0.1, 0.95)
const WATER_DROPS := Color(0.6, 0.85, 1.0, 1.0)
const CROP_COLOR := Color(0.7, 1.0, 0.55)
## Seconds between looks at the clock (a new day) and the rain.
const CHECK_TIME := 0.25
## Seconds between twinkles over crops ready to pick.
const TWINKLE_TIME := 0.45
## What the prompt over the patch says for each action of Farm.
const WORDS: Dictionary[StringName, String] = {
	Farm.TILL: "TILL",
	Farm.PLANT: "PLANT",
	Farm.WATER: "WATER",
	Farm.HARVEST: "PICK",
}

## The tiles of the room that can be farmed.
@export var area: Rect2i = Rect2i(6, 4, 20, 10)

## The patch the hero faces, or NO_CELL.
var target: Vector2i = NO_CELL
## What the sword button does there (an action of Farm, or &"").
var action: StringName = &""

var _rows: Dictionary[StringName, int] = {}
var _check: float = 0.0
var _twinkle: float = 0.0
var _spark: bool = false
var _mouse: bool = false
var _prompt: PixelText = null
var _status: PixelText = null


func _ready() -> void:
	add_to_group(GROUP)
	var crops := Farm.all_crops()
	for i: int in crops.size():
		_rows[StringName(str(crops[i].get("id", "")))] = i
	Farm.catch_up()
	_prompt = PixelText.new()
	_prompt.centered = true
	_prompt.z_index = 20
	_prompt.visible = false
	add_child(_prompt)
	var layer := CanvasLayer.new()
	layer.scale = Vector2(2, 2)
	add_child(layer)
	_status = PixelText.new()
	_status.color = PROMPT_COLOR
	layer.add_child(_status)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_mouse = false


func _process(delta: float) -> void:
	_check += delta
	if _check >= CHECK_TIME:
		_check = 0.0
		if Farm.catch_up():
			_sprinkle()
			queue_redraw()
		var room := Room.find_room(self)
		if Weather.is_raining() and room != null and room.outdoors and Farm.water_all():
			queue_redraw()
	_twinkle += delta
	if _twinkle >= TWINKLE_TIME:
		_twinkle = 0.0
		_spark = not _spark
		queue_redraw()
	_follow_hero()
	_show_status()


## Works the patch in front of the hero (or, aim given, towards the mouse):
## tills, plants, waters or picks. True if the press was used for that.
static func try_work(who: Player, aim: Vector2 = Vector2.INF) -> bool:
	if who.side_view:
		return false
	var field := who.get_tree().get_first_node_in_group(GROUP) as FarmField
	if field == null:
		return false
	var cell := field.cell_for(who, aim)
	if cell == NO_CELL:
		return false
	return field.work(cell)


## The patch the hero would work: next to the hero's feet, the way the hero
## faces, or (aim given) the way of that point. NO_CELL outside the field.
func cell_for(who: Player, aim: Vector2 = Vector2.INF) -> Vector2i:
	var feet := cell_at(who.global_position)
	var cell := feet + _step(who.facing)
	if aim != Vector2.INF:
		var pointed := cell_at(aim)
		var away := (pointed - feet).abs()
		cell = pointed if maxi(away.x, away.y) == 1 else feet + _step(aim - who.global_position)
	return cell if area.has_point(cell) else NO_CELL


## The cell of the room under this point.
func cell_at(point: Vector2) -> Vector2i:
	var local := to_local(point)
	return Vector2i(floori(local.x / CELL), floori(local.y / CELL))


## Does what the sword button does to this patch, with its sound and puff.
## True unless there was nothing to do.
func work(cell: Vector2i) -> bool:
	var spot := Vector2(cell * CELL) + Vector2(CELL, CELL) * 0.5
	var crop := StringName(str((Farm.plots.get(cell, {}) as Dictionary).get("crop", "")))
	var done := Farm.work(cell)
	match done:
		Farm.TILL:
			Sound.play(&"dig")
			_add_effect(_dust(), spot)
		Farm.PLANT:
			Sound.play(&"grass_cut", 0.1, -4.0, 1.3)
			_add_effect(_dust(), spot + Vector2(0, 6))
		Farm.WATER:
			Sound.play(&"splash", 0.1, -6.0)
			var drops := Splash.new()
			drops.color = WATER_DROPS
			drops.drops = 10
			_add_effect(drops, spot + Vector2(0, 8))
		Farm.HARVEST:
			Sound.play(&"item_get", 0.05, -6.0, 1.2)
			FloatText.spawn(self, spot + Vector2(0, -16), "+1 " + _name_of(crop), CROP_COLOR)
		Farm.NO_SEEDS:
			Sound.play(&"locked", 0.0)
			GameState.show_message("NO SEEDS LEFT. THE SEED STAND\nBY THE GATE SELLS THEM.")
		_:
			return false
	queue_redraw()
	return true


func _draw() -> void:
	for cell: Vector2i in Farm.plots:
		if not area.has_point(cell):
			continue
		var spot := Vector2(cell * CELL)
		var wet := bool(Farm.plots[cell].get("wet", false))
		var soil := Rect2(CELL if wet else 0, 0, CELL, CELL)
		draw_texture_rect_region(SOIL, Rect2(spot, Vector2(CELL, CELL)), soil)
		_draw_edges(cell, spot)
		var growth := Farm.stage(cell)
		if growth < 0:
			continue
		var row := int(_rows.get(StringName(str(Farm.plots[cell].get("crop", ""))), 0))
		var crop := Rect2(growth * CELL, row * CELL, CELL, CELL)
		draw_texture_rect_region(CROPS, Rect2(spot, Vector2(CELL, CELL)), crop)
		if growth == 3 and _spark:
			var twinkle := spot + Vector2(6 + (cell.x * 7 + cell.y * 3) % 20, 4)
			draw_rect(Rect2(twinkle, Vector2(1, 1)), Color.WHITE)
			draw_rect(Rect2(twinkle + Vector2(-1, 1), Vector2(3, 1)), Color(1, 1, 0.8, 0.7))
			draw_rect(Rect2(twinkle + Vector2(0, 2), Vector2(1, 1)), Color.WHITE)
	for flag: StringName in Farm.SPRINKLERS:
		if GameState.has_flag(flag):
			draw_texture(SPRINKLER, Vector2(Farm.SPRINKLERS[flag] * CELL))
	if target != NO_CELL and action != &"":
		_draw_frame(Rect2(Vector2(target * CELL), Vector2(CELL, CELL)))


# A dark edge where a patch meets grass (a deeper one below, like a step).
func _draw_edges(cell: Vector2i, spot: Vector2) -> void:
	if not Farm.plots.has(cell + Vector2i.UP):
		draw_rect(Rect2(spot, Vector2(CELL, 1)), EDGE_COLOR)
	if not Farm.plots.has(cell + Vector2i.DOWN):
		draw_rect(Rect2(spot + Vector2(0, CELL - 2), Vector2(CELL, 2)), EDGE_COLOR)
	if not Farm.plots.has(cell + Vector2i.LEFT):
		draw_rect(Rect2(spot, Vector2(1, CELL)), EDGE_COLOR)
	if not Farm.plots.has(cell + Vector2i.RIGHT):
		draw_rect(Rect2(spot + Vector2(CELL - 1, 0), Vector2(1, CELL)), EDGE_COLOR)


func _draw_frame(box: Rect2) -> void:
	var corner := 6.0
	for x: float in [box.position.x, box.end.x - corner]:
		for y: float in [box.position.y, box.end.y - 1.0]:
			draw_rect(Rect2(x, y, corner, 1), FRAME_COLOR)
	for y: float in [box.position.y, box.end.y - corner]:
		for x: float in [box.position.x, box.end.x - 1.0]:
			draw_rect(Rect2(x, y, 1, corner), FRAME_COLOR)


# Which patch the hero faces now, and the prompt over it.
func _follow_hero() -> void:
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	var cell := NO_CELL
	if hero != null and hero.input_enabled and not hero.side_view:
		cell = cell_for(hero, get_global_mouse_position() if _mouse else Vector2.INF)
	var next := Farm.action_at(cell) if cell != NO_CELL else &""
	if cell != target or next != action:
		target = cell
		action = next
		queue_redraw()
	_prompt.visible = action != &""
	if not _prompt.visible:
		return
	_prompt.position = Vector2(target * CELL) + Vector2(CELL * 0.5, -10)
	if action == Farm.NO_SEEDS:
		_prompt.text = "NO SEEDS"
		_prompt.color = NO_SEEDS_COLOR
		return
	var words := WORDS[action]
	if action == Farm.PLANT:
		var crop := Farm.seed_to_plant()
		words += " %s (%d)" % [_name_of(crop), int(Farm.seeds.get(crop, 0))]
	_prompt.text = "%s: %s" % [Controls.describe_short(&"attack"), words]
	_prompt.color = PROMPT_COLOR


# The box at the top right: the seeds that go in next and the crops carried.
func _show_status() -> void:
	var crop := Farm.seed_to_plant()
	var lines := PackedStringArray()
	if crop == &"":
		lines.append("NO SEEDS")
	else:
		lines.append("%s SEEDS: %d" % [_name_of(crop), int(Farm.seeds.get(crop, 0))])
	lines.append("CROPS: %d" % Farm.basket_count())
	var text := "\n".join(lines)
	if _status.text != text:
		_status.text = text
	_status.position = Vector2(316.0 - _status.get_text_size().x, 34.0)


# The sprinklers spray as a new day starts.
func _sprinkle() -> void:
	for flag: StringName in Farm.SPRINKLERS:
		if GameState.has_flag(flag):
			var drops := Splash.new()
			drops.color = WATER_DROPS
			drops.drops = 14
			_add_effect(drops, Vector2(Farm.SPRINKLERS[flag] * CELL) + Vector2(16, 10))


func _add_effect(effect: Node2D, spot: Vector2) -> void:
	effect.position = spot
	effect.z_index = 5
	add_child(effect)


func _dust() -> Dust:
	var dust := Dust.new()
	dust.color = SOIL_DUST
	dust.puffs = 6
	dust.spread = 14.0
	return dust


func _name_of(crop: StringName) -> String:
	return str(Farm.crop_data(crop).get("name", str(crop).to_upper()))


# One step of four: the main way of this direction.
static func _step(direction: Vector2) -> Vector2i:
	if absf(direction.x) > absf(direction.y):
		return Vector2i(1 if direction.x > 0.0 else -1, 0)
	return Vector2i(0, 1 if direction.y >= 0.0 else -1)
