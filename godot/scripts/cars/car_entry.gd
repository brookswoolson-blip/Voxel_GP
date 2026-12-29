class_name CarEntry
extends RefCounted
## A car in one of its paints, as entered in a race.

var spec: CarSpec
var paint: int


## Enters a car in the paint with this number.
func _init(car: CarSpec, paint_index: int) -> void:
	spec = car
	paint = paint_index


## The model and paint together.
func full_name() -> String:
	return spec.full_name(paint)


## The body colour.
func colour() -> Color:
	return spec.paint_colours[paint]
