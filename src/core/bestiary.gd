class_name Bestiary
extends RefCounted
## The creature book: every kind of enemy, listed in data/world/bestiary.json,
## and how many of each kind the hero has beaten (GameState.defeated, saved
## with the game). Used by the CREATURES page of the HERO screen
## (src/ui/menus/creatures_page.gd).

const DATA := "res://data/world/bestiary.json"


## The creatures of the data, in the order shown, each a Dictionary with
## "id", "name", "scene", "frame" and "text".
static func creatures() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("Bestiary: cannot read " + DATA)
		return list
	for entry: Variant in (json.data as Dictionary).get("creatures", []):
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list


## The kind of an enemy: the file name of its scene without .tscn
## (&"alien_walker").
static func kind_of(enemy: Node) -> StringName:
	return StringName(enemy.scene_file_path.get_file().get_basename())


## Counts one more enemy of this kind as beaten.
static func note_defeat(enemy: Node) -> void:
	var kind := kind_of(enemy)
	if kind != &"":
		GameState.defeated[kind] = defeated(kind) + 1
		Bounties.note_defeat(kind)


## How many enemies of this kind the hero has beaten.
static func defeated(kind: StringName) -> int:
	return GameState.defeated.get(kind, 0)


## How many kinds were beaten at least once, and how many kinds there are.
static func count() -> Vector2i:
	var list := creatures()
	var met := 0
	for creature: Dictionary in list:
		if defeated(StringName(str(creature.get("id", "")))) > 0:
			met += 1
	return Vector2i(met, list.size())


## One frame of the picture of a creature: the texture of its scene's Sprite
## node, cut to the frame the data names. null when there is none.
static func picture(creature: Dictionary) -> AtlasTexture:
	var scene := load(str(creature.get("scene", ""))) as PackedScene
	if scene == null:
		return null
	var node := scene.instantiate()
	var sprite := node.get_node_or_null(^"Sprite") as Sprite2D
	var cut: AtlasTexture = null
	if sprite != null and sprite.texture != null:
		var frames := Vector2i(sprite.hframes, sprite.vframes)
		var size := sprite.texture.get_size() / Vector2(frames)
		var frame := clampi(int(creature.get("frame", 0)), 0, frames.x * frames.y - 1)
		var cell := Vector2(frame % frames.x, floori(float(frame) / frames.x))
		cut = AtlasTexture.new()
		cut.atlas = sprite.texture
		cut.region = Rect2(cell * size, size)
	node.free()
	return cut
