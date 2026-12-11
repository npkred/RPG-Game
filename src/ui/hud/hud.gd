class_name Hud
extends CanvasLayer
## The on-screen display: hearts (and the plates of Hedda's mail after them),
## coins, keys, potions, bombs, scrap (once the hero has found some),
## the level with the stamina and XP bars, items, room names, messages and
## fades, and the tips over things in the room (src/ui/hud/world_tip.gd).
## It is laid out on a 320 x 180 grid and drawn twice as big (the Scale of the
## Hud node), so it fills the 640 x 360 screen with chunky, readable pixels.

## Seconds a message stays on screen.
const MESSAGE_TIME := 4.0
## Seconds the room name stays on screen.
const ROOM_NAME_TIME := 2.5
## Where the top edge of the message box sits (in HUD pixels): near the
## bottom of the screen, or near the top while the hero stands low on the
## screen. The box is 42 HUD pixels tall; the hero is about 37 (73 screen
## pixels), so he always fits beside it.
const MESSAGE_BOX_LOW_Y := 132.0
const MESSAGE_BOX_HIGH_Y := 38.0
## The box moves up once the hero's feet are lower than this on the screen ...
const HERO_LOW_Y := 134.0
## ... and back down once they are higher than this. The gap between the two
## stops the box from jumping up and down while the hero walks.
const HERO_HIGH_Y := 126.0
## Where the counters sit under one row of hearts; each more row of hearts
## moves them (and the level bars under them) down by a heart.
const COUNTERS_Y := 14.0
const STATS_BELOW_COUNTERS := 11.0
## Where the sun or moon of the time of day sits, from the counters.
const DAY_CLOCK_SPOT := Vector2(112, -4)
## How far the number of coins jumps when coins are added, in HUD pixels, and
## the colour it flashes.
const COIN_JUMP := 3.0
const COIN_FLASH := Color(1.0, 0.9, 0.4)

var _message_timer: float = 0.0
var _room_name_timer: float = 0.0
var _message_at_top: bool = false
var _feat_banner: FeatBanner = null
var _world_tip: WorldTip = null

@onready var _bar: HudBar = $Bar
@onready var _counters: Node2D = $Counters
@onready var _stats: HudStats = $Stats
@onready var _coin_count: PixelText = $Counters/CoinCount
@onready var _key_count: PixelText = $Counters/KeyCount
@onready var _potion_count: PixelText = $Counters/PotionCount
@onready var _bomb_count: PixelText = $Counters/BombCount
@onready var _scrap_icon: Sprite2D = $Counters/ScrapIcon
@onready var _scrap_count: PixelText = $Counters/ScrapCount
@onready var _room_name: PixelText = $RoomName
@onready var _message_box: ColorRect = $MessageBox
@onready var _message_text: PixelText = $MessageBox/Text
@onready var _big_text: PixelText = $BigText
@onready var _big_hint: PixelText = $BigHint
@onready var _sword_key: PixelText = $SwordKey
@onready var _bow_key: PixelText = $BowKey
@onready var _grapple_key: PixelText = $GrappleKey
@onready var _fade: ColorRect = $Fade
@onready var _boss_bar: BossBar = $BossBar
@onready var _boss_intro: BossIntro = $BossIntro


func _ready() -> void:
	GameState.health_changed.connect(_on_health_changed)
	GameState.item_obtained.connect(_on_item_obtained)
	GameState.message_requested.connect(show_message)
	GameState.counters_changed.connect(_on_counters_changed)
	_boss_bar.boss_appeared.connect(_boss_intro.play)
	_feat_banner = FeatBanner.new()
	_feat_banner.name = "FeatBanner"
	add_child(_feat_banner)
	_world_tip = WorldTip.new()
	_world_tip.name = "WorldTip"
	add_child(_world_tip)
	# The sun or moon at the end of the counters (src/ui/hud/day_clock.gd).
	var clock := DayClock.new()
	clock.name = "DayClock"
	clock.position = DAY_CLOCK_SPOT
	_counters.add_child(clock)
	# The hero's hit streak, under the item slots (src/ui/hud/combo_meter.gd).
	var meter := ComboMeter.new()
	meter.name = "ComboMeter"
	add_child(meter)
	move_child(meter, _boss_bar.get_index())
	_on_counters_changed()
	_message_box.visible = false
	_room_name.text = ""
	_big_text.text = ""
	_big_hint.text = ""
	_fade.color.a = 0.0
	refresh_key_labels()


