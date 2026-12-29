class_name Drivetrain
extends RefCounted
## Engine, gearbox and fuel. Engine speed follows from road speed through the gear in use; the
## drive force is the engine's torque at that speed through the gears, less drivetrain losses.

const RPM_PER_RADIAN = 30.0 / PI
## Fuel burnt per joule at the crank: 0.30 kg per kWh.
const FUEL_PER_JOULE = 0.30 / 3.6e6
## A car never runs dry: it stops using fuel at this share of a full tank.
const FUEL_RESERVE = 0.04
const BATTERY_EFFICIENCY = 0.9
## Engine speed past the redline that starts to hurt it, and the health at which it lets go.
const OVER_REV = 1.03
const BLOWN_HEALTH = 0.6


## Engine or motor speed at a road speed in a gear, in rpm.
static func rpm_at(car: CarState, speed: float, gear: int) -> float:
	var ratio: float = car.spec.ratios[gear] * car.spec.final_drive
	return absf(speed) / car.tyre_radius * ratio * RPM_PER_RADIAN


## Torque at the crank in N·m: about two thirds of the peak at idle, never more than the rated
## power allows, fading past the power peak, and cut just short of the redline.
static func engine_torque(car: CarState, rpm: float) -> float:
	var spec: CarSpec = car.spec
	var shortfall: float = 1.0 - minf(1.0, rpm / spec.torque_peak_rpm)
	var power: float = car.wheel_power / CarSpec.DRIVE_EFFICIENCY
	if rpm > spec.power_peak_rpm:
		var past: float = (rpm - spec.power_peak_rpm) / spec.power_peak_rpm
		power *= 1.0 - past * past
	var torque: float = car.peak_torque * (1.0 - 0.35 * shortfall * shortfall)
	torque = minf(torque, power * RPM_PER_RADIAN / maxf(rpm, 1.0))
	return torque * clampf((spec.redline - rpm) / (spec.redline * 0.005), 0.0, 1.0)


## Pull at the driven wheels at full throttle in a gear. From rest in first gear the clutch slips
## with the engine held near its torque peak.
static func gear_force(car: CarState, speed: float, gear: int) -> float:
	var spec: CarSpec = car.spec
	var rpm: float = rpm_at(car, speed, gear)
	if gear == 0:
		rpm = maxf(rpm, minf(spec.torque_peak_rpm, 0.65 * spec.redline))
	var ratio: float = spec.ratios[gear] * spec.final_drive
	return engine_torque(car, rpm) * ratio / car.tyre_radius * CarSpec.DRIVE_EFFICIENCY


## Force at the driven wheels for a throttle position at a speed.
static func drive_force(car: CarState, speed: float, throttle: float) -> float:
	if throttle <= 0.0 or (car.spec.is_limited and speed >= car.top_speed):
		return 0.0
	if car.spec.is_electric:
		return _motor_force(car, speed, throttle)
	if car.shift_left > 0.0:
		return 0.0
	var launch: float = clampf(1.0 - speed / car.top_speed, 0.0, 1.0)
	launch = 1.0 + (car.spec.launch_factor - 1.0) * launch
	return throttle * gear_force(car, speed, car.gear) * car.engine_health * launch


## The hard limit on speed, for cars that have one.
static func speed_limit(car: CarState) -> float:
	return car.top_speed if car.spec.is_limited else INF


## Pick the gear, then set the engine speed. An engine driven past its redline by the road is
## hurt, and loses power for the rest of the race.
static func update(car: CarState, throttle: float, delta: float) -> void:
	var spec: CarSpec = car.spec
	var speed: float = absf(car.speed)
	car.shift_left = maxf(0.0, car.shift_left - delta)
	if not spec.is_electric:
		_pick_gear(car, speed, throttle)
	var rpm: float = rpm_at(car, speed, car.gear)
	var over: float = rpm / spec.redline - OVER_REV
	if over > 0.0 and not spec.is_electric:
		car.engine_health = maxf(BLOWN_HEALTH, car.engine_health - delta * over * 0.8)
	if not spec.is_electric and car.gear == 0 and car.speed > -0.1:
		var launch: float = (
				minf(spec.torque_peak_rpm, 0.65 * spec.redline) - spec.idle_rpm
		)
		rpm = maxf(rpm, spec.idle_rpm + launch * throttle)
	car.rpm = maxf(rpm, spec.idle_rpm)


## Use the fuel or charge that a drive force costs over a moment.
static func burn(car: CarState, force: float, speed: float, delta: float) -> void:
	var work: float = maxf(0.0, force * speed) / CarSpec.DRIVE_EFFICIENCY * delta
	if car.spec.is_electric:
		var drained: float = work / BATTERY_EFFICIENCY / car.spec.battery_joules
		car.charge = maxf(0.0, car.charge - drained)
		return
	var reserve: float = car.spec.fuel_capacity * FUEL_RESERVE
	car.fuel = maxf(reserve, car.fuel - work * FUEL_PER_JOULE)


## An electric motor pulls fully from rest, and loses a little power as the battery drains.
static func _motor_force(car: CarState, speed: float, throttle: float) -> float:
	if rpm_at(car, speed, 0) >= car.spec.redline:
		return 0.0
	var power: float = car.wheel_power * (0.94 + 0.06 * car.charge)
	var torque: float = car.peak_torque * car.spec.ratios[0] * 0.92 / car.tyre_radius
	return throttle * minf(torque * car.spec.launch_factor, power / maxf(speed, 0.1))


## Change up at the redline or once the next gear pulls harder; change down only when the lower
## gear lands well under the redline.
static func _pick_gear(car: CarState, speed: float, throttle: float) -> void:
	var top: int = car.spec.ratios.size() - 1
	while car.gear < top and _should_shift_up(car, speed):
		car.gear += 1
		if throttle > 0.0:
			car.shift_left = car.spec.shift_time
	while car.gear > 0 and _should_shift_down(car, speed):
		car.gear -= 1


## Whether the next gear is the better one.
static func _should_shift_up(car: CarState, speed: float) -> bool:
	if rpm_at(car, speed, car.gear) >= car.spec.redline:
		return true
	return (
			gear_force(car, speed, car.gear + 1) > gear_force(car, speed, car.gear) * 1.001
	)


## Whether the gear below is safe and clearly stronger.
static func _should_shift_down(car: CarState, speed: float) -> bool:
	if rpm_at(car, speed, car.gear - 1) > 0.9 * car.spec.redline:
		return false
	return (
			gear_force(car, speed, car.gear - 1) > gear_force(car, speed, car.gear) * 1.03
	)
