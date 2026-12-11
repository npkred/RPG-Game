class_name Items
extends RefCounted
## The list of items the hero can find, with their icons and messages.
##
## To add an item: add an id constant, then a line in each function below,
## and a box for it on the ITEMS page (data/world/items.json).
## Chests name the item they hold with the same id (for example &"bow"), and
## an amount for items that are counted (coins, keys, potions, bombs).
##
## - Sword and bow: kept for good once found.
## - Coins: counted. Enemies drop them too.
## - Keys: counted. Each one opens one locked door.
## - Potions: counted. When the last heart is lost, a potion is drunk by itself
##   and fills every heart again.
## - Bombs: counted. The bomb button sets one down; it blows up a moment later,
##   hurting enemies (and the hero, if too close) and breaking cracked walls.
## - Heart container: one more heart, and all hearts filled.
## - Piece of heart: counted (GameState.heart_pieces). Every fourth piece
##   gives one more heart. Hidden around the islands (heart_piece.tscn).
## - Sword upgrade (the Golden Edge, from Hedda the smith in Sunhaven): the
##   sword and the spin attack hit twice as hard.
## - Bow upgrade (steel arrowheads): arrows hit twice as hard.
## - Shield (from Hedda): enemy shots that fly at the side the hero faces
##   glance off (src/entities/player/hero_shield.gd).
## - Lucky charm: defeated foes, cut plants and broken pots leave hearts
##   twice as often (src/core/loot.gd).
## - Wind boots: the hero walks faster and the dash is ready again sooner
##   (src/entities/player/player.gd).
## - Lantern: the hero sees much further in dark rooms
##   (src/effects/darkness.gd) and can light old braziers by walking up to
##   them (src/entities/objects/brazier.gd).
## - Hunter's quiver: the bow shoots three arrows at once, fanning out
##   (src/entities/player/player.gd).
## - Big bomb bag: the hero can carry GameState.BAG_BOMBS bombs instead of
##   GameState.MAX_BOMBS, and the bag comes with BOMB_BAG_FILL bombs in it.
## - Fishing rod (from Maren the angler on Palm Shore): facing any water, the
##   sword button casts a line and starts the fishing mini-game
##   (src/entities/objects/fishing_line.gd, fishing_spot.gd); the catch goes
##   into the bag (src/core/fish_bag.gd).
## - Scout eye: the map marks each place where a piece of heart or a secret
##   is still hidden (src/ui/menus/world_map.gd).
## - Moon pendant (from Vesper the stargazer, for the three fallen star
##   shards): at night, out under the sky, the sword and the spin attack hit
##   one harder (src/core/day_night.gd).
## - Mail (forged by Hedda the smith in Sunhaven for coins and scrap): steel
##   plates after the hearts take blows for the hero and mend by themselves;
##   Hedda can temper it into starmetal mail with more plates
##   (src/core/armor.gd). Its picture shows which mail it is.
## - Sturdy line (from Captain Corwin on the Sunhaven docks, once the fish
##   log holds FISH_LOG_FOR_LINE kinds): in the fishing game the catch bar
##   drains more slowly while the fish is out of the green
##   (src/ui/fishing/fishing_game.gd).
## - Shiny lure (sold by Tobin in the general store): fish bite sooner, and
##   the rarest fish bite twice as often.
## - Golden hook: in the fishing game the catch bar fills faster.
## - Corsair grapple (from Bosun Wren in Blackgale Fort): the grapple button
##   throws a hook. On a mooring post it pulls the hero across water or lava
##   to the post; a creature it hits is dazed and dragged a little closer
##   (src/entities/player/hero_grapple.gd, src/entities/objects/grapple_post.gd).
## - The three Sun Shards (one in each island temple): the pieces of the
##   Sunstone, the lamp of the Sunhaven lighthouse.
## - Hot meal (fish stew, sold by Greta in the Salty Gull tavern): every
##   heart is full again at once. Eaten on the spot, not kept, so it is not
##   on the ITEMS page.

