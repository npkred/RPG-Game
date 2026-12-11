class_name CrystalBarrier
extends StaticBody2D
## A pink temple crystal that blocks the way. Swords and bombs bounce off it;
## an arrow shatters it. Give each one its own barrier_id so it stays broken.

const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")

## A name no other crystal, chest or pickup uses, for example &"temple_crystal".
@export var barrier_id: StringName = &""

var _hint_cooldown: float = 0.0


func _ready() -> void:
	if barrier_id != &"" and GameState.has_flag(barrier_id):
		queue_free()


func _process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)


## Called by swords, arrows and bombs.
func take_hit(_damage: int, _from_position: Vector2, kind: StringName) -> void:
	if kind == &"arrow":
		shatter()
		return
	Sound.play(&"crystal_clink")
	if _hint_cooldown <= 0.0:
		_hint_cooldown = 4.0
		var what := "A BLAST" if kind == &"bomb" else "A SWORD"
		GameState.show_message(
			"THE CRYSTAL IS TOO HARD FOR %s.\nMAYBE SOMETHING SHOT FROM AFAR..." % what
		)


func shatter() -> void:
	if barrier_id != &"":
		GameState.set_flag(barrier_id)
	var poof := POOF_SCENE.instantiate() as Node2D
	poof.position = position + Vector2(0, -20)
	get_parent().add_child.call_deferred(poof)
	Sound.play(&"crystal_break", 0.0)
	queue_free()
