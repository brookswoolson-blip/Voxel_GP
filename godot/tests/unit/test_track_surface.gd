extends GutTest
## Checks what a car finds beside the track.


func test_the_road_is_tarmac() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	assert_eq(surface.kind_at(100, 0.0), TrackSurface.Kind.ASPHALT)
	assert_eq(surface.kind_at(100, -5.9), TrackSurface.Kind.ASPHALT)


func test_kerbs_and_gravel_belong_to_corners() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	var path: TrackPath = surface.path
	var tight: int = 0
	for index: int in path.count:
		if absf(path.curvatures[index]) > absf(path.curvatures[tight]):
			tight = index
	var outside: float = -signf(path.curvatures[tight])
	assert_eq(surface.kind_at(tight, 7.0), TrackSurface.Kind.CURB)
	assert_eq(surface.kind_at(tight, outside * 12.0), TrackSurface.Kind.GRAVEL)
	assert_eq(surface.kind_at(tight, -outside * 12.0), TrackSurface.Kind.GRASS)


func test_walls() -> void:
	var streets: TrackSurface = Fixtures.circuit("dsm").surface
	assert_eq(streets.wall_face(10, 1.0), streets.path.definition.half_width)
	var oval: TrackSurface = Fixtures.circuit("iowa").surface
	assert_eq(oval.wall_face(700, 1.0), 9.0)
	assert_eq(oval.wall_face(700, -1.0), 0.0)
	assert_eq(oval.wall_face(0, -1.0), TrackSurface.PIT_WALL + 3.0)
	assert_eq(oval.wall_thickness(0, -1.0), TrackSurface.PIT_WALL_THICKNESS)


func test_solid_things_stop_cars() -> void:
	var surface: TrackSurface = Fixtures.circuit("dsm").surface
	var path: TrackPath = surface.path
	assert_false(surface.is_solid(path.points[40], 40))
	var wall: float = path.definition.half_width + 0.5
	assert_true(surface.is_solid(path.point_beside(40, wall), 40))
	var normal: Vector2 = surface.wall_normal(path.point_beside(40, wall), 40)
	assert_lt(normal.dot(path.rights[40]), -0.8, "points back to the road")


func test_heights_join_the_road() -> void:
	var surface: TrackSurface = Fixtures.circuit("laguna").surface
	for index: int in range(0, surface.path.count, 50):
		var middle: float = surface.height_at(surface.path.points[index], index)
		assert_almost_eq(middle, surface.path.heights[index], 0.05)


func test_index_and_side_beside_the_track() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	var place: Vector2 = surface.path.point_beside(300, 4.0)
	assert_eq(surface.index_beside(place, 296), 300)
	assert_almost_eq(surface.smooth_side(place, 300), 4.0, 0.1)


func test_the_open_width_ends_at_the_first_wall() -> void:
	var streets: Circuit = Fixtures.circuit("dsm")
	var half: float = streets.path.definition.half_width
	assert_almost_eq(streets.surface.open_width(300, 1.0), half, 0.001)
	assert_almost_eq(streets.surface.open_width(300, -3.0), half, 0.001)
	assert_gt(Fixtures.circuit("ra").surface.open_width(900, 1.0), half)


func test_performance_of_a_tick() -> void:
	var surface: TrackSurface = Fixtures.circuit("ra").surface
	var place: Vector2 = surface.path.point_beside(300, 4.0)
	var work: Callable = func() -> void:
		for _number: int in 1000:
			surface.kind_at(300, 4.0)
			surface.height_at(place, 300)
			surface.is_clear(place, 300, 2.0)
	assert_lt(Fixtures.time_ms(work), 40.0, "a thousand cars")
