class_name FloatText
extends PixelText
## A short word that rises and fades over the world: "+10 XP" over a beaten
## creature, "CRIT!" on a critical hit, "BLOCK!" and "LEVEL UP!" over the
## hero. Frees itself when it is gone.
##
## Damage numbers are made here too: how much a blow took from a creature
## rises from it and drifts to one side, and a red "-1" rises over the hero
## who loses a heart. The pause menu switches them off (DAMAGE NUMBERS).

## Seconds it takes to rise and fade.
const LIFETIME := 0.9
## How far it rises, in pixels.
const RISE := 18.0
## A big word first pops up from this far below and stays this many
## seconds before it rises and fades.
const POP_DROP := 10.0
const BIG_HOLD := 0.7
## The colour of the damage done to a creature, and of the hearts the hero
## loses.
const HIT_COLOR := Color(1.0, 0.96, 0.84)
const HURT_COLOR := Color(1.0, 0.36, 0.3)
## How far to one side a damage number starts, and how much further it
## drifts while it rises, in pixels.
const SIDE := 4.0
const DRIFT := 8.0

## Pixels it moves to the side while it rises (damage numbers).
var drift: float = 0.0


func _ready() -> void:
	centered = true
	z_index = 20
	var tween := create_tween()
	var rest := position.y
	if big:
		# Pops up with a little bounce, waits, then goes like a small word.
		position.y += POP_DROP
		modulate.a = 0.0
		tween.tween_property(self, ^"modulate:a", 1.0, 0.12)
		(
			tween
			. parallel()
			. tween_property(self, ^"position:y", rest, 0.3)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		tween.tween_interval(BIG_HOLD)
	tween.tween_property(self, ^"position:y", rest - RISE, LIFETIME).set_ease(Tween.EASE_OUT)
	if drift != 0.0:
		var side := position.x + drift
		tween.parallel().tween_property(self, ^"position:x", side, LIFETIME).set_ease(
			Tween.EASE_OUT
		)
	tween.parallel().tween_property(self, ^"modulate:a", 0.0, LIFETIME * 0.5).set_delay(
		LIFETIME * 0.5
	)
	tween.tween_callback(queue_free)


## Shows text at spot (in the room), in the room of node. big: the big
## title letters.
static func spawn(node: Node, spot: Vector2, text: String, color: Color, big: bool = false) -> void:
	_add(node, spot, text, color, big, 0.0)


## Shows the damage a blow did (amount) at spot, in the room of node: a
## number that drifts to the left or right, or a red "-1" when hero is true.
## Nothing shows while damage numbers are switched off.
static func spawn_damage(node: Node, spot: Vector2, amount: int, hero: bool = false) -> void:
	if amount <= 0 or not Settings.damage_numbers:
		return
	if hero:
		_add(node, spot, "-%d" % amount, HURT_COLOR, false, 0.0)
		return
	var side := -1.0 if randf() < 0.5 else 1.0
	_add(node, spot + Vector2(side * SIDE, 0.0), str(amount), HIT_COLOR, false, side * DRIFT)


# Makes the word and puts it in the room of node.
static func _add(
	node: Node, spot: Vector2, text: String, color: Color, big: bool, side_drift: float
) -> void:
	var room := Room.find_room(node)
	if room == null:
		return
	var word := FloatText.new()
	word.text = text
	word.color = color
	word.big = big
	word.drift = side_drift
	# Placed before it joins the room: _ready() starts the rise from here.
	word.position = room.to_local(spot).round()
	room.add_child(word)
