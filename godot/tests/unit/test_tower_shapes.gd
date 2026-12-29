extends GutTest
## Checks the shapes of towers.


func test_every_top_in_the_plans_can_be_built() -> void:
	var tops: Dictionary[String, bool] = { "": true }
	for track_id: String in ["dsm", "sp", "i29"]:
		var plan: Dictionary = JsonFile.read("res://data/scenery/%s.json" % track_id)
		for tower: Dictionary in plan.get("towers", []):
			tops[tower.get("top", "")] = true
	for top: String in tops:
		var mesh := MeshBuilder.new()
		TowerShapes.add(mesh, Vector3.ZERO, Vector3(20.0, 80.0, 25.0), Color.GRAY, top)
		var box: AABB = mesh.build(null).get_aabb()
		assert_gte(box.end.y, 70.0, top)
		assert_almost_eq(box.size.x, 20.0, 3.0, top)
		assert_lte(box.position.y, 0.0, top)


func test_performance_of_towers() -> void:
	var work: Callable = func() -> void:
		var mesh := MeshBuilder.new()
		for _number: int in 200:
			TowerShapes.add(
					mesh, Vector3.ZERO, Vector3(20.0, 80.0, 25.0), Color.GRAY, ""
			)
	assert_lt(Fixtures.time_ms(work), 100.0, "two hundred towers")
