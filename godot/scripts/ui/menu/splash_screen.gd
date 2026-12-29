class_name SplashScreen
extends Control
## The title picture shown when the game starts, until any key, button or click.

signal dismissed

const PULSE = 0.8


## Shows the picture on a dark background.
func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.043, 0.047, 0.051)
	dark.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dark)
	var picture := TextureRect.new()
	picture.texture = load("res://assets/images/splash.jpg")
	picture.set_anchors_preset(PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(picture)
	for child: Control in [dark, picture]:
		child.mouse_filter = MOUSE_FILTER_IGNORE


## Adds the slowly blinking prompt.
func _ready() -> void:
	var prompt: Label = UiStyle.label("PRESS ANY KEY", 26, true)
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 40)
	prompt.grow_horizontal = GROW_DIRECTION_BEGIN
	var pulse: Tween = create_tween().set_loops()
	pulse.tween_property(prompt, "modulate:a", 0.45, PULSE)
	pulse.tween_property(prompt, "modulate:a", 1.0, PULSE)


## Goes on at the first press of anything.
func _input(event: InputEvent) -> void:
	var is_press: bool = event is InputEventKey or event is InputEventJoypadButton
	if is_press or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			get_viewport().set_input_as_handled()
			dismissed.emit()