const SWORD := &"sword"
const BOW := &"bow"
const COINS := &"coins"
const KEY := &"key"
const POTION := &"potion"
const HEART_CONTAINER := &"heart_container"
const BOMBS := &"bombs"
const SWORD_UPGRADE := &"sword_upgrade"
## Set when Hedda the smith tempers the Golden Edge into the Starmetal Edge,
## which hits three times as hard as the plain sword.
const SWORD_TEMPERED_FLAG := &"sword_tempered"
const HEART_PIECE := &"heart_piece"
const BOW_UPGRADE := &"bow_upgrade"
const SHIELD := &"shield"
const LUCKY_CHARM := &"lucky_charm"
const WIND_BOOTS := &"wind_boots"
const LANTERN := &"lantern"
const QUIVER := &"quiver"
const BOMB_BAG := &"bomb_bag"
const FISHING_ROD := &"fishing_rod"
## The prize of the Champion's Trial: hearts mend while the hero is not hurt
## (src/autoload/hero_stats.gd).
const CHAMPION_CREST := &"champion_crest"
const SCOUT_EYE := &"scout_eye"
const MOON_PENDANT := &"moon_pendant"
const MAIL := &"mail"
const MEAL := &"meal"
const STURDY_LINE := &"sturdy_line"
const SHINY_LURE := &"shiny_lure"
const GOLDEN_HOOK := &"golden_hook"
const GRAPPLE := &"grapple"
## Set once the hero has the smugglers' long chain (the hoard of the
## Smugglers' Grotto): the grapple reaches further (HeroGrapple.reach()).
const LONG_CHAIN_FLAG := &"long_chain"
## Set once the fish log holds this many kinds of fish: Captain Corwin then
## gives the sturdy line.
const FISH_LOG_FOR_LINE := 8
const FISH_LOG_FLAG := &"seasoned_angler"
const JUNGLE_SHARD := &"shard_jungle"
const TIDE_SHARD := &"shard_tide"
const EMBER_SHARD := &"shard_ember"
## The three Sun Shards, in the order the HUD shows them.
const SUN_SHARDS: Array[StringName] = [JUNGLE_SHARD, TIDE_SHARD, EMBER_SHARD]
## With the wind boots the hero walks this much faster...
const WIND_BOOTS_SPEED := 1.2
## ...and the dash is ready again in this part of the usual time...
const WIND_BOOTS_DASH_COOLDOWN := 0.5
## ...and goes this much further again (on top of the faster walk): about
## three tiles instead of two, enough to cross lava two tiles wide.
const WIND_BOOTS_DASH_REACH := 1.25
## With the quiver the two extra arrows fly off this far to each side (radians).
const QUIVER_SPREAD := 0.2
## Bombs that come in the big bomb bag.
const BOMB_BAG_FILL := 10

