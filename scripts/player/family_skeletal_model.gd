extends Node3D
## Runtime skeleton for the approved 0.7.0 meshes. Independent of Dawn's rig.
@export var is_makoto: bool = true
## Cache limitado de malhas imutáveis; Skin, Skeleton e poses continuam por ator.
var skeleton: Skeleton3D
var skin: Skin
var rest_global: Array[Transform3D] = []
var rest_local: Array[Transform3D] = []
var source_meshes: Array[MeshInstance3D] = []
var skinned_meshes: Array[MeshInstance3D] = []
var hips: Array[int] = []
var knees: Array[int] = []
var ankles: Array[int] = []
var shoulders: Array[int] = []
var elbows: Array[int] = []
var wrists: Array[int] = []
var hip_y: float
var upper_length: float
var lower_length: float
var phase: float = 0.0
var clock: float = 0.0
var motion_blend: float = 0.0
var run_blend: float = 0.0
var talk_blend: float = 0.0
const ANKLE_Y: float = 0.12
const KNEE_Y: float = 0.40
const ELBOW_Y: float = 1.05

func _ready() -> void:
	var begin := Time.get_ticks_usec()
	hip_y = 0.76 if is_makoto else 0.70
	upper_length = hip_y - KNEE_Y
	lower_length = KNEE_Y - ANKLE_Y
	var width: float = 0.215 if is_makoto else 0.28
	skeleton = Skeleton3D.new()
	skeleton.name = "FamilySkeleton"
	add_child(skeleton)
	_add_bone("Pelvis", -1, Vector3(0, hip_y, 0))
	_add_bone("Spine", 0, Vector3(0, hip_y + 0.10, 0))
	_add_bone("Head", 1, Vector3(0, 1.345, 0))
	for sign_value in [-1.0, 1.0]:
		var sign_x: float = sign_value
		var side: String = "L" if sign_x < 0.0 else "R"
		var x: float = sign_x * width
		var shoulder := _add_bone("Shoulder" + side, 1, Vector3(x * 0.91, 1.28, 0))
		var elbow := _add_bone("Elbow" + side, shoulder, Vector3(x * 1.34, ELBOW_Y, 0))
		var wrist := _add_bone("Wrist" + side, elbow, Vector3(x * 1.55, 0.81, 0.015))
		var hip := _add_bone("Hip" + side, 0, Vector3(x * 0.49, hip_y, 0))
		var knee := _add_bone("Knee" + side, hip, Vector3(x * 0.49, KNEE_Y, 0))
		var ankle := _add_bone("Ankle" + side, knee, Vector3(x * 0.49, ANKLE_Y, 0))
		shoulders.append(shoulder)
		elbows.append(elbow)
		wrists.append(wrist)
		hips.append(hip)
		knees.append(knee)
		ankles.append(ankle)
	skin = Skin.new()
	for i in range(rest_global.size()):
		skin.add_bind(i, rest_global[i].affine_inverse())
	var sources: Array[Node] = find_children("*", "MeshInstance3D", true, false)
	for node in sources:
		var mesh_node := node as MeshInstance3D
		if mesh_node != null and mesh_node.mesh != null:
			_bind(mesh_node)
	_sync_visibility()
	PerformanceProbe.record_operation("rig.familia", begin, "Makoto" if is_makoto else "Steve")

