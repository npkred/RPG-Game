class_name Controls
extends RefCounted
## The game's buttons: their names on screen, changing them (the Controls
## menu), and saving the player's choices between games.
##
## The starting buttons are the Input Map in Project Settings. Each action has
## up to SLOTS keyboard keys or mouse buttons the player can change; gamepad
## buttons always stay as they are. Changes are saved in user://controls.cfg
## (delete that file, or press R in the Controls menu, to get the starting
## buttons back).

const SAVE_PATH := "user://controls.cfg"
const SECTION := "controls"
## Keyboard keys or mouse buttons per action.
const SLOTS := 3
## The actions the player can change, in menu order.
const ACTIONS: Array[StringName] = [
	&"move_up",
	&"move_down",
	&"move_left",
	&"move_right",
	&"jump",
	&"dash",
	&"attack",
	&"shoot",
	&"bomb",
	&"grapple",
	&"bag",
	&"pause",
]
const NAMES: Dictionary[StringName, String] = {
	&"move_up": "MOVE UP",
	&"move_down": "MOVE DOWN",
	&"move_left": "MOVE LEFT",
	&"move_right": "MOVE RIGHT",
	&"jump": "OK / DASH",
	&"dash": "DASH",
	&"attack": "SWORD",
	&"shoot": "BOW",
	&"bomb": "BOMB",
	&"grapple": "GRAPPLE",
	&"bag": "BAG",
	&"pause": "PAUSE",
}
## Opens the Controls menu on the title screen and in the pause menu.
const MENU_KEY := KEY_C
## Short names for the small labels under the HUD's item slots.
const SHORT_NAMES: Dictionary[String, String] = {
	"LEFT CLICK": "LMB",
	"RIGHT CLICK": "RMB",
	"MIDDLE CLICK": "MMB",
	"SHIFT": "SHF",
	"SPACE": "SPC",
	"ENTER": "ENT",
	"ESCAPE": "ESC",
	"CTRL": "CTL",
	"BACKSPACE": "BSP",
}


## The name of an action as the menus show it ("SWORD").
static func action_name(action: StringName) -> String:
	return NAMES.get(action, String(action).to_upper())


## The keyboard keys and mouse buttons of an action, in order.
static func pc_events(action: StringName) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if not InputMap.has_action(action):
		return found
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			found.append(event)
	return found


## The buttons of an action as text, for example "LEFT CLICK OR J".
## at_most: how many buttons to name.
static func describe(action: StringName, at_most: int = 2, joiner: String = " OR ") -> String:
	var names := PackedStringArray()
	for event: InputEvent in pc_events(action):
		if names.size() < at_most:
			names.append(event_name(event))
	if names.is_empty():
		return "(NONE)"
	return joiner.join(names)


## The four move buttons as text, for example "WASD/ARROWS".
static func describe_move() -> String:
	var parts := PackedStringArray()
	for slot: int in 2:
		var keys := PackedStringArray()
		for action: StringName in [&"move_up", &"move_left", &"move_down", &"move_right"]:
			var events := pc_events(action)
			keys.append(event_name(events[slot]) if slot < events.size() else "")
		var joined := "".join(keys)
		if joined == "UPLEFTDOWNRIGHT":
			parts.append("ARROWS")
		elif joined.length() == 4:
			parts.append(joined)
		elif not joined.is_empty():
			parts.append(" ".join(keys).strip_edges())
	return "/".join(parts)


## Puts the buttons into a text: {move} becomes the move buttons, and an
## action name in braces ({jump}, {attack}, {shoot}, {dash} ...) becomes its
## buttons. Signs and item messages use it, so they always name the player's
## own buttons.
static func fill_in(text: String) -> String:
	var result := text.replace("{move}", describe_move())
	for action: StringName in ACTIONS:
		result = result.replace("{%s}" % action, describe(action))
	return result


## A short (at most three letters) name of an action's first button.
static func short_name(action: StringName) -> String:
	var events := pc_events(action)
	if events.is_empty():
		return "-"
	var full := event_name(events[0])
	return SHORT_NAMES.get(full, full.left(3))


## The first buttons of an action with short names, for example "LMB/J".
static func describe_short(action: StringName, at_most: int = 2) -> String:
	var names := PackedStringArray()
	for event: InputEvent in pc_events(action):
		if names.size() < at_most:
			var full := event_name(event)
			names.append(SHORT_NAMES.get(full, full))
	return "/".join(names) if not names.is_empty() else "-"


