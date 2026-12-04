extends Control
## Navigation overlay in UI space. The path is sampled from the road's actual Curve3D.

const MAP_SIZE := Vector2i(174, 106)
const PIXELS_PER_METRE := 0.72
const PLAYER_MARK := Vector2(87, 68)

var viewport := SubViewport.new()
var painter := MapCanvas.new()
var last_station := -1000.0
var last_lateral := 0.0
var last_steer := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.size = MAP_SIZE
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.add_child(painter)
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mask := ShaderMaterial.new()
	mask.shader = preload("res://scenes/driving/minimap_feather.gdshader")
	picture.material = mask
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func initialize(curve: Curve3D, length: float, gate: Vector3) -> void:
	painter.route = curve
	painter.route_length = length
	painter.farm_gate = gate
	var picture := get_child(1) as TextureRect
	picture.texture = viewport.get_texture()

func set_pose(station: float, lateral: float, steer: float, position: Vector3, forward: Vector3, force := false) -> void:
	# Scroll smoothly in motion but avoid viewport redraws while parked.
	var just_arrived := station >= painter.route_length and last_station < painter.route_length
	if not force and not just_arrived and absf(station - last_station) < 0.65 and absf(lateral - last_lateral) < 0.21 and absf(steer - last_steer) < 0.045:
		return
	last_station = station
	last_lateral = lateral
	last_steer = steer
	painter.station = station
	painter.steer = steer
	painter.eye = position
	painter.forward = Vector3(forward.x, 0.0, forward.z).normalized()
	painter.right = painter.forward.cross(Vector3.UP)
	painter.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

class MapCanvas extends Node2D:
	var route: Curve3D
	var route_length := 0.0
	var farm_gate := Vector3.ZERO
	var station := 0.0
	var steer := 0.0
	var eye := Vector3.ZERO
	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT

	func map_point(point: Vector3) -> Vector2:
		var delta := point - eye
		return PLAYER_MARK + Vector2(delta.dot(right), -delta.dot(forward)) * PIXELS_PER_METRE

	func road_path(from: float, to: float) -> PackedVector2Array:
		var result := PackedVector2Array()
		if to <= from:
			return result
		var count := maxi(1, ceili((to - from) / 2.8))
		for i in range(count + 1):
			var sample := lerpf(from, to, float(i) / float(count))
			result.append(map_point(route.sample_baked(sample)))
		return result

	func _draw() -> void:
		if route == null:
			return
		var bounds := Rect2(Vector2.ZERO, Vector2(MAP_SIZE))
		draw_rect(bounds, Color(0.078, 0.098, 0.108, 0.76))
		var local_road := road_path(maxf(0.0, station - 62.0), minf(route_length, station + 128.0))
		if local_road.size() >= 2:
			draw_polyline(local_road, Color(0.25, 0.34, 0.29, 0.45), 36.0, true)
			draw_polyline(local_road, Color(0.66, 0.70, 0.68, 0.9), 7.0, true)
			draw_polyline(local_road, Color(0.51, 0.54, 0.55, 0.94), 5.1, true)
		var ahead := road_path(station, minf(route_length, station + 128.0))
		if ahead.size() >= 2:
			draw_polyline(ahead, Color("#ccabff"), 3.6, true)
			draw_polyline(ahead, Color("#ab73ef"), 2.4, true)
		var gate := map_point(farm_gate)
		if bounds.grow(-12).has_point(gate):
			# Real farm opening only; not an invented second road.
			draw_circle(gate, 2.8, Color("#172523"), true, -1.0, true)
			draw_circle(gate, 1.7, Color("#b4ccb7"), true, -1.0, true)
		var finish := map_point(route.sample_baked(route_length))
		if bounds.grow(-11).has_point(finish):
			draw_colored_polygon(PackedVector2Array([finish + Vector2(0, -5), finish + Vector2(5, 0),
													 finish + Vector2(0, 5), finish + Vector2(-5, 0)]), Color("#d0adff"))
			draw_circle(finish, 2.0, Color("#392755"), true, -1.0, true)
		var arrow := PackedVector2Array([Vector2(0, -8), Vector2(5.7, 5.8), Vector2(0, 3.6), Vector2(-5.7, 5.8)])
		var white := PackedVector2Array()
		var outline := PackedVector2Array()
		for v: Vector2 in arrow:
			white.append(PLAYER_MARK + v.rotated(steer))
			outline.append(PLAYER_MARK + (v * 1.22).rotated(steer))
		draw_colored_polygon(outline, Color("#101725"))
		draw_colored_polygon(white, Color("#f6f3ff"))
		var caption := "%d m" % maxi(0, ceili(route_length - station))
		var font := ThemeDB.fallback_font
		var text_pos := Vector2(16, 91)
		draw_string_outline(font, text_pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color("#162026"))
		draw_string(font, text_pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#eef1f2"))
