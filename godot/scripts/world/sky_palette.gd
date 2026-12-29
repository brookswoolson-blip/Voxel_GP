class_name SkyPalette
extends RefCounted
## The colours of the sky, the haze and the light at any time of day and in any weather, blended
## from a few fixed looks.

const PATH = "res://data/weather.json"
const TIMES: Array[String] = ["dawn", "day", "late"]
const OVERCAST = "overcast"

var _data: Dictionary


## Reads the looks from the weather file.
func _init() -> void:
	_data = JsonFile.read(PATH)


## The sky's colour at a share of the way from overhead (0) to the horizon (1).
func sky(share: float, time_of_day: float, cloud: float) -> Color:
	var clear: Color = _over_time(
			time_of_day,
			func(look: String) -> Color: return _gradient(_data["sky"][look], share)
	)
	return clear.lerp(_gradient(_data["sky"][OVERCAST], share), cloud)


## The colour distant things fade to.
func haze(time_of_day: float, cloud: float) -> Color:
	return _look_colour(time_of_day, cloud, _data["haze"], "")


## The colour of direct light.
func sunlight(time_of_day: float, cloud: float) -> Color:
	return _look_colour(time_of_day, cloud, _data["light"], "colour")


## The colour of the light from the sky.
func ambient(time_of_day: float, cloud: float) -> Color:
	return _look_colour(time_of_day, cloud, _data["light"], "ambient")


## A figure of the light: the sun's "energy" or "height" in degrees, or the "ambient_energy".
func light_figure(figure: String, time_of_day: float, cloud: float) -> float:
	var first: int = clampi(int(time_of_day), 0, TIMES.size() - 2)
	var looks: Dictionary = _data["light"]
	var from: float = looks[TIMES[first]][figure]
	var to: float = looks[TIMES[first + 1]][figure]
	return lerpf(lerpf(from, to, time_of_day - first), looks[OVERCAST][figure], cloud)


## One named colour of every look, blended for the time and the cloud.
func _look_colour(
		time_of_day: float, cloud: float, looks: Dictionary, key: String
) -> Color:
	var pick: Callable = func(look: String) -> Color:
		return JsonFile.to_colour(looks[look] if key.is_empty() else looks[look][key])
	return _over_time(time_of_day, pick).lerp(pick.call(OVERCAST), cloud)


## A colour between those of the two nearest times of day.
func _over_time(time_of_day: float, pick: Callable) -> Color:
	var first: int = clampi(int(time_of_day), 0, TIMES.size() - 2)
	var from: Color = pick.call(TIMES[first])
	return from.lerp(pick.call(TIMES[first + 1]), time_of_day - first)


## A colour from a list of [share, colour] stops.
func _gradient(stops: Array, share: float) -> Color:
	for number: int in range(1, stops.size()):
		if share <= stops[number][0]:
			var from: Array = stops[number - 1]
			var part: float = inverse_lerp(from[0], stops[number][0], share)
			return JsonFile.to_colour(from[1]).lerp(
					JsonFile.to_colour(stops[number][1]), part
			)
	return JsonFile.to_colour(stops[-1][1])
