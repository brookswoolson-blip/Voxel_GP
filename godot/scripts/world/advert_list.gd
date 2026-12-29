class_name AdvertList
extends RefCounted
## The sponsors that advertise at a circuit, in an order of its own.

const DATA_PATH = "res://data/scenery/adverts.json"

## Everything in the adverts file: the pictures, their sizes and how far apart they stand.
var data: Dictionary

var _place: String
var _seed: int


## Reads the adverts for a circuit.
func _init(track: TrackDefinition) -> void:
	data = JsonFile.read(DATA_PATH)
	_place = track.place
	_seed = track.id.hash() % 100000


## The pictures of one kind ("billboards" or "banners"), shuffled. Local businesses only
## advertise near home.
func pictures(kind: String) -> Array[String]:
	var chosen: Array[String] = []
	for picture: String in data[kind]["pictures"]:
		var home: String = data["only_in"].get(picture, "")
		if home.is_empty() or _place.contains(home):
			chosen.append(picture)
	for last: int in range(chosen.size() - 1, 0, -1):
		var other: int = int(MathUtils.hash_cell(_seed, last) * (last + 1))
		var moved: String = chosen[last]
		chosen[last] = chosen[other]
		chosen[other] = moved
	return chosen
