class_name TrackPicker
extends HBoxContainer
## The part of the menu that chooses a circuit: a list, arrows, a map and the facts.

signal track_chosen(track: TrackDefinition)

const MAP_SIZE = Vector2(210.0, 210.0)

var _tracks: TrackCatalog
var _settings: GameSettings
var _shown: TrackDefinition
var _list := OptionButton.new()
var _map := TrackMap.new()
var _count: Label
var _region: Label
var _title: Label
var _place: Label
var _facts: Label
var _best: Label
var _about: Label
## Centrelines of the circuits looked at so far.
var _paths: Dictionary[String, TrackPath] = {}


## Lays out the map beside the list and the facts.
func _init(tracks: TrackCatalog, settings: GameSettings) -> void:
	_tracks = tracks
	_settings = settings
	add_theme_constant_override("separation", 18)
	_map.custom_minimum_size = MAP_SIZE
	add_child(_map)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	add_child(column)
	column.add_child(_build_heading())
	column.add_child(_build_selector())
	_region = _add_line(column, 12, UiStyle.PINK)
	_title = UiStyle.label("", 26, true)
	column.add_child(_title)
	_place = _add_line(column, 15, UiStyle.MUTED)
	_facts = _add_line(column, 15, Color.WHITE)
	_best = _add_line(column, 15, UiStyle.PINK)
	_about = _add_line(column, 13, Color(1.0, 1.0, 1.0, 0.6))


## Show a circuit.
func show_track(track: TrackDefinition) -> void:
	_shown = track
	_list.select(_tracks.tracks.find(track))
	_count.text = "%d of %d" % [_tracks.tracks.find(track) + 1, _tracks.tracks.size()]
	_region.text = track.region.to_upper()
	_title.text = track.title
	_place.text = track.full_place()
	var info: String = Units.shown_length(track.info, _settings.metric)
	_facts.text = "%s · %s" % [track.kind(), info]
	var best: float = _settings.best_lap(track.id)
	_best.text = (
			"Best lap %s" % Units.lap_time(best) if best >= 0.0 else "No best lap yet"
	)
	_about.text = track.note
	if not _paths.has(track.id):
		_paths[track.id] = TrackPath.new(track)
	_map.show_path(_paths[track.id])


## Show the circuit again, after a change of units or a new best lap.
func refresh() -> void:
	show_track(_shown)


## Move through the list of circuits.
func step(steps: int) -> void:
	show_track(_tracks.neighbour(_shown, steps))
	track_chosen.emit(_shown)


## Put the keyboard or controller on the list.
func focus_list() -> void:
	_list.grab_focus()


## The word "Track" and which of the circuits this is.
func _build_heading() -> HBoxContainer:
	var row := HBoxContainer.new()
	var word: Label = UiStyle.label("Track", 14, false, UiStyle.MUTED)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(word)
	_count = UiStyle.label("", 14, false, UiStyle.MUTED)
	row.add_child(_count)
	return row


## The list between two arrows.
func _build_selector() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(_build_arrow("<", -1))
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.dress_button(_list, UiStyle.FIELD)
	for track: TrackDefinition in _tracks.tracks:
		_list.add_item(track.title)
	_list.item_selected.connect(_on_item_selected)
	row.add_child(_list)
	row.add_child(_build_arrow(">", 1))
	return row


## A button that moves through the circuits.
func _build_arrow(text: String, steps: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.x = 44.0
	button.focus_mode = Control.FOCUS_NONE
	UiStyle.dress_button(button, UiStyle.EDGE)
	button.pressed.connect(step.bind(steps))
	return button


## An empty line of text to fill in later.
func _add_line(column: VBoxContainer, font_size: int, colour: Color) -> Label:
	var line: Label = UiStyle.label("", font_size, false, colour)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(line)
	return line


## A circuit was picked from the list.
func _on_item_selected(number: int) -> void:
	show_track(_tracks.tracks[number])
	track_chosen.emit(_shown)
