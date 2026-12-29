extends GutTest
## Checks centrelines built from straights and arcs.


func test_an_oval() -> void:
	var line: Centreline = SegmentLayout.new(_oval()).build()
	var total: float = 0.0
	for index: int in line.points.size():
		var next: Vector2 = line.points[(index + 1) % line.points.size()]
		total += line.points[index].distance_to(next)
	assert_almost_eq(total, 1000.0, 1.5)


func test_heights_and_banks_follow_the_segments() -> void:
	var line: Centreline = SegmentLayout.new(_oval()).build()
	var turn: TrackSection = line.sections[1]
	var middle: int = (turn.first + turn.last) >> 1
	assert_almost_eq(rad_to_deg(line.banks[middle]), 12.0, 0.01)
	assert_almost_eq(line.heights[middle], 2.0, 0.1)
	assert_almost_eq(line.heights[turn.last], 4.0, 0.01)


func test_performance_of_road_america() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("ra")
	var work: Callable = func() -> void: SegmentLayout.new(track.shape).build()
	assert_lt(Fixtures.time_ms(work), 100.0, "six and a half kilometres")


func _oval() -> Dictionary:
	var segments: Array[Dictionary] = []
	for half: int in 2:
		segments.append(
				{
					"type": "straight",
					"length": 200.0,
					"name": "Straight",
					"end_height": 0.0 if half == 0 else 4.0,
					"bank": 0.0
				}
		)
		segments.append(
				{
					"type": "arc",
					"degrees": 180.0,
					"radius": 80.0,
					"name": "Turn",
					"end_height": 4.0 if half == 0 else 0.0,
					"bank": 12.0
				}
		)
	return { "length": 1000.0, "segments": segments }
