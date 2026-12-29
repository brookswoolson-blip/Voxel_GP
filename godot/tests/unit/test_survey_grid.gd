extends GutTest
## Checks heights read from a survey.

const SMALL = {
	"west": 0.0,
	"south": 100.0,
	"step": 10.0,
	"columns": 2,
	"heights": [50.0, 52.0, 54.0, 60.0]
}


func test_heights_are_true_and_count_from_the_lowest() -> void:
	var grid := SurveyGrid.new(SMALL)
	assert_eq(grid.height_at(Vector2(0.0, 100.0)), 0.0)
	assert_eq(grid.height_at(Vector2(10.0, 100.0)), 2.0)
	assert_eq(grid.height_at(Vector2(0.0, 110.0)), 4.0, "rows go north")
	assert_eq(grid.height_at(Vector2(10.0, 110.0)), 10.0)
	assert_almost_eq(grid.height_at(Vector2(5.0, 105.0)), 4.0, 0.0001, "between them")


func test_land_beyond_the_survey_is_level_with_its_edge() -> void:
	var grid := SurveyGrid.new(SMALL)
	assert_eq(grid.height_at(Vector2(500.0, 500.0)), 10.0)
	assert_eq(grid.height_at(Vector2(-500.0, -500.0)), 0.0)


func test_performance_of_a_whole_map() -> void:
	var data: Dictionary = JsonFile.read("res://data/terrain/dsm.json")
	var work: Callable = func() -> void:
		var grid := SurveyGrid.new(data)
		for number: int in GroundGrid.NODES * GroundGrid.NODES:
			grid.height_at(Vector2(number % 2048, number / 16.0))
	assert_lt(Fixtures.time_ms(work), 60.0)
