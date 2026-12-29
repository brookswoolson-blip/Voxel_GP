class_name SpeedPanel
extends VBoxContainer
## The bottom left of the race display: speed, gear and engine speed.

var _metric: bool
var _speed: Label
var _unit: Label
var _gear: Label
var _revs := RevBar.new()


## The gear as shown to the driver.
static func gear_name(car: CarState) -> String:
	return "R" if car.speed < -0.1 else str(car.gear + 1)


## Sets up the numbers and the rev counter.
func _init(metric: bool) -> void:
	_metric = metric
	var panel: PanelContainer = UiStyle.panel()
	add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.alignment = BoxContainer.ALIGNMENT_END
	panel.add_child(columns)
	columns.add_child(_build_speed())
	columns.add_child(_build_engine())


## Show how a car is going.
func show_car(car: CarState) -> void:
	_speed.text = str(roundi(Units.shown_speed(absf(car.speed), _metric)))
	_gear.text = gear_name(car)
	_revs.show_revs(car.rpm, car.spec.redline)
	var fastest: int = roundi(Units.shown_speed(car.spec.top_speed, _metric))
	_unit.text = "%s · max %d" % [Units.speed_label(_metric), fastest]


## The speed in large figures with its unit below.
func _build_speed() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -10)
	_speed = UiStyle.label("0", 60, true)
	_speed.custom_minimum_size.x = 120.0
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_unit = UiStyle.label("", 14, false, UiStyle.MUTED)
	column.add_child(_speed)
	column.add_child(_unit)
	return column


## The gear on red, above the rev bar.
func _build_engine() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	var box: PanelContainer = UiStyle.block(UiStyle.RED, Vector2(10.0, 0.0))
	_gear = UiStyle.label("1", 34, true)
	box.add_child(_gear)
	column.add_child(box)
	column.add_child(_revs)
	return column
