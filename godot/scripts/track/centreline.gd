class_name Centreline
extends RefCounted
## The raw middle line of a circuit before heights are smoothed: a closed loop of points about a
## metre apart (x east, y south), with what each layout type knows about them.

var points := PackedVector2Array()
var heights := PackedFloat32Array()
var banks := PackedFloat32Array()
## 1 where the road is on a bridge, or empty where a circuit has none.
var decks := PackedByteArray()
var spacing: float = 1.0
var smoothing: int = 0
var sections: Array[TrackSection] = []


## Add a named stretch, unless it has no name.
func add_section(first: int, last: int, title: String) -> void:
	if not title.is_empty():
		sections.append(TrackSection.new(first, last, title))
