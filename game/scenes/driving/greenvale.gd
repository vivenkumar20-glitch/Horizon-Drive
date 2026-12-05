extends Node3D

const LENGTH := 500.0
const MinimapHud = preload("res://scenes/driving/greenvale_minimap.gd")
const SlicePlanting = preload("res://scenes/driving/greenvale_slice_planting.gd")
const RIGHT_GATE_START := 140.0
const RIGHT_GATE_END := 158.0
const RAIL_SECTIONS_PER_BATCH := 8
const RAIL_OFFSET := 4.65
const RAIL_CENTER_LIMIT := 3.60
const RAIL_SECTION := preload("res://assets/landmarks/guardrail-section.glb")
const RAIL_TERMINAL := preload("res://assets/landmarks/guardrail-end.glb")
const SEDAN := preload("res://assets/vehicles/sedan.glb")
const CARRERA := preload("res://assets/vehicles/carrera4s-drive.glb")
const TREE := preload("res://assets/vegetation/tree/scene.gltf")
const BROADLEAF := preload("res://assets/vegetation/broadleaf.glb")
const ASPHALT := preload("res://assets/textures/asphalt.jpg")
const GRASS := preload("res://assets/textures/grass.jpg")

var road := Curve3D.new()
var distance_m := 0.0
var speed := 0.0
var lateral := 1.7
var steering := 0.0
var wheels: Array[Node3D] = []
var wheel_radius := 0.337
var sedan_baseline := false
var car := Node3D.new()
var rear_detail := preload("res://scenes/driving/sedan_details.gd").new()
var contact_baseline := false
var daylight_baseline := false
var composition_baseline := false
var lighting_baseline := false
const ROOT_TREES := [Vector2(72, 21), Vector2(184, 24)] # station, lateral metres
const EDGE_TUFTS := [Vector2(-2.4, -1.7), Vector2(-1.8, -2.9), Vector2(0.7, -2.8),
		Vector2(2.8, 0.5), Vector2(2.2, 1.7)]
const LATE_TREE_OLD := Vector2(405.0, 22.0)
const LATE_ROOT := Vector2(411.0, 18.9)
const LATE_ROOT_TUFTS := [
	Vector2(-2.9, 0.5), Vector2(-1.1, 1.8), Vector2(1.6, 0.8), Vector2(2.4, -1.7)
]
var grounded_trees := true
var grounded_late_tree := true
var field_wall_sections := 0
var contact_mark: MeshInstance3D
var contact_material: ShaderMaterial
var contact_strength := -1.0
var camera := Camera3D.new()
var hud := CanvasLayer.new()
var readout := Label.new()
var touch_zones: Dictionary = {}
var fingers: Dictionary = {}
# Keep pressed IDs even while they slide outside a control.
var live_touch_ids: Dictionary = {}
var finished := false
var verified_motion := false
var verified_steering := false
var verified_braking := false
var route_progress := ProgressBar.new()
var minimap: MinimapHud
var minimap_baseline := false
var minimap_perf := false
var render_budget_baseline := false
var render_budget_perf := false
var art_baseline := false
var art_foliage_trial := false
var art_station := -1.0
var directional_shadow_size := 4096
var drive_paused := false
var rail_finishes: Dictionary = {}
var scenery_distance := preload("res://scenes/driving/scenery_distance.gd").new()
var rail_shadow_batches: Array[MultiMeshInstance3D] = []
var rail_shadow_spans: Array[Vector2] = []
var last_shadow_station := -1000.0
var full_quality_test := false
var prior_tree_layout_test := false
var prior_field_detail_test := false
var prior_horizon_test := false
var prior_draw_distance_test := false
var prior_asphalt_test := false
var smooth_graphics := false
var graphics_button: Button
var pause_layer: Control
var pause_panel: Panel
var credit_panel: Panel

