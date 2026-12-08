class_name TrophyShelf
extends StaticBody2D
## The trophy cabinet in the hero's cottage. A trophy stands in it for each
## boss the hero has beaten, and a golden cup once the Champion's Trial is
## won. A new trophy twinkles until the hero walks up to the cabinet, which
## then names it with a chime; otherwise walking up says how many of the six
## are there.
## The pictures are drawn by raw_assets/sprites/make_trophy_art.py.

## What puts each trophy in the cabinet: the id of a boss (saved when it is
## beaten) or of an item. In the order of the pictures in trophies.png.
const EARNED_BY: Array[StringName] = [
	&"horned_brute",
	&"burrower_queen",
	&"great_hopper",
	&"crypt_warden",
	&"overmind",
	Items.CHAMPION_CREST,
]
## What each trophy is called when it is new.
const NAMES: Array[String] = [
	"THE HORNED BRUTE'S HORN",
	"THE BURROWER QUEEN'S FANG",
	"THE GREAT HOPPER'S CREST",
	"THE CRYPT WARDEN'S BLADE",
	"THE OVERMIND'S EYE",
	"THE CHAMPION'S CUP",
]
## Where the top left corner of each trophy's picture goes, from the middle
## of the cabinet's feet: three on the upper shelf, three on the lower.
const SPOTS: Array[Vector2] = [
	Vector2(-28, -61),
	Vector2(-10, -61),
	Vector2(8, -61),
	Vector2(-28, -32),
	Vector2(-10, -32),
	Vector2(8, -32),
]
const TROPHY_SIZE := Vector2(20, 24)
const TROPHY_TEXTURE: Texture2D = preload("res://assets/sprites/objects/trophies.png")
## The twinkle over a new trophy.
const SPARKLE_COLOR := Color(1.0, 0.96, 0.72)

var _time: float = 0.0

@onready var _read_zone: Area2D = $ReadZone


func _ready() -> void:
	_read_zone.body_entered.connect(_on_read_zone_body_entered)
	set_process(not new_trophies().is_empty())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## True if trophy number index (0 to 5, see EARNED_BY) stands in the cabinet.
static func is_earned(index: int) -> bool:
	return Journal.has_happened(str(EARNED_BY[index]))


## How many trophies stand in the cabinet.
static func count() -> int:
	var earned := 0
	for index in EARNED_BY.size():
		if is_earned(index):
			earned += 1
	return earned


## The trophies the hero has not seen in the cabinet yet (they twinkle).
static func new_trophies() -> Array[int]:
	var new: Array[int] = []
	for index in EARNED_BY.size():
		if is_earned(index) and not GameState.has_flag(_seen_flag(index)):
			new.append(index)
	return new


## What walking up to the cabinet says now.
func current_message() -> String:
	var earned := count()
	var total := EARNED_BY.size()
	var new := new_trophies()
	if new.size() == 1:
		return "NEW TROPHY: %s!\nTROPHIES: %d OF %d." % [NAMES[new[0]], earned, total]
	if new.size() > 1:
		return "%d NEW TROPHIES!\nTROPHIES: %d OF %d." % [new.size(), earned, total]
	if earned == 0:
		return "AN EMPTY TROPHY CABINET.\nBEAT GREAT FOES TO FILL IT."
	if earned == total:
		return "ALL %d TROPHIES! EVERY GREAT\nFOE OF THE KINGDOM, BEATEN." % total
	return "TROPHIES: %d OF %d.\nGREAT FOES STILL WAIT OUT THERE." % [earned, total]


# The saved flag that says the hero has seen trophy number index.
static func _seen_flag(index: int) -> StringName:
	return StringName("trophy_seen_" + str(EARNED_BY[index]))


func _on_read_zone_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	GameState.show_message(current_message())
	if not new_trophies().is_empty():
		Sound.play(&"item_get", 0.0)
	for index: int in new_trophies():
		GameState.set_flag(_seen_flag(index))
	set_process(false)
	queue_redraw()


func _draw() -> void:
	var new := new_trophies()
	for index in EARNED_BY.size():
		if not is_earned(index):
			continue
		var picture := Rect2(Vector2(index * TROPHY_SIZE.x, 0), TROPHY_SIZE)
		draw_texture_rect_region(TROPHY_TEXTURE, Rect2(SPOTS[index], TROPHY_SIZE), picture)
		if index in new:
			_draw_sparkle(SPOTS[index] + Vector2(15, 3), _time * 5.0 + index)


# A little four-pointed twinkle that grows and shrinks.
func _draw_sparkle(spot: Vector2, phase: float) -> void:
	var wave := sin(phase)
	if wave < -0.4:
		return
	var reach := 2.0 if wave > 0.5 else 1.0
	draw_rect(Rect2(spot + Vector2(-reach, 0), Vector2(reach * 2.0 + 1.0, 1)), SPARKLE_COLOR)
	draw_rect(Rect2(spot + Vector2(0, -reach), Vector2(1, reach * 2.0 + 1.0)), SPARKLE_COLOR)
