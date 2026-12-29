class_name InputBindings
extends RefCounted
## Sets up the keys and controller buttons for driving and for the menus.

const STEER_DEAD_ZONE = 0.12
const PEDAL_DEAD_ZONE = 0.05
const KEYS: Dictionary[StringName, Array] = {
	&"accelerate": [KEY_UP, KEY_W],
	&"brake": [KEY_DOWN, KEY_S],
	&"steer_left": [KEY_LEFT, KEY_A],
	&"steer_right": [KEY_RIGHT, KEY_D],
	&"restart_race": [KEY_R],
	&"change_view": [KEY_V],
	&"pause_race": [KEY_P],
	&"open_menu": [KEY_ESCAPE],
	&"mute_sound": [KEY_M],
	&"next_song": [KEY_BRACKETRIGHT],
	&"previous_song": [KEY_BRACKETLEFT],
	&"next_track": [KEY_PAGEDOWN],
	&"previous_track": [KEY_PAGEUP],
}
const BUTTONS: Dictionary[StringName, JoyButton] = {
	&"restart_race": JOY_BUTTON_B,
	&"change_view": JOY_BUTTON_BACK,
	&"pause_race": JOY_BUTTON_START,
	&"next_song": JOY_BUTTON_DPAD_RIGHT,
	&"previous_song": JOY_BUTTON_DPAD_LEFT,
	&"next_track": JOY_BUTTON_RIGHT_SHOULDER,
	&"previous_track": JOY_BUTTON_LEFT_SHOULDER,
}


## Register every action. Safe to call more than once.
static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var press := InputEventKey.new()
			press.physical_keycode = key
			InputMap.action_add_event(action, press)
		if BUTTONS.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button)
	_free_song_buttons()


## The driver's input now, from the controller or the keys.
static func read_driver(gamepad: bool) -> DriverInput:
	if gamepad:
		return DriverInput.new(
				past_dead_zone(
						Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT), PEDAL_DEAD_ZONE
				),
				past_dead_zone(
						Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT), PEDAL_DEAD_ZONE
				),
				past_dead_zone(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), STEER_DEAD_ZONE),
				true
		)
	return DriverInput.new(
			Input.get_action_strength(&"accelerate"),
			Input.get_action_strength(&"brake"),
			Input.get_axis(&"steer_left", &"steer_right")
	)


## An axis value with the slack round its middle taken out and the rest spread over the range.
static func past_dead_zone(value: float, dead_zone: float) -> float:
	var beyond: float = (absf(value) - dead_zone) / (1.0 - dead_zone)
	return signf(value) * clampf(beyond, 0.0, 1.0)


## Left and right on the D-pad change the song, so they no longer move through the menus.
static func _free_song_buttons() -> void:
	for action: StringName in [&"ui_left", &"ui_right"]:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				InputMap.action_erase_event(action, event)
