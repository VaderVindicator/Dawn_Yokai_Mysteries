extends Node3D
## Independent creature rig; +Y up, +Z front. No narrative state.
var skeleton: Skeleton3D
var skin: Skin
var rest_global: Array[Transform3D] = []
var rest_local: Array[Transform3D] = []
var emissive: Array[StandardMaterial3D] = []
var emission_levels: Array[float] = []

func _ready() -> void:
	var begin := Time.get_ticks_usec()
	var originals: Array[Node] = get_children()
	skeleton = Skeleton3D.new()
	skeleton.name = "CreatureSkeleton"
	add_child(skeleton)
	_add_bone("Pelvis", -1, Vector3(0, 1.18, 0))
	_add_bone("Spine", 0, Vector3(0, 1.55, 0))
	_add_bone("Neck", 1, Vector3(0, 1.94, 0))
	_add_bone("Head", 2, Vector3(0, 2.12, 0))
	for side_index in range(2):
		var sign_x := -1.0 if side_index == 0 else 1.0
		var side := "L" if side_index == 0 else "R"
		var shoulder := _add_bone("Shoulder" + side, 1, Vector3(sign_x * 0.28, 1.85, 0))
		var elbow := _add_bone("Elbow" + side, shoulder, Vector3(sign_x * 0.355, 1.48, 0))
		_add_bone("Wrist" + side, elbow, Vector3(sign_x * 0.435, 1.01, 0))
		var hip := _add_bone("Hip" + side, 0, Vector3(sign_x * 0.145, 1.18, 0))
		var knee := _add_bone("Knee" + side, hip, Vector3(sign_x * 0.145, 0.69, 0))
		_add_bone("Ankle" + side, knee, Vector3(sign_x * 0.145, 0.12, 0))
	skin = Skin.new()
	for i in range(rest_global.size()):
		skin.add_bind(i, rest_global[i].affine_inverse())
	for child in originals:
		var source := child as MeshInstance3D
		if source != null and source.mesh != null:
			_bind(source)
	reset_pose()
	PerformanceProbe.record_operation("rig.criatura", begin)

func _add_bone(bone_name: String, parent_index: int, model_position: Vector3) -> int:
	var index := skeleton.get_bone_count()
	var global_rest := Transform3D(Basis.IDENTITY, model_position)
	var local_rest: Transform3D = global_rest if parent_index < 0 else rest_global[parent_index].affine_inverse() * global_rest
	skeleton.add_bone(bone_name)
	skeleton.set_bone_parent(index, parent_index)
	skeleton.set_bone_rest(index, local_rest)
	skeleton.set_bone_pose_position(index, local_rest.origin)
	skeleton.set_bone_pose_rotation(index, Quaternion.IDENTITY)
	rest_global.append(global_rest)
	rest_local.append(local_rest)
	return index

func _classify(source: MeshInstance3D) -> Vector2i:
	if source.is_in_group("Head"):
		return Vector2i(0, 0)
	if source.is_in_group("Neck"):
		return Vector2i(1, 0)
	var offset := 6 if source.is_in_group("ArmR") or source.is_in_group("HandR") or source.is_in_group("LegR") or source.is_in_group("FootR") else 0
	if source.is_in_group("HandL") or source.is_in_group("HandR"):
		return Vector2i(2, offset)
	if source.is_in_group("FootL") or source.is_in_group("FootR"):
		return Vector2i(3, offset)
	if source.is_in_group("ArmL") or source.is_in_group("ArmR"):
		return Vector2i(4, offset)
	if source.is_in_group("LegL") or source.is_in_group("LegR"):
		return Vector2i(5, offset)
	return Vector2i(6, offset)

func _influence(part: Vector2i, point: Vector3) -> Vector3:
	var offset := part.y
	if part.x == 0:
		return Vector3(3, 3, 1)
	if part.x == 1:
		if point.y > 2.02:
			return Vector3(3, 2, smoothstep(2.02, 2.14, point.y))
		return Vector3(2, 1, smoothstep(1.86, 2.02, point.y))
	if part.x == 2:
		return Vector3(6 + offset, 6 + offset, 1)
	if part.x == 3:
		return Vector3(9 + offset, 9 + offset, 1)
	if part.x == 4:
		if point.y > 1.73:
			return Vector3(1, 4 + offset, smoothstep(1.73, 1.91, point.y))
		if point.y < 1.12:
			return Vector3(5 + offset, 6 + offset, smoothstep(0.99, 1.12, point.y))
		return Vector3(4 + offset, 5 + offset, smoothstep(1.38, 1.60, point.y))
	if part.x == 5:
		if point.y > 1.07:
			return Vector3(0, 7 + offset, smoothstep(1.07, 1.26, point.y))
		if point.y < 0.24:
			return Vector3(8 + offset, 9 + offset, smoothstep(0.12, 0.24, point.y))
		return Vector3(7 + offset, 8 + offset, smoothstep(0.57, 0.81, point.y))
	return Vector3(1, 0, smoothstep(1.30, 1.72, point.y))

func _bind(source: MeshInstance3D) -> void:
	var original: Mesh = source.mesh
	var part := _classify(source)
	var baked := ArrayMesh.new()
	for surface in range(original.get_surface_count()):
		var arrays: Array = original.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices := PackedInt32Array()
		var weights := PackedFloat32Array()
		indices.resize(points.size() * 4)
		weights.resize(points.size() * 4)
		for v in range(points.size()):
			var influence := _influence(part, points[v])
			indices[v * 4 + 0] = int(influence.x)
			indices[v * 4 + 1] = int(influence.y)
			indices[v * 4 + 2] = 0
			indices[v * 4 + 3] = 0
			weights[v * 4 + 0] = influence.z
			weights[v * 4 + 1] = 1.0 - influence.z
			weights[v * 4 + 2] = 0.0
			weights[v * 4 + 3] = 0.0
		arrays[Mesh.ARRAY_BONES] = indices
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.name = "Skin_" + str(source.name)
	instance.mesh = baked
	instance.skin = skin
	instance.skeleton = NodePath("..")
	instance.extra_cull_margin = 2.0
	var material := source.material_override as StandardMaterial3D
	if material != null and material.emission_enabled:
		var unique_material := material.duplicate() as StandardMaterial3D
		emissive.append(unique_material)
		emission_levels.append(unique_material.emission_energy_multiplier)
		instance.material_override = unique_material
	else:
		instance.material_override = source.material_override
	skeleton.add_child(instance)
	source.visible = false

