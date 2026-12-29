extends GutTest
## Checks the circuit's name and the corner.


func test_name_facts_and_corner() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	var panel: TitlePanel = add_child_autofree(TitlePanel.new(path, true))
	panel.show_place(0)
	var texts: Array[String] = []
	for label: Label in panel.find_children("*", "Label", true, false):
		texts.append(label.text)
	assert_eq(texts[0], "Road America")
	assert_string_contains(texts[1], "6.515 km")
	assert_eq(texts[2], path.section_title(0))


func test_performance_of_a_lap() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	var panel: TitlePanel = add_child_autofree(TitlePanel.new(path, true))
	var work: Callable = func() -> void:
		for index: int in range(0, path.count, 10):
			panel.show_place(index)
	assert_lt(Fixtures.time_ms(work), 40.0, "a lap of updates")
