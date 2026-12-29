class_name MenuScreen
extends Control
## The main menu, also shown when a race is paused or over.

signal start_pressed
signal setup_changed

const CARD_WIDTH = 860.0
const INTRO = (
		"Sixteen circuits, thirty-three cars in three classes, up to fourteen CPU opponents, "
		+ "1–25 laps. Finish first to win; lights out after a 3-second countdown."
)

var _settings: GameSettings
var _title: Label
var _result: Label
var _picker: TrackPicker
var _form: SetupForm
var _keys := KeyHelp.new()
var _start := Button.new()
var _song: Label
var _intro: Label
var _backdrop := TextureRect.new()


## Lays out the card and connects its parts.
func _init(settings: GameSettings, tracks: TrackCatalog, cars: CarCatalog) -> void:
	_settings = settings
	set_anchors_preset(PRESET_FULL_RECT)
	_add_backdrop()
	_picker = TrackPicker.new(tracks, settings)
	_form = SetupForm.new(settings, cars)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	add_child(middle)
	var card: PanelContainer = UiStyle.card()
	card.custom_minimum_size.x = CARD_WIDTH
	middle.add_child(card)
	card.add_child(_build_content())
	_picker.show_track(tracks.find(settings.track))
	_picker.track_chosen.connect(_on_track_chosen)
	_form.changed.connect(_on_form_changed)
	_start.pressed.connect(start_pressed.emit)
	_keys.show_for(settings.gamepad)


## Changes the circuit with the paging keys or shoulder buttons.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"next_track"):
		_picker.step(1)
	elif event.is_action_pressed(&"previous_track"):
		_picker.step(-1)


## Open the menu with a heading, an optional result, and the text of the start button. The
## picture behind it is only shown when no race is.
func open(title: String, result: String, start_text: String, has_race: bool) -> void:
	_title.text = title
	_result.text = result
	_result.visible = not result.is_empty()
	_intro.visible = result.is_empty()
	var is_win: bool = title.begins_with("You won")
	_result.add_theme_color_override(
			"font_color", UiStyle.GOLD if is_win else UiStyle.PINK
	)
	set_busy("", start_text)
	_backdrop.visible = not has_race
	visible = true
	_picker.refresh()
	_start.grab_focus()


## Block the start button while something is being built, saying what.
func set_busy(stage: String, start_text: String = "") -> void:
	_start.disabled = not stage.is_empty()
	_start.text = start_text if stage.is_empty() else stage + "…"


## Say which song is playing.
func show_song(title: String) -> void:
	_song.text = "Playing: " + title


## The splash picture, dimmed, behind the card.
func _add_backdrop() -> void:
	_backdrop.texture = load("res://assets/images/splash.jpg")
	_backdrop.set_anchors_preset(PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.modulate = Color(0.35, 0.35, 0.35)
	add_child(_backdrop)


## Everything on the card, from top to bottom.
func _build_content() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_title = UiStyle.label("Voxel Grand Prix", 36, true)
	_result = UiStyle.label("", 18, true)
	_intro = UiStyle.label(INTRO, 14, false, UiStyle.MUTED)
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.dress_button(_start, UiStyle.RED)
	_start.add_theme_font_override("font", UiStyle.BOLD)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_start.custom_minimum_size = Vector2(190.0, 46.0)
	_song = UiStyle.label("", 14, false, UiStyle.MUTED)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	bottom.add_child(_start)
	bottom.add_child(_song)
	for part: Control in [_title, _result, _intro, _picker, _form, _keys, bottom]:
		column.add_child(part)
	return column


## Another circuit was chosen.
func _on_track_chosen(track: TrackDefinition) -> void:
	_settings.track = track.id
	setup_changed.emit()


## Something in the form was changed.
func _on_form_changed() -> void:
	_picker.refresh()
	_keys.show_for(_settings.gamepad)
	setup_changed.emit()