func _ready() -> void:
	full_quality_test = "--rail-perf-baseline" in OS.get_cmdline_user_args()
	prior_tree_layout_test = "--tree-layout-baseline" in OS.get_cmdline_user_args()
	prior_field_detail_test = "--field-detail-baseline" in OS.get_cmdline_user_args()
	prior_horizon_test = "--horizon-baseline" in OS.get_cmdline_user_args()
	prior_draw_distance_test = "--draw-distance-baseline" in OS.get_cmdline_user_args()
	prior_asphalt_test = "--asphalt-baseline" in OS.get_cmdline_user_args()
	sedan_baseline = "--vehicle-baseline" in OS.get_cmdline_user_args()
	contact_baseline = "--contact-baseline" in OS.get_cmdline_user_args()
	composition_baseline = "--composition-baseline" in OS.get_cmdline_user_args()
	lighting_baseline = "--lighting-baseline" in OS.get_cmdline_user_args()
	daylight_baseline = composition_baseline or "--daylight-baseline" in OS.get_cmdline_user_args()
	minimap_baseline = "--minimap-baseline" in OS.get_cmdline_user_args()
	minimap_perf = "--minimap-perf" in OS.get_cmdline_user_args()
	render_budget_baseline = "--render-budget-baseline" in OS.get_cmdline_user_args()
	render_budget_perf = "--render-budget-perf" in OS.get_cmdline_user_args()
	art_baseline = "--art-baseline" in OS.get_cmdline_user_args()
	art_foliage_trial = "--art-foliage-trial" in OS.get_cmdline_user_args() and not art_baseline
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--art-station="):
			art_station = clampf(arg.get_slice("=", 1).to_float(), 0.0, LENGTH)
	scenery_distance.skip_unchanged_uploads = not render_budget_baseline
	# Reduce the sun's off-screen depth texture, not the screen's render size.
	if OS.has_feature("web") and not render_budget_baseline:
		directional_shadow_size = 2048
		RenderingServer.directional_shadow_atlas_set_size(directional_shadow_size, true)
	if OS.has_feature("web"):
		var preferences := ConfigFile.new()
		if preferences.load("user://graphics.cfg") == OK:
			smooth_graphics = bool(preferences.get_value("graphics", "smooth", false))
	grounded_trees = not art_foliage_trial and not art_baseline and not "--tree-ground-baseline" in OS.get_cmdline_user_args()
	grounded_late_tree = grounded_trees and not "--late-root-baseline" in OS.get_cmdline_user_args()
	build_route()
	build_world()
	add_child(car)
	wheel_radius = 0.355 if sedan_baseline else 0.337
	var sedan := (SEDAN if sedan_baseline else CARRERA).instantiate() as Node3D
	car.add_child(sedan)
	# The camera target sits 6 cm above the surface. Keep tire contact at road height.
	sedan.position.y = -0.06
	rear_detail.attach(sedan, not sedan_baseline, not contact_baseline)
	if uses_directional_lighting() and rear_detail.carrera_paint != null:
		# Keep the stronger sun on the scenery and recover detail only on
		# the neutral white car. Do not dim the valley or alter glass/lamps.
		rear_detail.carrera_paint.albedo_color *= Color(0.85, 0.85, 0.85, 1.0)
		rear_detail.carrera_paint.metallic_specular = 0.30
	if not sedan_baseline and not contact_baseline:
		build_vehicle_contact()
	for wheel in car.find_children("wheel-*", "Node3D", true, false):
		wheels.append(wheel)
	add_child(camera)
	camera.fov = 64
	camera.current = true
	build_controls()
	if art_station >= 0.0:
		distance_m = art_station
	elif "--field-detail-perf" in OS.get_cmdline_user_args():
		distance_m = 62.0
	elif "--horizon-perf" in OS.get_cmdline_user_args():
		distance_m = 465.0
	elif "--draw-distance-perf" in OS.get_cmdline_user_args() or "--asphalt-perf" in OS.get_cmdline_user_args() or "--vehicle-perf" in OS.get_cmdline_user_args() or minimap_perf or render_budget_perf:
		distance_m = 62.0
	update_rail_shadow_budget()
	update_pose(1.0)
	if OS.has_feature("web") and not full_quality_test:
		get_window().size_changed.connect(apply_web_render_scale, CONNECT_DEFERRED)
		apply_web_render_scale.call_deferred()
	print("HD_DRIVE_READY")
	if "--field-detail-perf" in OS.get_cmdline_user_args():
		print("HD_FIELD_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif "--horizon-perf" in OS.get_cmdline_user_args():
		print("HD_HORIZON_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif "--draw-distance-perf" in OS.get_cmdline_user_args():
		print("HD_DRAW_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif "--asphalt-perf" in OS.get_cmdline_user_args():
		print("HD_ASPHALT_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif "--vehicle-perf" in OS.get_cmdline_user_args():
		print("HD_VEHICLE_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif minimap_perf:
		print("HD_MINIMAP_PERF %.2f" % get_viewport().scaling_3d_scale)
	elif render_budget_perf:
		print("HD_RENDER_BUDGET %.2f %d" % [get_viewport().scaling_3d_scale, directional_shadow_size])
	if art_station >= 0.0:
		report_art_capture()
	if "--verify" in OS.get_cmdline_user_args():
		verify_drive()

func report_art_capture() -> void:
	# Emit after deferred window sizing and at least one rendered frame.
	await get_tree().process_frame
	await get_tree().process_frame
	var viewport_size := get_viewport().get_texture().get_size()
	print("HD_ART_CAPTURE " + JSON.stringify({
		"preset": "Smooth" if smooth_graphics else "Full resolution",
		"window": [get_window().size.x, get_window().size.y],
		"viewport_texture": [viewport_size.x, viewport_size.y],
		"scale": get_viewport().scaling_3d_scale,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"texture_bytes_reported": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"atlas": directional_shadow_size,
		"station": art_station,
		"vehicle_contact": contact_mark != null,
		"vehicle_paint_tuned": rear_detail.carrera_paint != null,
		"daylight_contrast": not daylight_baseline and not art_baseline,
		"field_wall_sections": field_wall_sections,
		"directional_lighting": uses_directional_lighting(),
		"surface_detail": uses_surface_detail(),
		"grounded_trees": grounded_trees,
		"grounded_late_tree": grounded_late_tree
	}))

func apply_web_render_scale() -> void:
	var pixels := Vector2(get_window().size)
	if pixels.x <= 0.0 or pixels.y <= 0.0:
		return
	# Scale only the 3D render buffer, not the HUD or touch targets.
	if full_quality_test:
		return
	# Full resolution is the default. Undersampling is strictly opt-in.
	get_viewport().scaling_3d_scale = clampf(minf(960.0 / pixels.x, 540.0 / pixels.y), 0.72, 1.0) if smooth_graphics else 1.0

func switch_graphics_preset() -> void:
	smooth_graphics = not smooth_graphics
	graphics_button.text = "Graphics: Smooth" if smooth_graphics else "Graphics: Full resolution"
	apply_web_render_scale()
	var config := ConfigFile.new()
	config.set_value("graphics", "smooth", smooth_graphics)
	config.save("user://graphics.cfg")
	print("HD_GRAPHICS_SMOOTH" if smooth_graphics else "HD_GRAPHICS_FULL")

func update_rail_shadow_budget() -> void:
	if full_quality_test or absf(distance_m - last_shadow_station) < 5.0:
		return
	last_shadow_station = distance_m
	for i in range(rail_shadow_batches.size()):
		var span := rail_shadow_spans[i]
		var gap := maxf(span.x - distance_m, distance_m - span.y)
		var batch := rail_shadow_batches[i]
		var warming := batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var limit := 30.0 if warming else 38.0
		if not prior_field_detail_test:
			# The close chase camera needs contact shadows; distant guardrail
			# shadows are subpixel and do not merit another shadow submission.
			limit = 22.0 if warming else 30.0
		var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if gap <= limit else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if batch.cast_shadow != mode:
			batch.cast_shadow = mode

func uses_surface_detail() -> bool:
	return not art_baseline and not "--surface-baseline" in OS.get_cmdline_user_args()

func build_route() -> void:
	road.bake_interval = 1.0
	for i in range(59):
		var z := float(i) * 10.0
		road.add_point(Vector3(8.0 * sin(z / 68.0), 1.8 * sin(z / 55.0), -z))
	if prior_asphalt_test:
		var asphalt := StandardMaterial3D.new()
		asphalt.albedo_texture = ASPHALT
		asphalt.roughness = 1.0
		asphalt.albedo_color = Color("#9c9c99")
		asphalt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		draw_strip(-3.6, 3.6, 0.0, asphalt, 4.0)
	else:
		var worn := ShaderMaterial.new()
		worn.shader = preload("res://scenes/driving/worn_asphalt.gdshader")
		worn.set_shader_parameter("road_albedo", preload("res://assets/textures/road-asphalt-02.jpg"))
		draw_strip(-3.6, 3.6, 0.0, worn, 4.0)
	var surface_detail := uses_surface_detail()
	var paint: Material
	if surface_detail:
		var worn_paint := ShaderMaterial.new()
		worn_paint.shader = preload("res://scenes/driving/lane_paint.gdshader")
		worn_paint.set_shader_parameter("aggregate", ASPHALT)
		worn_paint.set_shader_parameter("cream", Color("#e9e6d4"))
		paint = worn_paint
	else:
		var solid_paint := StandardMaterial3D.new()
		solid_paint.albedo_color = Color("#e9e6d4")
		paint = solid_paint
	for side in [-1.0, 1.0]:
		draw_strip(side * 3.35 - 0.045, side * 3.35 + 0.045, 0.025, paint, 1.0)
	draw_strip(-0.055, 0.055, 0.025, paint, 1.0, true)
	var meadow := ShaderMaterial.new()
	meadow.shader = preload("res://scenes/driving/meadow.gdshader")
	if art_baseline:
		meadow.set_shader_parameter("turf", GRASS)
	else:
		meadow.set_shader_parameter("turf_art", preload("res://assets/textures/greenvale-meadow.jpg"))
		meadow.set_shader_parameter("use_art_turf", true)
	if not art_baseline:
		meadow.set_shader_parameter("turf_repeat_ratio", 2.0)
		meadow.set_shader_parameter("meadow_color", Color(0.73, 0.78, 0.66, 1.0))
		meadow.set_shader_parameter("turf_green_center", 0.30)
		meadow.set_shader_parameter("field_layout", not composition_baseline)
	meadow.set_shader_parameter("aggregate", ASPHALT)
	meadow.set_shader_parameter("weathered_edge", surface_detail)
	if not prior_field_detail_test:
		meadow.set_shader_parameter("dry_field", Vector3(1.22, 1.04, 0.71) if art_baseline else Vector3(1.19, 1.03, 0.82))
		meadow.set_shader_parameter("green_field", Vector3(0.78, 1.10, 0.85) if art_baseline else Vector3(0.99, 1.02, 0.91))
	var edges := PackedFloat32Array([-110, -55, -30, -15, -3.6, 3.6, 15, 30, 55, 110])
	for i in range(edges.size() - 1):
		if edges[i] * edges[i + 1] > 0:
			var material := meadow
			if grounded_trees and edges[i] == 15.0:
				material = meadow.duplicate()
				material.set_shader_parameter("root_beds", true)
				material.set_shader_parameter("first_root", ROOT_TREES[0])
				material.set_shader_parameter("second_root", ROOT_TREES[1])
				if grounded_late_tree:
					material.set_shader_parameter("late_root", LATE_ROOT)
			draw_strip(edges[i], edges[i + 1], 0.0, material, 4.0)

func tangent(d: float) -> Vector3:
	return (road.sample_baked(minf(d + 0.5, road.get_baked_length())) - road.sample_baked(maxf(0.0, d - 0.5))).normalized()

func position_on_route(d: float, offset: float) -> Vector3:
	# Negative stations belong only to the mesh behind the chase camera.
	var station := maxf(d, 0.0)
	return position_with_tangent(d, offset, tangent(station))

func position_with_tangent(d: float, offset: float, direction: Vector3) -> Vector3:
	var station := maxf(d, 0.0)
	var p := road.sample_baked(station) + direction * minf(d, 0.0)
	p += direction.cross(Vector3.UP).normalized() * offset
	var field := maxf(absf(offset) - 3.6, 0.0)
	p.y += minf(field / 40.0, 1.0) * (0.85 + sin(d / 45.0 + signf(offset)) * 0.75) * field / 12.0
	return p

# Barycentric interpolation of the exact triangles emitted by draw_strip
# on the east 15–30 m meadow strip. Used only when placing rooted plants.
func root_ground(station: float, offset: float) -> Vector3:
	var start := floorf(station / 2.0) * 2.0
	var u := (offset - 15.0) / 15.0
	var v := (station - start) / 2.0
	var left_far := position_on_route(start + 2.0, 15.0)
	var right_near := position_on_route(start, 30.0)
	if u + v <= 1.0:
		return position_on_route(start, 15.0) * (1.0 - u - v) + left_far * v + right_near * u
	return position_on_route(start + 2.0, 30.0) * (u + v - 1.0) + left_far * (1.0 - u) + right_near * (1.0 - v)

func draw_strip(left: float, right: float, lift: float, material: Material, repeat: float, dashed := false) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	# Twelve 2 m sections continue the existing surface and UVs behind spawn.
	for i in range(-12, 280):
		if dashed and posmod(i, 5) >= 2:
			continue
		var start := float(i * 2)
		for corner in [Vector2(left, start), Vector2(left, start + 2), Vector2(right, start),
				Vector2(right, start), Vector2(left, start + 2), Vector2(right, start + 2)]:
			var across := position_on_route(corner.y, corner.x + 0.25) - position_on_route(corner.y, corner.x - 0.25)
			var along := position_on_route(corner.y + 0.25, corner.x) - position_on_route(corner.y - 0.25, corner.x)
			surface.set_normal(across.cross(along).normalized())
			surface.set_uv(corner / repeat)
			surface.add_vertex(position_on_route(corner.y, corner.x) + Vector3.UP * lift)
	var strip := MeshInstance3D.new()
	strip.mesh = surface.commit()
	# Flat road, paint and meadow strips receive shadows, but need not be
	# rendered back into the shadow atlas. Cars, plants and rails still cast.
	if not render_budget_baseline:
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)

func fit_model(scene: PackedScene, parent: Node3D, height: float, muted_broadleaf := false) -> void:
	var model := scene.instantiate() as Node3D
	parent.add_child(model)
	var bounds := AABB()
	var first := true
	for item in model.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		if muted_broadleaf:
			for surface in range(part.mesh.get_surface_count()):
				var source := part.mesh.surface_get_material(surface) as StandardMaterial3D
				if source == null:
					continue
				var material := source.duplicate() as StandardMaterial3D
				material.albedo_color *= Color("#a9b393") if "Leaves" in source.resource_name else Color("#cdd3c5")
				part.set_surface_override_material(surface, material)
		var box: AABB = parent.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		if first:
			bounds = box
			first = false
		else:
			bounds = bounds.merge(box)
	var scale_factor := height / bounds.size.y
	model.scale *= scale_factor
	var anchor := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	model.position -= anchor * scale_factor

# Change two established placements, not the overall density or seeded layout.
const BROADLEAF_PLACEMENTS := [6, 13]

func uses_directional_lighting() -> bool:
	return not (lighting_baseline or daylight_baseline or art_baseline)

func build_world() -> void:
	var contrast_daylight := not daylight_baseline and not art_baseline
	var compose := not composition_baseline and not art_baseline
	var shaped_light := uses_directional_lighting()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#5287bc" if art_baseline else "#3f7ebd")
	sky_material.sky_horizon_color = Color("#d4e0e6" if art_baseline else "#c1d8eb")
	sky_material.sky_curve = 0.20
	# Match both halves at the horizon so clear skies do not expose a grey seam.
	sky_material.ground_horizon_color = sky_material.sky_horizon_color
	sky_material.ground_bottom_color = Color("#b7c8cc")
	sky_material.ground_curve = 0.30
	if compose:
		# The clouds are baked into a bounded range instead of added by the
		# procedural sky. One panoramic lookup keeps the fill budget small.
		var photo_sky := PanoramaSkyMaterial.new()
		photo_sky.panorama = preload("res://assets/landmarks/greenvale-photo-clouds.webp")
		sky.sky_material = photo_sky
	else:
		sky_material.sky_cover = preload("res://assets/landmarks/greenvale-clouds.webp")
		sky_material.sky_cover_modulate = Color(1.0, 1.0, 1.0, 0.68 if art_baseline else 0.44)
		sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Legacy values stay available for matched full-resolution capture.
	# The live rig separates a cooler, weaker sky fill from the warm side key.
	env.ambient_light_color = Color("#c5d2e0" if contrast_daylight else "#d8e7ec")
	env.ambient_light_energy = 0.30 if contrast_daylight else 0.39
	env.fog_enabled = true
	env.fog_density = 0.0016 if art_baseline else (0.00103 if contrast_daylight else 0.00115)
	# Preserve a visible sky gradient while retaining distance haze on the hills.
	env.fog_sky_affect = 0.28 if art_baseline else 0.12
	env.fog_light_color = Color("#bccddc" if contrast_daylight else "#c8d7df")
	if shaped_light:
		env.ambient_light_color = Color("#bdcce0")
		env.ambient_light_energy = 0.20
		# Fixed highlight shoulder protects the car and rail. No auto exposure,
		# saturation boost, or fullscreen contrast/tint overlay.
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 1.72
		env.tonemap_exposure = 0.98
		# Keep the first field clear and blend only through the far hills.
		# Never tint the photo sky with a grey veil.
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = 46.0
		env.fog_depth_end = 1020.0
		env.fog_depth_curve = 1.14
		env.fog_density = 0.44
		env.fog_light_color = Color("#aabed0")
		env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -48, 0)
	sun.light_color = Color("#fff2d8" if contrast_daylight else "#fff0d1")
	sun.light_energy = 1.02 if art_baseline else (1.05 if contrast_daylight else 0.97)
	if shaped_light:
		# Raking key crosses the road instead of lighting along it.
		sun.rotation_degrees = Vector3(-24.0, -70.0, 0.0)
		sun.light_color = Color("#fff0d5")
		sun.light_energy = 1.14
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45
	if not full_quality_test:
		# The single sun covers only a short corridor. Two cascades reduce repeated draws.
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var tree_chunks: Dictionary = {}
	var grove_sizes: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 2042
	for i in range(72):
		var d := rng.randf_range(3, 555)
		var offset := rng.randf_range(7, 44) * (-1 if i % 2 else 1)
		# Gather the bend trees at field boundaries, keeping each bank open in turn.
		if d >= 90.0 and d <= 220.0:
			var along_group := fposmod(d, 18.0) - 9.0
			var depth := fposmod(absf(offset), 12.0)
			if offset < 0.0:
				d = (112.0 if d < 147.0 else 193.0) + along_group
				offset = -(10.0 + depth)
			else:
				d = (144.0 if d < 170.0 else 211.0) + along_group
				offset = 16.0 + depth
		elif not prior_tree_layout_test and i % 5 != 0 and not i in BROADLEAF_PLACEMENTS:
			var grove := countryside_grove(d, offset)
			var slot: int = grove_sizes.get(grove, 0)
			grove_sizes[grove] = slot + 1
			var phase := float(slot) * 2.39996323
			var radius := sqrt(float(slot))
			d = grove.x + cos(phase) * radius * 5.6
			offset = grove.y + sin(phase) * radius * 3.6
		# Same tree instances, spaced into recognisable belts rather than clutter.
		if compose and not prior_tree_layout_test:
			var woodland := SlicePlanting.woodland(d, offset)
			d = woodland.x
			offset = woodland.y
		var foot := position_on_route(d, offset)
		var angle := rng.randf_range(-PI, PI)
		var height := rng.randf_range(5, 10)
		if full_quality_test or i in BROADLEAF_PLACEMENTS:
			var tree := Node3D.new()
			add_child(tree)
			tree.position = foot
			tree.rotation.y = angle
			if i in BROADLEAF_PLACEMENTS:
				fit_model(BROADLEAF, tree, height, true)
			else:
				fit_model(TREE, tree, height)
		else:
			# Same meshes, dimensions, positions and orientations, combined in local batches.
			var key := floori(d / 44.0) * 2 + int(offset > 0.0)
			if not tree_chunks.has(key):
				tree_chunks[key] = []
			tree_chunks[key].append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * height), foot))
	if not full_quality_test:
		batch_roadside_trees(tree_chunks)
	build_field_entrance()
	if compose:
		build_slice_wall()
	build_roadside_grass()
	if not prior_field_detail_test:
		build_slope_vegetation()
	if not prior_draw_distance_test:
		scenery_distance.install(self)
	build_guardrails()
	if not prior_horizon_test:
		build_distant_landscape()

