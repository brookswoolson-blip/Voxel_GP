class_name Weather
extends RefCounted
## Time of day, cloud, rain and water on the track. All are slowly moving values, rolled as a race
## begins and carried on by a plan for how they change during it.

signal changed_noticeably(text: String)

## A steady rain; heavier rain goes up to 1.
const STEADY_RAIN = 0.7
## Grip lost on a track as wet as it gets.
const WET_LOSS = 0.33
const LONG_RACE = 5

## 0 dawn, 1 day, 2 late afternoon, or anything between.
var time_of_day: float = 1.0
var cloud: float = 0.0
var rain: float = 0.0
var wetness: float = 0.0

var _rain_target: float = 0.0
var _next_change: float = 0.0
var _lull_left: float = 0.0
# The plan: shares of the race at which things happen, or INF for never.
var _light_from: float = INF
var _light_to: float = INF
var _first_light: float = 1.0
var _rain_from: float = INF
var _rain_until: float = INF
var _is_clearing: bool = false
var _is_building: bool = false
var _is_over: bool = false


## Roll the weather for a race on a circuit with this chance of rain.
func roll(rain_chance: float, laps: int) -> void:
	var is_rainy: bool = randf() < rain_chance
	time_of_day = 2.0
	if randf() < 0.65:
		time_of_day = 0.0 if randf() < 0.25 else 1.0
	cloud = 1.0 if is_rainy else 0.0
	rain = randf_range(0.45, 0.85) if is_rainy else 0.0
	wetness = rain
	_rain_target = rain
	_next_change = 0.0
	_lull_left = 0.0
	_plan_changes(is_rainy, rain_chance, laps)


## Clear, dry daylight that stays that way.
func set_clear_day() -> void:
	roll(0.0, 1)
	time_of_day = 1.0


## The share of its dry grip a tyre has now.
func grip() -> float:
	return 1.0 - WET_LOSS * wetness


## Move the weather on. race_share is how far through the race the leader is, from 0 to 1.
func update(delta: float, race_share: float) -> void:
	if race_share >= _light_from:
		var share: float = clampf(
				inverse_lerp(_light_from, _light_to, race_share), 0.0, 1.0
		)
		time_of_day = _first_light + MathUtils.ease_in_out(share)
	_follow_plan(delta, race_share)
	if cloud >= 0.99 and not _is_over and not _is_building:
		_vary_rain(delta)
	rain = move_toward(rain, _rain_target, delta / 60.0)
	if rain > wetness:
		wetness += (rain - wetness) * minf(1.0, delta / 30.0)
	else:
		wetness = move_toward(wetness, rain, delta / 240.0)


## Decide what will change: the light in some longer races, the rain in races over five laps.
func _plan_changes(is_rainy: bool, rain_chance: float, laps: int) -> void:
	_light_from = INF
	_rain_from = INF
	_rain_until = INF
	_is_building = false
	_is_over = false
	_is_clearing = false
	var light_chance: float = [0.5, 1.0 / 3.0, 0.0][int(time_of_day)]
	if laps >= LONG_RACE and randf() < light_chance:
		_first_light = time_of_day
		_light_from = randf_range(0.1, 0.4)
		_light_to = minf(0.98, _light_from + randf_range(0.4, 0.7))
	if laps <= LONG_RACE:
		return
	if is_rainy and randf() < 0.15:
		_rain_until = randf_range(0.25, 0.75)
		_is_clearing = randf() < 0.5
	elif not is_rainy and randf() < minf(0.2, rain_chance * 0.5):
		_rain_from = randf_range(0.2, 0.75)


## Carry out the plan's changes to cloud and rain.
func _follow_plan(delta: float, race_share: float) -> void:
	if race_share >= _rain_from:
		_rain_from = INF
		_is_building = true
		changed_noticeably.emit("Clouds are building")
	if _is_building:
		cloud = minf(1.0, cloud + delta / 90.0)
		if cloud >= 1.0:
			_is_building = false
			_rain_target = randf_range(0.4, 0.8)
			changed_noticeably.emit("Rain is starting")
	if race_share >= _rain_until and not _is_over:
		_is_over = true
		_rain_target = 0.0
		var ending: String = " and the sky is clearing" if _is_clearing else ""
		changed_noticeably.emit("The rain has stopped" + ending)
	if _is_over and _is_clearing and rain < 0.02:
		cloud = maxf(0.0, cloud - delta / 150.0)


## Let the rain wander between light and heavy, with a lull now and then.
func _vary_rain(delta: float) -> void:
	_next_change -= delta
	if _lull_left > 0.0:
		_lull_left -= delta
		if _lull_left <= 0.0:
			_rain_target = randf_range(0.35, 0.85)
			changed_noticeably.emit("The rain is back")
		return
	if _next_change > 0.0:
		return
	_next_change = randf_range(20.0, 60.0)
	if randf() < 0.12:
		_lull_left = randf_range(25.0, 75.0)
		_rain_target = 0.0
		changed_noticeably.emit("The rain has eased off for now")
		return
	var drift: float = (_rain_target - 0.6) * 0.5 + randf_range(-0.35, 0.35)
	_rain_target = clampf(0.6 + drift, 0.2, 1.0)
