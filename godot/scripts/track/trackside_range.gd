class_name TracksideRange
extends RefCounted
## A pit lane or a grandstand: which side of the track it is on, and where along the lap.

var side: int
var slope: float

var _start: float
var _end: float
var _is_share: bool


## Reads one stand or pit lane from a track file.
func _init(data: Dictionary) -> void:
	side = int(data["side"])
	slope = data.get("slope", 0.0)
	_is_share = data.has("from_share")
	_start = data["from_share"] if _is_share else data["start"]
	_end = data["to_share"] if _is_share else data["end"]


## Whether centreline point index of a lap of count points lies in the range. Plain ranges run
## from a point before the start line (negative) to one after it.
func covers(index: int, count: int) -> bool:
	if _is_share:
		return index >= _start * count and index < _end * count
	return index >= count + _start or index < _end


## The first centreline point of the range.
func first_index(count: int) -> int:
	return ceili(_start * count) if _is_share else posmod(int(_start), count)


## How many centreline points the range spans.
func point_count(count: int) -> int:
	return int((_end - _start) * count) if _is_share else int(_end - _start)
