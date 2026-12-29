class_name HandlingModel
extends RefCounted
## The settings of one way of handling: Arcade, or one of the two that use the tyre model.

const PATH = "res://data/handling.json"

var id: String
var title: String
var is_tyre_model: bool
## Grip multiplier, on top of the car's own.
var grip: float
## How sharply a tyre's grip falls away past its limit.
var slide_shape: float
var weight_transfer: float
## Arcade: how likely turning too hard while braking or off the road spins the car, per second
## and per share of turn asked for beyond the grip. The original game has 0.8.
var spin_chance: float
var abs_always: bool
var traction_control: bool
## How strongly the steering turns itself into a slide, and from what slide angle (radians).
var self_steer: float
var self_steer_from: float
## Share of the player's steering lock taken away at speed.
var speed_steer_cut: float
var stability_help: bool
var tyre_wear: bool
## Tyres grip this much harder along their length than sideways.
var brake_grip: float


## The handling model with this id.
static func load_model(model_id: String) -> HandlingModel:
	return HandlingModel.new(model_id, JsonFile.read(PATH)[model_id])


## Reads one model's settings.
func _init(model_id: String, data: Dictionary) -> void:
	id = model_id
	title = data["title"]
	is_tyre_model = data["tyre_model"]
	grip = data["grip"]
	slide_shape = data.get("slide_shape", 1.0)
	weight_transfer = data.get("weight_transfer", 0.0)
	spin_chance = data.get("spin_chance", 0.0)
	abs_always = data.get("abs", "") == "always"
	traction_control = data.get("traction_control", false)
	self_steer = data.get("self_steer", 0.0)
	self_steer_from = data.get("self_steer_from", 0.0)
	speed_steer_cut = data.get("speed_steer_cut", 0.0)
	stability_help = data.get("stability_help", false)
	tyre_wear = data.get("tyre_wear", false)
	brake_grip = data.get("brake_grip", 1.0)