func _process(delta: float) -> void:
	_grapple_key.visible = GameState.has_item(Items.GRAPPLE)
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message_box.visible = false
	if _message_box.visible:
		_place_message_box()
	if _room_name_timer > 0.0:
		_room_name_timer -= delta
		if _room_name_timer <= 0.0:
			_room_name.text = ""


func show_message(text: String) -> void:
	if text != current_message():
		Sound.play(&"text_blip", 0.0)
	_message_text.text = text
	_message_box.visible = true
	_message_timer = MESSAGE_TIME
	_place_message_box()


func hide_message() -> void:
	_message_box.visible = false
	_message_timer = 0.0


## The message on screen right now, or "" when there is none.
func current_message() -> String:
	return _message_text.text if _message_box.visible else ""


## Shows the FEAT DONE! banner for a feat just earned (src/core/feats.gd).
func show_feat(feat_name: String) -> void:
	_feat_banner.show_feat(feat_name)


## The name of the feat on the banner now ("" while none shows).
func shown_feat() -> String:
	return _feat_banner.shown_name()


## The tip over things in the room, like shop items.
func get_world_tip() -> WorldTip:
	return _world_tip


## True while the message box sits at the top of the screen.
func is_message_at_top() -> bool:
	return _message_at_top


func show_room_name(room_name: String) -> void:
	_room_name.text = room_name
	_room_name_timer = ROOM_NAME_TIME


## Big text in the middle of the screen, such as GAME OVER or PAUSED, with
## an optional smaller line below it.
func show_big_text(text: String, hint: String = "") -> void:
	_big_text.text = text
	_big_hint.text = hint


func hide_big_text() -> void:
	_big_text.text = ""
	_big_hint.text = ""


## Writes the sword, bow and grapple buttons under their slots (after the
## player changed them in the Controls menu).
func refresh_key_labels() -> void:
	_sword_key.text = Controls.short_name(&"attack")
	_bow_key.text = Controls.short_name(&"shoot")
	_grapple_key.text = Controls.short_name(&"grapple")


func current_big_text() -> String:
	return _big_text.text


## Darkens the screen (to_alpha 1.0) or brightens it again (0.0).
func fade(to_alpha: float, duration: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", to_alpha, duration)
	return tween


## How dark the screen is from fade(): 0.0 clear, 1.0 black.
func fade_amount() -> float:
	return _fade.color.a


# Keeps the message box away from the hero, so it never hides them.
func _place_message_box() -> void:
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null:
		return
	# Screen pixels to HUD pixels (the HUD is drawn scale times as big).
	var feet_y := hero.get_global_transform_with_canvas().origin.y / scale.y
	if not _message_at_top and feet_y > HERO_LOW_Y:
		_message_at_top = true
	elif _message_at_top and feet_y < HERO_HIGH_Y:
		_message_at_top = false
	_message_box.position.y = MESSAGE_BOX_HIGH_Y if _message_at_top else MESSAGE_BOX_LOW_Y


func _on_health_changed(_health: int, _max_health: int) -> void:
	_bar.queue_redraw()
	_place_counters()


# Keeps the counters and the level bars just under the last row of hearts
# (and plates).
func _place_counters() -> void:
	var hearts := HudBar.hearts_shown() + Armor.max_plates()
	var rows := maxi(ceili(hearts / float(HudBar.HEARTS_PER_ROW)), 1)
	_counters.position.y = COUNTERS_Y + (rows - 1) * HudBar.HEART_SPACING
	_stats.position.y = _counters.position.y + STATS_BELOW_COUNTERS


func _on_item_obtained(_item_id: StringName) -> void:
	_bar.refresh_icons()


func _on_counters_changed() -> void:
	if GameState.coins > int(_coin_count.text) and _coin_count.text != "":
		# More coins: the number jumps and flashes gold.
		_coin_count.position.y = -COIN_JUMP
		_coin_count.color = COIN_FLASH
		var tween := create_tween().set_parallel(true)
		tween.tween_property(_coin_count, ^"position:y", 0.0, 0.18)
		tween.tween_property(_coin_count, ^"color", Color.WHITE, 0.3)
	_coin_count.text = str(GameState.coins)
	_key_count.text = str(GameState.keys)
	_potion_count.text = str(GameState.potions)
	_bomb_count.text = str(GameState.bombs)
	_scrap_count.text = str(GameState.scrap)
	var scrap_known := GameState.scrap > 0 or GameState.has_flag(ScrapPickup.FOUND_FLAG)
	_scrap_icon.visible = scrap_known
	_scrap_count.visible = scrap_known
	_place_counters()