# Paths, not preloads: the GameState autoload uses this script, and Godot reads
# autoloads before it has imported the pictures of a freshly downloaded project.
const SWORD_ICON_PATH := "res://assets/ui/icons/icon_sword.png"
const BOW_ICON_PATH := "res://assets/ui/icons/icon_bow.png"
const COINS_ICON_PATH := "res://assets/ui/icons/icon_coins.png"
const KEY_ICON_PATH := "res://assets/ui/icons/icon_key.png"
const POTION_ICON_PATH := "res://assets/ui/icons/icon_potion.png"
const HEART_CONTAINER_ICON_PATH := "res://assets/ui/icons/icon_heart_container.png"
const BOMBS_ICON_PATH := "res://assets/ui/icons/icon_bombs.png"
const SWORD_UPGRADE_ICON_PATH := "res://assets/ui/icons/icon_sword_upgrade.png"
const STAR_EDGE_ICON_PATH := "res://assets/ui/icons/icon_star_edge.png"
const HEART_PIECE_ICON_PATH := "res://assets/ui/icons/icon_heart_piece.png"
const BOW_UPGRADE_ICON_PATH := "res://assets/ui/icons/icon_bow_upgrade.png"
const SHIELD_ICON_PATH := "res://assets/ui/icons/icon_shield.png"
const LUCKY_CHARM_ICON_PATH := "res://assets/ui/icons/icon_lucky_charm.png"
const WIND_BOOTS_ICON_PATH := "res://assets/ui/icons/icon_wind_boots.png"
const LANTERN_ICON_PATH := "res://assets/ui/icons/icon_lantern.png"
const QUIVER_ICON_PATH := "res://assets/ui/icons/icon_quiver.png"
const BOMB_BAG_ICON_PATH := "res://assets/ui/icons/icon_bomb_bag.png"
const FISHING_ROD_ICON_PATH := "res://assets/ui/icons/icon_fishing_rod.png"
const CHAMPION_CREST_ICON_PATH := "res://assets/ui/icons/icon_champion_crest.png"
const SCOUT_EYE_ICON_PATH := "res://assets/ui/icons/icon_scout_eye.png"
const MOON_PENDANT_ICON_PATH := "res://assets/ui/icons/icon_moon_pendant.png"
const MAIL_ICON_PATH := "res://assets/ui/icons/icon_mail.png"
const STAR_MAIL_ICON_PATH := "res://assets/ui/icons/icon_star_mail.png"
const MEAL_ICON_PATH := "res://assets/ui/icons/icon_meal.png"
const STURDY_LINE_ICON_PATH := "res://assets/ui/icons/icon_sturdy_line.png"
const SHINY_LURE_ICON_PATH := "res://assets/ui/icons/icon_shiny_lure.png"
const GOLDEN_HOOK_ICON_PATH := "res://assets/ui/icons/icon_golden_hook.png"
const GRAPPLE_ICON_PATH := "res://assets/ui/icons/icon_grapple.png"
const JUNGLE_SHARD_ICON_PATH := "res://assets/ui/icons/icon_shard_jungle.png"
const TIDE_SHARD_ICON_PATH := "res://assets/ui/icons/icon_shard_tide.png"
const EMBER_SHARD_ICON_PATH := "res://assets/ui/icons/icon_shard_ember.png"


## Whether the hero can own several of this item (shown as a number):
## also the seeds of the farm (src/core/farm.gd).
static func is_counted(item_id: StringName) -> bool:
	return item_id in [COINS, KEY, POTION, BOMBS] or Farm.crop_of_seed(item_id) != &""


## How many times as hard the hero's sword hits: 2 with the Golden Edge
## (bought in the cottage), 3 once Hedda the smith has tempered it into the
## Starmetal Edge, otherwise 1.
static func sword_factor() -> int:
	if not GameState.has_item(SWORD_UPGRADE):
		return 1
	return 3 if GameState.has_flag(SWORD_TEMPERED_FLAG) else 2


## How many of the three Sun Shards the hero carries.
static func shards_found() -> int:
	return SUN_SHARDS.filter(func(id: StringName) -> bool: return GameState.has_item(id)).size()


