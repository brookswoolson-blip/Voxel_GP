extends GutTest
## Checks that the view swings as far as the stick is pushed and comes back smoothly.

const TICK = 1.0 / 120.0

var _look: CameraLook


func before_each() -> void:
	_look = CameraLook.new()


func test_the_stick_sets_how_far_round_the_view_goes() -> void:
	var angles: Dictionary[Vector2, float] = {
		Vector2.RIGHT: 179.0,
		Vector2.LEFT: -179.0,
		Vector2(0.5, 0.0): 89.5,
		Vector2(-0.25, 0.0): -44.75,
		Vector2.UP: 0.0,
		Vector2.DOWN: 0.0,
	}
	for stick: Vector2 in angles:
		_look.reset()
		_hold(stick, 2.0)
		assert_almost_eq(rad_to_deg(_look.angle), angles[stick], 0.5, str(stick))


func test_it_never_reaches_the_centreline_in_front() -> void:
	for stick: Vector2 in [
		Vector2.RIGHT, Vector2.LEFT, Vector2(1.2, 0.0), Vector2.RIGHT
	]:
		for _tick: int in 240:
			_look.turn(stick, TICK)
			assert_lte(absf(rad_to_deg(_look.angle)), 179.001)


func test_changing_sides_goes_round_the_back_of_the_car() -> void:
	_hold(Vector2.RIGHT, 2.0)
	var before: float = _look.angle
	for _tick: int in 240:
		_look.turn(Vector2.LEFT, TICK)
		assert_lt(absf(_look.angle - before), 0.3, "never across the front")
		assert_lte(_look.angle, before + 0.0001, "always the same way")
		before = _look.angle
	assert_almost_eq(rad_to_deg(_look.angle), -179.0, 0.5)


func test_letting_go_brings_it_back_without_overshoot() -> void:
	_hold(Vector2.RIGHT, 2.0)
	var before: float = _look.angle
	var fastest: float = 0.0
	for _tick: int in 120:
		_look.turn(Vector2.ZERO, TICK)
		assert_between(_look.angle, 0.0, before)
		fastest = maxf(fastest, before - _look.angle)
		before = _look.angle
	assert_almost_eq(_look.angle, 0.0, 0.01, "back within a second")
	assert_lt(rad_to_deg(fastest), 9.0, "no jump")


func test_it_starts_gently() -> void:
	_look.turn(Vector2.RIGHT, TICK)
	assert_between(rad_to_deg(_look.angle), 0.01, 2.0)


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
