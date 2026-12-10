class_name StorageChest
extends Villager
## The big storage trunk in the hero's home, the Cozy Cottage. The sword
## button next to it opens the trunk and its screen
## (src/ui/home/storage_screen.tscn), where potions, bombs, alien scrap and
## fish move between the hero's bag and the trunk (src/core/home.gd keeps
## what lies inside, in the saved game). The world waits while it is open.
## Its own picture is Picture (two frames: shut and open); the Sprite the
## villager breathes with stays empty.

const SCREEN_SCENE: PackedScene = preload("res://src/ui/home/storage_screen.tscn")

var _screen: StorageScreen = null

@onready var _picture: Sprite2D = $Picture


## The storage screen while it is open, or null.
func get_screen() -> StorageScreen:
	return _screen if is_instance_valid(_screen) else null


func start_talking() -> void:
	if get_screen() != null or get_tree().paused:
		return
	_talk_cooldown = 0.6
	get_tree().paused = true
	Sound.play(&"chest_open", 0.0)
	_picture.frame = 1
	_screen = SCREEN_SCENE.instantiate() as StorageScreen
	_screen.finished.connect(_on_screen_finished)
	add_child(_screen)


func _on_screen_finished() -> void:
	_screen = null
	_picture.frame = 0
	_talk_cooldown = 0.6
	# A moment later, so the button that closed the trunk does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _screen == null:
		get_tree().paused = false