func build_slice_wall() -> void:
	# A property boundary behind the west guardrail, not a new road obstacle.
	# Use the 288-triangle LOD2 kit exactly where it frames the bend.
	var sample := Node3D.new()
	add_child(sample)
	fit_model(preload("res://assets/landmarks/greenvale-dry-stone.glb"), sample, 0.80)
	var pieces: Array[Transform3D] = []
	for station in range(76, 121, 3):
		var d := float(station)
		var heading := tangent(d)
		var normal := heading.cross(Vector3.UP).normalized().cross(heading).normalized()
		var setback := -8.35 - 0.015 * (d - 76.0) + 0.45 * sin(d * 0.063)
		var root := position_on_route(d, setback) - Vector3.UP * 0.06
		pieces.append(Transform3D(Basis(heading, normal, heading.cross(normal)), root))
	field_wall_sections = pieces.size()
	for item in sample.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		var local_piece := sample.global_transform.affine_inverse() * part.global_transform
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = part.mesh
		batch.instance_count = pieces.size()
		for i in pieces.size():
			batch.set_instance_transform(i, pieces[i] * local_piece)
		var row := MultiMeshInstance3D.new()
		row.multimesh = batch
		row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(row)
	sample.free()

func build_distant_landscape() -> void:
	# A low-detail extension of the existing terrain, outside the drive.
	# Two continuous ridge ribbons use the scene fog and no extra textures,
	# trees, colliders or shadows. The first skirt starts below the near road.
	var ridge_material := StandardMaterial3D.new()
	ridge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ridge_material.vertex_color_use_as_albedo = true
	ridge_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(ridge_material)
	for layer in range(2):
		for i in range(88):
			var x := -1100.0 + float(i) * 25.0
			for band in range(1):
				for p: Vector2 in [Vector2(x, band), Vector2(x + 25.0, band),
						Vector2(x, band + 1), Vector2(x, band + 1),
						Vector2(x + 25.0, band), Vector2(x + 25.0, band + 1)]:
					var row := int(p.y)
					var a := p.x
					var near := layer == 0
					var front := (-543.0 if near else -905.0) + minf(absf(a) * 0.32, 240.0)
					var height := 19.0 + 7.0 * sin(a * 0.010 + 0.6) + 6.5 * cos(a * 0.0043 - 0.8) + 2.6 * cos(a * 0.035)
					if not near:
						height = 64.0 + 17.0 * sin(a * 0.0071 - 1.4) + 9.0 * cos(a * 0.013 + 0.9) + 3.8 * sin(a * 0.028)
					if not composition_baseline and not art_baseline and near:
						height += 7.0 + 5.0 * sin(a * 0.0091 + 1.1)
					var curve := 12.0 * sin(a * 0.0051 + float(layer))
					var depth := (226.0 if near else 328.0) + curve
					var y := height if row == 1 else -8.0
					var bottom := Color("#829490") if near else Color("#9baeb8")
					var top := Color("#8c9e9f") if near else Color("#a9bbc4")
					var ridge_color := top if row == 1 else bottom
					if not art_baseline and near:
						# Broad woodland and exposed pasture colour blocks on existing
						# ridge vertices. No distant trees, material reads or draw calls.
						var patch := sin(a * 0.018 + 0.55) + 0.44 * cos(a * 0.036 - 0.6)
						ridge_color = ridge_color.lerp(Color("#506e63"), smoothstep(-0.25, 0.36, patch) * (0.73 if row == 0 else 0.46))
						if not composition_baseline:
							var woodland := smoothstep(-0.08, 0.25, patch + 0.18 * cos(a * 0.082))
							ridge_color = ridge_color.lerp(Color("#486352"), woodland * (0.38 if row == 1 else 0.56))
					surface.set_color(ridge_color)
					surface.add_vertex(Vector3(a, y, front - float(row) * depth))
	var hills := MeshInstance3D.new()
	hills.mesh = surface.commit()
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)

