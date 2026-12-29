extends GutTest
## Checks the list of the field.


func test_broken_cars_are_marked() -> void:
	var car: CarState = Fixtures.car("miata")
	assert_eq(StandingsPanel.entry_text(car), car.title)
	car.is_broken = true
	assert_eq(StandingsPanel.entry_text(car), car.title + " · Out")


func test_it_pops_up_for_a_few_seconds() -> void:
	var panel: StandingsPanel = add_child_autofree(StandingsPanel.new(2))
	var order: Array[CarState] = [Fixtures.car("fiero_v8"), Fixtures.car("miata", true)]
	assert_false(panel.visible)
	panel.pop_up()
	panel.update(order, 0.1)
	assert_true(panel.visible)
	var titles: Array[String] = []
	for label: Label in panel.find_children("*", "Label", true, false):
		titles.append(label.text)
	assert_eq(titles, ["1", order[0].title, "2", order[1].title])
	panel.update(order, StandingsPanel.SHOWN_FOR)
	assert_false(panel.visible)


func test_performance_of_a_full_field() -> void:
	var panel: StandingsPanel = add_child_autofree(StandingsPanel.new(15))
	var order: Array[CarState] = []
	for _number: int in 15:
		order.append(Fixtures.car("miata"))
	panel.pop_up()
	var work: Callable = func() -> void: panel.update(order, 0.0)
	assert_lt(Fixtures.time_ms(work), 3.0, "one update")
