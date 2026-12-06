class_name Items
extends RefCounted
## The list of items the hero can find, with their icons and messages.
##
## To add an item: add an id constant, then a line in each function below.
## Chests name the item they hold with the same id (for example &"bow").

const SWORD := &"sword"
const BOW := &"bow"

# Paths, not preloads: the GameState autoload uses this script, and Godot reads
# autoloads before it has imported the pictures of a freshly downloaded project.
const SWORD_ICON_PATH := "res://assets/ui/icons/icon_sword.png"
const BOW_ICON_PATH := "res://assets/ui/icons/icon_bow.png"


## The small picture shown in the HUD and above an opened chest.
static func icon(item_id: StringName) -> Texture2D:
	match item_id:
		SWORD:
			return load(SWORD_ICON_PATH) as Texture2D
		BOW:
			return load(BOW_ICON_PATH) as Texture2D
	return null


## The text shown when the hero finds the item.
static func found_message(item_id: StringName) -> String:
	match item_id:
		SWORD:
			return "YOU FOUND A SWORD!\nPRESS J OR X TO SWING IT."
		BOW:
			return "YOU FOUND A BOW!\nPRESS K OR C TO SHOOT.\nARROWS SHATTER CRYSTALS."
	return "YOU FOUND SOMETHING!"
