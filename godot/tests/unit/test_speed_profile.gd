extends GutTest
## Checks the CPU drivers' speeds round a lap against the original game's.


func test_arcade_speeds_match_the_original() -> void:
	for track_id: String in ["ra", "sp", "iowa", "spa"]:
		var path: TrackPath = Fixtures.circuit(track_id).path
		assert_lt(_worst(path, "arcade", RacingLine.from_bends(path)), 0.1, track_id)


func test_tyre_model_speeds_match_the_original() -> void:
	var path: TrackPath = Fixtures.circuit("lime").path
	var line: PackedFloat32Array = RacingLine.least_curvature(path)
	assert_lt(_worst(path, "simcade", line), 0.1)
	assert_lt(_worst(path, "sim", line), 0.1)


func test_a_car_can_always_slow_down_in_time() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	var arcade: HandlingModel = HandlingModel.load_model("arcade")
	var speeds: PackedFloat32Array = SpeedProfile.build(
			path, RacingLine.from_bends(path), arcade
	)
	var braking: float = SpeedProfile.ARCADE_BRAKING * arcade.grip
	for index: int in path.count:
		var next: float = speeds[(index + 1) % path.count]
		var needed: float = (speeds[index] ** 2 - next ** 2) / (2.0 * path.spacing)
		assert_true(needed <= braking + 0.01)


func test_performance_of_building_a_profile() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	var line: PackedFloat32Array = RacingLine.from_bends(path)
	var arcade: HandlingModel = HandlingModel.load_model("arcade")
	var work: Callable = func() -> void: SpeedProfile.build(path, line, arcade)
	assert_lt(Fixtures.time_ms(work), 100.0)


func _worst(path: TrackPath, mode: String, line: PackedFloat32Array) -> float:
	var speeds: PackedFloat32Array = SpeedProfile.build(
			path, line, HandlingModel.load_model(mode)
	)
	var expected: Dictionary = Fixtures.original("tracks.json")[path.definition.id]
	var worst: float = 0.0
	for row: int in expected["at"].size():
		var index: int = int(expected["at"][row])
		worst = maxf(worst, absf(speeds[index] - float(expected["speed_" + mode][row])))
	return worst
