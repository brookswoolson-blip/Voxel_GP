extends GutTest
## Checks that a circuit is put together for racing.


func test_parts_belong_together() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	assert_eq(circuit.definition.id, "ra")
	assert_eq(circuit.path.definition, circuit.definition)
	assert_eq(circuit.surface.path, circuit.path)
	assert_eq(circuit.surface.ground, circuit.ground)
	assert_false(circuit.theme.is_empty())


func test_every_circuit_has_a_theme() -> void:
	var themes: Dictionary = JsonFile.read(Circuit.THEMES_PATH)
	for track: TrackDefinition in Fixtures.tracks().tracks:
		assert_true(themes.has(track.theme), track.id)


func test_performance_of_building() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("lime")
	var work: Callable = func() -> void: Circuit.new(track)
	assert_lt(Fixtures.time_ms(work, 1), 4000.0, "Lime Rock")
