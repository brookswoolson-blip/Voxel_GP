extends GutTest
## Checks reading JSON data files.


func test_reads_a_dictionary() -> void:
	assert_eq(JsonFile.read("res://data/tracks/ra.json")["name"], "Road America")


func test_a_missing_file_is_reported() -> void:
	assert_eq(JsonFile.read("res://data/nothing.json"), {})
	assert_push_error("Can't read")


func test_reads_every_file_of_a_folder() -> void:
	assert_eq(JsonFile.read_folder("res://data/tracks").size(), 16)


func test_colours_from_channels() -> void:
	assert_eq(JsonFile.to_colour([255.0, 0.0, 51.0]), Color(1.0, 0.0, 0.2))


func test_performance_of_a_folder() -> void:
	var work: Callable = func() -> void: JsonFile.read_folder("res://data/cars")
	assert_lt(Fixtures.time_ms(work), 80.0, "every car file")
