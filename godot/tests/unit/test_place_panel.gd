extends GutTest
## Checks place, lap and times.


func test_figures_of_a_race() -> void:
	var race: RaceSession = Fixtures.session("lime", "arcade", 3, 5)
	race.timer.lap = 2
	race.timer.lap_time = 12.3456
	race.timer.last_lap = 61.5
	var panel: PlacePanel = add_child_autofree(PlacePanel.new())
	panel.show_race(race, 3, 60.25)
	assert_eq(
			_texts(panel),
			["P3", "/ 4", "Lap 2 / 5", "0:12.346", "Last 1:01.500 · Best 1:00.250"]
	)


func test_performance_of_updates() -> void:
	var race: RaceSession = Fixtures.session("lime", "arcade", 3, 5)
	var panel: PlacePanel = add_child_autofree(PlacePanel.new())
	var work: Callable = func() -> void:
		for _number: int in 100:
			panel.show_race(race, 3, 60.25)
	assert_lt(Fixtures.time_ms(work), 15.0, "five seconds of updates")


func _texts(panel: PlacePanel) -> Array[String]:
	var texts: Array[String] = []
	for label: Label in panel.find_children("*", "Label", true, false):
		texts.append(label.text)
	return texts