func countryside_grove(d: float, offset: float) -> Vector2:
	# Along-road station and signed distance into each field. Offset the
	# two sides so open fields alternate with wooded stretches.
	if d < 90.0:
		return Vector2(53.0, -17.0) if offset < 0.0 else Vector2(78.0, 39.0)
	if d < 315.0:
		return Vector2(242.0, -37.0) if offset < 0.0 else Vector2(276.0, 18.0)
	if d < 438.0:
		return Vector2(365.0, -19.0) if offset < 0.0 else Vector2(401.0, 35.0)
	return Vector2(501.0, -37.0) if offset < 0.0 else Vector2(480.0, 20.0)

func batch_roadside_trees(chunks: Dictionary) -> void:
	var sample := Node3D.new()
	add_child(sample)
	fit_model(TREE, sample, 1.0)
	var parts := sample.find_children("*", "MeshInstance3D", true, false)
	for key in chunks:
		var placements: Array = chunks[key]
		for node in parts:
			var part := node as MeshInstance3D
			var mesh_basis := sample.global_transform.affine_inverse() * part.global_transform
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = part.mesh
			batch.instance_count = placements.size()
			for i in range(placements.size()):
				var pose: Transform3D = placements[i]
				batch.set_instance_transform(i, pose * mesh_basis)
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = batch
			add_child(instance)
	sample.free()

func add_field_batch(scene: PackedScene, placements: Array[Transform3D], cutoff: float, mesh_name: String, shadows := true, override_material: Material = null) -> void:
	var source := scene.instantiate()
	var model := source.find_children(mesh_name, "MeshInstance3D", true, false)[0] as MeshInstance3D
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model.mesh
	batch.instance_count = placements.size()
	for i in placements.size():
		batch.set_instance_transform(i, placements[i])
	var instances := MultiMeshInstance3D.new()
	instances.multimesh = batch
	instances.material_override = override_material
	if not shadows:
		instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instances.visibility_range_end = cutoff
	add_child(instances)
	source.free()

func guardrail_spans(side: float) -> Array[Vector2]:
	if side < 0.0:
		return [Vector2(0.0, LENGTH)]
	# The tapered ends intrude into this gap by about 4 m each, still leaving
	# about 10 m of clear opening around the existing 146–152 m farm gate.
	return [Vector2(0.0, RIGHT_GATE_START), Vector2(RIGHT_GATE_END, LENGTH)]

func build_guardrails() -> void:
	var horizon_beam := SurfaceTool.new()
	horizon_beam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scenes/driving/distant_rail.gdshader")
	horizon_beam.set_material(material)
	for side: float in [-1.0, 1.0]:
		var direction := -side
		for span: Vector2 in guardrail_spans(side):
			var sections: Array[Transform3D] = []
			# Fit the authored four-metre repeat to an even division of the span.
			var count := ceili((span.y - span.x) / 4.0)
			var step := (span.y - span.x) / float(count)
			for index in range(count):
				var back := span.x + float(index) * step
				var front := back + step
				var a := position_on_route(back if direction > 0.0 else front, side * RAIL_OFFSET)
				var b := position_on_route(front if direction > 0.0 else back, side * RAIL_OFFSET)
				var x := (b - a).normalized()
				var z := x.cross(Vector3.UP).normalized()
				var y := z.cross(x)
				var basis := Basis(x * (a.distance_to(b) / 4.0), y, z)
				sections.append(Transform3D(basis, a))
				# The authored upper beam spans 0.44–0.75 m. At long range its
				# silhouette is two triangles; posts, terminals and contact stay original.
				for uv: Vector2 in [Vector2(0,-1), Vector2(1,-1), Vector2(0,1),
						Vector2(0,1), Vector2(1,-1), Vector2(1,1)]:
					if not prior_draw_distance_test:
						horizon_beam.set_uv(Vector2(uv.y * 0.155, 0.0))
						horizon_beam.add_vertex(a.lerp(b, uv.x) + y * 0.595 - z * 0.05)
				# Bounds are local to a stretch, not centered on the whole road.
				if sections.size() >= RAIL_SECTIONS_PER_BATCH or index == count - 1:
					var first := front - float(sections.size()) * step
					add_rail_batch(RAIL_SECTION, sections, Vector2(first, front))
					sections.clear()
			for end_station: float in [span.x, span.y]:
				var x := tangent(end_station) * direction
				var z := x.cross(Vector3.UP).normalized()
				var y := z.cross(x)
				var flip := -1.0 if (end_station == span.y) == (direction > 0.0) else 1.0
				var pose := Transform3D(Basis(x * flip, y, z),
					position_on_route(end_station, side * RAIL_OFFSET))
				add_rail_batch(RAIL_TERMINAL, [pose], Vector2(end_station - 4.0, end_station + 4.0))

	if not prior_draw_distance_test:
		var horizon := MeshInstance3D.new()
		horizon.mesh = horizon_beam.commit()
		horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(horizon)

