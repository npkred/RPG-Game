class_name HudBar
extends Node2D
## Draws the hearts (top left) and the item slots (top right; the grapple,
## with its button under it, then the shield, the
## lucky charm, the wind boots, the lantern, the quiver, the fishing rod, the
## Champion's Crest and the Moon Pendant only once the hero has them). Once
## the hero has met Tamsin the lighthouse keeper (or found a Sun Shard), three
## sockets under the sword and bow fill as the shards are found.
## Pieces of heart found so far fill an empty heart after the last one, a
## quarter each. The steel plates of Hedda's mail (src/core/armor.gd) come
## after the hearts: bright while in place, an empty outline once knocked
## away.
## The Hud redraws it whenever hearts or items change. Down to the last heart
## (with at least three heart containers), that heart blinks and a soft
## warning beeps now and then.

const HEART_FULL: Texture2D = preload("res://assets/ui/hud/heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://assets/ui/hud/heart_empty.png")
const PLATE_FULL: Texture2D = preload("res://assets/ui/hud/plate_full.png")
const PLATE_EMPTY: Texture2D = preload("res://assets/ui/hud/plate_empty.png")
const HEART_SPACING := 8.0
const HEARTS_PER_ROW := 10
## The quarters of a heart picture that pieces of heart fill, in order: top
## left, top right, bottom right, bottom left.
const PIECE_PARTS: Array[Rect2] = [
	Rect2(0, 0, 4, 4), Rect2(4, 0, 3, 4), Rect2(4, 4, 3, 3), Rect2(0, 4, 4, 3)
]
const SLOT_SIZE := Vector2(14, 14)
## Top-left corners of the sword slot and the bow slot.
const SWORD_SLOT := Vector2(284, 3)
const BOW_SLOT := Vector2(302, 3)
## The corsair grapple's slot, left of the sword's, once the hero has it.
const GRAPPLE_SLOT := Vector2(266, 3)
## Items that work by themselves get a slot left of the sword's once the hero
## has them, in this order from right to left.
const PASSIVE_ITEMS: Array[StringName] = [
	Items.SHIELD,
	Items.LUCKY_CHARM,
	Items.WIND_BOOTS,
	Items.LANTERN,
	Items.QUIVER,
	Items.FISHING_ROD,
	Items.CHAMPION_CREST,
	Items.MOON_PENDANT,
]
const SLOT_STEP := 18.0
## Top-left corner of the first Sun Shard socket, and the step to the next.
const SHARD_SPOT := Vector2(282, 33)
const SHARD_STEP := 12.0
## The flag that tells the HUD the hero has heard of the Sun Shards.
const SHARDS_FLAG := &"tamsin_met"
## How an empty socket shows its stone: a faint grey shape.
const EMPTY_SOCKET := Color(0.5, 0.46, 0.6, 0.45)
## The warning starts at this many hearts or fewer.
const LOW_HEALTH := 1
## Seconds between two warning beeps, and for one blink of the heart.
const BEEP_GAP := 2.5
const BLINK_TIME := 0.6

# The item pictures, kept here: a picture loaded only for one draw call is
# freed before the screen is drawn, and then shows as a white box.
var _icons: Dictionary[StringName, Texture2D] = {}
var _warning_time: float = 0.0
var _sockets_shown: bool = false


func _process(delta: float) -> void:
	# The Sun Shard sockets appear when Tamsin tells their story.
	if shows_shards() != _sockets_shown:
		_sockets_shown = not _sockets_shown
		queue_redraw()
	if not is_warning():
		_warning_time = 0.0
		return
	# The first beep comes at once, then one every BEEP_GAP seconds, but not
	# while the game is paused (menus, conversations).
	if not get_tree().paused:
		if is_zero_approx(_warning_time) or fmod(_warning_time, BEEP_GAP) < delta:
			Sound.play(&"low_health", 0.0)
		_warning_time += delta
	queue_redraw()


## True while the hearts are low enough for the blinking and the beeps.
func is_warning() -> bool:
	var health := GameState.health
	return health > 0 and health <= LOW_HEALTH and GameState.max_health >= 3


