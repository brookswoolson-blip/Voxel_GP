extends GutTest
## Checks what the recorder writes down.

const TICK = 1.0 / 120.0
var _session: RaceSession


func before_each() -> void:
	_session = Fixtures.session("ra", "arcade", 1)


func test_a_line_for_every_other_tick() -> void:
	var lines: PackedStringArray = _lines_after(20)
	assert_eq(lines.size(), 11, "a heading and ten lines")
	assert_eq(lines[0], DriveRecorder.COLUMNS)
	for line: String in lines:
		assert_eq(line.split(",").size(), DriveRecorder.COLUMNS.split(",").size())


func test_it_notes_the_stick_and_the_car() -> void:
	var lines: PackedStringArray = _lines_after(20)
	var cells: PackedStringArray = lines[-1].split(",")
	var names: PackedStringArray = DriveRecorder.COLUMNS.split(",")
	assert_eq(cells[names.find("stick_used")], "0.5")
	assert_almost_eq(float(cells[names.find("speed")]), _session.player.speed, 0.001)
	assert_gt(float(cells[names.find("nearest_car_m")]), 1.0)


func test_a_shove_is_told_from_driving() -> void:
	var car: CarState = Fixtures.car_on("miata", _session.circuit, 200, 0.0, 30.0)
	var before: Vector2 = car.position
	car.position += car.velocity() * TICK
	assert_almost_eq(DriveRecorder.shove(car, before, TICK), 0.0, 0.0001)
	car.position += car.right() * 0.3
	assert_almost_eq(DriveRecorder.shove(car, before, TICK), 0.3, 0.0001)
	assert_eq(DriveRecorder.shove(car, Vector2.INF, TICK), 0.0)


func test_a_folder_that_cannot_be_written_to() -> void:
	var recorder := DriveRecorder.new("/no/such/folder")
	assert_true(recorder.path.begins_with("user://"))
	DirAccess.remove_absolute(recorder.path)


func test_performance_of_recording() -> void:
	var work: Callable = func() -> void: _lines_after(200)
	assert_lt(Fixtures.time_ms(work), 100.0, "two hundred ticks")


## Drive for some ticks while recording, and read the file back.
func _lines_after(ticks: int) -> PackedStringArray:
	var recorder := DriveRecorder.new(OS.get_user_data_dir())
	var input := DriverInput.new(1.0, 0.0, 0.5, true)
	for _tick: int in ticks:
		_session.update(input, TICK)
		recorder.record(_session, input, 0.0, TICK)
	var file_path: String = recorder.path
	recorder = null
	var text: String = FileAccess.get_file_as_string(file_path)
	DirAccess.remove_absolute(file_path)
	return text.strip_edges().split("\n")
