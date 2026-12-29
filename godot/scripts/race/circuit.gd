class_name Circuit
extends RefCounted
## A circuit ready to race on: its path, the land around it and its surfaces.

const THEMES_PATH = "res://data/themes.json"

var definition: TrackDefinition
var theme: Dictionary
var path: TrackPath
var ground: GroundGrid
var surface: TrackSurface


## Builds everything the race needs to know about a track.
func _init(track: TrackDefinition) -> void:
	definition = track
	theme = JsonFile.read(THEMES_PATH)[track.theme]
	path = TrackPath.new(track)
	ground = GroundGrid.new(path, theme["hills"])
	surface = TrackSurface.new(path, ground)
