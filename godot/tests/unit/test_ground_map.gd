extends GutTest
## Checks what covers the ground.


func test_starts_as_grass() -> void:
	assert_eq(GroundMap.new().kind_at(Vector2(3.0, 4.0)), GroundMap.Kind.GRASS)


func test_filling_and_painting() -> void:
	var map := GroundMap.new()
	map.fill(Rect2(-10.0, -10.0, 20.0, 20.0), GroundMap.Kind.TARMAC)
	map.paint(Vector2(0.5, 0.5), GroundMap.Kind.GRAVEL)
	assert_eq(map.kind_at(Vector2(5.0, 5.0)), GroundMap.Kind.TARMAC)
	assert_eq(map.kind_at(Vector2(0.5, 0.5)), GroundMap.Kind.GRAVEL)
	assert_eq(map.kind_at(Vector2(12.0, 5.0)), GroundMap.Kind.GRASS)
	map.paint(Vector2(5000.0, 0.0), GroundMap.Kind.GRAVEL)
	assert_eq(map.texture().get_size(), Vector2.ONE * GroundMap.SIZE)


func test_gravel_lies_where_cars_find_it() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	var map := GroundMap.new()
	map.lay_trackside(surface)
	var found: int = 0
	for index: int in range(0, surface.path.count, 10):
		for side: float in [-12.0, 12.0]:
			if surface.kind_at(index, side) == TrackSurface.Kind.GRAVEL:
				found += 1
				var kind: GroundMap.Kind = map.kind_at(
						surface.path.point_beside(index, side)
				)
				assert_eq(kind, GroundMap.Kind.GRAVEL)
	assert_gt(found, 20)


func test_performance_of_the_trackside() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	var work: Callable = func() -> void: GroundMap.new().lay_trackside(surface)
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "Road America")
