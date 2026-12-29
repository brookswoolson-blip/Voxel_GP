class_name DriverGuide
extends RefCounted
## What every CPU driver knows about the circuit: the racing line and how fast it can be driven.

var path: TrackPath
var handling: HandlingModel
var line: PackedFloat32Array
var speeds: PackedFloat32Array


## Works out the line and the speeds for one way of handling.
func _init(track_path: TrackPath, handling_model: HandlingModel) -> void:
	path = track_path
	handling = handling_model
	if handling.is_tyre_model:
		line = RacingLine.least_curvature(path)
	else:
		line = RacingLine.from_bends(path)
	speeds = SpeedProfile.build(path, line, handling)


## The lowest speed limit over the next few centreline points.
func slowest_ahead(index: int, steps: int) -> float:
	var slowest: float = INF
	for step: int in steps:
		slowest = minf(slowest, speeds[(index + step) % path.count])
	return slowest
