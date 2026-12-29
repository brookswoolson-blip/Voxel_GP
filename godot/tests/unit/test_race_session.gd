extends GutTest
## Checks a race from the grid to the flag.

const TICK = 1.0 / 120.0


func test_the_grid() -> void:
	var race := RaceSession.new(
			Fixtures.circuit("lime"), Fixtures.guide("lime", "arcade"), 2
	)
	var entry := CarEntry.new(Fixtures.cars().find("miata"), 0)
	race.line_up(entry, [entry, entry, entry, entry], 1)
	assert_eq(race.cars.size(), 5)
	assert_eq(race.player_place(), 3)
	assert_eq(race.cars[0].index - race.cars[1].index, RaceSession.GRID_GAP)
	assert_gt(race.cars[0].top_speed, race.player.top_speed)


func test_nobody_moves_before_go() -> void:
	var race := RaceSession.new(
			Fixtures.circuit("lime"), Fixtures.guide("lime", "arcade"), 2
	)
	watch_signals(race.events)
	var entry := CarEntry.new(Fixtures.cars().find("miata"), 0)
	race.line_up(entry, [entry], 1)
	for _tick: int in 470:
		race.update(DriverInput.new(1.0), TICK)
	assert_false(race.is_racing)
	assert_almost_eq(race.player.speed, 0.0, 0.05)
	for _tick: int in 240:
		race.update(DriverInput.new(1.0), TICK)
	assert_true(race.is_racing)
	assert_gt(race.player.speed, 5.0)
	assert_signal_emitted_with_parameters(race.events, "message_flashed", ["GO!"])


func test_a_whole_race() -> void:
	seed(3)
	var race: RaceSession = Fixtures.session("iowa", "arcade", 5, 2)
	watch_signals(race)
	var driver := CpuDriver.new(race.circuit.surface, Fixtures.guide("iowa", "arcade"))
	var ticks: int = 0
	while not race.is_finished and ticks < 120 * 150:
		race.update(driver.drive(race.player, race.cars, TICK), TICK)
		ticks += 1
	assert_signal_emit_count(race, "finished", 1)
	assert_eq(race.timer.lap, 3)
	assert_between(race.timer.last_lap, 15.0, 45.0)
	assert_between(race.player_place(), 1, 6)
	assert_almost_eq(race.race_time, ticks * TICK, 0.1)


func test_a_blown_engine_ends_the_race() -> void:
	var race: RaceSession = Fixtures.session("lime", "arcade")
	race.player.engine_health = 0.5
	for _tick: int in 120 * 13:
		race.update(DriverInput.new(1.0), TICK)
	assert_true(race.player.is_broken)
	assert_almost_eq(race.player.speed, 0.0, 3.0)
	assert_true(race.is_finished)


func test_broken_cars_are_last() -> void:
	var race: RaceSession = Fixtures.session("lime", "arcade", 3)
	race.cars[0].progress = 900.0
	race.cars[0].is_broken = true
	assert_eq(race.standings()[-1], race.cars[0])


func test_performance_of_a_full_field() -> void:
	for mode: String in ["arcade", "sim"]:
		var race: RaceSession = Fixtures.session("lime", mode, 14)
		var input := DriverInput.new(1.0)
		var work: Callable = func() -> void:
			for _tick: int in 120:
				race.update(input, TICK)
		var tick: float = Fixtures.time_ms(work) / 120.0
		assert_lt(tick, 6.0, mode + ": one of 120 ticks a second")
