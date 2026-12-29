class_name MapOrigin
extends RefCounted
## Turns latitudes and longitudes into a circuit layout's metres: x east and y north of the place
## the layout is measured from.

const METRES_PER_LATITUDE = 111_133.0
const METRES_PER_LONGITUDE = 111_320.0

var _latitude: float
var _longitude: float
var _east: float


## Takes the "latitude" and "longitude" that the layout is measured from.
func _init(origin: Dictionary) -> void:
	_latitude = origin["latitude"]
	_longitude = origin["longitude"]
	_east = METRES_PER_LONGITUDE * cos(deg_to_rad(_latitude))


## The layout place of a latitude and longitude. The subtraction comes first, in full precision.
func locate(latitude: float, longitude: float) -> Vector2:
	return Vector2(
			(longitude - _longitude) * _east, (latitude - _latitude) * METRES_PER_LATITUDE
	)
