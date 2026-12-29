extends GutTest
## Checks when spray, steam, smoke and sparks appear.

enum Part {
	SPRAY,
	STEAM,
	SMOKE,
	SPARKS,
}
var _car: CarState
var _effects: CarEffects


func before_each() -> void:
	_car = Fixtures.car("miata")
	_effects = add_child_autofree(CarEffects.new(_car))


func test_spray_needs_water_and_speed() -> void:
	_car.speed = 40.0
	_effects.follow(0.0)
	assert_false(_is_on(Part.SPRAY))
	_effects.follow(0.6)
	assert_true(_is_on(Part.SPRAY))
	_car.speed = 5.0
	_effects.follow(0.6)
	assert_false(_is_on(Part.SPRAY))


func test_a_smashed_nose_steams() -> void:
	_car.dents.append(CarDent.new(CarDent.Zone.TAIL, 0.0, true))
	assert_false(_effects.has_smashed_nose())
	_car.dents.append(CarDent.new(CarDent.Zone.NOSE, 0.0, true))
	_effects.follow(0.0)
	assert_true(_is_on(Part.STEAM))


func test_broken_cars_smoke() -> void:
	_car.is_broken = true
	_effects.follow(0.0)
	assert_true(_is_on(Part.SMOKE))


func test_sparks_fly_from_the_wall() -> void:
	_car.spark_time = 0.1
	_effects.follow(0.0)
	assert_true(_is_on(Part.SPARKS))


func test_performance_of_following() -> void:
	var work: Callable = func() -> void:
		for _number: int in 150:
			_effects.follow(0.5)
	assert_lt(Fixtures.time_ms(work), 25.0, "ten frames of fifteen cars")


func _is_on(part: Part) -> bool:
	return (_effects.get_child(part) as PuffEmitter).emitting
