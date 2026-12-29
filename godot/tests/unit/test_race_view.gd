extends GutTest
## Checks that everything in a race is drawn.

var _race: RaceSession
var _view: RaceView


func before_each() -> void:
	_race = Fixtures.session("lime", "arcade", 3, 2, "miata")
	_view = add_child_autofree(RaceView.new(_race, Fixtures.library()))


func test_every_car_is_drawn() -> void:
	var cars: Array[Node] = _view.get_children().filter(
			func(child: Node) -> bool: return child is CarView
	)
	assert_eq(cars.size(), 4)
	_view.settle()
	var view: CarView = cars[1]
	assert_almost_eq(view.position.x, _race.cars[1].position.x, 0.01)


func test_the_cockpit_hides_the_players_car() -> void:
	_view.camera.is_cockpit = true
	_view.follow(0.01)
	for child: Node in _view.get_children():
		if child is CarView:
			var is_shown: bool = (child.get_child(0) as Node3D).visible
			assert_eq(is_shown, not (child as CarView).car.is_player)


func test_performance_of_a_frame() -> void:
	var work: Callable = func() -> void:
		for _number: int in 60:
			_view.follow(0.008)
	assert_lt(Fixtures.time_ms(work) / 60.0, 1.5, "one frame of four cars")
