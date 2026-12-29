extends GutTest
## Checks the settings of the three ways of handling.


func test_arcade_has_no_tyre_model() -> void:
	var arcade: HandlingModel = HandlingModel.load_model("arcade")
	assert_eq(arcade.title, "Arcade")
	assert_false(arcade.is_tyre_model)
	assert_almost_eq(arcade.grip, 1.15, 0.0001)
	assert_eq(arcade.spin_chance, 0.0, "the car only turns when it is steered")


func test_simulation_helps_less_than_simcade() -> void:
	var simcade: HandlingModel = HandlingModel.load_model("simcade")
	var simulation: HandlingModel = HandlingModel.load_model("sim")
	assert_true(simcade.is_tyre_model and simulation.is_tyre_model)
	assert_true(
			simcade.abs_always and simcade.traction_control and simcade.stability_help
	)
	assert_false(simulation.abs_always or simulation.traction_control)
	assert_true(simulation.tyre_wear)
	assert_gt(simcade.grip, simulation.grip)


func test_performance_of_loading() -> void:
	var work: Callable = func() -> void: HandlingModel.load_model("sim")
	assert_lt(Fixtures.time_ms(work), 10.0, "one model")
