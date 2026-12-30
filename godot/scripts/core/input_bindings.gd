class_name InputBindings
extends RefCounted
## Sets up the keys and controller buttons for driving and for the menus.

const TUNING_PATH = "res://data/controller.json"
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

static var _tuning: Dictionary = {}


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


## The controller's dead zones, how gently it steers and how quickly the camera answers. The dead
## zones of the sticks are Microsoft's own for Xbox controllers: 7849 and 8689 out of 32767.
static func tuning() -> Dictionary:
	if _tuning.is_empty():
		_tuning = JsonFile.read(TUNING_PATH)
	return _tuning


## The driver's input now, from the controller or the keys.
static func read_driver(gamepad: bool) -> DriverInput:
	if gamepad:
		var pedal: float = tuning()["pedal_dead_zone"]
		var steer: float = tuning()["steer_dead_zone"]
		return DriverInput.new(
				past_dead_zone(Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT), pedal),
				past_dead_zone(Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT), pedal),
				soften(
						past_dead_zone(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), steer),
						tuning()["steer_softness"]
				),
				true
		)
	return DriverInput.new(
			Input.get_action_strength(&"accelerate"),
			Input.get_action_strength(&"brake"),
			Input.get_axis(&"steer_left", &"steer_right")
	)


## Where the right stick points now: right and down are positive, and the length is 0 to 1.
static func read_look(gamepad: bool) -> Vector2:
	if not gamepad:
		return Vector2.ZERO
	return past_round_dead_zone(
			Vector2(
					Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
					Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
			),
			tuning()["look_dead_zone"]
	)


## An axis value with the slack round its middle taken out and the rest spread over the range.
static func past_dead_zone(value: float, dead_zone: float) -> float:
	var beyond: float = (absf(value) - dead_zone) / (1.0 - dead_zone)
	return signf(value) * clampf(beyond, 0.0, 1.0)


## An axis value made gentler near the middle, with full still full. A softness of 0 changes
## nothing; 0.4 makes the first movement count for 40% less.
static func soften(value: float, softness: float) -> float:
	return lerpf(value, value * value * value, softness)


## Both axes of a stick with the slack taken out by how far it is pushed, whichever way.
static func past_round_dead_zone(stick: Vector2, dead_zone: float) -> Vector2:
	return stick.normalized() * past_dead_zone(stick.length(), dead_zone)


## Left and right on the D-pad change the song, so they no longer move through the menus.
static func _free_song_buttons() -> void:
	for action: StringName in [&"ui_left", &"ui_right"]:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				InputMap.action_erase_event(action, event)
