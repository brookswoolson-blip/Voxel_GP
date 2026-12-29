class_name RaceSession
extends RefCounted
## One race from the grid to the flag: moves every car, keeps the order, and says when it's over.

signal finished

const COUNTDOWN = 3.999
const GRID_FROM_LINE = 30
const GRID_GAP = 10
const GRID_SIDE = 2.8
## Opponents get this much faster per step of difficulty.
const BOOST_PER_DIFFICULTY = 0.07

var circuit: Circuit
var events := RaceEvents.new()
var weather := Weather.new()
var cars: Array[CarState] = []
var player: CarState
var timer: LapTimer
var laps: int
var countdown: float = COUNTDOWN
var is_racing: bool = false
var is_finished: bool = false
var race_time: float = 0.0
var handling: HandlingModel

var _guide: DriverGuide
var _motion: CarMotion
var _collisions: CarCollisions
var _driver: CpuDriver
var _breakdown: Breakdown
var _engine_loss_told: int = 0


## Prepares a race; line_up puts the cars on the grid.
func _init(race_circuit: Circuit, driver_guide: DriverGuide, lap_count: int) -> void:
	circuit = race_circuit
	handling = driver_guide.handling
	laps = lap_count
	_guide = driver_guide
	timer = LapTimer.new(circuit.path.count)
	var walls := WallContact.new(circuit.surface, events)
	_motion = CarMotion.new(circuit.surface, walls, handling)
	_collisions = CarCollisions.new(walls, events)
	_driver = CpuDriver.new(circuit.surface, _guide)
	_breakdown = Breakdown.new(circuit.surface)
	weather.changed_noticeably.connect(events.post_note)


## Put the player and the opponents on the grid, the player in the middle of the field.
func line_up(mine: CarEntry, opponents: Array[CarEntry], difficulty: int) -> void:
	player = CarState.new(mine, true)
	cars = []
	for rival: CarEntry in opponents:
		cars.append(CarState.new(rival, false, 1.0 + BOOST_PER_DIFFICULTY * difficulty))
	cars.insert(ceili(opponents.size() / 2.0), player)
	for slot: int in cars.size():
		_prepare(cars[slot])
		_place_on_grid(cars[slot], slot)


## One tick of the race with the player's input.
func update(input: DriverInput, delta: float) -> void:
	_count_down(delta)
	if is_racing:
		var leader: float = 0.0
		for car: CarState in cars:
			leader = maxf(leader, car.progress)
		weather.update(delta, clampf(leader / (circuit.path.count * laps), 0.0, 1.0))
	Slipstream.update(cars, circuit.path, delta)
	for car: CarState in cars:
		_step_car(car, input, delta)
	_collisions.update(cars, delta)
	_follow_player(delta)


## The cars in race order; broken-down cars come last.
func standings() -> Array[CarState]:
	var order: Array[CarState] = cars.duplicate()
	order.sort_custom(
			func(a: CarState, b: CarState) -> bool:
				if a.is_broken != b.is_broken:
					return b.is_broken
				return a.progress > b.progress
	)
	return order


## The player's place, counting from 1.
func player_place() -> int:
	return standings().find(player) + 1


## Set a car's grip and its driver's form on the day: anything down to 4% under its model's best.
## Most drivers race clean; now and then one is pushy.
func _prepare(car: CarState) -> void:
	car.dry_grip = car.lateral_grip / SpeedProfile.AVERAGE_GRIP
	if not handling.is_tyre_model:
		# Slower cars get a little more grip to keep up with the fast ones.
		var top_mph: float = car.spec.top_speed / Units.MPS_PER_MPH
		car.dry_grip *= 1.0 + 0.06 * clampf((220.0 - top_mph) / 72.0, 0.0, 1.0)
	car.set_wet_grip(weather.grip())
	car.driver_skill = car.spec.skill
	if not car.is_player:
		car.driver_skill -= randf() * 0.04
		car.aggression = randf() ** 2
	_breakdown.plan(car, laps)


## Stand a car in its grid slot, two by two behind the line.
func _place_on_grid(car: CarState, slot: int) -> void:
	var path: TrackPath = circuit.path
	var index: int = path.count - GRID_FROM_LINE - slot * GRID_GAP
	var side: float = -GRID_SIDE if slot % 2 == 0 else GRID_SIDE
	car.stand_at(path.point_beside(index, side), path.headings[index], index)
	car.height = circuit.surface.height_at(car.position, index)
	car.target_side = side
	car.progress = index - path.count
	car.check_progress = car.progress


## Count down to the start.
func _count_down(delta: float) -> void:
	if countdown <= 0.0:
		return
	var before: int = ceili(countdown)
	countdown -= delta
	if countdown <= 0.0:
		is_racing = true
		events.flash_message("GO!")
	elif ceili(countdown) != before:
		events.flash_message(str(ceili(countdown)))


## Drive and move one car.
func _step_car(car: CarState, input: DriverInput, delta: float) -> void:
	if car.is_parked:
		return
	car.set_wet_grip(weather.grip())
	if is_racing and not car.is_broken and car.progress >= car.breakdown_at:
		_break_down(car, "mechanical failure")
	var is_cpu: bool = not car.is_player or is_finished
	_motion.step(car, _input_for(car, input, is_cpu, delta), is_cpu, delta)
	if car.engine_health <= Drivetrain.BLOWN_HEALTH:
		_break_down(car, "engine blown")


## Who drives a car this tick: the player, the computer, or nobody with a broken engine.
func _input_for(
		car: CarState, input: DriverInput, is_cpu: bool, delta: float
) -> DriverInput:
	if not is_racing:
		return DriverInput.held()
	if is_cpu:
		if car.is_broken:
			return _breakdown.drive(car, delta)
		return _driver.drive(car, cars, delta)
	if car.is_broken:
		# A dead engine: the player coasts, steers and brakes to a stop.
		return DriverInput.new(0.0, input.brake, input.steer, input.is_analog)
	return input


## A car retires.
func _break_down(car: CarState, reason: String) -> void:
	if car.is_broken:
		return
	_breakdown.start(car, reason)
	if not car.is_player:
		events.post_note("%s has broken down" % car.entry.full_name())
	elif not is_finished:
		events.flash_message("Retired")
		events.post_note("Out of the race: " + reason)


## Time the player's laps and see whether the race is over.
func _follow_player(delta: float) -> void:
	if is_finished:
		return
	_tell_engine_loss()
	if is_racing:
		race_time += delta
	if timer.update(player, delta) == LapTimer.Crossing.LAP_DONE:
		if timer.lap > laps:
			_finish()
			return
		if timer.lap == laps:
			events.flash_message("Final lap!")
	if player.is_broken:
		player.broken_time += delta
		var has_stopped: bool = absf(player.speed) < 0.5 and player.broken_time > 1.5
		if has_stopped or player.broken_time > Breakdown.PATIENCE:
			_finish()


## Warn the player each time over-revving has cost another 5% of the engine's power.
func _tell_engine_loss() -> void:
	var lost: int = floori((1.0 - player.engine_health) * 20.0)
	if lost > _engine_loss_told and lost < 8:
		_engine_loss_told = lost
		events.post_note("Over-revving: engine down %d%% power" % (lost * 5))


## The race is over for the player.
func _finish() -> void:
	is_finished = true
	finished.emit()