func add_rail_batch(scene: PackedScene, placements: Array[Transform3D], stations: Vector2) -> void:
	# Preserve the authored child transform (the source model is quantized).
	var source := scene.instantiate() as Node3D
	var imported := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = imported.mesh
	batch.instance_count = placements.size()
	for index in range(placements.size()):
		batch.set_instance_transform(index, placements[index] * imported.transform)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	# Retain the source texture, but tame the polished-metal highlights.
	if imported.mesh.get_surface_count() == 1:
		var source_material := imported.get_active_material(0) as StandardMaterial3D
		if source_material != null:
			if not rail_finishes.has(source_material):
				var finish := source_material.duplicate() as StandardMaterial3D
				finish.albedo_color *= Color("#c9c8be") if prior_field_detail_test else Color("#9a9d95")
				finish.roughness = 0.86
				finish.metallic = 0.40
				finish.metallic_specular = 0.30 if prior_field_detail_test else 0.17
				rail_finishes[source_material] = finish
			instance.material_override = rail_finishes[source_material] as Material
	instance.visibility_range_end = 132.0
	add_child(instance)
	rail_shadow_batches.append(instance)
	rail_shadow_spans.append(stations)
	source.free()

func constrain_rail_contact(previous_station: float, next_station: float, planned: float) -> float:
	if absf(planned) <= RAIL_CENTER_LIMIT:
		return planned
	var side := signf(planned)
	# Sweep the same station spans used by the steel beams.
	for span: Vector2 in guardrail_spans(side):
		if next_station >= span.x and previous_station <= span.y:
			return side * RAIL_CENTER_LIMIT
	return planned

func build_roadside_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3621
	var meadow_model := preload("res://assets/landmarks/meadow-cover.glb").instantiate() as Node3D
	var rock_model := preload("res://assets/landmarks/meadow-rock.glb").instantiate() as Node3D
	var meadow := meadow_model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var rock := rock_model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	# Overlapping weeds hug each rail; wider clumps alternate with lower dry patches.
	for start in range(0, 500, 32):
		var grass: Array[Transform3D] = []
		var rocks: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			var center := float(start) + rng.randf_range(3.0, 9.0)
			for cluster in range(3):
				if cluster > 0:
					center += rng.randf_range(7.8, 10.5)
				var near := RAIL_OFFSET + rng.randf_range(0.20, 0.58)
				var count := rng.randi_range(4, 6)
				for i in range(count):
					var station := center + (float(i) - 2.0) * 1.25 + rng.randf_range(-0.40, 0.45)
					var offset := near + (0.40 if i % 2 == 0 else 0.0) + rng.randf_range(-0.10, 0.35)
					if not valid_ground_cover(station, side):
						continue
					var footprint := rng.randf_range(1.33, 1.88)
					var height := rng.randf_range(0.78, 1.43)
					if art_foliage_trial and station >= 10.0 and station <= 270.0:
						# Keep the same roots and varying patch spacing. Give visible
						# clusters behind the rail taller profiles and a fuller base.
						var verge_weight := smoothstep(10.0, 29.0, station) * (1.0 - smoothstep(250.0, 270.0, station))
						height *= 1.0 + verge_weight * 0.16
						footprint *= 1.0 + verge_weight * 0.06
					var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(footprint, height, footprint))
					var planting := Vector2(station, side * offset)
					if not composition_baseline and not art_baseline and not art_foliage_trial:
						var group := SlicePlanting.grass(planting.x, planting.y)
						if valid_ground_cover(group.x, side):
							planting = group
					grass.append(Transform3D(basis, position_on_route(planting.x, planting.y)))
				# A few quieter details beyond the shoulder carry the patch into the field.
				if cluster != 1:
					var station := center + rng.randf_range(-2.0, 4.0)
					if not valid_ground_cover(station, side):
						continue
					var offset := rng.randf_range(6.5, 9.3)
					var size := rng.randf_range(0.35, 0.62)
					var base := position_on_route(station, side * offset) - Vector3.UP * 0.025
					var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size)
					rocks.append(Transform3D(basis, base))
		add_ground_cover_batch(meadow, grass, 48.0, false)
		collect_grass_distance(grass, 48.0)
		add_ground_cover_batch(rock, rocks, 58.0, true)
	meadow_model.free()
	rock_model.free()

func valid_ground_cover(station: float, side: float) -> bool:
	return station >= 0.0 and station <= LENGTH and not (side > 0.0 and station >= 144.0 and station <= 154.0)

func add_ground_cover_batch(model: MeshInstance3D, poses: Array[Transform3D], cutoff: float, shadows: bool) -> void:
	if poses.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model.mesh
	batch.instance_count = poses.size()
	for i in range(poses.size()):
		batch.set_instance_transform(i, poses[i] * model.transform)
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	if prior_draw_distance_test:
		group.visibility_range_end = cutoff
	else:
		scenery_distance.register(group, poses, model.transform, cutoff)
	if not shadows:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)

func collect_grass_distance(poses: Array[Transform3D], cutoff: float) -> void:
	if prior_draw_distance_test:
		return
	var box := AABB(Vector3(-0.594, -0.038, -0.590), Vector3(1.214, 0.759, 1.212))
	scenery_distance.collect(preload("res://assets/landmarks/meadow-distance.png"), poses, box, cutoff, 100.0)

func collect_hazel_distance(poses: Array[Transform3D], cutoff: float) -> void:
	if prior_draw_distance_test:
		return
	var box := AABB(Vector3(-3.839, -0.040, -3.042), Vector3(6.859, 4.412, 6.855))
	scenery_distance.collect(preload("res://assets/landmarks/hazel-distance.png"), poses, box, cutoff, 220.0)

