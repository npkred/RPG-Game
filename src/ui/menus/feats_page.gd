class_name FeatsPage
extends ScreenPage
## The FEATS page of the HERO screen: a medal for every feat, a goal to earn
## over an adventure (data/world/feats.json, src/core/feats.gd). An earned
## feat shows a gold medal; one not earned yet a dark one, with a bar for how
## far along it is when it counts something. Its tip tells the feat's name,
## how far along it is and how to earn it. A long bar under the medals shows
## how many feats are earned.

const MEDALS: Texture2D = preload("res://assets/ui/menus/feat_medal.png")
const MEDAL_SIZE := Vector2(16, 20)
const COLUMNS := 8
## Where the first box is, the space each box takes and the gap between two.
const ORIGIN := Vector2(18, 30)
const CELL := Vector2(36, 40)
const GAP := 4.0
const DONE_BOX_COLOR := Color(0.24, 0.18, 0.1)
## The bar under a medal not earned yet, and the long bar of all feats.
const BAR_SIZE := Vector2(24, 2)
const BAR_BACK_COLOR := Color(0.06, 0.05, 0.1)
const BAR_COLOR := Color(0.55, 0.8, 1.0)
const TOTAL_BAR := Rect2(60, 128, 200, 5)

var _feats: Array[Dictionary] = []
## The gold medal and the dark one.
var _medals: Array[AtlasTexture] = []
var _earned: PixelText = null


func _ready() -> void:
	_feats = Feats.all()
	for frame: int in 2:
		var medal := AtlasTexture.new()
		medal.atlas = MEDALS
		medal.region = Rect2(Vector2(frame * MEDAL_SIZE.x, 0), MEDAL_SIZE)
		_medals.append(medal)
	_earned = _add_text(Vector2(160, 118), MUTED)
	_earned.centered = true
	refresh()


func spot_count() -> int:
	return _feats.size()


func spot_rect(index: int) -> Rect2:
	var cell := Vector2(index % COLUMNS, floori(float(index) / COLUMNS))
	return Rect2(ORIGIN + cell * CELL, CELL - Vector2(GAP, GAP))


func spot_id(index: int) -> StringName:
	if index < 0 or index >= _feats.size():
		return &""
	return StringName(str(_feats[index].get("id", "")))


func tip(index: int) -> Dictionary:
	if index < 0 or index >= _feats.size():
		return {}
	var feat := _feats[index]
	var done := Feats.is_done(feat)
	var now := Feats.progress(feat)
	var status := "NOT YET"
	if done:
		status = "DONE!"
	elif now.y > 0:
		status = "%d OF %d" % [mini(now.x, now.y), now.y]
	return {
		"icon": _medals[0 if done else 1],
		"icon_zoom": 1.0,
		"title": "%s   %s" % [str(feat.get("name", "")), status],
		"text": str(feat.get("text", "")),
		"color": GOLD if done else TEXT_COLOR,
	}


func refresh() -> void:
	var done := Feats.count()
	_earned.text = "FEATS EARNED: %d OF %d" % [done.x, done.y]
	queue_redraw()


func shown_text() -> String:
	return _earned.text


func _draw() -> void:
	for i: int in _feats.size():
		_draw_feat(i)
	var done := Feats.count()
	draw_rect(TOTAL_BAR.grow(1.0), DARK_EDGE)
	draw_rect(TOTAL_BAR, BAR_BACK_COLOR)
	if done.y > 0 and done.x > 0:
		var part := clampf(float(done.x) / done.y, 0.0, 1.0)
		var fill := Rect2(TOTAL_BAR.position, Vector2(ceilf(TOTAL_BAR.size.x * part), 5))
		draw_rect(fill, GOLD)
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), GOLD_LIGHT)


func _draw_feat(index: int) -> void:
	var box := spot_rect(index)
	var feat := _feats[index]
	var done := Feats.is_done(feat)
	draw_rect(box.grow(1.0), DARK_EDGE)
	draw_rect(box, DONE_BOX_COLOR if done else BOX_COLOR)
	draw_rect(box.grow(-0.5), GOLD_DARK if done else EDGE_COLOR, false, 1.0)
	var spot := (box.position + Vector2((box.size.x - MEDAL_SIZE.x) / 2.0, 5)).round()
	draw_texture(_medals[0 if done else 1], spot)
	var now := Feats.progress(feat)
	if done or now.y <= 1:
		return
	var bar := Rect2(
		(box.position + Vector2((box.size.x - BAR_SIZE.x) / 2.0, box.size.y - 6)).round(), BAR_SIZE
	)
	draw_rect(bar, BAR_BACK_COLOR)
	var part := clampf(float(now.x) / now.y, 0.0, 1.0)
	if part > 0.0:
		draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * part), bar.size.y)), BAR_COLOR)
