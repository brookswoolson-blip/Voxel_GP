class_name UiStyle
extends RefCounted
## The look shared by the menu and the race display: colours, panels and text.

const RED = Color(0.816, 0.071, 0.184)
const PANEL = Color(0.04, 0.047, 0.055, 0.72)
const CARD = Color(0.067, 0.078, 0.09, 0.96)
const FIELD = Color(0.11, 0.13, 0.153)
const EDGE = Color(0.173, 0.2, 0.231)
const MUTED = Color(0.788, 0.808, 0.831)
const PINK = Color(1.0, 0.7, 0.75)
const GOLD = Color(1.0, 0.835, 0.29)
const CLASS_COLOURS: Dictionary[String, Color] = {
	"S": Color(0.71, 0.48, 1.0),
	"A": Color(1.0, 0.3, 0.3),
	"B": Color(1.0, 0.627, 0.141),
}
const BOLD: Font = preload("res://assets/fonts/chakra_petch_bold.ttf")


## A line of text.
static func label(
		text: String, size: int, bold: bool = false, colour: Color = Color.WHITE
) -> Label:
	var line := Label.new()
	line.text = text
	line.add_theme_font_size_override("font_size", size)
	line.add_theme_color_override("font_color", colour)
	if bold:
		line.add_theme_font_override("font", BOLD)
	return line


## A see-through dark panel with a red left edge.
static func panel() -> PanelContainer:
	var box: StyleBoxFlat = _flat(PANEL, Vector2(12.0, 8.0))
	box.border_width_left = 4
	box.border_color = RED
	return _container(box)


## A plain block of colour round some text.
static func block(colour: Color, padding: Vector2) -> PanelContainer:
	return _container(_flat(colour, padding))


## The menu's card, with a red top edge.
static func card() -> PanelContainer:
	var box: StyleBoxFlat = _flat(CARD, Vector2(24.0, 18.0))
	box.border_width_top = 6
	box.border_color = RED
	return _container(box)


## Give a button or a drop-down list the menu's look.
static func dress_button(button: Button, colour: Color) -> void:
	button.add_theme_stylebox_override("normal", _flat(colour, Vector2(12.0, 8.0)))
	button.add_theme_stylebox_override(
			"hover", _flat(colour.lightened(0.12), Vector2(12.0, 8.0))
	)
	button.add_theme_stylebox_override(
			"pressed", _flat(colour.darkened(0.15), Vector2(12.0, 8.0))
	)
	button.add_theme_stylebox_override(
			"disabled", _flat(Color(0.27, 0.27, 0.27), Vector2(12.0, 8.0))
	)
	var focus: StyleBoxFlat = _flat(Color.TRANSPARENT, Vector2.ZERO)
	focus.set_border_width_all(3)
	focus.border_color = Color.WHITE
	button.add_theme_stylebox_override("focus", focus)


## A flat box with some room inside.
static func _flat(colour: Color, padding: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box


## A container drawn with a box, which lets the mouse through.
static func _container(box: StyleBoxFlat) -> PanelContainer:
	var container := PanelContainer.new()
	container.add_theme_stylebox_override("panel", box)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return container
