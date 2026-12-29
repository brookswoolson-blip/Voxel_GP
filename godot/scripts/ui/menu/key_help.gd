class_name KeyHelp
extends GridContainer
## What every key or controller button does.

const KEYBOARD: Array[Array] = [
	["Up / W", "Accelerate"],
	["Down / S", "Brake · hold when stopped to reverse"],
	["Left Right / A D", "Steer"],
	["R", "Restart the race from the grid"],
	["V", "Switch view: chase camera or cockpit"],
	["P · Esc · M", "Pause · main menu · mute sound"],
	["Page Up / Down", "In menus: previous / next track"],
	["[  ]", "Previous / next song"],
]
const CONTROLLER: Array[Array] = [
	["RT", "Accelerate (analog)"],
	["LT", "Brake (analog) · hold when stopped to reverse"],
	["Left stick", "Steer (analog) · move in menus"],
	["Right stick", "Left right: swing the chase camera round"],
	["B", "Restart the race from the grid"],
	["View", "Switch view: chase camera or cockpit"],
	["Menu", "Start · pause · resume"],
	["LB · RB", "In menus: previous / next track"],
	["D-pad left right", "Previous / next song"],
]


## Sets up two columns of keys, each with its explanation.
func _init() -> void:
	columns = 4
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 5)


## Show the help for the keyboard or for a controller.
func show_for(gamepad: bool) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for line: Array in CONTROLLER if gamepad else KEYBOARD:
		var key: PanelContainer = UiStyle.block(UiStyle.EDGE, Vector2(9.0, 1.0))
		key.add_child(UiStyle.label(line[0], 14, true))
		add_child(key)
		var text: Label = UiStyle.label(line[1], 14)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(text)
