class_name GroundShape
extends RefCounted
## The lie of the land at circuits that describe it, by a survey or by a simple shape.
## Points are in the layout's own metres: x east, y north.

var _data: Dictionary
var _type: String
var _survey: SurveyGrid


## Takes the description from the track file.
func _init(data: Dictionary) -> void:
	_data = data
	_type = data.get("type", "")
	if _type == "surveyed":
		_survey = SurveyGrid.new(JsonFile.read(data["file"]))


## Whether the circuit describes its own ground.
func is_described() -> bool:
	return not _type.is_empty()


## The height of the ground at a point.
func height_at(point: Vector2) -> float:
	match _type:
		"flat":
			return _data["height"]
		"waves":
			return _waves(point)
		"ramp":
			return _ramp(point)
		"surveyed":
			return _survey.height_at(point)
		"points":
			return _blend_points(point)
	return 0.0


## Gentle rolling ground.
func _waves(point: Vector2) -> float:
	var along_x: Array = _data["x"]
	var along_y: Array = _data["y"]
	return (
			sin(point.x * along_x[0]) * along_x[1] + cos(point.y * along_y[0]) * along_y[1]
	)


## A hill rising towards one corner of the map.
func _ramp(point: Vector2) -> float:
	var x_share: float = clampf(
			inverse_lerp(_data["x_from"], _data["x_to"], point.x), 0.0, 1.0
	)
	var y_share: float = clampf(
			inverse_lerp(_data["y_from"], _data["y_to"], point.y), 0.0, 1.0
	)
	return (
			_data["height"]
			* MathUtils.ease_in_out(x_share)
			* MathUtils.ease_in_out(y_share)
	)


## Known heights blended by how near they are.
func _blend_points(point: Vector2) -> float:
	var total: float = 0.0
	var weights: float = 0.0
	for known: Array in _data["points"]:
		var apart: float = (point.x - known[0]) ** 2 + (point.y - known[1]) ** 2
		var weight: float = 1.0 / (apart + 2500.0)
		total += known[2] * weight
		weights += weight
	return total / weights
