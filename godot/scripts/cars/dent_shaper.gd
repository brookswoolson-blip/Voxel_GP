class_name DentShaper
extends RefCounted
## Bends a car's quads where it has been hit: panels pushed in with a crumpled depth, a buckled
## bonnet after a big hit, paint scraped to primer and bare metal, and smashed lights.

const PRIMER = Color(0.5, 0.5, 0.49, 0.0)
const BARE = Color(0.59, 0.6, 0.61, 0.0)
const SHARD = Color(0.19, 0.07, 0.08, 0.0)
const CRACK = Color(0.36, 0.38, 0.42, 0.0)
const DARK = Color(0.09, 0.09, 0.09, 0.0)
const SCUFF = 0.7
const LEAST_WEIGHT = 0.02
const LEAST_MARK = 0.12

var _half_length: float
var _half_width: float
var _dents: Array[CarDent]
var _noises: Array[FastNoiseLite] = []


## Sorts out which parts of the body the dents have changed.
func _init(spec: CarSpec, dents: Array[CarDent]) -> void:
	_half_length = spec.length / 2.0
	_half_width = spec.half_width
	_dents = dents
	for dent: CarDent in dents:
		var noise := FastNoiseLite.new()
		noise.seed = dent.random_seed
		noise.noise_type = FastNoiseLite.TYPE_VALUE
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		noise.frequency = 1.0
		_noises.append(noise)


## A dented copy of a car's quads.
func shape(whole: CarMeshData) -> CarMeshData:
	var bent: CarMeshData = whole.copy()
	for quad: int in whole.quad_count():
		var first: int = quad * CarMeshData.CORNERS
		var middle: Vector3 = (whole.vertices[first] + whole.vertices[first + 2]) / 2.0
		var mark: float = push_at(middle).w
		for corner: int in range(first, first + CarMeshData.CORNERS):
			var push: Vector4 = push_at(whole.vertices[corner])
			bent.vertices[corner] += Vector3(push.x, push.y, push.z)
		if mark > LEAST_MARK:
			_mark_quad(bent, quad, middle, mark)
	return bent


## How far a point of the body is moved by all dents, and (w) how strongly it is marked, 0 to 2.
func push_at(point: Vector3) -> Vector4:
	var push: Vector4 = Vector4.ZERO
	for number: int in _dents.size():
		var dent: CarDent = _dents[number]
		var depth: float = _depth_inside(dent, point)
		if depth <= 0.0:
			continue
		var along: float = (point.x if dent.is_end() else -point.z) - dent.at
		var spread: float = _spread(dent)
		var tall: float = 0.5 if dent.is_major else 0.35
		var weight: float = minf(1.0, depth) ** 1.2
		weight *= exp(-((along / spread) ** 2) - ((point.y - dent.height) / tall) ** 2)
		if weight >= LEAST_WEIGHT:
			var moved: Vector4 = _push_by(dent, _noises[number], point, along, weight)
			if dent.is_end() and dent.is_major and point.y > 0.45:
				moved = _buckle(moved, depth, along / (spread * 1.3), point.y)
			push += Vector4(moved.x, moved.y, moved.z, 0.0)
			push.w = maxf(push.w, moved.w)
	return push


## How far into the crumple zone behind a dent a point lies, as a share of the zone's depth.
func _depth_inside(dent: CarDent, point: Vector3) -> float:
	var reach: float = 0.45 if dent.is_major else 0.25
	if dent.is_end():
		reach = 0.9 if dent.is_major else 0.4
	match dent.zone:
		CarDent.Zone.NOSE:
			return (-point.z - (_half_length - reach)) / reach
		CarDent.Zone.TAIL:
			return (point.z - (_half_length - reach)) / reach
		CarDent.Zone.LEFT:
			return (-point.x - (_half_width - reach)) / reach
	return (point.x - (_half_width - reach)) / reach


## How wide a dent is.
func _spread(dent: CarDent) -> float:
	if dent.is_end():
		return 0.6 if dent.is_major else 0.35
	return 0.8 if dent.is_major else 0.45


## The push of one dent: inwards, with folds up and down and to the side.
func _push_by(
		dent: CarDent, noise: FastNoiseLite, point: Vector3, along: float, weight: float
) -> Vector4:
	var most: float = 0.17 if dent.is_major else 0.05
	if dent.is_end():
		most = 0.3 if dent.is_major else 0.07
	var uneven: float = 0.78 + 0.22 * noise.get_noise_2d(along * 6.0, point.y * 6.0)
	var depth: float = most * weight * uneven
	var fold: float = (
			depth * 0.3 * noise.get_noise_2d(along * 9.0, point.y * 9.0 + 30.0)
	)
	var twist: float = (
			depth * 0.25 * noise.get_noise_2d(along * 7.0 + 50.0, point.y * 7.0)
	)
	var mark: float = weight * (2.0 if dent.is_major else 1.0)
	match dent.zone:
		CarDent.Zone.NOSE:
			return Vector4(twist, fold, depth, mark)
		CarDent.Zone.TAIL:
			return Vector4(twist, fold, -depth, mark)
		CarDent.Zone.LEFT:
			return Vector4(depth, fold, twist, mark)
	return Vector4(-depth, fold, twist, mark)


## A big hit on an end also folds the bonnet or boot lid up into a ridge partway back.
func _buckle(push: Vector4, depth: float, along: float, height: float) -> Vector4:
	var rise: float = 0.13 * exp(-(((depth - 0.5) / 0.24) ** 2) - along * along)
	rise *= minf(1.0, (height - 0.45) / 0.2)
	push.y += rise
	if rise > 0.03:
		push.w = maxf(push.w, 1.2 * rise / 0.13)
	return push


## Repaint a damaged quad.
func _mark_quad(data: CarMeshData, quad: int, middle: Vector3, mark: float) -> void:
	var part: String = CarMaterials.shared().names[data.materials[quad]]
	var chance: float = (
			0.5
			+ (
					0.5
					* _noises[0].get_noise_2d(middle.z * 11.0 + middle.x * 7.0, middle.y * 11.0)
			)
	)
	var first: int = quad * CarMeshData.CORNERS
	var colour: Color = data.colours[first]
	if part in ["tail", "tailr", "amber"] and mark > 0.5:
		colour = SHARD if chance > 0.35 else DARK
	elif (part == "lamp" and mark > 0.5) or (part == "gl" and mark > 0.9):
		colour = CRACK
	elif CarMaterials.PAINT_SHADES.has(part) and chance < mark * 0.55:
		if mark > 1.1 and chance < mark * 0.3:
			colour = BARE if chance < mark * 0.15 else PRIMER
		else:
			colour = Color(colour * SCUFF, colour.a)
	for corner: int in CarMeshData.CORNERS:
		data.colours[first + corner] = colour
