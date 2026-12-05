extends RefCounted

# Plan coordinates in meters: x is distance along the road, y is signed lateral
# distance (negative = left). These are centers for existing roots, not spawns.
const LEFT_BOUNDARY := [Vector2(12, -6.3), Vector2(53, -7.4), Vector2(83, -6.4),
	Vector2(113, -6.6), Vector2(157, -8.2), Vector2(206, -6.3), Vector2(261, -7.6)]
const RIGHT_BOUNDARY := [Vector2(28, 7.6), Vector2(69, 6.3), Vector2(115, 7.4),
	Vector2(185, 6.5), Vector2(223, 7.8), Vector2(254, 6.5)]
const LEFT_WOOD := [Vector2(48, -31), Vector2(105, -29), Vector2(191, -36), Vector2(248, -30)]
const RIGHT_WOOD := [Vector2(73, 37), Vector2(115, 32), Vector2(185, 35), Vector2(241, 39)]

static func _nearest(station_m: float, centers: Array) -> Vector2:
	var best: Vector2 = centers[0]
	for center: Vector2 in centers:
		if absf(station_m - center.x) < absf(station_m - best.x):
			best = center
	return best

static func _on_slice(station_m: float) -> bool:
	return station_m >= 0.0 and station_m <= 270.0

# Apply once per already accepted grass root, after the existing gate/route
# filters. The original offset separates verge tufts from field meadow cover.
static func grass(station_m: float, lateral_m: float) -> Vector2:
	if not _on_slice(station_m):
		return Vector2(station_m, lateral_m)
	var center := _nearest(station_m, LEFT_BOUNDARY if lateral_m < 0.0 else RIGHT_BOUNDARY)
	var station := lerpf(center.x, station_m, 0.48)
	var depth := absf(lateral_m)
	var drift := 0.34 * sin(station_m * 0.37 + depth)
	if depth < 8.5:
		depth = absf(center.y) + 0.38 * (depth - 5.4) + drift
	else:
		depth = absf(center.y) + 6.0 + 0.52 * (depth - 8.5) + drift
	return Vector2(station, signf(lateral_m) * depth)

# Set the hazel back from the grass. On the left the shrub line sits behind
# the proposed 75–120 m stone wall, leaving its roadside face visible.
static func shrub(station_m: float, lateral_m: float) -> Vector2:
	if not _on_slice(station_m):
		return Vector2(station_m, lateral_m)
	var center := _nearest(station_m, LEFT_BOUNDARY if lateral_m < 0.0 else RIGHT_BOUNDARY)
	var depth := absf(center.y) + 7.0 + 0.38 * absf(lateral_m)
	return Vector2(lerpf(center.x, station_m, 0.54), signf(lateral_m) * depth)

# Midground trees keep more of their original spacing than grass clumps.
static func woodland(station_m: float, lateral_m: float) -> Vector2:
	if not _on_slice(station_m):
		return Vector2(station_m, lateral_m)
	var center := _nearest(station_m, LEFT_WOOD if lateral_m < 0.0 else RIGHT_WOOD)
	return Vector2(lerpf(center.x, station_m, 0.54), lerpf(center.y, lateral_m, 0.35))
