class_name AdvertPlace
extends RefCounted
## Where one advert goes: the middle of its lower edge, the way it faces, and its voxels' size.

var transform: Transform3D
var voxel_size: float
## Billboards stand on legs; banners hang on something.
var is_billboard: bool


## A billboard on level ground, facing one way on the map.
static func standing(foot: Vector3, facing: Vector2, voxel: float) -> AdvertPlace:
	var front: Vector3 = MathUtils.to_world(facing.normalized(), 0.0)
	var turned := Basis(Vector3.UP.cross(front), Vector3.UP, front)
	return AdvertPlace.new(Transform3D(turned, foot), voxel, true)


## A banner between two points, facing roughly one way, that slopes like the line it hangs on.
static func hanging(
		from: Vector3, to: Vector3, facing: Vector3, voxel: float
) -> AdvertPlace:
	var along: Vector3 = from.direction_to(to)
	if Vector3.UP.cross(facing).dot(along) < 0.0:
		along = -along
	var front: Vector3 = along.cross(Vector3.UP).normalized()
	var turned := Basis(along, front.cross(along), front)
	return AdvertPlace.new(Transform3D(turned, (from + to) / 2.0), voxel, false)


## Takes everything about the place.
func _init(place: Transform3D, voxel: float, stands: bool) -> void:
	transform = place
	voxel_size = voxel
	is_billboard = stands