func build_slope_vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73141
	var grass_scene := preload("res://assets/landmarks/meadow-cover.glb").instantiate() as Node3D
	var scrub_scene := preload("res://assets/landmarks/hazel-shrub.glb").instantiate() as Node3D
	var grass := grass_scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var hazel_parts := scrub_scene.find_children("*", "MeshInstance3D", true, false)
	for start in range(0, 500, 42):
		var grass_poses: Array[Transform3D] = []
		var scrub_poses: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			# Patches switch depth between bends, not two new stripes beside the road.
			var block := float(start) / 42.0
			var center := minf(float(start) + rng.randf_range(11.0, 29.0), 492.0)
			var depth := rng.randf_range(13.0, 25.0) + 4.5 * sin(block * 1.6 + side)
			for i in range(8):
				var angle := float(i) * 2.39996323
				var radius := sqrt(float(i))
				var d := clampf(center + cos(angle) * radius * 4.0, 1.0, LENGTH)
				var off := maxf(8.8, depth + sin(angle) * radius * (2.2 if i < 9 else 3.8))
				if side > 0.0 and d > 141.0 and d < 157.0 and off < 22.0:
					continue
				var wide := rng.randf_range(1.75, 2.75)
				var height := rng.randf_range(0.70, 1.15)
				var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(wide, height, wide))
				var planting := Vector2(d, side * off)
				if not composition_baseline and not art_baseline and not art_foliage_trial:
					var group := SlicePlanting.grass(d, side * off)
					if valid_ground_cover(group.x, side):
						planting = group
				var ground := position_on_route(planting.x, planting.y)
				if grounded_trees and side > 0.0 and start in [42, 168] and i < EDGE_TUFTS.size():
					var slot := 0 if start == 42 else 1
					var fringe: Vector2 = EDGE_TUFTS[i]
					if slot == 1:
						fringe.x = -fringe.x
					planting = ROOT_TREES[slot] + fringe
					ground = root_ground(planting.x, planting.y)
					basis = basis.scaled(Vector3(0.75, 0.85, 0.75))
				if grounded_late_tree and side > 0.0 and start == 378 and i < LATE_ROOT_TUFTS.size():
					planting = LATE_ROOT + LATE_ROOT_TUFTS[i]
					ground = root_ground(planting.x, planting.y)
					basis = basis.scaled(Vector3(0.68, 0.82, 0.68))
				grass_poses.append(Transform3D(basis, ground - Vector3.UP * 0.10))
			for i in range(3):
				var d := clampf(center + rng.randf_range(-12.0, 16.0), 3.0, LENGTH)
				var off := depth + rng.randf_range(1.0, 19.0)
				if side > 0.0 and d > 141.0 and d < 157.0 and off < 22.0:
					continue
				var size := rng.randf_range(0.34, 0.59)
				var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(size, size * 0.90, size))
				var planting := Vector2(d, side * off)
				if not composition_baseline and not art_baseline and not art_foliage_trial:
					var group := SlicePlanting.shrub(d, side * off)
					if valid_ground_cover(group.x, side):
						planting = group
				scrub_poses.append(Transform3D(basis, position_on_route(planting.x, planting.y) - Vector3.UP * 0.14))
		add_ground_cover_batch(grass, grass_poses, 45.0, false)
		collect_grass_distance(grass_poses, 45.0)
		collect_hazel_distance(scrub_poses, 85.0)
		for part in hazel_parts:
			var crown := String(part.name).begins_with("leaves")
			add_ground_cover_batch(part as MeshInstance3D, scrub_poses, 85.0 if crown else 35.0, false)
	# A broken hedgerow across the left slope, not a wall around the road.
	for station in [77.0, 247.0, 409.0]:
		var hedge: Array[Transform3D] = []
		for i in range(8):
			if i == 4:
				continue
			var d := float(station) + float(i) * 3.3
			var off := -36.0 - float(i) * 2.5 + rng.randf_range(-0.8, 0.8)
			var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(0.67, 0.44, 0.65))
			hedge.append(Transform3D(basis, position_on_route(d, off) - Vector3.UP * 0.15))
		collect_hazel_distance(hedge, 108.0)
		for part in hazel_parts:
			var crown := String(part.name).begins_with("leaves")
			add_ground_cover_batch(part as MeshInstance3D, hedge, 108.0 if crown else 35.0, false)
	grass_scene.free()
	scrub_scene.free()
	# Frame the close left verge at the first bend. Keep the right-hand
	# farm vista open and place the next large crown where the road turns.
	var mature_trees := [Vector3(ROOT_TREES[0].x, ROOT_TREES[0].y, 8.1), Vector3(ROOT_TREES[1].x, ROOT_TREES[1].y, 8.7), Vector3(278, 16, 9.2),
			Vector3(294, 25, 8.6), Vector3(LATE_TREE_OLD.x, LATE_TREE_OLD.y, 8.9), Vector3(486, 25, 8.3)]
	if art_foliage_trial:
		mature_trees[0] = Vector3(82, -13.1, 9.3)
		mature_trees[1] = Vector3(164, -12.7, 8.7)
		mature_trees[2] = Vector3(258, 16.5, 8.2)
	for slot in range(mature_trees.size()):
		var planting: Vector3 = mature_trees[slot]
		var late_tree := grounded_late_tree and Vector2(planting.x, planting.y) == LATE_TREE_OLD
		if late_tree:
			# Advance the focal tree into the driver's view before it passes the rail.
			planting = Vector3(LATE_ROOT.x, LATE_ROOT.y, planting.z)
		var detailed_verge := art_foliage_trial and slot < 3
		var tree := Node3D.new()
		add_child(tree)
		tree.position = position_on_route(planting.x, planting.y)
		if late_tree:
			# Keep the rooted broadleaf mesh used by the existing route.
			# A tighter silhouette exposes the soil and avoids a wider set of leaf cards.
			tree.position = root_ground(planting.x, planting.y) - Vector3.UP * 0.19
		elif grounded_trees and slot < ROOT_TREES.size():
			# The authored root flare spans the lowest 45 cm. Bury its flat
			# bottom while leaving the upper flare visible on the slope.
			tree.position = root_ground(planting.x, planting.y) - Vector3.UP * 0.22
		tree.rotation.y = rng.randf_range(-PI, PI)
		# Replace, never add, showcased trees. Fine leaf silhouettes
		# at 1,980 LOD2 triangles, versus the previous 5,625 per tree.
		var model := preload("res://assets/vegetation/greenvale-grey-alder.glb") if detailed_verge else BROADLEAF
		fit_model(model, tree, planting.z, not detailed_verge)
		if late_tree:
			tree.scale = Vector3(0.83, 0.91, 0.83)
		for node in tree.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_field_entrance() -> void:
	var panels: Array[Transform3D] = []
	var continuations: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 761
	# Leave a farm vehicle's width between the two runs. The far return leads into pasture.
	for endpoints: Vector4 in [
		Vector4(123, 7.1, 128.8, 7.0), Vector4(128.8, 7.0, 134.6, 6.9),
		Vector4(134.6, 6.9, 140.4, 7.0), Vector4(140.4, 7.0, 146.2, 7.2),
		Vector4(151.8, 7.5, 157.6, 7.6), Vector4(157.6, 7.6, 163.4, 8.0),
		Vector4(163.4, 8.0, 169.1, 8.7), Vector4(169.1, 8.7, 171.0, 14.2)
	]:
		var a := position_on_route(endpoints.x, endpoints.y)
		var b := position_on_route(endpoints.z, endpoints.w)
		var axis := (b - a).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var frame := Basis((b - a) / 5.73, side.cross(axis), side)
		var pose := Transform3D(frame, (a + b) * 0.5 - Vector3.UP * 0.045)
		if endpoints.x == 123.0 or endpoints.x == 151.8:
			panels.append(pose)
		else:
			continuations.append(pose)
		for i in range(2):
			var t := rng.randf_range(0.07, 0.93)
			var foot := position_on_route(lerpf(endpoints.x, endpoints.z, t), lerpf(endpoints.y, endpoints.w, t) - rng.randf_range(0.2, 0.75))
			var size := rng.randf_range(1.1, 1.7)
			grass.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size), foot))
	add_field_batch(preload("res://assets/landmarks/farm-fence.glb"), panels, 145.0 if prior_draw_distance_test else 0.0, "FullPanel")
	add_field_batch(preload("res://assets/landmarks/farm-fence.glb"), continuations, 145.0 if prior_draw_distance_test else 0.0, "Continuation")
	add_field_batch(preload("res://assets/landmarks/field-grass.glb"), grass, 55.0, "*", false)

func hud_icon(kind: String) -> Texture2D:
	var shapes := {
		"Left": '<path d="M20 6L9 16l11 10"/>',
		"Right": '<path d="M12 6l11 10-11 10"/>',
		"Brake": '<rect x="6" y="10" width="20" height="12" rx="3"/><path d="M11 16h10"/>',
		"Drive": '<rect x="11" y="4" width="10" height="24" rx="3"/><path d="M14 10h4m-4 6h4m-4 6h4"/>',
		"Pause": '<path d="M11 8v16m10-16v16"/>'
	}
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32" fill="none" stroke="#eef5f1" stroke-width="2.7" stroke-linecap="round" stroke-linejoin="round">' + String(shapes[kind]) + '</svg>'
	var bitmap := Image.new()
	if bitmap.load_svg_from_string(svg) != OK:
		return null
	return ImageTexture.create_from_image(bitmap)

func hud_box(color: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box

func menu_button(panel: Control, caption: String, y: float) -> Button:
	var button := Button.new()
	panel.add_child(button)
	button.text = caption
	button.position = Vector2(30, y)
	button.size = Vector2(260, 38)
	button.focus_mode = Control.FOCUS_NONE
	return button

func set_drive_paused(next: bool) -> void:
	if next == drive_paused:
		return
	fingers.clear()
	live_touch_ids.clear()
	drive_paused = next
	rear_detail.set_braking(false)
	pause_layer.visible = next
	pause_panel.visible = true
	credit_panel.visible = false
	refresh_touch_states()
	print("HD_PAUSED" if next else "HD_RESUMED")

func refresh_touch_states() -> void:
	var held := fingers.values()
	for key in touch_zones:
		var button := touch_zones[key] as Button
		button.set_pressed_no_signal(held.has(key))

func build_pause(root: Control) -> void:
	var overlay := ColorRect.new()
	pause_layer = overlay
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.035, 0.065, 0.065, 0.58)
	pause_panel = Panel.new()
	credit_panel = Panel.new()
	for panel in [pause_panel, credit_panel]:
		overlay.add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.offset_left = -160
		panel.offset_right = 160
		panel.offset_top = -125
		panel.offset_bottom = 125
		panel.add_theme_stylebox_override("panel", hud_box(Color("#1b2b2a"), Color("#5a726d"), 13))
	var title := Label.new()
	pause_panel.add_child(title)
	title.text = "Drive paused"
	title.position = Vector2(30, 20)
	title.add_theme_font_size_override("font_size", 24)
	var resume := menu_button(pause_panel, "Resume", 66)
	var restart := menu_button(pause_panel, "Restart drive", 112)
	var info := menu_button(pause_panel, "Credits", 158)
	if OS.has_feature("web"):
		graphics_button = menu_button(pause_panel, "Graphics: Smooth" if smooth_graphics else "Graphics: Full resolution", 202)
		graphics_button.pressed.connect(switch_graphics_preset)
	resume.pressed.connect(func(): set_drive_paused(false))
	restart.pressed.connect(func():
		reset_drive()
		set_drive_paused(false)
	)
	info.pressed.connect(func():
		pause_panel.hide()
		credit_panel.show()
		print("HD_CREDITS")
	)
	var labels := Label.new()
	credit_panel.add_child(labels)
	labels.text = "Greenvale credits\n\nCarrera 4S: Lionsharp Studios\nLOD1: webtrackerxy\nAdapted for Horizon Drive • CC BY-SA 4.0\nSedan: Innerscene (CC0)\nFence and broadleaf: Quaternius (CC0)\nRoad, ground, timber, grass: Poly Haven (CC0)\nRoadside tree: Ricardo Sanchez (CC BY 4.0)\nsketchfab.com/380660711785\nSteel rails, meadow, hazel and sky: tevy (CC0)"
	labels.position = Vector2(15, 16)
	labels.add_theme_font_size_override("font_size", 14)
	var back := menu_button(credit_panel, "Back", 194)
	back.pressed.connect(func():
		credit_panel.hide()
		pause_panel.show()
		print("HD_PAUSE_MENU")
	)
	overlay.hide()

