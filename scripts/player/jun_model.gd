extends Node3D
## Jun: original meshes, runtime body skin and independent facial morphs.
const FaceRig = preload("res://scripts/player/jun_face_rig.gd")
var skeleton: Skeleton3D
var skin: Skin
var rest_global: Array[Transform3D] = []
var rest_local: Array[Transform3D] = []
var sources: Array[MeshInstance3D] = []
var skinned: Array[MeshInstance3D] = []
var head_rest: Transform3D
var face_rig: Node

func _ready() -> void:
	var begin := Time.get_ticks_usec()
	head_rest = $Head.transform
	skeleton = Skeleton3D.new()
	skeleton.name = "JunSkeleton"
	add_child(skeleton)
	_add_bone("Pelvis", -1, Vector3(0, 0.755, 0))
	_add_bone("Spine", 0, Vector3(0, 0.92, 0))
	_add_bone("Head", 1, Vector3(0, 1.26, 0))
	for sign_x: float in [-1.0, 1.0]:
		var side := "L" if sign_x < 0.0 else "R"
		var shoulder := _add_bone("Shoulder" + side, 1, Vector3(sign_x * 0.20, 1.13, 0))
		var elbow := _add_bone("Elbow" + side, shoulder, Vector3(sign_x * 0.286, 0.94, 0))
		_add_bone("Wrist" + side, elbow, Vector3(sign_x * 0.324, 0.72, 0.015))
		var hip := _add_bone("Hip" + side, 0, Vector3(sign_x * 0.103, 0.755, 0))
		var knee := _add_bone("Knee" + side, hip, Vector3(sign_x * 0.103, 0.39, 0))
		_add_bone("Ankle" + side, knee, Vector3(sign_x * 0.103, 0.12, 0))
	skin = Skin.new()
	for i in range(rest_global.size()):
		skin.add_bind(i, rest_global[i].affine_inverse())
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node != null and mesh_node.mesh != null and not $Head.is_ancestor_of(mesh_node):
			_bind(mesh_node)
	PerformanceProbe.record_operation("rig.jun.corpo", begin)
	var face_begin := Time.get_ticks_usec()
	face_rig = FaceRig.new()
	add_child(face_rig)
	face_rig.call("setup", $Head)
	PerformanceProbe.record_operation("rig.jun.face", face_begin)
	reset_pose()
	PerformanceProbe.record_operation("rig.jun", begin)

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

func _bind(source: MeshInstance3D) -> void:
	var original: Mesh = source.mesh
	var to_model: Transform3D = global_transform.affine_inverse() * source.global_transform
	var normal_matrix: Basis = to_model.basis.inverse().transposed()
	var part_name := str(source.name)
	var key: Array = [original, to_model, part_name]
	var baked := MemoryLifecycle.jun_meshes.get(key) as ArrayMesh
	if baked == null:
		baked = ArrayMesh.new()
		var part := _classify(part_name)
		for surface in range(original.get_surface_count()):
			var arrays: Array = original.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var indices := PackedInt32Array()
			var weights := PackedFloat32Array()
			indices.resize(points.size() * 4)
			weights.resize(points.size() * 4)
			for v in range(points.size()):
				var p: Vector3 = to_model * points[v]
				points[v] = p
				if v < normals.size():
					normals[v] = (normal_matrix * normals[v]).normalized()
				var influence := _influence(part, p)
				indices[v * 4 + 0] = int(influence.x)
				indices[v * 4 + 1] = int(influence.y)
				indices[v * 4 + 2] = 0
				indices[v * 4 + 3] = 0
				weights[v * 4 + 0] = influence.z
				weights[v * 4 + 1] = 1.0 - influence.z
				weights[v * 4 + 2] = 0.0
				weights[v * 4 + 3] = 0.0
			arrays[Mesh.ARRAY_VERTEX] = points
			if not normals.is_empty():
				arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TANGENT] = null
			arrays[Mesh.ARRAY_BONES] = indices
			arrays[Mesh.ARRAY_WEIGHTS] = weights
			baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			baked.surface_set_material(surface, original.surface_get_material(surface))
		if MemoryLifecycle.jun_meshes.size() < 256:
			MemoryLifecycle.jun_meshes[key] = baked
	var instance := MeshInstance3D.new()
	instance.name = "Skin_" + str(skinned.size()) + "_" + str(source.name)
	instance.mesh = baked
	instance.material_override = source.material_override
	instance.skin = skin
	instance.skeleton = NodePath("..")
	instance.extra_cull_margin = 1.2
	skeleton.add_child(instance)
	sources.append(source)
	skinned.append(instance)
	source.mesh = null

