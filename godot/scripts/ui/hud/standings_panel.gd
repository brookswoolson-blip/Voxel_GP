class_name StandingsPanel
extends VBoxContainer
## The whole field in race order, shown for a few seconds at the start of every lap.

const SHOWN_FOR = 5.0
const SWATCH = Vector2(11.0, 11.0)
const WIDTH = 250.0

var _rows := VBoxContainer.new()
var _left: float = 0.0


## A car's name in the list, and whether it is out.
static func entry_text(car: CarState) -> String:
	return car.title + (" · Out" if car.is_broken else "")


## Makes one row for every car.
func _init(field_size: int) -> void:
	visible = false
	custom_minimum_size.x = WIDTH
	var panel: PanelContainer = UiStyle.panel()
	add_child(panel)
	_rows.add_theme_constant_override("separation", 0)
	panel.add_child(_rows)
	for place: int in field_size:
		_rows.add_child(_build_row(place + 1))


## Pop up for a few seconds.
func pop_up() -> void:
	_left = SHOWN_FOR
	visible = true


## Count down to hiding, and show the order if visible.
func update(order: Array[CarState], delta: float) -> void:
	_left -= delta
	visible = _left > 0.0
	if not visible:
		return
	for place: int in order.size():
		var row: Node = _rows.get_child(place)
		var car: CarState = order[place]
		(row.get_child(1) as ColorRect).color = car.entry.colour()
		var title: Label = row.get_child(2)
		title.text = entry_text(car)
		var colour: Color = UiStyle.GOLD if car.is_player else Color.WHITE
		title.add_theme_color_override("font_color", colour)


## One line: the place, the car's colour, its name.
func _build_row(place: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var number: Label = UiStyle.label(str(place), 14, false, UiStyle.MUTED)
	number.custom_minimum_size.x = 20.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = SWATCH
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var title: Label = UiStyle.label("", 14)
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	return row
