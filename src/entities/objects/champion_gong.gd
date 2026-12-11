class_name ChampionGong
extends StaticBody2D
## The great gong of the Champion's Trial, in the Champion's Ring
## (src/world/overworld/champions_ring_top.tscn). Strike it with the sword (an
## arrow or a bomb does too) and the trial begins: the echoes of the five
## bosses of the isles rise one after another in the middle of the ring, each
## a moment after the one before falls. An echo is the boss itself without its
## Boss Id, so it seals nothing, saves nothing and leaves no heart container or
## shard; its title card says which round it is. What an echo calls up (vines,
## crew, gulls) fades with it, and hearts fall before the next round.
## Beat the last echo and the hero wins the Champion's Crest (the first time)
## or a purse of coins (every time after). Falling ends the trial: the room
## starts again, as does rowing away.

signal round_started(round_number: int)
signal trial_won

enum State { IDLE, BETWEEN, FIGHTING }

## The echoes, in the order they rise.
const ECHOES: Array[PackedScene] = [
	preload("res://src/entities/bosses/thornmaw.tscn"),
	preload("res://src/entities/bosses/king_pincer.tscn"),
	preload("res://src/entities/bosses/cinderhulk.tscn"),
	preload("res://src/entities/bosses/captain_vex.tscn"),
	preload("res://src/entities/bosses/thalassor.tscn"),
]
const ROUND_TITLE := "THE CHAMPION'S TRIAL, ROUND %d OF %d"
const START_MESSAGE := "THE GONG BOOMS OVER THE SEA...\nTHE CHAMPION'S TRIAL BEGINS!"
const LAST_MESSAGE := "THE LAST ROUND! THE TIDEWYRM\nRISES ONE MORE TIME."
const REMATCH_MESSAGE := "THE CHAMPION WINS AGAIN!\nA PURSE OF %d COINS."
## The music of the trial, and of its last round.
const FIGHT_MUSIC: AudioStream = preload("res://assets/audio/music/boss_theme.ogg")
const LAST_MUSIC: AudioStream = preload("res://assets/audio/music/final_boss_theme.ogg")
## The flash where an echo rises.
const RISE_COLOR := Color(0.75, 0.92, 1.0)
## Seconds the gong shines and swings after a blow.
const RING_TIME := 0.6

## Where the echoes rise, from the gong (pixels).
@export var echo_offset: Vector2 = Vector2(0, 192)
## Seconds from the gong (or the fall of an echo) to the next echo.
@export var round_delay: float = 2.5
## Hearts that fall round the middle between two rounds.
@export var hearts_between: int = 3
## Coins for winning the trial again, once the crest is won.
@export var rematch_coins: int = 100

var state: State = State.IDLE
## The round being fought (1 to 5); 0 before the first.
var round_number: int = 0
## How many times the trial has been won since the room opened.
var wins: int = 0

var _echo: Enemy = null
var _timer: float = 0.0
var _ring: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _process(delta: float) -> void:
	_ring = maxf(_ring - delta, 0.0)
	_sprite.frame = 1 if _ring > 0.0 else 0
	_sprite.position.x = sin(_ring * 40.0) * _ring * 2.0
	match state:
		State.BETWEEN:
			_timer -= delta
			if _timer <= 0.0:
				_raise_echo()
		State.FIGHTING:
			if not is_instance_valid(_echo) or not _echo.is_alive():
				_on_echo_fallen()


## Called by swords, arrows and bombs: strikes the gong.
func take_hit(_damage: int, _from_position: Vector2, _kind: StringName) -> void:
	strike()


## Strikes the gong: it booms, and the trial begins unless it is going on.
func strike() -> void:
	_ring = RING_TIME
	Sound.play(&"gong", 0.05)
	if is_running():
		return
	round_number = 0
	state = State.BETWEEN
	_timer = round_delay
	GameState.show_message(START_MESSAGE)
	Sound.play_music(FIGHT_MUSIC)


## True from the blow on the gong until the last echo falls.
func is_running() -> bool:
	return state != State.IDLE


## The echo fighting now, or null between rounds.
func echo() -> Enemy:
	return _echo if is_instance_valid(_echo) else null


## Where the echoes rise (in the room).
func echo_spot() -> Vector2:
	return position + echo_offset


func _raise_echo() -> void:
	round_number += 1
	var foe := ECHOES[round_number - 1].instantiate() as Enemy
	foe.set(&"boss_id", &"")
	foe.set(&"heart_id", &"")
	foe.boss_title = ROUND_TITLE % [round_number, ECHOES.size()]
	foe.position = echo_spot()
	get_parent().add_child(foe)
	if foe.has_method(&"wake"):
		foe.call(&"wake")
	_echo = foe
	state = State.FIGHTING
	var flash := Debris.new()
	flash.color = RISE_COLOR
	flash.pieces = 24
	flash.speed = 170.0
	flash.lifetime = 0.7
	flash.spread = Vector2(30, 16)
	flash.position = foe.position + Vector2(0, -24)
	get_parent().add_child(flash)
	Sound.play(&"boss_roar", 0.0, -4.0)
	if round_number == ECHOES.size():
		GameState.show_message(LAST_MESSAGE)
		Sound.play_music(LAST_MUSIC)
	round_started.emit(round_number)


func _on_echo_fallen() -> void:
	_echo = null
	# What the echo called up fades with it.
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var foe := node as Enemy
		if foe != null and foe.is_alive() and get_parent().is_ancestor_of(foe):
			foe.die()
	if round_number >= ECHOES.size():
		_win()
		return
	for i: int in hearts_between:
		var side := float(i) - float(hearts_between - 1) / 2.0
		var spot := echo_spot() + Vector2(side * 48.0, 80.0 - absf(side) * 16.0)
		Loot.drop(get_parent(), spot, 1.0, 0.0)
	state = State.BETWEEN
	_timer = round_delay


func _win() -> void:
	state = State.IDLE
	wins += 1
	if GameState.has_item(Items.CHAMPION_CREST):
		Sound.play(&"item_get", 0.0)
		GameState.add_coins(rematch_coins)
		GameState.show_message(REMATCH_MESSAGE % rematch_coins)
	else:
		GameState.give_item(Items.CHAMPION_CREST)
	var room := Room.find_room(self)
	if room != null and room.music != null:
		Sound.play_music(Night.music_for(room))
	trial_won.emit()
