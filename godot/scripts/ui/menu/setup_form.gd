class_name SetupForm
extends GridContainer
## The part of the menu that sets up a race: car, field, laps, controls and units.

signal changed

const COLUMNS = 4
const HANDLING_TITLES: Array[String] = ["Arcade", "Simcade", "Simulation"]

var _settings: GameSettings
var _cars: CarCatalog
## Every car in every paint, in the order of the list.
var _entries: Array[CarEntry] = []
var _handling: OptionButton


## How a slider's value is written.
static func value_text(setting: StringName, value: int) -> String:
	return GameSettings.DIFFICULTIES[value] if setting == &"difficulty" else str(value)


## Lays out the fields and shows the saved choices.
func _init(settings: GameSettings, cars: CarCatalog) -> void:
	_settings = settings
	_cars = cars
	columns = COLUMNS
	add_theme_constant_override("h_separation", 16)
	add_theme_constant_override("v_separation", 10)
	_add_field("Your car", _build_car_list())
	_add_slider("Opponents", &"opponents", 0, GameSettings.MAX_OPPONENTS)
	_add_slider("Difficulty", &"difficulty", 0, GameSettings.DIFFICULTIES.size() - 1)
	_add_slider("Laps", &"laps", 1, GameSettings.MAX_LAPS)
	_add_switch("Controls", &"gamepad", ["Keyboard", "Controller"])
	_handling = _build_list(HANDLING_TITLES)
	_handling.item_selected.connect(_on_handling_selected)
	_add_field("Handling", _handling)
	_add_switch("Speed in", &"metric", ["MPH", "KPH"])
	_add_switch("Field", &"open_class", ["My car's class", "Open class"])
	_show_handling()


## The cars by name and paint, with their class.
func _build_car_list() -> OptionButton:
	var list: OptionButton = _build_list([])
	for car: CarSpec in _cars.cars:
		for paint: int in car.paint_names.size():
			_entries.append(CarEntry.new(car, paint))
			var text: String = "%s  [%s]" % [car.full_name(paint), car.car_class]
			list.add_icon_item(_swatch(car.paint_colours[paint]), text)
			if car.id == _settings.car and paint == _settings.paint:
				list.select(list.item_count - 1)
	list.item_selected.connect(_on_car_selected)
	return list


## A small square of a paint's colour.
func _swatch(colour: Color) -> ImageTexture:
	var image: Image = Image.create_empty(14, 14, false, Image.FORMAT_RGB8)
	image.fill(colour)
	return ImageTexture.create_from_image(image)


## A drop-down list of plain choices.
func _build_list(choices: Array[String]) -> OptionButton:
	var list := OptionButton.new()
	list.fit_to_longest_item = false
	list.clip_text = true
	UiStyle.dress_button(list, UiStyle.FIELD)
	for choice: String in choices:
		list.add_item(choice)
	return list


## A control with its name above it.
func _add_field(title: String, control: Control) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 176.0
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(UiStyle.label(title, 14, false, UiStyle.MUTED))
	column.add_child(control)
	add_child(column)


## A slider for a whole number, with its value beside the name.
func _add_slider(title: String, setting: StringName, least: int, most: int) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 176.0
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(UiStyle.label(title, 14, false, UiStyle.MUTED))
	var value: int = _settings.get(setting)
	var number: Label = UiStyle.label(value_text(setting, value), 15, true)
	column.add_child(number)
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.value = value
	slider.value_changed.connect(_on_slider_moved.bind(setting, number))
	column.add_child(slider)
	add_child(column)


## A list of two choices for a setting that is on or off.
func _add_switch(title: String, setting: StringName, choices: Array[String]) -> void:
	var list: OptionButton = _build_list(choices)
	list.select(1 if _settings.get(setting) else 0)
	list.item_selected.connect(_on_switched.bind(setting))
	_add_field(title, list)


## Handling can only be chosen with a controller: the tyre models need analog pedals.
func _show_handling() -> void:
	var active: int = GameSettings.HANDLING_MODES.find(_settings.active_handling())
	_handling.select(active)
	_handling.disabled = not _settings.gamepad


## Another car was picked.
func _on_car_selected(number: int) -> void:
	_settings.car = _entries[number].spec.id
	_settings.paint = _entries[number].paint
	changed.emit()


## Another handling model was picked.
func _on_handling_selected(number: int) -> void:
	_settings.handling = GameSettings.HANDLING_MODES[number]
	changed.emit()


## A slider was moved.
func _on_slider_moved(value: float, setting: StringName, number: Label) -> void:
	_settings.set(setting, int(value))
	number.text = value_text(setting, int(value))
	changed.emit()


## One of the two choices of a setting was picked.
func _on_switched(number: int, setting: StringName) -> void:
	_settings.set(setting, number == 1)
	_show_handling()
	changed.emit()
