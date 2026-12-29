extends GutTest
## Checks which sponsors advertise where.

const KINDS: Array[String] = ["billboards", "banners"]


func test_every_picture_is_listed_once_and_exists() -> void:
	var listed: Array[String] = []
	var data: Dictionary = _list("ra").data
	for kind: String in KINDS:
		for picture: String in data[kind]["pictures"]:
			assert_false(listed.has(picture), picture)
			listed.append(picture)
	assert_eq(listed.size(), 38)
	var files: int = 0
	for file_name: String in DirAccess.get_files_at(AdvertMesher.FOLDER):
		if file_name.get_extension() == "png":
			files += 1
			assert_has(listed, file_name.get_basename())
	assert_eq(files, listed.size())


func test_iowa_businesses_stay_in_iowa() -> void:
	for home: String in ["dsm", "iowa", "i29"]:
		assert_has(_list(home).pictures("banners"), "beam_and_trowel", home)
	for away: String in ["monza", "ra", "sp"]:
		var pictures: Array[String] = _list(away).pictures("banners")
		assert_does_not_have(pictures, "beam_and_trowel", away)
		assert_does_not_have(pictures, "brasshorn_steakhouse", away)
		assert_eq(pictures.size(), 7)


func test_each_circuit_has_its_own_order_that_stays_the_same() -> void:
	var monza: Array[String] = _list("monza").pictures("billboards")
	assert_eq(monza, _list("monza").pictures("billboards"))
	var spa: Array[String] = _list("spa").pictures("billboards")
	assert_ne(monza, spa)
	monza.sort()
	spa.sort()
	assert_eq(monza, spa, "the same sponsors")


func test_performance_of_choosing() -> void:
	var work: Callable = func() -> void: _list("monza").pictures("billboards")
	assert_lt(Fixtures.time_ms(work), 10.0)


func _list(track_id: String) -> AdvertList:
	return AdvertList.new(Fixtures.tracks().find(track_id))
