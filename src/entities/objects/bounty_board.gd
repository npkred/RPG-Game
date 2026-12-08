class_name BountyBoard
extends StaticBody2D
## The bounty board in Meadow Village. Walking up to it reads it: it puts up
## a bounty, says how far along it is, or pays it and puts up the next (see
## src/core/bounties.gd, and data/world/bounties.json for the bounties). A
## gold "!" bobs over it while it has something new.

## Where the "!" floats, over the roof, and its colours.
const MARK_SPOT := Vector2(0, -74)
const MARK_COLOR := Color(1.0, 0.86, 0.3)
const MARK_EDGE := Color(0.08, 0.05, 0.1)

var _time: float = 0.0
var _news: bool = false

@onready var _read_zone: Area2D = $ReadZone


func _ready() -> void:
	_read_zone.body_entered.connect(_on_read_zone_body_entered)
	_news = Bounties.has_news()


func _process(delta: float) -> void:
	_time += delta
	var news := Bounties.has_news()
	if news or news != _news:
		_news = news
		queue_redraw()


## True while the board has something new (the gold "!" shows over it).
func shows_news() -> bool:
	return Bounties.has_news()


func _on_read_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		GameState.show_message(Bounties.read_board())
		_news = Bounties.has_news()
		queue_redraw()


func _draw() -> void:
	if not _news:
		return
	var spot := (MARK_SPOT + Vector2(0, roundf(sin(_time * 4.0) * 2.0))).round()
	# A dark edge, then the bar and the dot of the "!".
	draw_rect(Rect2(spot + Vector2(-2, -1), Vector2(5, 11)), MARK_EDGE)
	draw_rect(Rect2(spot + Vector2(-2, 11), Vector2(5, 5)), MARK_EDGE)
	draw_rect(Rect2(spot + Vector2(-1, 0), Vector2(3, 9)), MARK_COLOR)
	draw_rect(Rect2(spot + Vector2(-1, 12), Vector2(3, 3)), MARK_COLOR)
	draw_rect(Rect2(spot + Vector2(-1, 0), Vector2(1, 9)), MARK_COLOR.lightened(0.5))