## The name of one key or mouse button ("J", "SPACE", "LEFT CLICK").
static func event_name(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return OS.get_keycode_string(code).to_upper()
	var button := event as InputEventMouseButton
	if button != null:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				return "LEFT CLICK"
			MOUSE_BUTTON_RIGHT:
				return "RIGHT CLICK"
			MOUSE_BUTTON_MIDDLE:
				return "MIDDLE CLICK"
			_:
				return "MOUSE %d" % button.button_index
	return "?"


## True when event is a press of MENU_KEY (C), which opens the Controls menu.
static func opens_menu(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == MENU_KEY


## True for the keys and mouse buttons the Controls menu accepts.
static func can_bind(event: InputEvent) -> bool:
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode != KEY_NONE
	var button := event as InputEventMouseButton
	if button != null:
		# Not the mouse wheel: it has no "held down".
		return (
			button.button_index
			in [
				MOUSE_BUTTON_LEFT,
				MOUSE_BUTTON_RIGHT,
				MOUSE_BUTTON_MIDDLE,
				MOUSE_BUTTON_XBUTTON1,
				MOUSE_BUTTON_XBUTTON2,
			]
		)
	return false


## Puts a key or mouse button into one slot of an action, and saves.
## If another action had that button, it loses it: returns that action, or
## &"" when none did.
static func rebind(action: StringName, slot: int, event: InputEvent) -> StringName:
	var clean := _copy(event)
	var taken_from := &""
	for other: StringName in ACTIONS:
		if other == action:
			continue
		for old: InputEvent in pc_events(other):
			if _same_button(old, clean):
				InputMap.action_erase_event(other, old)
				taken_from = other
	var events := pc_events(action)
	for old: InputEvent in events.duplicate():
		if _same_button(old, clean):
			events.erase(old)
	if slot < events.size():
		events[slot] = clean
	else:
		events.append(clean)
	_set_pc_events(action, events)
	save()
	return taken_from


## Removes the key or mouse button in one slot of an action, and saves.
static func clear(action: StringName, slot: int) -> void:
	var events := pc_events(action)
	if slot < events.size():
		events.remove_at(slot)
		_set_pc_events(action, events)
		save()


## Every button back as it was at the start, and the saved choices removed.
static func reset_to_defaults() -> void:
	InputMap.load_from_project_settings()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


static func save() -> void:
	var file := ConfigFile.new()
	for action: StringName in ACTIONS:
		var codes := PackedStringArray()
		for event: InputEvent in pc_events(action):
			codes.append(_event_code(event))
		file.set_value(SECTION, String(action), codes)
	file.save(SAVE_PATH)


## Uses the saved choices, if there are any.
static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	for action: StringName in ACTIONS:
		var codes: Variant = file.get_value(SECTION, String(action), null)
		if not codes is PackedStringArray:
			continue
		var events: Array[InputEvent] = []
		for code: String in codes as PackedStringArray:
			var event := _event_from_code(code)
			if event != null:
				events.append(event)
		_set_pc_events(action, events)


static func _set_pc_events(action: StringName, events: Array[InputEvent]) -> void:
	for old: InputEvent in pc_events(action):
		InputMap.action_erase_event(action, old)
	for event: InputEvent in events.slice(0, SLOTS):
		InputMap.action_add_event(action, event)


# A fresh key or mouse button with only what matters for matching.
static func _copy(event: InputEvent) -> InputEvent:
	return _event_from_code(_event_code(event))


static func _same_button(a: InputEvent, b: InputEvent) -> bool:
	return _event_code(a) == _event_code(b)


# "key:74" or "mouse:1": how a button is written in the save file.
static func _event_code(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return "key:%d" % code
	var button := event as InputEventMouseButton
	if button != null:
		return "mouse:%d" % button.button_index
	return ""


static func _event_from_code(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	var number := parts[1].to_int()
	if parts[0] == "key":
		var key := InputEventKey.new()
		key.physical_keycode = number as Key
		return key
	if parts[0] == "mouse":
		var button := InputEventMouseButton.new()
		button.button_index = number as MouseButton
		return button
	return null
