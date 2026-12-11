class_name Outfits
extends RefCounted
## Hydra's outfits: which ones the hero owns and which one Hydra wears. Kept
## in the saved game: GameState calls reset(), save_into() and load_from().
##
## Every outfit, with its name, price and colours, is in
## data/items/outfits.json. They hang on the clothes rack at Hearth & Home,
## the furniture shop on Market Row (src/ui/home/outfit_rack.gd), where the
## hero buys them and puts one on. An outfit changes no stats, only colours.
##
## An outfit dyes three parts of Hydra: the hair, the suit and the boots. Each
## part is drawn with a few colours of its own (HAIR, SUIT and BOOTS, as they
## are in the pictures in assets/sprites/player/). The hero's shader
## (assets/shaders/wading.gdshader) swaps each of them for its dyed colour,
## which dye() works out from the outfit's [hue, saturation, brightness].
## The sword's white and the suit's brightest light are not in these lists,
## so the blade never changes colour.
##
## A bought outfit is remembered as a flag: OWNED_PREFIX and its id.

const DATA_FILE := "res://data/items/outfits.json"
const SHADER: Shader = preload("res://assets/shaders/wading.gdshader")
## Hydra's own colours: always owned, never sold.
const DEFAULT := &"starfall"
const OWNED_PREFIX := "outfit_"
## The most colours the shader can swap (MAX_DYES in the shader).
const MAX_DYES := 24
## Hydra's own colours of each part (red, green, blue: 0 to 255).
const HAIR: Array[Vector3i] = [
	Vector3i(122, 195, 246),
	Vector3i(66, 136, 244),
	Vector3i(40, 88, 206),
	Vector3i(28, 50, 142),
	Vector3i(90, 99, 144),
	Vector3i(29, 58, 122),
]
const SUIT: Array[Vector3i] = [
	Vector3i(213, 224, 239),
	Vector3i(195, 203, 230),
	Vector3i(124, 132, 170),
	Vector3i(99, 102, 127),
	Vector3i(73, 76, 105),
]
const BOOTS: Array[Vector3i] = [
	Vector3i(136, 148, 206),
	Vector3i(94, 104, 168),
	Vector3i(75, 83, 134),
	Vector3i(70, 75, 138),
	Vector3i(59, 63, 120),
	Vector3i(39, 37, 82),
]

## The outfit Hydra wears.
static var worn: StringName = DEFAULT

static var _list: Array[Dictionary] = []


## Hydra's own colours (a new game).
static func reset() -> void:
	worn = DEFAULT
	GameState.outfit_changed.emit()


static func save_into(file: ConfigFile) -> void:
	file.set_value("hero", "outfit", String(worn))


## Reads the outfit Hydra wears from a save file (after the flags, which say
## what the hero owns). An outfit that is no more, or not owned, is not worn.
static func load_from(file: ConfigFile) -> void:
	worn = DEFAULT
	var id := StringName(str(file.get_value("hero", "outfit", String(DEFAULT))))
	if not find(id).is_empty() and owns(id):
		worn = id
	GameState.outfit_changed.emit()


## Every outfit, in the order of the JSON.
static func all() -> Array[Dictionary]:
	if _list.is_empty():
		var json := load(DATA_FILE) as JSON
		if json == null or not json.data is Dictionary:
			push_error("Outfits: cannot read " + DATA_FILE)
			return _list
		for entry: Variant in (json.data as Dictionary).get("outfits", []):
			if entry is Dictionary:
				_list.append(entry as Dictionary)
	return _list


## The outfit with this id, or an empty Dictionary when there is none.
static func find(id: StringName) -> Dictionary:
	for entry: Dictionary in all():
		if StringName(str(entry.get("id", ""))) == id:
			return entry
	return {}


## The outfits on the rack now (shown_if says when one comes in), in order.
static func offered() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Dictionary in all():
		var id := StringName(str(entry.get("id", "")))
		if is_offered(id):
			ids.append(id)
	return ids


static func is_offered(id: StringName) -> bool:
	var entry := find(id)
	if entry.is_empty():
		return false
	var needs := StringName(str(entry.get("shown_if", "")))
	return needs == &"" or GameState.has_flag(needs) or GameState.has_item(needs)


static func owns(id: StringName) -> bool:
	return id == DEFAULT or GameState.has_flag(StringName(OWNED_PREFIX + String(id)))


static func price(id: StringName) -> int:
	return int(find(id).get("price", 0))


## Buys an outfit on the rack. Returns false (and pays nothing) when it is
## owned already, not on the rack, or the hero has too few coins.
static func buy(id: StringName) -> bool:
	if owns(id) or not is_offered(id):
		return false
	if not GameState.spend_coins(price(id)):
		return false
	GameState.set_flag(StringName(OWNED_PREFIX + String(id)))
	return true


## Puts on an owned outfit. Returns false when the hero does not own it.
static func wear(id: StringName) -> bool:
	if find(id).is_empty() or not owns(id):
		return false
	worn = id
	GameState.outfit_changed.emit()
	return true


## Dyes a material of the hero's shader in the colours of an outfit.
static func dye(material: ShaderMaterial, id: StringName) -> void:
	if material == null:
		return
	var from := PackedColorArray()
	var to := PackedColorArray()
	var entry := find(id)
	for part: Array in [[HAIR, "hair"], [SUIT, "suit"], [BOOTS, "boots"]]:
		var tint: Variant = entry.get(part[1], [])
		if not tint is Array or (tint as Array).size() != 3:
			continue
		for own: Vector3i in part[0] as Array[Vector3i]:
			from.append(Color8(own.x, own.y, own.z))
			to.append(_dyed(own, tint as Array))
	# The shader always gets MAX_DYES colours; dye_count says how many count.
	var count := mini(from.size(), MAX_DYES)
	from.resize(MAX_DYES)
	to.resize(MAX_DYES)
	material.set_shader_parameter(&"dye_count", count)
	material.set_shader_parameter(&"dye_from", from)
	material.set_shader_parameter(&"dye_to", to)


## Three colours that show an outfit at a glance: its hair, suit and boots.
static func swatches(id: StringName) -> Array[Color]:
	var entry := find(id)
	var colours: Array[Color] = []
	for part: Array in [[HAIR[1], "hair"], [SUIT[2], "suit"], [BOOTS[1], "boots"]]:
		var own: Vector3i = part[0]
		var tint: Variant = entry.get(part[1], [])
		if tint is Array and (tint as Array).size() == 3:
			colours.append(_dyed(own, tint as Array))
		else:
			colours.append(Color8(own.x, own.y, own.z))
	return colours


## A new material that draws the hero in an outfit (for the hero pictures in
## the menus; the hero in the world has a material of its own).
static func dyed_material(id: StringName) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	dye(material, id)
	return material


# One of Hydra's own colours dyed: tint is [hue, saturation, brightness].
static func _dyed(own: Vector3i, tint: Array) -> Color:
	var colour := Color8(own.x, own.y, own.z)
	var hue := float(tint[0]) / 360.0
	var saturation := clampf(colour.s * float(tint[1]), 0.0, 1.0)
	var brightness := clampf(colour.v * float(tint[2]), 0.0, 1.0)
	return Color.from_hsv(hue, saturation, brightness)
