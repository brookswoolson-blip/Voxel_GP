class_name RaceHud
extends CanvasLayer
## Everything drawn over a race: panels, map, messages, rain and the cockpit's dashboard.

const MARGIN = 14
const MAP_SIZE = Vector2(180.0, 180.0)
## Text is brought up to date this often, in seconds.
const UPDATE_PAUSE = 0.05

var _session: RaceSession
var _title: TitlePanel
var _place := PlacePanel.new()
var _speed: SpeedPanel
var _standings: StandingsPanel
var _map := TrackMap.new()
var _messages: MessageBoard
var _rain := RainOverlay.new()
var _dash: CockpitDash
var _last_lap_seen: int = 0
var _until_update: float = 0.0


## Puts the panels in their corners.
func _init(session: RaceSession, metric: bool) -> void:
	name = "RaceHud"
	_session = session
	_title = TitlePanel.new(session.circuit.path, metric)
	_speed = SpeedPanel.new(metric)
	_standings = StandingsPanel.new(session.cars.size())
	_messages = MessageBoard.new(session.events)
	_dash = CockpitDash.new(session.player, metric)
	_map.custom_minimum_size = MAP_SIZE
	_map.show_path(session.circuit.path)
	_map.show_cars(session.cars)
	add_child(_rain)
	add_child(_dash)
	_put(_title, Control.PRESET_TOP_LEFT)
	_put(_build_right_side(), Control.PRESET_TOP_RIGHT)
	_put(_speed, Control.PRESET_BOTTOM_LEFT)
	_put(_map, Control.PRESET_BOTTOM_RIGHT)
	add_child(_messages)


## Show the race as it stands. best_lap is the record on this track, or -1.
func follow(best_lap: float, is_cockpit: bool, delta: float) -> void:
	var player: CarState = _session.player
	_rain.fall(_session.weather.rain / Weather.STEADY_RAIN, player.speed, delta)
	_dash.visible = is_cockpit
	if is_cockpit:
		_dash.queue_redraw()
	_messages.update(_session.timer.is_wrong_way() and not _session.is_finished, delta)
	if _session.timer.lap != _last_lap_seen:
		_last_lap_seen = _session.timer.lap
		_standings.pop_up()
	_map.queue_redraw()
	_until_update -= delta
	if _until_update > 0.0:
		return
	_until_update = UPDATE_PAUSE
	var order: Array[CarState] = _session.standings()
	_standings.update(order, UPDATE_PAUSE)
	_place.show_race(_session, order.find(player) + 1, best_lap)
	_speed.show_car(player)
	_title.show_place(player.index)


## Place and times above the standings.
func _build_right_side() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_place.size_flags_horizontal = Control.SIZE_SHRINK_END
	_standings.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_place)
	column.add_child(_standings)
	return column


## Put a panel in a corner of the screen.
func _put(panel: Control, corner: Control.LayoutPreset) -> void:
	add_child(panel)
	panel.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	var is_right: bool = (
			corner in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]
	)
	var is_low: bool = (
			corner in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
	)
	panel.grow_horizontal = (
			Control.GROW_DIRECTION_BEGIN if is_right else Control.GROW_DIRECTION_END
	)
	panel.grow_vertical = (
			Control.GROW_DIRECTION_BEGIN if is_low else Control.GROW_DIRECTION_END
	)
