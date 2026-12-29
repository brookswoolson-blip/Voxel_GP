extends GutTest
## Checks what is said after a race.

var _race: RaceSession


func before_each() -> void:
	_race = Fixtures.session("lime", "arcade", 2, 3)
	_race.race_time = 200.0
	_race.timer.lap = 4


func test_winning() -> void:
	_race.player.progress = 9999.0
	var result := RaceResult.new(_race, 60.5)
	assert_eq(result.title, "You won!")
	assert_string_contains(result.text, "first of 3 at Lime Rock")
	assert_string_contains(result.text, "race time 3:20.000 · best lap 1:00.500")


func test_losing() -> void:
	_race.player.progress = -9999.0
	var result := RaceResult.new(_race, -1.0)
	assert_eq(result.title, "You lost")
	assert_string_contains(result.text, "Finished P3 of 3")
	assert_false(result.text.contains("best lap"))


func test_retiring() -> void:
	_race.player.is_broken = true
	_race.player.broken_reason = "engine blown"
	_race.timer.lap = 2
	var result := RaceResult.new(_race, -1.0)
	assert_eq(result.title, "Retired")
	assert_string_contains(result.text, "Out on lap 2 of 3 (engine blown)")


func test_performance_of_a_result() -> void:
	var work: Callable = func() -> void: RaceResult.new(_race, 60.5)
	assert_lt(Fixtures.time_ms(work), 3.0, "one result")
