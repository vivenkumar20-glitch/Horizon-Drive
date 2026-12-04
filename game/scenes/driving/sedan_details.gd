extends Node3D

var lens := ShaderMaterial.new()
var braking := false
var carrera_lens: StandardMaterial3D

func attach(sedan: Node3D, carrera := false) -> void:
	sedan.add_child(self)
	if carrera:
		var car_lamps := sedan.find_child("CarreraBrakeLenses", true, false) as MeshInstance3D
		if car_lamps != null:
			carrera_lens = StandardMaterial3D.new()
			carrera_lens.albedo_color = Color("#822631")
			carrera_lens.roughness = 0.24
			carrera_lens.emission = Color("#ff3829")
			carrera_lens.emission_energy_multiplier = 1.65
			car_lamps.material_override = carrera_lens
		add_plate(Vector3(0, 0.50, 2.230))
		return
	var body := sedan.find_child("Coachwork", true, false) as MeshInstance3D
	lens.shader = preload("res://scenes/driving/rear_lens.gdshader")
	for surface in body.mesh.get_surface_count():
		var original := body.mesh.surface_get_material(surface) as StandardMaterial3D
		match original.resource_name:
			"Tail lamp lenses":
				body.set_surface_override_material(surface, lens)
			"Steel blue metallic paint", "Glazing, tinted (alpha-blended)":
				var finish := original.duplicate() as StandardMaterial3D
				if original.resource_name == "Steel blue metallic paint":
					finish.metallic = 0.48
					finish.roughness = 0.19
				else:
					finish.metallic_specular = 0.72
					finish.albedo_color.a = 0.58
				body.set_surface_override_material(surface, finish)

	add_plate(Vector3(0, 0.54, 2.483))

func add_plate(mount: Vector3) -> void:
	var face := QuadMesh.new()
	face.size = Vector2(0.52, 0.142)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = preload("res://scenes/driving/rear_plate.svg")
	enamel.roughness = 0.65
	enamel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.material = enamel
	var plate := MeshInstance3D.new()
	plate.mesh = face
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.position = mount
	add_child(plate)

func set_braking(pressed: bool) -> void:
	if pressed != braking:
		braking = pressed
		if carrera_lens != null:
			carrera_lens.emission_enabled = pressed
		else:
			lens.set_shader_parameter("braking", pressed)
