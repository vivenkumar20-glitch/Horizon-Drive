extends RefCounted

# Keep the original quantized child transforms. Scale the detailed mesh down
# toward its planted origin only in the transition band, individually per plant.
class DetailBatch:
	var mesh: MultiMesh
	var roots: Array[Transform3D]
	var child: Transform3D
	var center: Vector3
	var radius: float
	var end: float
	var previous_zone := -2
	var applied_scales := PackedFloat32Array()

	func update(eye: Vector3, skip_unchanged: bool) -> void:
		var d := center.distance_to(eye)
		var zone := 0
		if d + radius < end - 10.0:
			zone = -1
		elif d - radius > end:
			zone = 1
		if zone != 0 and zone == previous_zone:
			return
		previous_zone = zone
		# The engine culls this entire batch once it is beyond all its roots.
		if zone == 1:
			mesh.visible_instance_count = 0
			return
		if mesh.visible_instance_count != -1:
			mesh.visible_instance_count = -1
		for i in roots.size():
			var pose := roots[i]
			var weight := 1.0 - smoothstep(end - 10.0, end, eye.distance_to(pose.origin))
			var scale := maxf(weight, 0.001)
			# Interior plants remain at 1.0 and need no GPU buffer upload.
			if skip_unchanged and scale == applied_scales[i]:
				continue
			applied_scales[i] = scale
			pose.basis = pose.basis.scaled(Vector3.ONE * scale)
			mesh.set_instance_transform(i, pose * child)

var details: Array[DetailBatch] = []
var cards: Dictionary = {}
var last_eye := Vector3.INF
var skip_unchanged_uploads := true

func register(group: MultiMeshInstance3D, roots: Array[Transform3D], child: Transform3D, cutoff: float) -> void:
	var entry := DetailBatch.new()
	entry.mesh = group.multimesh
	entry.roots = roots
	entry.applied_scales.resize(roots.size())
	entry.applied_scales.fill(1.0)
	entry.child = child
	entry.end = cutoff
	var bounds := entry.mesh.get_aabb()
	group.custom_aabb = bounds
	entry.center = bounds.get_center()
	for pose in roots:
		entry.radius = maxf(entry.radius, pose.origin.distance_to(entry.center))
	group.visibility_range_end = cutoff + entry.radius + 3.0
	details.append(entry)

func update(eye: Vector3) -> void:
	if eye.distance_squared_to(last_eye) < 0.36:
		return
	last_eye = eye
	for entry in details:
		entry.update(eye, skip_unchanged_uploads)

func collect(texture: Texture2D, poses: Array[Transform3D], box: AABB, near_end: float, far_end: float) -> void:
	if not cards.has(texture):
		cards[texture] = []
	for pose in poses:
		var size := pose.basis.get_scale()
		var base := pose * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		var card := Transform3D(Basis.from_scale(Vector3(box.size.x * size.x, box.size.y * size.y, 1.0)), base)
		cards[texture].append([card, Color(near_end / 256.0, far_end / 256.0, 0, 0)])

func install(parent: Node3D) -> void:
	for texture: Texture2D in cards:
		var material := ShaderMaterial.new()
		material.shader = preload("res://scenes/driving/distant_plant.gdshader")
		material.set_shader_parameter("portrait", texture)
		var quad := QuadMesh.new()
		quad.material = material
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = quad
		batch.instance_count = cards[texture].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, cards[texture][i][0])
			batch.set_instance_custom_data(i, cards[texture][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 8.0
		parent.add_child(node)
	cards.clear()