func build_controls() -> void:
	add_child(hud)
	var root := Control.new()
	hud.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(readout)
	readout.position = Vector2(20, 12)
	readout.add_theme_font_size_override("font_size", 20)
	readout.add_theme_constant_override("outline_size", 5)
	var idle_style := hud_box(Color(0.075, 0.11, 0.11, 0.74), Color(0.8, 0.88, 0.84, 0.28), 11)
	var pressed_style := hud_box(Color(0.20, 0.36, 0.30, 0.94), Color(0.78, 0.94, 0.85, 0.84), 11)
	for key in ["Left", "Right", "Brake", "Drive"]:
		var b := Button.new()
		root.add_child(b)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.tooltip_text = key
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.icon = hud_icon(key)
		if b.icon == null:
			b.text = key
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", idle_style)
		b.add_theme_stylebox_override("pressed", pressed_style)
		var right_side: bool = key in ["Brake", "Drive"]
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right_side else Control.PRESET_BOTTOM_LEFT)
		var x := {"Left":16,"Right":114,"Brake":-212,"Drive":-114}
		b.offset_left = x[key]
		b.offset_right = x[key] + 88
		b.offset_top = -78
		b.offset_bottom = -16
		touch_zones[key] = b
	if not minimap_baseline:
		minimap = MinimapHud.new()
		root.add_child(minimap)
		minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		minimap.offset_left = 16
		minimap.offset_right = 190
		minimap.offset_top = -193
		minimap.offset_bottom = -87
		minimap.initialize(road, LENGTH, position_on_route(149.0, 7.35))
	root.add_child(route_progress)
	route_progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	route_progress.offset_left = -72
	route_progress.offset_right = 72
	route_progress.offset_top = 18
	route_progress.offset_bottom = 24
	route_progress.max_value = LENGTH
	route_progress.show_percentage = false
	route_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_progress.add_theme_stylebox_override("background", hud_box(Color(0.075, 0.11, 0.11, 0.65), Color(0.8, 0.88, 0.84, 0.22), 4))
	route_progress.add_theme_stylebox_override("fill", hud_box(Color("#e5edcc"), Color("#e5edcc"), 4))
	var title := Label.new()
	root.add_child(title)
	title.text = "Greenvale B01"
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.offset_left = -200
	title.offset_right = -14
	title.offset_top = 12
	title.add_theme_constant_override("outline_size", 4)
	var pause := Button.new()
	root.add_child(pause)
	pause.icon = hud_icon("Pause")
	pause.tooltip_text = "Pause"
	if pause.icon == null:
		pause.text = "II"
	pause.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause.focus_mode = Control.FOCUS_NONE
	pause.add_theme_stylebox_override("normal", idle_style)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -66
	pause.offset_right = -14
	pause.offset_top = 42
	pause.offset_bottom = 86
	pause.pressed.connect(func(): set_drive_paused(true))
	build_pause(root)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		set_drive_paused(not drive_paused)
		get_viewport().set_input_as_handled()
		return
	if drive_paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			live_touch_ids[event.index] = true
			assign_touch(event.index, event.position)
		else:
			live_touch_ids.erase(event.index)
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		# Ignore drag events from a touch that started before the
		# interruption. Driving resumes only with a new press.
		if live_touch_ids.has(event.index):
			assign_touch(event.index, event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			assign_touch(-1, event.position)
		else:
			fingers.erase(-1)
	refresh_touch_states()

func assign_touch(index: int, pos: Vector2) -> void:
	fingers.erase(index)
	for key in touch_zones:
		if touch_zones[key].get_global_rect().has_point(pos):
			fingers[index] = key
			if finished and key == "Drive":
				reset_drive()
			return

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		fingers.clear()
		live_touch_ids.clear()
		refresh_touch_states()

func _physics_process(dt: float) -> void:
	if drive_paused:
		return
	var gas := fingers.values().has("Drive") or Input.is_action_pressed("ui_up")
	var brake := fingers.values().has("Brake") or Input.is_action_pressed("ui_down")
	rear_detail.set_braking(brake)
	var steer := Input.get_axis("ui_left", "ui_right") + float(fingers.values().has("Right")) - float(fingers.values().has("Left"))
	if finished and Input.is_action_just_pressed("ui_up"):
		reset_drive()
	advance(dt, gas, brake, clampf(steer, -1, 1))
	if gas and distance_m > 1.0 and not verified_motion:
		verified_motion = true
		print("HD_MOVING")
		print("HD_RENDER_PROFILE %s %.2f" % ["baseline" if full_quality_test or prior_tree_layout_test or prior_field_detail_test else "optimized", get_viewport().scaling_3d_scale])
	if absf(steering) > 0.1 and speed > 1.0 and not verified_steering:
		verified_steering = true
		print("HD_STEERING")
	if brake and verified_motion and speed == 0 and not verified_braking:
		verified_braking = true
		print("HD_STOPPED")
	update_rail_shadow_budget()
	update_pose(dt)

func advance(dt: float, gas: bool, brake: bool, steer: float) -> void:
	if finished:
		return
	var limit := 12.0 if absf(lateral) > 3.4 else 23.0
	var acceleration := -11.0 if brake else (4.8 if gas else -1.8)
	speed = clampf(speed + acceleration * dt, 0, maxf(limit, speed - dt * 4))
	steering = move_toward(steering, steer * 0.45, 1.4 * dt)
	var aimed := clampf(lateral + sin(steering) * speed * dt, -5.5, 5.5)
	var previous_station := distance_m
	var next_station := minf(LENGTH, distance_m + cos(steering) * speed * dt)
	var limited := constrain_rail_contact(previous_station, next_station, aimed)
	if not is_equal_approx(aimed, limited):
		# Block crossing, lose speed, and leave room to steer back toward the lane.
		speed = maxf(0.0, speed - 12.0 * dt)
	lateral = limited
	distance_m = next_station
	if previous_station < 137.0 and distance_m >= 137.0:
		print("HD_RAIL_GATE_APPROACH")
	if previous_station < 464.0 and distance_m >= 464.0:
		print("HD_RAIL_FINISH_APPROACH")
	if previous_station < 150.0 and distance_m >= 150.0:
		print("HD_BEND_150M")
	if previous_station < 248.0 and distance_m >= 248.0:
		print("HD_RAILS_248M")
	if distance_m >= LENGTH:
		finished = true
		print("HD_ARRIVED_500M")
		speed = 0.0

func build_vehicle_contact() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.55, 5.15)
	contact_material = ShaderMaterial.new()
	contact_material.shader = preload("res://scenes/driving/vehicle_contact.gdshader")
	contact_mark = MeshInstance3D.new()
	contact_mark.name = "CarreraGroundContact"
	contact_mark.mesh = plane
	contact_mark.material_override = contact_material
	contact_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact_mark)

