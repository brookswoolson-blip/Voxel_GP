class_name CarEffects
extends Node3D
## What a car throws up: spray on a wet road, steam from a smashed nose, smoke from a dead
## engine, and sparks along a wall.

const LEAST_WETNESS = 0.04
const LEAST_SPRAY_SPEED = 11.0
const FULL_SPRAY_SPEED = 50.0
const WAKE = 0.35

var _car: CarState
var _spray: PuffEmitter
var _steam: PuffEmitter
var _smoke: PuffEmitter
var _sparks: PuffEmitter


## Attaches one emitter for each kind of puff.
func _init(car: CarState) -> void:
	_car = car
	var length: float = car.spec.length
	var width: float = car.spec.half_width
	_spray = PuffEmitter.new(36, 0.6, 0.7, Color(0.83, 0.85, 0.87, 0.26))
	_spray.place(Vector3(0.0, 0.25, length * 0.42), Vector3(width * 0.8, 0.05, 0.1))
	_steam = PuffEmitter.new(14, 1.0, 0.35, Color(0.9, 0.92, 0.94, 0.3))
	_steam.place(
			Vector3(0.0, car.spec.body_height * 0.6, 0.35 - length / 2.0),
			Vector3(width / 2.0, 0.0, 0.1)
	)
	_steam.aim(Vector3.UP, 0.7, 1.2, 0.0)
	_smoke = PuffEmitter.new(60, 3.0, 1.1, Color(0.27, 0.27, 0.28, 0.5))
	var engine := Vector3(0.0, car.spec.body_height * 0.72, -car.spec.engine_at)
	_smoke.place(engine, Vector3(0.4, 0.0, 0.2)).aim(Vector3.UP, 1.1, 2.0, -0.1)
	_sparks = PuffEmitter.new(24, 0.35, 0.07, Color(1.0, 0.75, 0.3, 1.0))
	_sparks.aim(Vector3.UP, 1.5, 4.0, 9.8)
	_sparks.top_level = true
	for emitter: PuffEmitter in [_spray, _steam, _smoke, _sparks]:
		add_child(emitter)


## Turn each stream on or off to suit what the car is doing. The node moves with the car.
func follow(wetness: float) -> void:
	var speed: float = _car.speed
	var back: Vector3 = MathUtils.to_world(_car.forward(), 0.0)
	_spray.emitting = wetness > LEAST_WETNESS and speed > LEAST_SPRAY_SPEED
	if _spray.emitting:
		var share: float = clampf(
				(speed - LEAST_SPRAY_SPEED) / (FULL_SPRAY_SPEED - LEAST_SPRAY_SPEED),
				0.2,
				1.0
		)
		_spray.transparency = 1.0 - share * clampf(wetness / 0.7, 0.2, 1.0)
		_spray.aim(
				_local(back + Vector3.UP * 0.15), speed * WAKE, speed * WAKE + 1.0, -0.4
		)
	_steam.emitting = has_smashed_nose() and not _car.is_broken
	_smoke.emitting = _car.is_broken
	_sparks.emitting = _car.spark_time > 0.0
	if _sparks.emitting:
		_sparks.global_position = MathUtils.to_world(_car.spark_spot, _car.height + 0.5)


## Whether a big hit has cracked the radiator.
func has_smashed_nose() -> bool:
	for dent: CarDent in _car.dents:
		if dent.is_major and dent.zone == CarDent.Zone.NOSE:
			return true
	return false


## A direction in the world as seen from the car.
func _local(way: Vector3) -> Vector3:
	return way.rotated(Vector3.UP, _car.heading)