func _classify(part: String) -> Vector2i:
	var offset := -1
	if part.ends_with("L") or part.begins_with("LaceL"):
		offset = 0
	elif part.ends_with("R") or part.begins_with("LaceR"):
		offset = 6
	if part == "Neck":
		return Vector2i(0, offset)
	if part.begins_with("Hand"):
		return Vector2i(1, offset)
	if part.begins_with("Shoe") or part.begins_with("Sole") or part.begins_with("Lace"):
		return Vector2i(2, offset)
	if part.begins_with("Leg"):
		return Vector2i(3, offset)
	if part.begins_with("Sleeve") or part.begins_with("Cuff") or part.begins_with("Forearm"):
		return Vector2i(4, offset)
	if part == "Hip" or part == "Belt" or part.begins_with("Buckle"):
		return Vector2i(5, offset)
	return Vector2i(6, offset)

func _influence(part: Vector2i, p: Vector3) -> Vector3:
	var offset := part.y if part.y >= 0 else (0 if p.x < 0.0 else 6)
	if part.x == 0:
		return Vector3(1, 2, 1.0 - smoothstep(1.18, 1.30, p.y))
	if part.x == 1:
		return Vector3(5 + offset, 5 + offset, 1)
	if part.x == 2:
		return Vector3(8 + offset, 8 + offset, 1)
	if part.x == 3:
		if p.y > 0.67:
			return Vector3(0, 6 + offset, smoothstep(0.67, 0.785, p.y))
		if p.y < 0.20:
			return Vector3(7 + offset, 8 + offset, smoothstep(0.10, 0.20, p.y))
		return Vector3(6 + offset, 7 + offset, smoothstep(0.31, 0.47, p.y))
	if part.x == 4:
		if p.y > 1.06:
			return Vector3(1, 3 + offset, smoothstep(1.06, 1.19, p.y))
		if p.y < 0.80:
			return Vector3(4 + offset, 5 + offset, smoothstep(0.70, 0.80, p.y))
		return Vector3(3 + offset, 4 + offset, smoothstep(0.88, 1.00, p.y))
	if part.x == 5:
		return Vector3(0, 0, 1)
	# Shirt, overshirt, buttons and tie use the same torso weight curve.
	return Vector3(1, 0, smoothstep(0.82, 1.00, p.y))

func _sync_visibility() -> void:
	for i in range(sources.size()):
		skinned[i].visible = sources[i].is_visible_in_tree()

func set_outfit(school: bool) -> void:
	$Casual.visible = not school
	$School.visible = school
	_sync_visibility()

func set_nightmare_eyes(enabled: bool, immediate: bool = false) -> void:
	if is_instance_valid(face_rig):
		face_rig.call("set_glow", enabled, immediate)

func set_expression(value: int, immediate: bool = false) -> void:
	face_rig.call("set_expression", value, immediate)

func set_blink(value: float) -> void:
	face_rig.call("set_blink", value)

func advance_face(delta: float) -> void:
	face_rig.call("advance", delta)

func reset_pose() -> void:
	for i in range(rest_local.size()):
		skeleton.set_bone_pose_position(i, rest_local[i].origin)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	$Head.transform = head_rest
	_sync_visibility()

func _rotate(index: int, angles: Vector3) -> void:
	skeleton.set_bone_pose_rotation(index, Basis.from_euler(angles).get_rotation_quaternion())