func update_vehicle_contact(forward: Vector3, heading: Vector3) -> void:
	if contact_mark == null:
		return
	var strength := 1.0 - smoothstep(2.45, 3.55, absf(lateral))
	contact_mark.visible = strength > 0.001
	if not contact_mark.visible:
		return
	var across := forward.cross(Vector3.UP).normalized()
	var road_normal := across.cross(forward).normalized()
	var ground_forward := heading.slide(road_normal).normalized()
	var road_center := car.position - Vector3.UP * 0.06
	var contact_origin := road_center + road_normal * 0.031 - ground_forward * 0.11
	contact_mark.transform = Transform3D(Basis.looking_at(ground_forward, road_normal), contact_origin)
	if absf(contact_strength - strength) > 0.01:
		contact_strength = strength
		contact_material.set_shader_parameter("strength", strength)

func verify_vehicle_contact() -> bool:
	for station in [0.0, 62.0, 150.0, 245.0, 475.0, LENGTH]:
		distance_m = station
		lateral = 1.7
		steering = 0.37
		update_pose(1.0)
		var direction := tangent(station)
		var normal := direction.cross(Vector3.UP).normalized().cross(direction).normalized()
		var road_center := car.position - Vector3.UP * 0.06
		if not contact_mark.visible or contact_mark.transform.basis.y.dot(normal) < 0.999:
			return false
		if absf((contact_mark.position - road_center).dot(normal) - 0.031) > 0.002:
			return false
	distance_m = 149.0
	lateral = 4.8
	update_pose(1.0)
	var fades_off_the_road := not contact_mark.visible
	reset_drive()
	return fades_off_the_road and contact_mark.visible

func update_pose(dt: float) -> void:
	var forward := tangent(distance_m)
	car.position = position_with_tangent(distance_m, lateral, forward) + Vector3.UP * 0.06
	var heading := forward.rotated(Vector3.UP, -steering)
	car.look_at(car.position + heading, Vector3.UP)
	update_vehicle_contact(forward, heading)
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -speed * dt / wheel_radius)
	var eye := car.position - forward * 6.3 + Vector3.UP * 3.0
	camera.position = camera.position.lerp(eye, minf(1, dt * 7))
	camera.look_at(car.position + forward * 4.7 + Vector3.UP * 0.8)
	if not prior_draw_distance_test:
		scenery_distance.update(camera.position)
	readout.text = "Arrived · Drive to restart" if finished else "%d km/h   ·   %d m" % [roundi(speed * 3.6), int(distance_m)]
	route_progress.value = distance_m
	if minimap != null:
		minimap.set_pose(distance_m, lateral, steering, car.position, forward, minimap_perf)

func reset_drive() -> void:
	distance_m = 0
	speed = 0
	steering = 0
	lateral = 1.7
	finished = false
	verified_motion = false
	verified_steering = false
	verified_braking = false
	last_shadow_station = -1000.0
	update_rail_shadow_budget()
	update_pose(1.0)  # Reset the existing chase camera along with the car.
	print("HD_RESTARTED")

func verify_rail_contact() -> bool:
	for side: float in [-1.0, 1.0]:
		for station: float in [0.0, 228.0, 486.0]:
			reset_drive()
			distance_m = station
			lateral = side * (RAIL_CENTER_LIMIT - 0.05)
			steering = side * 0.45
			speed = 8.0
			advance(1.0/30.0, true, false, side)
			if not is_equal_approx(lateral, side * RAIL_CENTER_LIMIT) or speed >= 8.0:
				return false
			steering = -side * 0.45
			advance(1.0/30.0, false, false, -side)
			if absf(lateral) >= RAIL_CENTER_LIMIT:
				return false
	# Open approach on the gate side, no corresponding gap on the other rail.
	if not is_equal_approx(constrain_rail_contact(146.0, 152.0, 5.1), 5.1):
		return false
	if not is_equal_approx(constrain_rail_contact(146.0, 152.0, -5.1), -RAIL_CENTER_LIMIT):
		return false
	if not is_equal_approx(constrain_rail_contact(157.9, 158.3, 5.1), RAIL_CENTER_LIMIT):
		return false
	# Steer into and back out of the opening using the normal arcade handling.
	reset_drive()
	distance_m = 145.0
	lateral = 3.5
	speed = 7.0
	steering = 0.45
	for i in range(24):
		advance(1.0/60.0, true, false, 1.0)
	if lateral < 4.65 or distance_m >= RIGHT_GATE_END:
		return false
	steering = -0.45
	for i in range(26):
		advance(1.0/60.0, false, false, -1.0)
	if lateral >= RAIL_CENTER_LIMIT or distance_m >= RIGHT_GATE_END:
		return false
	reset_drive()
	print("HD_RAILS_OK")
	print("HD_RAILS_FULL_AND_GATE_OK")
	return true

func verify_touch_interruption() -> bool:
	var drive_at := (touch_zones["Drive"] as Button).get_global_rect().get_center()
	var left_at := (touch_zones["Left"] as Button).get_global_rect().get_center()
	var brake_at := (touch_zones["Brake"] as Button).get_global_rect().get_center()
	var press := InputEventScreenTouch.new()
	press.index = 17
	press.pressed = true
	press.position = drive_at
	var steer := InputEventScreenTouch.new()
	steer.index = 18
	steer.pressed = true
	steer.position = left_at
	var stale := InputEventScreenDrag.new()
	stale.index = 17
	stale.position = drive_at
	for interruption: String in ["focus", "pause"]:
		_input(press)
		_input(steer)
		if fingers.get(17) != "Drive" or fingers.get(18) != "Left":
			return false
		if interruption == "focus":
			notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		else:
			set_drive_paused(true)
			set_drive_paused(false)
		_input(stale)
		if not fingers.is_empty():
			push_error("A touch without a fresh press reactivated Drive after " + interruption)
			return false
	_input(press)
	_input(steer)
	stale.position = brake_at
	_input(stale)
	if fingers.get(17) != "Brake" or fingers.get(18) != "Left":
		return false
	press.pressed = false
	steer.pressed = false
	_input(press)
	_input(stale)
	_input(steer)
	return fingers.is_empty()

func verify_drive() -> void:
	if not verify_touch_interruption():
		push_error("Touch interruption verification failed")
		get_tree().quit(1)
		return
	print("HD_TOUCH_INTERRUPTION_OK")
	if minimap != null:
		var map_rect := minimap.get_global_rect()
		var left_rect := (touch_zones["Left"] as Button).get_global_rect()
		if minimap.mouse_filter != Control.MOUSE_FILTER_IGNORE or map_rect.end.y >= left_rect.position.y or minimap.last_station != 0.0:
			push_error("Minimap placement or input failed")
			get_tree().quit(1)
			return
		print("HD_MINIMAP_LAYOUT_OK")
	if not sedan_baseline and (wheels.size() != 4 or rear_detail.carrera_lens == null):
		push_error("Carrera wheel or brake-lens mounting failed")
		get_tree().quit(1)
		return
	if not sedan_baseline:
		rear_detail.set_braking(true)
		var on := rear_detail.carrera_lens.emission_enabled
		rear_detail.set_braking(false)
		if not on or rear_detail.carrera_lens.emission_enabled:
			push_error("Carrera brake light did not switch cleanly")
			get_tree().quit(1)
			return
		print("HD_CARRERA_WHEELS_AND_BRAKES_OK")
	if not composition_baseline and not art_baseline and field_wall_sections != 15:
		push_error("Greenvale field wall placement failed")
		get_tree().quit(1)
		return
	if field_wall_sections > 0:
		print("HD_FIELD_WALL_OK")
	if contact_mark != null:
		if rear_detail.carrera_paint == null or not verify_vehicle_contact():
			push_error("Carrera grounding or white paint verification failed")
			get_tree().quit(1)
			return
		print("HD_CARRERA_GROUNDING_OK")
	if not verify_rail_contact():
		push_error("Greenvale guardrail collision verification failed")
		get_tree().quit(1)
		return
	for i in range(120):
		advance(1.0/60, true, false, 0.4)
	var accelerated := speed > 7.0 and lateral > 2.0
	var before := speed
	advance(0.2, false, true, 0)
	var brakes_work := speed < before
	for i in range(3600):
		advance(1.0/60, true, false, 0)
	var completed := finished and distance_m == LENGTH
	reset_drive()
	if accelerated and brakes_work and completed and distance_m == 0:
		print("HD_ROUTE_OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)