func _add_bone(bone_name: String, parent_index: int, position_in_model: Vector3) -> int:
	var index: int = skeleton.get_bone_count()
	var global_rest := Transform3D(Basis.IDENTITY, position_in_model)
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
	var transform_to_model: Transform3D = global_transform.affine_inverse() * source.global_transform
	var normal_basis: Basis = transform_to_model.basis.inverse().transposed()
	var cache_key: Array = [original, transform_to_model, is_makoto, str(source.name), source.get_parent() == $Head]
	var baked := MemoryLifecycle.family_meshes.get(cache_key) as ArrayMesh
	if baked == null:
		baked = ArrayMesh.new()
		var part_name := str(source.name)
		var is_head := source.get_parent() == $Head
		var part := _classify(part_name, is_head)
		for surface in range(original.get_surface_count()):
			var arrays: Array = original.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var indices := PackedInt32Array()
			var weights := PackedFloat32Array()
			indices.resize(points.size() * 4)
			weights.resize(points.size() * 4)
			for v in range(points.size()):
				var p: Vector3 = transform_to_model * points[v]
				points[v] = p
				if v < normals.size():
					normals[v] = (normal_basis * normals[v]).normalized()
				var influence: Vector4 = _influence(part, p)
				indices[v * 4 + 0] = int(influence.x)
				indices[v * 4 + 1] = int(influence.y)
				indices[v * 4 + 2] = int(influence.z)
				indices[v * 4 + 3] = 0
				weights[v * 4 + 0] = influence.w
				weights[v * 4 + 1] = (1.0 - influence.w)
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
		if MemoryLifecycle.family_meshes.size() < 512:
			MemoryLifecycle.family_meshes[cache_key] = baked
	var instance := MeshInstance3D.new()
	instance.name = "Skinned_" + str(skinned_meshes.size()) + "_" + str(source.name)
	instance.mesh = baked
	instance.material_override = source.material_override
	instance.skin = skin
	instance.skeleton = NodePath("..")
	instance.extra_cull_margin = 1.2
	skeleton.add_child(instance)
	source_meshes.append(source)
	skinned_meshes.append(instance)
	source.mesh = null

# Classificação invariável por malha, fora do laço de vértices.
func _classify(n: String, is_head: bool) -> Vector2i:
	var side := 0 if n.ends_with("L") else 1
	if is_head:
		return Vector2i(0, side)
	if n == "Neck":
		return Vector2i(1, side)
	if n.begins_with("Leg"):
		return Vector2i(2, side)
	if n.begins_with("Shoe"):
		return Vector2i(3, side)
	if n.begins_with("Hand") or n.begins_with("Watch"):
		return Vector2i(4, 0 if n.begins_with("Watch") else side)
	if n.begins_with("Arm") or n.begins_with("Sleeve"):
		return Vector2i(5, side)
	if n == "PantsHip" or n == "Belt" or n == "Buckle" or n == "ApronWaist":
		return Vector2i(6, side)
	return Vector2i(7, side)

func _influence(part: Vector2i, p: Vector3) -> Vector4:
	var side := part.y
	if part.x == 0:
		return Vector4(2, 2, 0, 1)
	if part.x == 1:
		return Vector4(1, 2, 0, 1.0 - smoothstep(1.30, 1.42, p.y))
	if part.x == 2:
		if p.y > hip_y - 0.08:
			return Vector4(0, hips[side], 0, smoothstep(hip_y - 0.08, hip_y + 0.04, p.y))
		return Vector4(hips[side], knees[side], 0, smoothstep(KNEE_Y - 0.095, KNEE_Y + 0.095, p.y))
	if part.x == 3:
		return Vector4(ankles[side], ankles[side], 0, 1)
	if part.x == 4:
		return Vector4(wrists[side], wrists[side], 0, 1)
	if part.x == 5:
		if p.y > 1.23:
			return Vector4(1, shoulders[side], 0, smoothstep(1.23, 1.34, p.y))
		if p.y < 0.89:
			return Vector4(elbows[side], wrists[side], 0, smoothstep(0.79, 0.89, p.y))
		return Vector4(shoulders[side], elbows[side], 0, smoothstep(ELBOW_Y - 0.075, ELBOW_Y + 0.075, p.y))
	if part.x == 6:
		return Vector4(0, 0, 0, 1)
	# Torso and clothing seams remain in the same neutral positions.
	return Vector4(1, 0, 0, smoothstep(hip_y + 0.14, hip_y + 0.29, p.y))

func _sync_visibility() -> void:
	for i in range(source_meshes.size()):
		skinned_meshes[i].visible = source_meshes[i].is_visible_in_tree()

func set_work_outfit(value: bool) -> void:
	$CasualTop.visible = not value
	$WorkTop.visible = value
	_sync_visibility()

func reset_pose() -> void:
	phase = 0.0
	clock = 0.0
	motion_blend = 0.0
	run_blend = 0.0
	talk_blend = 0.0
	for i in range(rest_local.size()):
		skeleton.set_bone_pose_position(i, rest_local[i].origin)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	_sync_visibility()

