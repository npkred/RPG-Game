class_name CreaturesPage
extends ScreenPage
## The CREATURES page of the HERO screen, the creature book: a box for every
## kind of enemy (data/world/bestiary.json, src/core/bestiary.gd). A kind the
## hero has not beaten yet shows only as a dark shape with a "?"; once one is
## beaten, its tip tells its name, how many were beaten and a few words
## about it.

const COLUMNS := 7
## Where the first box is, the space each box takes and the gap between two.
const ORIGIN := Vector2(18, 30)
const CELL := Vector2(41, 33)
const GAP := 4.0
const UNKNOWN_WORDS := "BEAT ONE TO LEARN ABOUT IT."
## The most room a picture takes in a tip.
const TIP_ROOM := 24.0

var _creatures: Array[Dictionary] = []
var _pictures: Array[AtlasTexture] = []
var _beaten: PixelText = null


func _ready() -> void:
	_creatures = Bestiary.creatures()
	for creature: Dictionary in _creatures:
		_pictures.append(Bestiary.picture(creature))
	_beaten = _add_text(Vector2(160, 134), MUTED)
	_beaten.centered = true
	refresh()


func spot_count() -> int:
	return _creatures.size()


func spot_rect(index: int) -> Rect2:
	var cell := Vector2(index % COLUMNS, floori(float(index) / COLUMNS))
	return Rect2(ORIGIN + cell * CELL, CELL - Vector2(GAP, GAP))


func spot_id(index: int) -> StringName:
	if index < 0 or index >= _creatures.size():
		return &""
	return StringName(str(_creatures[index].get("id", "")))


func tip(index: int) -> Dictionary:
	if index < 0 or index >= _creatures.size():
		return {}
	var picture := _pictures[index]
	var beaten := Bestiary.defeated(spot_id(index))
	var shown := {"icon": picture, "icon_zoom": _zoom(picture, Vector2(TIP_ROOM, TIP_ROOM))}
	if beaten > 0:
		var creature := _creatures[index]
		shown["title"] = "%s   BEATEN %d" % [str(creature.get("name", "")), beaten]
		shown["text"] = str(creature.get("text", ""))
		shown["color"] = GOLD
	else:
		shown["title"] = UNKNOWN_TITLE
		shown["text"] = UNKNOWN_WORDS
		shown["color"] = MUTED
		shown["icon_tint"] = UNKNOWN_TINT
	return shown


func refresh() -> void:
	var met := Bestiary.count()
	_beaten.text = (
		"KINDS BEATEN: %d OF %d   FOES BEATEN: %d" % [met.x, met.y, GameState.foes_defeated]
	)
	queue_redraw()


func shown_text() -> String:
	return _beaten.text


# Half size is one real pixel per picture pixel (the screen is drawn twice
# as big); a picture too big for the room is shown at a quarter.
func _zoom(picture: Texture2D, room: Vector2) -> float:
	if picture == null:
		return 0.0
	var size := picture.get_size()
	return 0.5 if size.x * 0.5 <= room.x and size.y * 0.5 <= room.y else 0.25


func _draw() -> void:
	for i: int in _creatures.size():
		var box := spot_rect(i)
		var picture := _pictures[i]
		var known := Bestiary.defeated(spot_id(i)) > 0
		_draw_picture_box(box, picture, known, _zoom(picture, box.size - Vector2(4, 4)))
