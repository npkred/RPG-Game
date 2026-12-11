class_name Arrow
extends Area2D
## The hero's arrow. Flies straight, at any angle, hurts the first thing it
## hits and breaks crystal barriers that a sword cannot. A creature it hits
## counts in the sword's streak (hero_combo.gd). A POWER SHOT (shot during a
## long streak) glows gold, trails light, hits one harder and flies on
## through every creature in its way.
##
## Its picture, assets/sprites/weapons/arrow_turns.png (drawn by
## raw_assets/sprites/make_arrow_art.py), holds the arrow already turned 32
## ways; the arrow shows the one nearest to the way it flies, so it stays
## crisp (a pixel-art picture turned by the game looks ragged).

@export var speed: float = 380.0
@export var damage: int = 1
## Seconds before an arrow that hit nothing vanishes: long enough to cross
## the whole screen, corner to corner.
@export var lifetime: float = 2.0
## How many pixels above its flight line the arrow is drawn. In top-down rooms
## the arrow flies along the ground (where walls are) but looks as if it
## leaves the hero's chest.
@export var visual_height: float = 0.0

var direction: Vector2 = Vector2.RIGHT
## The hero's combo, told about every creature the arrow hits (or null).
var combo: HeroCombo = null
## True for a power shot.
var power: bool = false
var _spent: bool = false
var _pierced: Array[Node2D] = []

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	# The arrow itself turns (its hit box follows the flight); its picture
	# does not: the sheet already holds the arrow turned.
	rotation = direction.angle()
	_sprite.frame = posmod(roundi(rotation / TAU * _sprite.hframes), _sprite.hframes)
	_sprite.rotation = -rotation
	# Undo the arrow's own turn, so "above" always means up on the screen.
	_sprite.position = Vector2(0.0, -visual_height).rotated(-rotation)
	body_entered.connect(_on_body_entered)
	if power:
		damage += HeroCombo.POWER_DAMAGE
		_sprite.modulate = Color(1.7, 1.35, 0.6)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _draw() -> void:
	if not power:
		return
	# A streak of gold light behind the arrow.
	var tip := _sprite.position
	draw_line(tip + Vector2(-26.0, 0.0), tip + Vector2(-4.0, 0.0), Color(1.0, 0.8, 0.3, 0.45), 3.0)
	draw_line(tip + Vector2(-20.0, 0.0), tip, Color(1.0, 0.97, 0.8, 0.9), 1.0)


func _on_body_entered(body: Node2D) -> void:
	if _spent or body in _pierced:
		return
	var foe := body as Enemy
	if not power or foe == null:
		_spent = true
	if body.has_method(&"take_hit"):
		body.call(&"take_hit", HeroStats.strike(damage, body), global_position, &"arrow")
		if foe != null and combo != null and is_instance_valid(combo):
			combo.on_arrow_hit(foe)
	else:
		Sound.play(&"arrow_hit")
	if _spent:
		queue_free()
	else:
		_pierced.append(body)
