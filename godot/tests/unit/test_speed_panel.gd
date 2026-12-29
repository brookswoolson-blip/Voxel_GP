extends GutTest
## Checks speed, gear and units.


func test_gear_names() -> void:
	var car: CarState = Fixtures.car("miata")
	assert_eq(SpeedPanel.gear_name(car), "1")
	car.gear = 3
	assert_eq(SpeedPanel.gear_name(car), "4")
	car.speed = -2.0
	assert_eq(SpeedPanel.gear_name(car), "R")


func test_both_units() -> void:
	var car: CarState = Fixtures.car("miata")
	car.speed = 44.704
	assert_true(_texts(false, car).has("100"))
	assert_true(_texts(true, car).has("161"))
	assert_true(_texts(false, car)[1].begins_with("MPH · max "))


func test_performance_of_updates() -> void:
	var panel: SpeedPanel = add_child_autofree(SpeedPanel.new(false))
	var car: CarState = Fixtures.car("miata")
	var work: Callable = func() -> void:
		for _number: int in 100:
			panel.show_car(car)
	assert_lt(Fixtures.time_ms(work), 10.0, "five seconds of updates")


func _texts(metric: bool, car: CarState) -> Array[String]:
	var panel: SpeedPanel = add_child_autofree(SpeedPanel.new(metric))
	panel.show_car(car)
	var texts: Array[String] = []
	for label: Label in panel.find_children("*", "Label", true, false):
		texts.append(label.text)
	return texts
