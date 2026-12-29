extends GutTest
## Checks fields of many boxes.


func test_boxes_are_grouped_by_place() -> void:
	var field := BoxField.new()
	field.add(Vector3(10.0, 1.0, 10.0), Vector3(2.0, 4.0, 2.0), Color.RED)
	field.add(Vector3(20.0, 0.0, 10.0), Vector3.ONE, Color.RED)
	field.add(Vector3(-500.0, 0.0, 10.0), Vector3.ONE, Color.RED)
	assert_eq(field.count(), 3)
	var root: Node3D = autofree(field.build("Field", null, 400.0))
	assert_eq(root.get_child_count(), 2)
	var boxes: MultiMesh = (root.get_child(0) as MultiMeshInstance3D).multimesh
	assert_eq(boxes.instance_count, 2)


func test_boxes_stand_on_their_base() -> void:
	var field := BoxField.new()
	field.add(Vector3(10.0, 1.0, 12.0), Vector3(2.0, 4.0, 3.0), Color(0.25, 0.5, 1.0))
	var root: Node3D = autofree(field.build("Field", null, 400.0))
	var row: PackedFloat32Array = field._batches.values()[0]
	assert_eq([row[3], row[7], row[11]], [10.0, 3.0, 12.0], "the middle of the box")
	assert_eq([row[0], row[5], row[10]], [2.0, 4.0, 3.0], "its size")
	assert_eq([row[12], row[13], row[14]], [0.25, 0.5, 1.0], "its colour")
	assert_eq(root.name, &"Field")


func test_performance_of_adding() -> void:
	var work: Callable = func() -> void:
		var field := BoxField.new()
		for number: int in 5000:
			field.add(Vector3(number, 0.0, 0.0), Vector3.ONE, Color.RED)
	assert_lt(Fixtures.time_ms(work), 120.0, "five thousand boxes")
