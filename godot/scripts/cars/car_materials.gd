class_name CarMaterials
extends RefCounted
## What the voxels of a car are made of, by material number, and how the car shader draws each.

const PATH = "res://data/car_materials.json"
const PAINT = 1.0
const LIGHT = 0.5
const SHINY = 0.25
const DULL = 0.0
## Painted parts as shares of the body colour.
const PAINT_SHADES: Dictionary[String, float] = {
	"body": 1.0, "trim": 0.72, "seam": 0.55
}
const LIGHTS: Array[String] = ["tail", "tailr"]
const SHINY_PARTS: Array[String] = ["gl", "lamp", "chrome", "amber"]

static var _shared: CarMaterials

## The edge of a voxel in metres.
var voxel_size: float
var names: Array[String] = [""]


## The one copy everybody uses.
static func shared() -> CarMaterials:
	if _shared == null:
		_shared = CarMaterials.new()
	return _shared


## Reads the materials file.
func _init() -> void:
	var data: Dictionary = JsonFile.read(PATH)
	voxel_size = data["voxel_size"]
	names.append_array(data["names"])


## The colour to store for a material; its alpha tells the shader what it is.
func look(material: int, palette: PackedColorArray) -> Color:
	var part: String = names[material]
	if PAINT_SHADES.has(part):
		var shade: float = PAINT_SHADES[part]
		return Color(shade, shade, shade, PAINT)
	var kind: float = DULL
	if part in LIGHTS:
		kind = LIGHT
	elif part in SHINY_PARTS:
		kind = SHINY
	return Color(palette[material], kind)