## The small picture shown in the HUD and above an opened chest.
static func icon(item_id: StringName) -> Texture2D:
	match item_id:
		SWORD:
			return load(SWORD_ICON_PATH) as Texture2D
		BOW:
			return load(BOW_ICON_PATH) as Texture2D
		COINS:
			return load(COINS_ICON_PATH) as Texture2D
		KEY:
			return load(KEY_ICON_PATH) as Texture2D
		POTION:
			return load(POTION_ICON_PATH) as Texture2D
		HEART_CONTAINER:
			return load(HEART_CONTAINER_ICON_PATH) as Texture2D
		BOMBS:
			return load(BOMBS_ICON_PATH) as Texture2D
		SWORD_UPGRADE:
			var starmetal := GameState.has_flag(SWORD_TEMPERED_FLAG)
			return load(STAR_EDGE_ICON_PATH if starmetal else SWORD_UPGRADE_ICON_PATH) as Texture2D
		HEART_PIECE:
			return load(HEART_PIECE_ICON_PATH) as Texture2D
		BOW_UPGRADE:
			return load(BOW_UPGRADE_ICON_PATH) as Texture2D
		SHIELD:
			return load(SHIELD_ICON_PATH) as Texture2D
		LUCKY_CHARM:
			return load(LUCKY_CHARM_ICON_PATH) as Texture2D
		WIND_BOOTS:
			return load(WIND_BOOTS_ICON_PATH) as Texture2D
		LANTERN:
			return load(LANTERN_ICON_PATH) as Texture2D
		QUIVER:
			return load(QUIVER_ICON_PATH) as Texture2D
		BOMB_BAG:
			return load(BOMB_BAG_ICON_PATH) as Texture2D
		FISHING_ROD:
			return load(FISHING_ROD_ICON_PATH) as Texture2D
		STURDY_LINE:
			return load(STURDY_LINE_ICON_PATH) as Texture2D
		SHINY_LURE:
			return load(SHINY_LURE_ICON_PATH) as Texture2D
		GOLDEN_HOOK:
			return load(GOLDEN_HOOK_ICON_PATH) as Texture2D
		GRAPPLE:
			return load(GRAPPLE_ICON_PATH) as Texture2D
		CHAMPION_CREST:
			return load(CHAMPION_CREST_ICON_PATH) as Texture2D
		SCOUT_EYE:
			return load(SCOUT_EYE_ICON_PATH) as Texture2D
		MOON_PENDANT:
			return load(MOON_PENDANT_ICON_PATH) as Texture2D
		MAIL:
			var tempered := GameState.has_flag(Armor.TEMPERED_FLAG)
			return load(STAR_MAIL_ICON_PATH if tempered else MAIL_ICON_PATH) as Texture2D
		MEAL:
			return load(MEAL_ICON_PATH) as Texture2D
		JUNGLE_SHARD:
			return load(JUNGLE_SHARD_ICON_PATH) as Texture2D
		TIDE_SHARD:
			return load(TIDE_SHARD_ICON_PATH) as Texture2D
		EMBER_SHARD:
			return load(EMBER_SHARD_ICON_PATH) as Texture2D
	return null


