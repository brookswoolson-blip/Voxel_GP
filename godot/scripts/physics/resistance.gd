class_name Resistance
extends RefCounted
## Everything that slows a rolling car: the air, its tyres, the engine off throttle, soft ground.

const AIR_DENSITY = 1.2
const ROLLING = 0.013
const GRAVITY = 9.81


## Drag from the air in newtons at a speed.
static func air(car: CarState, speed: float) -> float:
	return 0.5 * AIR_DENSITY * car.spec.drag_area * speed * absf(speed)


## Slowing by the engine when off the throttle, in m/s².
static func engine_braking(car: CarState, speed: float) -> float:
	return 0.25 + 0.6 * minf(1.0, absf(speed) / car.top_speed)


## Slowing by soft ground, in m/s²: gravel bites hard at speed, but a car can crawl out of it.
static func soft_ground(surface: TrackSurface.Kind, speed: float) -> float:
	match surface:
		TrackSurface.Kind.GRAVEL:
			return 1.5 + 0.006 * speed * speed
		TrackSurface.Kind.GRASS:
			return 2.2 + 0.012 * speed * speed
	return 0.0


## How much of a tyre's grip is left on a surface.
static func grip_on(surface: TrackSurface.Kind) -> float:
	match surface:
		TrackSurface.Kind.GRAVEL:
			return 0.55
		TrackSurface.Kind.GRASS:
			return 0.7
	return 1.0
