extends GutTest
## Checks that the race display follows the race.

var _race: RaceSession
var _hud: RaceHud


func before_each() -> void:
	_race = Fixtures.session("lime", "arcade", 3, 2)
	_hud = add_child_autofree(RaceHud.new(_race, false))


func test_the_dashboard_belongs_to_the_cockpit() -> void:
	var dash: CockpitDash = _hud.find_children("*", "CockpitDash", true, false)[0]
	_hud.follow(-1.0, false, 0.1)
	assert_false(dash.visible)
	_hud.follow(-1.0, true, 0.1)
	assert_true(dash.visible)


func test_a_new_lap_shows_the_standings() -> void:
	var standings: StandingsPanel = (
			_hud.find_children("*", "StandingsPanel", true, false)[0]
	)
	_race.timer.lap = 1
	_hud.follow(-1.0, false, 0.1)
	assert_true(standings.visible)
	for _frame: int in 120:
		_hud.follow(-1.0, false, 0.1)
	assert_false(standings.visible)


func test_performance_of_a_frame() -> void:
	var work: Callable = func() -> void:
		for _frame: int in 60:
			_hud.follow(-1.0, true, 0.016)
	assert_lt(Fixtures.time_ms(work) / 60.0, 1.0, "one frame")
