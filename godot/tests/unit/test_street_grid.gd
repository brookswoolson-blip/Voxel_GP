extends GutTest
## Checks how real places are found on the straightened streets.

const PLACES = "res://data/scenery/dsm_places.json"
## A block 100 m square in the layout and about 111 m square in town.
const BLOCK: Dictionary = {
	"x": [0, 100],
	"y": [0, 100],
	"corners": [[[0.0, 0.0], [0.0, 0.001]], [[0.001, 0.0], [0.001, 0.001]]],
}


func test_corners_are_where_the_layout_has_them() -> void:
	var data: Dictionary = JsonFile.read(PLACES)["street_grid"]
	var grid := StreetGrid.new(data)
	for row: int in [3, 5, 7, 11]:
		for column: int in [1, 5, 9]:
			var corner: Array = data["corners"][row][column]
			var expected := Vector2(data["x"][column], data["y"][row])
			var found: Vector2 = grid.locate(corner[0], corner[1])
			assert_almost_eq(found, expected, Vector2.ONE * 1.5)


func test_true_distance_to_the_nearest_street() -> void:
	var grid := StreetGrid.new(BLOCK)
	var near_start: Vector2 = grid.locate(0.0002, 0.0001)
	assert_almost_eq(near_start, Vector2(11.13, 22.26), Vector2.ONE * 0.05)
	var near_end: Vector2 = grid.locate(0.0009, 0.0008)
	assert_almost_eq(near_end, Vector2(77.74, 88.87), Vector2.ONE * 0.05)


func test_the_missing_metres_are_in_the_middle() -> void:
	assert_almost_eq(StreetGrid.keep_distance(0.1, 110.0, 100.0), 11.0, 0.001)
	assert_almost_eq(StreetGrid.keep_distance(0.9, 110.0, 100.0), 89.0, 0.001)
	assert_almost_eq(StreetGrid.keep_distance(0.49, 110.0, 100.0), 50.0, 0.001)
	assert_almost_eq(StreetGrid.keep_distance(0.51, 110.0, 100.0), 50.0, 0.001)


func test_places_outside_are_unknown() -> void:
	assert_eq(StreetGrid.new(BLOCK).locate(0.5, 0.5), Vector2.INF)


func test_performance_of_locating() -> void:
	var grid := StreetGrid.new(JsonFile.read(PLACES)["street_grid"])
	var work: Callable = func() -> void:
		for turn: int in 100:
			grid.locate(41.590087, -93.627777)
	assert_lt(Fixtures.time_ms(work), 150.0, "a hundred places")
