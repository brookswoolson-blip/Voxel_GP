class_name TrackCatalog
extends RefCounted
## Every circuit in the data folder, in the menu's order: by region, then by name.

const FOLDER = "res://data/tracks"
const REGIONS: Array[String] = ["United States", "Europe", "Rest of the world"]

var tracks: Array[TrackDefinition] = []


## Reads every track file in a folder.
func _init(folder: String = FOLDER) -> void:
	for data: Dictionary in JsonFile.read_folder(folder):
		tracks.append(TrackDefinition.new(data))
	tracks.sort_custom(_comes_first)


## The circuit with this id, or the first one if there is none.
func find(track_id: String) -> TrackDefinition:
	for track: TrackDefinition in tracks:
		if track.id == track_id:
			return track
	return tracks[0]


## The circuit a number of places further down the list, wrapping round.
func neighbour(track: TrackDefinition, steps: int) -> TrackDefinition:
	return tracks[posmod(tracks.find(track) + steps, tracks.size())]


## Menu order of two circuits.
func _comes_first(a: TrackDefinition, b: TrackDefinition) -> bool:
	var region_a: int = REGIONS.find(a.region)
	var region_b: int = REGIONS.find(b.region)
	if region_a != region_b:
		return region_a < region_b
	return a.title.naturalnocasecmp_to(b.title) < 0
