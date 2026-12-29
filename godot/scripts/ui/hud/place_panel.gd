class_name PlacePanel
extends VBoxContainer
## The top right of the race display: place, lap and lap times.

var _place: Label
var _field: Label
var _lap: Label
var _time: Label
var _records: Label


## Sets up the lines from top to bottom.
func _init() -> void:
	var panel: PanelContainer = UiStyle.panel()
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	_place = UiStyle.label("P1", 36, true)
	_field = UiStyle.label("/ 1", 16, false, UiStyle.MUTED)
	_field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_place)
	top.add_child(_field)
	column.add_child(top)
	_lap = UiStyle.label("", 15)
	_time = UiStyle.label("0:00.000", 28, true)
	_records = UiStyle.label("", 14)
	for line: Label in [_lap, _time, _records]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		column.add_child(line)
	custom_minimum_size.x = 176.0


## Show how the race stands for the player.
func show_race(session: RaceSession, place: int, best_lap: float) -> void:
	var timer: LapTimer = session.timer
	_place.text = "P%d" % place
	_field.text = "/ %d" % session.cars.size()
	_lap.text = "Lap %d / %d" % [mini(timer.lap, session.laps), session.laps]
	_time.text = Units.lap_time(0.0 if session.is_finished else timer.lap_time)
	var last: String = Units.lap_time(timer.last_lap)
	_records.text = "Last %s · Best %s" % [last, Units.lap_time(best_lap)]
