extends GutTest
## Checks that surveyed heights become a road that cars can climb.


func test_gentle_heights_are_only_smoothed() -> void:
	var line: Centreline = _circle(600, 0)
	for index: int in 600:
		line.heights[index] = sin(TAU * index / 600.0) * 5.0
	var heights: PackedFloat32Array = HeightProfile.build(line)
	for index: int in 600:
		assert_almost_eq(heights[index], line.heights[index], 0.0001)


func test_cliffs_become_climbable() -> void:
	var line: Centreline = _circle(600, 2)
	for index: int in range(200, 400):
		line.heights[index] = 12.0
	var heights: PackedFloat32Array = HeightProfile.build(line)
	var steepest: float = 0.0
	for index: int in 600:
		steepest = maxf(steepest, absf(heights[(index + 1) % 600] - heights[index]))
	assert_lt(steepest, HeightProfile.IMPOSSIBLE)
	assert_almost_eq(heights[300] - heights[0], 12.0, 1.5)


func test_performance_with_a_cliff() -> void:
	var line: Centreline = _circle(5000, 12)
	for index: int in range(2000, 3500):
		line.heights[index] = 10.0
	var work: Callable = func() -> void: HeightProfile.build(line)
	assert_lt(Fixtures.time_ms(work, 1), 6000.0, "a five kilometre lap")


func _circle(count: int, smoothing: int) -> Centreline:
	var line := Centreline.new()
	for index: int in count:
		line.points.append(Vector2.from_angle(TAU * index / count) * count / TAU)
	line.heights.resize(count)
	line.smoothing = smoothing
	return line
