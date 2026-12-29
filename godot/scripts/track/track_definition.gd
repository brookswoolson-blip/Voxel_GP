class_name TrackDefinition
extends RefCounted
## One circuit as described by its JSON file: facts for the menu and the shape to build.

var id: String
var title: String
var place: String
var country: String
var region: String
var info: String
var note: String
var theme: String
var half_width: float
var is_street: bool
var is_oval: bool
var board_unit: String
var rain_chance: float
var pit: TracksideRange
var stands: Array[TracksideRange] = []
var ground: Dictionary
var layout: String
var shape: Dictionary


## Reads a track file's contents.
func _init(data: Dictionary) -> void:
	id = data["id"]
	title = data["name"]
	place = data["place"]
	country = data["country"]
	region = data["region"]
	info = data["info"]
	note = data["note"]
	theme = data["theme"]
	half_width = data["half_width"]
	is_street = data["street"]
	is_oval = data["oval"]
	board_unit = data["board_unit"]
	rain_chance = data["rainy_days"] / 365.0
	if data.has("pit"):
		pit = TracksideRange.new(data["pit"])
	for stand: Dictionary in data["stands"]:
		stands.append(TracksideRange.new(stand))
	ground = data.get("ground", {})
	layout = data["layout"]
	shape = data


## What kind of circuit it is, for the menu.
func kind() -> String:
	if is_oval:
		return "Oval"
	return "Street circuit" if is_street else "Road course"


## The place with its country, unless the place already names it.
func full_place() -> String:
	return place if place.ends_with(country) else "%s, %s" % [place, country]


## The side (-1 left, 1 right) of the pit lane at a centreline point, or 0 for none.
func pit_side(index: int, count: int) -> int:
	return pit.side if pit != null and pit.covers(index, count) else 0


## The grandstand beside a centreline point on one side of the track, or null.
func stand_at(index: int, count: int, side: float) -> TracksideRange:
	for stand: TracksideRange in stands:
		if side * stand.side > 0.0 and stand.covers(index, count):
			return stand
	return null
