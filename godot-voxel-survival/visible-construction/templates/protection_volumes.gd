class_name ProtectionVolumes
extends RefCounted
## Dig protection for placed buildings: rotated boxes that match the terrain
## flatten exactly. Headless-safe (no nodes), host-side.
##
## A box covers the footprint, the building's height, and a depth below the
## floor. A dig sphere is refused when it touches any box, tested at the dig
## radius plus the edit band, because the terrain edit reaches that far past
## the radius. Rotation uses the inverse of the engine's own Y basis, so the
## convention is exactly Node3D.rotation.y (a hand-written rotation was
## mirrored and protected the wrong ends of a building at 30 degrees).

const EDIT_BAND_M := 1.0

var _boxes := {}   # id -> {centre: Vector3, rot_y: float, half: Vector3}


## centre: footprint centre at floor height. half: half width, half height, half depth.
## below_m: how far under the floor the protection reaches.
func add(id: String, centre: Vector3, rot_y: float, half_w: float, height_m: float, half_d: float, below_m := 1.5) -> void:
	var half := Vector3(half_w, (height_m + below_m) * 0.5, half_d)
	var mid := centre + Vector3(0, (height_m - below_m) * 0.5, 0)
	_boxes[id] = {"centre": mid, "rot_y": rot_y, "half": half}


func remove(id: String) -> void:
	_boxes.erase(id)


## The id of the first protecting box a dig would touch, or "" when it may go ahead.
## Ids are visited in sorted order so host and replays agree on which one refused.
## Non-finite input counts as protected.
func blocking(dig_centre: Vector3, dig_radius_m: float) -> String:
	if not dig_centre.is_finite() or not is_finite(dig_radius_m):
		return "non_finite"
	var reach := dig_radius_m + EDIT_BAND_M
	var ids := _boxes.keys()
	ids.sort()
	for id in ids:
		var b: Dictionary = _boxes[id]
		var local: Vector3 = Basis(Vector3.UP, b.rot_y).inverse() * (dig_centre - b.centre)
		var half: Vector3 = b.half
		var closest := Vector3(clampf(local.x, -half.x, half.x), clampf(local.y, -half.y, half.y), clampf(local.z, -half.z, half.z))
		if local.distance_squared_to(closest) <= reach * reach:
			return id
	return ""