func set_test_pose(mode: int, amount: float) -> void:
	# Isolated articulation checks; no locomotion cycles in this release.
	reset_pose()
	var a := clampf(amount, 0.0, 1.0)
	match mode:
		1:
			_rotate(3, Vector3(-0.30, 0, -0.12) * a)
			_rotate(4, Vector3(-1.0, 0, 0) * a)
			_rotate(5, Vector3(0.15, 0, 0.12) * a)
			_rotate(9, Vector3(-0.22, 0, 0.12) * a)
			_rotate(10, Vector3(-0.78, 0, 0) * a)
		2:
			# Plant both feet: equal thigh/shin endpoints via two-link geometry.
			var thigh := 0.365
			var shin := 0.27
			var knee_angle := 0.68 * a
			var hip_angle := -atan2(shin * sin(knee_angle), thigh + shin * cos(knee_angle))
			var height := 0.12 + thigh * cos(hip_angle) + shin * cos(hip_angle + knee_angle)
			skeleton.set_bone_pose_position(0, Vector3(0, height, 0))
			for i in [6, 12]:
				_rotate(i, Vector3(hip_angle, 0, 0))
				_rotate(i + 1, Vector3(knee_angle, 0, 0))
				_rotate(i + 2, Vector3(-hip_angle - knee_angle, 0, 0))
		3:
			_rotate(1, Vector3(-0.05, 0.12, 0.05) * a)
			_rotate(2, Vector3(0.12, -0.42, -0.08) * a)
	# Rigid head follows the exact bone transform; facial meshes retain their local space.
	skeleton.force_update_all_bone_transforms()
	$Head.transform = skeleton.get_bone_global_pose(2) * rest_global[2].affine_inverse() * head_rest

# Deterministic in-place clips, sampled by time (including backwards seeking).
# The existing rig, weights, and facial morphs are unchanged.
const MOTION_NAMES = ["Repouso", "Caminhada", "Corrida", "Conversa", "Aceno", "Oferecer a mão", "Aproximação"]
const MOTION_LENGTHS = [4.0, 2.0 / 1.15, 2.0 / 1.75, 4.0, 3.0, 3.2, 3.2]
const THIGH_LENGTH = 0.365
const SHIN_LENGTH = 0.27
const ANKLE_HEIGHT = 0.12

func motion_duration(mode: int) -> float:
	return MOTION_LENGTHS[clampi(mode, 0, MOTION_LENGTHS.size() - 1)]

func _motion_foot(phase_value: float, stance: float, span: float, lift: float) -> Vector2:
	var u := fposmod(phase_value, 1.0)
	if u < stance:
		return Vector2(span * (0.5 - u / stance), 0.0)
	var swing := (u - stance) / (1.0 - stance)
	return Vector2(lerpf(-span * 0.5, span * 0.5, smoothstep(0.0, 1.0, swing)), lift * pow(sin(PI * swing), 2.0))

func _motion_legs(feet: Array[Vector2], height: float) -> void:
	# Limit hip height before solving both legs; no ankle target is stretched.
	for foot in feet:
		var reach := THIGH_LENGTH + SHIN_LENGTH
		height = minf(height, ANKLE_HEIGHT + foot.y + sqrt(maxf(0.0, reach * reach - foot.x * foot.x)))
	skeleton.set_bone_pose_position(0, Vector3(0, height, 0))
	for side_index in range(2):
		var foot: Vector2 = feet[side_index]
		var down := height - ANKLE_HEIGHT - foot.y
		var distance := clampf(Vector2(foot.x, down).length(), absf(THIGH_LENGTH - SHIN_LENGTH) + 0.00001, THIGH_LENGTH + SHIN_LENGTH)
		var hip_angle := atan2(-foot.x, down) - acos(clampf((THIGH_LENGTH * THIGH_LENGTH + distance * distance - SHIN_LENGTH * SHIN_LENGTH) / (2.0 * THIGH_LENGTH * distance), -1.0, 1.0))
		var knee_angle := acos(clampf((distance * distance - THIGH_LENGTH * THIGH_LENGTH - SHIN_LENGTH * SHIN_LENGTH) / (2.0 * THIGH_LENGTH * SHIN_LENGTH), -1.0, 1.0))
		var hip_index := 6 + side_index * 6
		_rotate(hip_index, Vector3(hip_angle, 0, 0))
		_rotate(hip_index + 1, Vector3(knee_angle, 0, 0))
		_rotate(hip_index + 2, Vector3(-hip_angle - knee_angle, 0, 0))

