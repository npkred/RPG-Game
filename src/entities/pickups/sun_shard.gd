class_name SunShard
extends Area2D
## A piece of the Sunstone, left where a temple boss fell. Walking over it
## gives the hero its item (one of Items.SUN_SHARDS), with the item's message.
## It shows the picture of its shard (assets/sprites/items/sun_shards.png:
## jungle, tide, ember) and glows. It can only be taken once.

## One of Items.SUN_SHARDS.
@export var item_id: StringName = Items.JUNGLE_SHARD

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if GameState.has_item(item_id):
		queue_free()
		return
	_sprite.frame = maxi(Items.SUN_SHARDS.find(item_id), 0)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.position.y = roundf(sin(_age * 2.5) * 3.0) - 16.0
	queue_redraw()


func _draw() -> void:
	# A warm glow on the ground under it, breathing slowly.
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 18.0, Color(1.0, 0.85, 0.35, 0.12 + 0.12 * pulse))
	draw_circle(Vector2.ZERO, 10.0, Color(1.0, 0.95, 0.6, 0.15 + 0.1 * pulse))
	draw_set_transform(Vector2.ZERO)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	GameState.give_item(item_id)
	Sound.play(&"item_get", 0.0)
	queue_free()