func _draw() -> void:
	var dim := is_warning() and fmod(_warning_time, BLINK_TIME) > BLINK_TIME / 2.0
	for i: int in GameState.max_health:
		var texture := HEART_FULL if i < GameState.health else HEART_EMPTY
		var faded := dim and i == GameState.health - 1
		draw_texture(texture, heart_spot(i), Color(1, 1, 1, 0.3) if faded else Color.WHITE)
	if GameState.heart_pieces > 0:
		var spot := heart_spot(GameState.max_health)
		draw_texture(HEART_EMPTY, spot)
		for i: int in mini(GameState.heart_pieces, PIECE_PARTS.size()):
			var part := PIECE_PARTS[i]
			draw_texture_rect_region(HEART_FULL, Rect2(spot + part.position, part.size), part)
	var first_plate := hearts_shown()
	for i: int in Armor.max_plates():
		var plate := PLATE_FULL if i < GameState.armor_plates else PLATE_EMPTY
		draw_texture(plate, heart_spot(first_plate + i))
	var golden := GameState.has_item(Items.SWORD) and GameState.has_item(Items.SWORD_UPGRADE)
	_draw_slot(SWORD_SLOT, Items.SWORD_UPGRADE if golden else Items.SWORD)
	var steel := GameState.has_item(Items.BOW) and GameState.has_item(Items.BOW_UPGRADE)
	_draw_slot(BOW_SLOT, Items.BOW_UPGRADE if steel else Items.BOW)
	var corner := first_passive_slot()
	if GameState.has_item(Items.GRAPPLE):
		_draw_slot(GRAPPLE_SLOT, Items.GRAPPLE)
	for item_id: StringName in PASSIVE_ITEMS:
		if GameState.has_item(item_id):
			corner.x -= SLOT_STEP
			_draw_slot(corner, item_id)
	if shows_shards():
		var count := Items.SUN_SHARDS.size()
		var box := Rect2(SHARD_SPOT - Vector2(2, 2), Vector2(count * SHARD_STEP + 2, 14))
		draw_rect(box, Color(0, 0, 0, 0.6))
		draw_rect(box, Color(1, 1, 1, 0.5), false, 1.0)
		for i: int in count:
			_draw_shard(SHARD_SPOT + Vector2(i * SHARD_STEP, 0), Items.SUN_SHARDS[i])


## The hearts drawn, with the one the pieces of heart fill (if any). The
## plates come after them.
static func hearts_shown() -> int:
	return GameState.max_health + (1 if GameState.heart_pieces > 0 else 0)


## The slot right of the first item that works by itself: the grapple's
## when the hero has it, otherwise the sword's.
static func first_passive_slot() -> Vector2:
	return GRAPPLE_SLOT if GameState.has_item(Items.GRAPPLE) else SWORD_SLOT


## True once the Sun Shard sockets are shown.
func shows_shards() -> bool:
	return GameState.has_flag(SHARDS_FLAG) or Items.shards_found() > 0


## Forgets the item pictures, so the next draw loads them again: an item can
## change its picture (the Golden Edge tempered into the Starmetal Edge).
func refresh_icons() -> void:
	_icons.clear()
	queue_redraw()


## The picture last drawn for an item (the tests read it). Null: none yet.
func shown_icon(item_id: StringName) -> Texture2D:
	return _icons.get(item_id)


## Top-left corner of heart number i (counted from 0; the plates come after
## the hearts).
static func heart_spot(i: int) -> Vector2:
	var row := floori(i / float(HEARTS_PER_ROW))
	var column := i - row * HEARTS_PER_ROW
	return Vector2(4.0 + column * HEART_SPACING, 4.0 + row * HEART_SPACING)


func _draw_slot(corner: Vector2, item_id: StringName) -> void:
	var box := Rect2(corner, SLOT_SIZE)
	draw_rect(box, Color(0, 0, 0, 0.6))
	draw_rect(box, Color(1, 1, 1, 0.5), false, 1.0)
	if GameState.has_item(item_id):
		if not _icons.has(item_id):
			_icons[item_id] = Items.icon(item_id)
		draw_texture(_icons[item_id], corner + Vector2(2, 2))


func _draw_shard(corner: Vector2, item_id: StringName) -> void:
	if not _icons.has(item_id):
		_icons[item_id] = Items.icon(item_id)
	var found := GameState.has_item(item_id)
	draw_texture(_icons[item_id], corner, Color.WHITE if found else EMPTY_SOCKET)
