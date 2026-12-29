extends GutTest
## Checks how adverts are turned.


func test_a_billboard_stands_upright_and_faces_its_way() -> void:
	var foot := Vector3(3.0, 4.0, 5.0)
	var place: AdvertPlace = AdvertPlace.standing(foot, Vector2(0.0, 2.0), 0.1)
	assert_true(place.is_billboard)
	assert_eq(place.transform.origin, foot)
	assert_true(place.transform.basis.is_equal_approx(Basis.IDENTITY))
	assert_eq(place.voxel_size, 0.1)


func test_a_banner_reads_from_left_to_right_whichever_way_the_track_runs() -> void:
	var left := Vector3(-4.0, 1.0, 0.0)
	var right := Vector3(4.0, 2.0, 0.0)
	for ends: Array in [[left, right], [right, left]]:
		var place: AdvertPlace = AdvertPlace.hanging(
				ends[0], ends[1], Vector3.BACK, 0.1
		)
		assert_false(place.is_billboard)
		assert_eq(place.transform.origin, Vector3(0.0, 1.5, 0.0))
		var turned: Basis = place.transform.basis
		assert_almost_eq(turned.x, left.direction_to(right), Vector3.ONE * 0.001)
		assert_almost_eq(turned.z, Vector3.BACK, Vector3.ONE * 0.001)
		assert_gt(turned.y.y, 0.9)
		assert_almost_eq(turned.determinant(), 1.0, 0.001)


func test_performance_of_many_places() -> void:
	var work: Callable = func() -> void:
		for step: int in 1000:
			AdvertPlace.hanging(
					Vector3.ZERO, Vector3(8.0, step, 0.0), Vector3.BACK, 0.1
			)
	assert_lt(Fixtures.time_ms(work), 50.0)
