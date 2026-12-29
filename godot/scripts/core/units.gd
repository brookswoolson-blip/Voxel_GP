class_name Units
extends RefCounted
## Speeds, lengths and times as text and in the player's units. The game itself works in metres.

const MPS_PER_MPH = 0.44704
const KM_PER_MILE = 1.609344


## A speed in metres per second, in the units shown.
static func shown_speed(metres_per_second: float, metric: bool) -> float:
	var mph: float = metres_per_second / MPS_PER_MPH
	return mph * KM_PER_MILE if metric else mph


## The label that goes with a shown speed.
static func speed_label(metric: bool) -> String:
	return "KPH" if metric else "MPH"


## A track description with its length ("4.048 mi") in the units shown.
static func shown_length(text: String, metric: bool) -> String:
	if not metric:
		return text
	var pattern: RegEx = RegEx.create_from_string("(\\d+(?:\\.(\\d+))?) mi\\b")
	var found: RegExMatch = pattern.search(text)
	if found == null:
		return text
	var kilometres: float = found.get_string(1).to_float() * KM_PER_MILE
	var shown: String = String.num(kilometres, found.get_string(2).length()) + " km"
	return text.substr(0, found.get_start()) + shown + text.substr(found.get_end())


## A lap time as minutes:seconds.thousandths, or a dash for no time (negative).
static func lap_time(seconds: float) -> String:
	if seconds < 0.0:
		return "–"
	var thousandths: int = roundi(seconds * 1000.0)
	return (
			"%d:%02d.%03d"
			% [thousandths / 60000, thousandths / 1000 % 60, thousandths % 1000]
	)