func sample_motion(mode: int, seconds: float) -> void:
	mode = clampi(mode, 0, MOTION_LENGTHS.size() - 1)
	var duration := motion_duration(mode)
	var t := clampf(seconds, 0.0, duration)
	var progress := t / duration
	var pulse := pow(sin(PI * progress), 2.0)
	reset_pose()
	if mode == 1 or mode == 2:
		var running := mode == 2
		var phase_value := progress * 2.0
		var stance := 0.38 if running else 0.60
		var span := 0.50 if running else 0.38
		var lift := 0.17 if running else 0.075
		var feet: Array[Vector2] = [_motion_foot(phase_value, stance, span, lift), _motion_foot(phase_value + 0.5, stance, span, lift)]
		var height := 0.755 - (0.065 if running else 0.035) + minf(feet[0].y, feet[1].y) * 0.5
		_motion_legs(feet, height)
		for side_index in range(2):
			var arm_index := 3 + side_index * 6
			var side_sign := -1.0 if side_index == 0 else 1.0
			var cycle := cos(TAU * (phase_value + float(side_index) * 0.5))
			_rotate(arm_index, Vector3(cycle * (0.60 if running else 0.29), 0, side_sign * 0.045))
			_rotate(arm_index + 1, Vector3(-0.82 if running else -0.13, 0, 0))
			_rotate(arm_index + 2, Vector3(0.08 if running else 0.02, 0, 0))
		_rotate(1, Vector3(0.15 if running else 0.035, sin(TAU * phase_value) * 0.035, 0))
		_rotate(2, Vector3(-0.11 if running else -0.025, 0, 0))
	else:
		# Feet remain planted during gestures and subtle breathing.
		var planted: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
		var dip := 0.006 * pulse
		if mode == 6:
			dip += 0.024 * pulse
		_motion_legs(planted, 0.755 - dip)
		match mode:
			0:
				_rotate(1, Vector3(0.012 * sin(TAU * progress), 0, 0.010 * sin(TAU * progress)))
				_rotate(2, Vector3(0, 0.055 * sin(TAU * progress), 0))
			3:
				_rotate(1, Vector3(0.025 * pulse, 0.08 * pulse * sin(TAU * progress), 0))
				_rotate(2, Vector3(0.09 * pulse * sin(TAU * progress * 2.0), 0.06 * pulse, 0))
				_rotate(9, Vector3(-0.40 * pulse, 0, 0.16 * pulse))
				_rotate(10, Vector3(-0.80 * pulse, 0, 0))
				_rotate(11, Vector3(0.12 * pulse, 0.12 * pulse * sin(TAU * progress * 2.0), 0))
			4:
				_rotate(9, Vector3(-0.25, 0, 0.80) * pulse)
				_rotate(10, Vector3(-1.35, 0, 0) * pulse)
				_rotate(11, Vector3(0, 0, 0.40 * sin(TAU * progress * 3.0)) * pulse)
				_rotate(2, Vector3(-0.06, 0.08, 0.07) * pulse)
			5:
				_rotate(9, Vector3(-0.90, 0, 0.12) * pulse)
				_rotate(10, Vector3(-0.48, 0, 0) * pulse)
				_rotate(11, Vector3(0.12, -0.20, 0) * pulse)
				_rotate(2, Vector3(0.10, 0, 0.04) * pulse)
			6:
				_rotate(1, Vector3(0.20, 0, 0) * pulse)
				_rotate(2, Vector3(-0.09, 0, 0.08) * pulse)
				_rotate(3, Vector3(-0.22, 0, -0.06) * pulse)
				_rotate(9, Vector3(-0.22, 0, 0.06) * pulse)
				_rotate(4, Vector3(-0.26, 0, 0) * pulse)
				_rotate(10, Vector3(-0.26, 0, 0) * pulse)
	skeleton.force_update_all_bone_transforms()
	$Head.transform = skeleton.get_bone_global_pose(2) * rest_global[2].affine_inverse() * head_rest
