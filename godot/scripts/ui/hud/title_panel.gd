class_name TitlePanel
extends VBoxContainer
## The top left of the race display: the circuit, and the corner the player is at.

var _path: TrackPath
var _corner: Label
var _corner_box: PanelContainer


## Writes the circuit's name and facts, which don't change.
func _init(path: TrackPath, metric: bool) -> void:
	_path = path
	var track: TrackDefinition = path.definition
	var panel: PanelContainer = UiStyle.panel()
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	column.add_child(UiStyle.label(track.title, 24, true))
	var facts: String = (
			"%s · %s" % [track.place, Units.shown_length(track.info, metric)]
	)
	column.add_child(UiStyle.label(facts, 14, false, UiStyle.MUTED))
	_corner_box = UiStyle.block(UiStyle.RED, Vector2(10.0, 2.0))
	_corner_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_corner = UiStyle.label("", 17, true)
	_corner_box.add_child(_corner)
	column.add_child(_corner_box)


## Name the stretch of track at a centreline point.
func show_place(index: int) -> void:
	_corner.text = _path.section_title(index)
	_corner_box.visible = not _corner.text.is_empty()
