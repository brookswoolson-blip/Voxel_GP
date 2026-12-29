extends GutTest
## Checks that the view turns the way the stick points and comes back smoothly.

const TICK = 1.0 / 120.0

var _look: CameraLook


func before_each() -> void:
	_look = CameraLook.new()


func test_the_view_goes_where_the_stick_points() -> void:
	var angles: Dictionary[Vector2, float] = {
		Vector2.UP: 0.0,
		Vector2.RIGHT: PI / 2.0,
		Vector2.LEFT: -PI / 2.0,
		Vector2(1.0, 1.0).normalized(): PI * 0.75,
	}
	for stick: Vector2 in angles:
		_look.reset()
		_hold(stick, 1.5)
		assert_almost_eq(_look.angle, angles[stick], 0.01, str(stick))
	_look.reset()
	_hold(Vector2.DOWN, 1.5)
	assert_almost_eq(absf(_look.angle), PI * 0.97, 0.01, "just short of behind")


func test_letting_go_brings_it_back_without_overshoot() -> void:
	_hold(Vector2.RIGHT, 1.5)
	var before: float = _look.angle
	var fastest: float = 0.0
	for _tick: int in 120:
		_look.turn(Vector2.ZERO, TICK)
		assert_between(_look.angle, 0.0, before)
		fastest = maxf(fastest, before - _look.angle)
		before = _look.angle
	assert_almost_eq(_look.angle, 0.0, 0.01, "back within a second")
	assert_lt(rad_to_deg(fastest), 8.0, "no jump")


func test_it_starts_gently() -> void:
	_look.turn(Vector2.RIGHT, TICK)
	assert_between(rad_to_deg(_look.angle), 0.01, 2.0)


func test_a_light_push_turns_more_slowly() -> void:
	_hold(Vector2.RIGHT * 0.1, 0.2)
	var light: float = _look.angle
	_look.reset()
	_hold(Vector2.RIGHT, 0.2)
	assert_lt(light, _look.angle * 0.5)


func test_it_stops_three_percent_short_of_the_front() -> void:
	for side: float in [-1.0, 1.0]:
		_look.reset()
		_hold(Vector2(side, 0.0), 0.6)
		for _tick: int in 240:
			_look.turn(Vector2(side * 0.05, 1.0).normalized(), TICK)
			assert_lte(absf(_look.angle), PI * 0.97 + 0.0001)
		assert_almost_eq(_look.angle, side * PI * 0.97, 0.01)


func test_a_wavering_stick_keeps_to_its_side() -> void:
	_hold(Vector2(0.2, 1.0).normalized(), 1.5)
	for tick: int in 240:
		var waver: float = 0.2 if tick % 20 < 10 else -0.2
		_look.turn(Vector2(waver, 1.0).normalized(), TICK)
		assert_gt(_look.angle, PI * 0.9)


func test_changing_sides_goes_round_the_back_of_the_car() -> void:
	_hold(Vector2(0.2, 1.0).normalized(), 1.5)
	var before: float = _look.angle
	for _tick: int in 240:
		_look.turn(Vector2.LEFT, TICK)
		assert_lt(absf(_look.angle - before), 0.3, "never across the front")
		before = _look.angle
	assert_almost_eq(_look.angle, -PI / 2.0, 0.01)


func test_the_frame_rate_does_not_matter() -> void:
	_hold(Vector2.RIGHT, 0.25)
	var fine: float = _look.angle
	_look.reset()
	for _tick: int in 5:
		_look.turn(Vector2.RIGHT, 0.05)
	assert_almost_eq(_look.angle, fine, 0.001)


func test_performance_of_turning() -> void:
	assert_lt(
			Fixtures.time_ms(_hold.bind(Vector2.RIGHT, 8.0)), 10.0, "a thousand ticks"
	)


## Hold the stick for some seconds.
func _hold(stick: Vector2, seconds: float) -> void:
	for _tick: int in roundi(seconds / TICK):
		_look.turn(stick, TICK)
