class_name CarCatalog
extends RefCounted
## Every car in the data folder, by name, and the choice of opponents for a race.

const FOLDER = "res://data/cars"

var cars: Array[CarSpec] = []


## Reads every car file in a folder.
func _init(folder: String = FOLDER) -> void:
	for data: Dictionary in JsonFile.read_folder(folder):
		cars.append(CarSpec.new(data))
	cars.sort_custom(
			func(a: CarSpec, b: CarSpec) -> bool:
				return a.title.naturalnocasecmp_to(b.title) < 0
	)


## The car with this id, or the first one if there is none.
func find(car_id: String) -> CarSpec:
	for car: CarSpec in cars:
		if car.id == car_id:
			return car
	return cars[0]


## Every car in every paint, except the player's own.
func rivals(mine: CarSpec, my_paint: int) -> Array[CarEntry]:
	var entries: Array[CarEntry] = []
	for car: CarSpec in cars:
		for paint: int in car.paint_names.size():
			if car != mine or paint != my_paint:
				entries.append(CarEntry.new(car, paint))
	return entries


## Opponents picked at random, each at most once. Unless the field is open they come from the
## player's class, filled up with the cars nearest to it in pace if it has too few.
func pick_opponents(
		mine: CarSpec, my_paint: int, number: int, open_class: bool
) -> Array[CarEntry]:
	var pool: Array[CarEntry] = rivals(mine, my_paint)
	if not open_class:
		pool = _class_pool(pool, mine, number)
	pool.shuffle()
	return pool.slice(0, number)


## The entries of the player's class, plus just enough others to fill the grid.
func _class_pool(all: Array[CarEntry], mine: CarSpec, number: int) -> Array[CarEntry]:
	var same: Array[CarEntry] = []
	var others: Array[CarEntry] = []
	for entry: CarEntry in all:
		if entry.spec.car_class == mine.car_class:
			same.append(entry)
		else:
			others.append(entry)
	others.sort_custom(
			func(a: CarEntry, b: CarEntry) -> bool:
				return absf(a.spec.pace - mine.pace) < absf(b.spec.pace - mine.pace)
	)
	return same + others.slice(0, maxi(0, number - same.size()))