## The text shown when the hero finds the item. amount: how many were found.
static func found_message(item_id: StringName, amount: int = 1) -> String:
	if item_id == Farm.SPRINKLER:
		return "A SPRINKLER FOR THE FARM! IT WATERS\nTHE CROPS ROUND IT EVERY MORNING."
	match item_id:
		SWORD:
			return Controls.fill_in("YOU FOUND A SWORD!\nPRESS {attack} TO SWING IT.")
		BOW:
			return Controls.fill_in(
				"YOU FOUND A BOW!\nPRESS {shoot} TO SHOOT.\nARROWS SHATTER CRYSTALS."
			)
		COINS:
			return "YOU FOUND %d COINS!" % amount
		KEY:
			return "YOU FOUND A KEY!\nIT OPENS ONE LOCKED DOOR."
		POTION:
			return "YOU FOUND A POTION!\nIT REFILLS YOUR HEARTS\nWHEN THE LAST ONE IS LOST."
		HEART_CONTAINER:
			return "YOU FOUND A HEART CONTAINER!\nONE MORE HEART FOR YOU."
		BOMBS:
			var text := (
				"YOU FOUND %d BOMBS! PRESS {bomb}\nTO SET ONE DOWN, THEN STEP BACK." % amount
			)
			return Controls.fill_in(text + "\nCRACKED WALLS CAN BE BLOWN UP.")
		SWORD_UPGRADE:
			if GameState.has_flag(SWORD_TEMPERED_FLAG):
				return "THE STARMETAL EDGE! YOUR SWORD\nNOW HITS THREE TIMES AS HARD."
			return "THE GOLDEN EDGE! YOUR SWORD\nNOW HITS TWICE AS HARD."
		BOW_UPGRADE:
			return "STEEL ARROWHEADS! YOUR ARROWS\nNOW HIT TWICE AS HARD."
		SHIELD:
			return "A SHIELD! SHOTS THAT FLY AT\nYOUR FRONT GLANCE OFF IT."
		LUCKY_CHARM:
			return "A LUCKY CHARM! FOES NOW\nLEAVE HEARTS TWICE AS OFTEN."
		WIND_BOOTS:
			return "WIND BOOTS! YOU RUN FASTER, AND YOUR\nDASH CARRIES YOU FURTHER, SOONER."
		LANTERN:
			return "A LANTERN! YOU SEE FURTHER IN\nTHE DARK, AND IT CAN LIGHT\nOLD BRAZIERS."
		QUIVER:
			return "A HUNTER'S QUIVER! YOUR BOW NOW\nSHOOTS THREE ARROWS AT ONCE."
		BOMB_BAG:
			return (
				"THE BIG BOMB BAG! YOU CAN CARRY\n%d BOMBS NOW, AND IT HELD %d."
				% [GameState.BAG_BOMBS, BOMB_BAG_FILL]
			)
		FISHING_ROD:
			return Controls.fill_in("A FISHING ROD! FACE ANY WATER\nAND PRESS {attack} TO FISH.")
		STURDY_LINE:
			return "A STURDY LINE! THE CATCH BAR\nDRAINS MORE SLOWLY."
		SHINY_LURE:
			return "A SHINY LURE! FISH BITE SOONER,\nAND RARE FISH MORE OFTEN."
		GOLDEN_HOOK:
			return "THE GOLDEN HOOK! THE CATCH\nBAR FILLS FASTER."
		GRAPPLE:
			return Controls.fill_in(
				(
					"THE CORSAIR GRAPPLE! PRESS {grapple}\nTO THROW IT. IT PULLS YOU OVER\n"
					+ "WATER TO ANY MOORING POST."
				)
			)
		CHAMPION_CREST:
			return "THE CHAMPION'S CREST! WHILE NO\nFOE HURTS YOU, YOUR HEARTS\nSLOWLY MEND."
		MOON_PENDANT:
			return "THE MOON PENDANT! AT NIGHT, OUT\nUNDER THE SKY, YOUR SWORD HITS\nHARDER."
		MAIL:
			if GameState.has_flag(Armor.TEMPERED_FLAG):
				return "STARMETAL MAIL! NOW TWO STEEL\nPLATES GUARD YOUR HEARTS."
			return (
				"IRON MAIL! A STEEL PLATE GUARDS\nYOUR HEARTS. IT TAKES A BLOW\n"
				+ "FOR YOU, THEN MENDS BY ITSELF."
			)
		MEAL:
			return "A HOT BOWL OF FISH STEW!\nEVERY HEART IS FULL AGAIN."
		SCOUT_EYE:
			return (
				"THE SCOUT'S SPYGLASS! YOUR MAP\nNOW MARKS WHERE PIECES OF HEART\n"
				+ "AND SECRETS STILL HIDE."
			)
		JUNGLE_SHARD:
			return "THE JUNGLE SUN SHARD! IT IS\nWARM AND SMELLS OF LEAVES.\n" + _shard_count()
		TIDE_SHARD:
			return "THE TIDE SUN SHARD! IT IS COOL\nAND SPARKLES LIKE THE SEA.\n" + _shard_count()
		EMBER_SHARD:
			return "THE EMBER SUN SHARD! IT GLOWS\nLIKE A COAL IN YOUR HANDS.\n" + _shard_count()
		HEART_PIECE:
			# Called after the piece is counted: 0 means it completed a heart.
			if GameState.heart_pieces == 0:
				return "A PIECE OF HEART! THAT MAKES FOUR:\nYOUR LIFE GREW BY ONE HEART."
			return (
				"A PIECE OF HEART! (%d OF %d)\nFOUR PIECES MAKE ONE MORE HEART."
				% [GameState.heart_pieces, GameState.PIECES_PER_HEART]
			)
	return "YOU FOUND SOMETHING!"


# The last line of a Sun Shard's message (it is counted already).
static func _shard_count() -> String:
	var found := shards_found()
	if found >= SUN_SHARDS.size():
		return "ALL THREE! TAKE THEM TO TAMSIN."
	return "SUN SHARDS FOUND: %d OF %d." % [found, SUN_SHARDS.size()]