func set_energy(amount: float) -> void:
	for i in range(emissive.size()):
		emissive[i].emission_energy_multiplier = emission_levels[i] * clampf(amount, 0.0, 1.0)

func reset_pose() -> void:
	for i in range(rest_local.size()):
		skeleton.set_bone_pose_position(i, rest_local[i].origin)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
		skeleton.set_bone_pose_scale(i, Vector3.ONE)

func _rotate(index: int, angles: Vector3) -> void:
	skeleton.set_bone_pose_rotation(index, Basis.from_euler(angles).get_rotation_quaternion())

func set_test_pose(mode: int, amount: float) -> void:
	reset_pose()
	var a := clampf(amount, 0.0, 1.0)
	match mode:
		1:
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				var shoulder := 4 + i * 6
				_rotate(shoulder, Vector3(-0.34, 0, side * 0.48) * a)
				_rotate(shoulder + 1, Vector3(-0.86, 0, 0) * a)
				_rotate(shoulder + 2, Vector3(0.18, side * 0.24, 0) * a)
		2:
			var thigh := 0.49
			var shin := 0.57
			var knee_angle := 0.85 * a
			var hip_angle := -atan2(shin * sin(knee_angle), thigh + shin * cos(knee_angle))
			var hip_height := 0.12 + thigh * cos(hip_angle) + shin * cos(hip_angle + knee_angle)
			skeleton.set_bone_pose_position(0, Vector3(0, hip_height, 0))
			for i in [7, 13]:
				_rotate(i, Vector3(hip_angle, 0, 0))
				_rotate(i + 1, Vector3(knee_angle, 0, 0))
				_rotate(i + 2, Vector3(-hip_angle - knee_angle, 0, 0))
		3:
			_rotate(1, Vector3(-0.10, 0.18, 0.10) * a)
			_rotate(2, Vector3(0.08, -0.16, 0) * a)
			_rotate(3, Vector3(0.12, -0.35, -0.08) * a)
	skeleton.force_update_all_bone_transforms()

# Deterministic clips, reusable by the opening without depending on frame delta.
const MOTION_NAMES = ["Respiração ameaçadora", "Inclinação da cabeça", "Abertura dos braços", "Emergência"]
const MOTION_LENGTHS = [4.0, 4.0, 4.0, 5.0]

func motion_duration(mode: int) -> float:
	return MOTION_LENGTHS[clampi(mode, 0, MOTION_LENGTHS.size() - 1)]

func sample_motion(mode: int, seconds: float) -> void:
	mode = clampi(mode, 0, MOTION_LENGTHS.size() - 1)
	var u := clampf(seconds / motion_duration(mode), 0.0, 1.0)
	var pulse := pow(sin(PI * u), 2.0)
	var breath := sin(TAU * u)
	var spread := 0.0
	var crouch := 0.10 * pulse
	var neck_tilt := 0.035 * breath
	var head_tilt := 0.025 * breath
	var spine_pitch := -0.035 * breath
	var head_yaw := 0.0
	match mode:
		1:
			neck_tilt += 0.17 * pulse
			head_tilt += 0.24 * pulse
			head_yaw = -0.22 * pulse
		2:
			spread = pulse
			crouch += 0.20 * pulse
			spine_pitch -= 0.09 * pulse
		3:
			# Hunched at the start, rising gradually into the final silhouette.
			var rise := smoothstep(0.08, 0.82, u)
			spread = 0.70 * smoothstep(0.12, 0.8, u)
			crouch = 0.68 * (1.0 - rise)
			spine_pitch = 0.26 * (1.0 - rise) - 0.08 * rise
			neck_tilt = -0.12 * (1.0 - rise)
			head_tilt = 0.12 * rise
	reset_pose()
	# Two-link symmetric flexion: fixed ankles and neutral foot orientation.
	var hip_angle := -atan2(0.57 * sin(crouch), 0.49 + 0.57 * cos(crouch))
	var hip_height := 0.12 + 0.49 * cos(hip_angle) + 0.57 * cos(hip_angle + crouch)
	skeleton.set_bone_pose_position(0, Vector3(0, hip_height, 0))
	for i in [7, 13]:
		_rotate(i, Vector3(hip_angle, 0, 0))
		_rotate(i + 1, Vector3(crouch, 0, 0))
		_rotate(i + 2, Vector3(-hip_angle - crouch, 0, 0))
	_rotate(1, Vector3(spine_pitch, 0, 0))
	_rotate(2, Vector3(0.04 * breath, 0, neck_tilt))
	_rotate(3, Vector3(-0.05 * breath, head_yaw, head_tilt))
	for side_index in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var arm := 4 + side_index * 6
		_rotate(arm, Vector3(-0.12 * spread, 0, side * (0.035 * pulse + 0.80 * spread)))
		_rotate(arm + 1, Vector3(-0.38 * spread, 0, side * 0.06 * spread))
		_rotate(arm + 2, Vector3(0.12 * spread, side * 0.22 * spread, side * 0.07 * spread))
	skeleton.force_update_all_bone_transforms()
