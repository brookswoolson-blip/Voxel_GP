class_name CrashDamage
extends RefCounted
## Decides what a hit between cars does to their bodywork, from the speed they met at.

enum Level {
	NONE,
	MINOR,
	MAJOR,
}

## Closing speeds in km/h: no mark below the first, always major above the last.
const MINOR_FROM = 8.0
const MAJOR_FROM = 16.0
const MAJOR_ABOVE = 22.0
const MOST_DENTS = 8
## Hits closer together than this along the body deepen the dent that is there.
const SAME_SPOT = 0.45


## Mark a car hit at a place on the map. Returns how bad the hit was, even if the car already had
## that dent.
static func add_dent(car: CarState, touch: Vector2, closing_kph: float) -> Level:
	if closing_kph < MINOR_FROM:
		return Level.NONE
	var chance: float = inverse_lerp(MAJOR_FROM, MAJOR_ABOVE, closing_kph)
	var is_major: bool = closing_kph >= MAJOR_FROM and randf() < chance
	var away: Vector2 = touch - car.position
	var along: float = away.dot(car.forward())
	var across: float = away.dot(car.right())
	var is_end: bool = (
			absf(along) / (car.spec.length / 2.0) > absf(across) / car.spec.half_width
	)
	var zone: CarDent.Zone = CarDent.Zone.NOSE if along > 0.0 else CarDent.Zone.TAIL
	if not is_end:
		zone = CarDent.Zone.LEFT if across < 0.0 else CarDent.Zone.RIGHT
	_record(car, zone, across if is_end else along, is_major)
	return Level.MAJOR if is_major else Level.MINOR


## Add the dent, or deepen one in the same place.
static func _record(
		car: CarState, zone: CarDent.Zone, at: float, is_major: bool
) -> void:
	for dent: CarDent in car.dents:
		if dent.zone == zone and absf(dent.at - at) < SAME_SPOT:
			dent.is_major = dent.is_major or is_major
			return
	if car.dents.size() < MOST_DENTS:
		car.dents.append(CarDent.new(zone, at, is_major))