func _foot(p: float, stance: float, span: float, lift: float) -> Vector2:
	var u: float = fposmod(p, 1.0)
	if u < stance:
		return Vector2(span * (0.5 - u / stance), 0.0)
	var q: float = (u - stance) / (1.0 - stance)
	var z: float = lerpf(-span * 0.5, span * 0.5, smoothstep(0.0, 1.0, q))
	return Vector2(z, lift * pow(sin(PI * q), 2.0))

func _rotate(index: int, x: float, y: float = 0.0, z: float = 0.0) -> void:
	skeleton.set_bone_pose_rotation(index, Basis.from_euler(Vector3(x, y, z)).get_rotation_quaternion())

func advance_pose(delta: float, mode: int) -> void:
	# 0 idle, 1 walk, 2 run, 3 conversation; preview cycles are in-place.
	clock += delta
	var blend_step: float = minf(1.0, delta * 9.0)
	motion_blend = lerpf(motion_blend, 1.0 if mode == 1 or mode == 2 else 0.0, blend_step)
	run_blend = lerpf(run_blend, 1.0 if mode == 2 else 0.0, blend_step)
	talk_blend = lerpf(talk_blend, 1.0 if mode == 3 else 0.0, blend_step)
	phase = fposmod(phase + delta * lerpf(1.15, 1.75, run_blend), 1.0)
	var stance: float = lerpf(0.60, 0.38, run_blend)
	var span: float = lerpf(0.40, 0.52, run_blend) * motion_blend
	var lift: float = lerpf(0.08, 0.19, run_blend) * motion_blend
	# The apron is not a cloth simulation; use shorter steps in this outfit.
	if is_makoto and $WorkTop.visible:
		span *= 0.75
		lift *= 0.75
	var feet: Array[Vector2] = [_foot(phase, stance, span, lift), _foot(phase + 0.5, stance, span, lift)]
	var height: float = hip_y - motion_blend * lerpf(0.035, 0.065, run_blend)
	height += minf(feet[0].y, feet[1].y) * 0.55
	for foot in feet:
		var reach: float = upper_length + lower_length - 0.004 * motion_blend
		height = minf(height, ANKLE_Y + foot.y + sqrt(maxf(0.0, reach * reach - foot.x * foot.x)))
	skeleton.set_bone_pose_position(0, Vector3(0, height, 0))
	for i in range(2):
		var f: Vector2 = feet[i]
		var down: float = height - ANKLE_Y - f.y
		var dist: float = clampf(sqrt(down * down + f.x * f.x), absf(upper_length - lower_length) + 0.001, upper_length + lower_length)
		var a: float = atan2(-f.x, down) - acos(clampf((upper_length * upper_length + dist * dist - lower_length * lower_length) / (2.0 * upper_length * dist), -1.0, 1.0))
		var b: float = acos(clampf((dist * dist - upper_length * upper_length - lower_length * lower_length) / (2.0 * upper_length * lower_length), -1.0, 1.0))
		_rotate(hips[i], a)
		_rotate(knees[i], b)
		_rotate(ankles[i], -a - b)
		var cycle: float = cos(TAU * (phase + float(i) * 0.5))
		var arm_angle: float = cycle * lerpf(0.30, 0.65, run_blend) * motion_blend
		var elbow_angle: float = -lerpf(0.10, 0.93, run_blend) * motion_blend
		if i == 1:
			arm_angle -= talk_blend * (0.40 + 0.16 * sin(clock * 3.0))
			elbow_angle -= talk_blend * 0.55
		_rotate(shoulders[i], arm_angle)
		_rotate(elbows[i], elbow_angle)
		_rotate(wrists[i], -elbow_angle * 0.12)
	_rotate(1, -lerpf(0.035, 0.17, run_blend) * motion_blend, sin(TAU * phase) * 0.035 * motion_blend)
	_rotate(2, sin(clock * 2.0) * 0.035 * talk_blend, sin(clock * 1.5) * 0.09 * talk_blend)
	_sync_visibility()
