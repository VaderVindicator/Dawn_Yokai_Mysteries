extends RefCounted
## Native skeleton, skin bindings and joint drivers retained for cinematic compatibility.
## Cache limitado de malhas imutáveis; Skin, Skeleton e poses continuam por ator.
var skeleton: Skeleton3D
var drivers: Array[Node3D] = []
var rest_global: Array[Transform3D] = []
var skin: Skin
var source_meshes: Array[MeshInstance3D] = []
var skinned_meshes: Array[MeshInstance3D] = []
var ankles: Array[Node3D] = []
const ANKLE_Y := -0.215
const SKIRT_SHADER = preload("res://assets/characters/dawn/skirt_clearance.gdshader")
const SKIRT_MESH = preload("res://assets/characters/dawn/meshes/skirt_adaptive054.obj")
var skirt_sources: Array[MeshInstance3D] = []
var skirt_material: ShaderMaterial
var skirt_hips: Array[Node3D] = []
var skirt_knees: Array[Node3D] = []

func setup(model: Node3D) -> void:
	var begin := Time.get_ticks_usec()
	var body: Node3D = model.get_node("Body")
	var upper: Node3D = body.get_node("UpperBody")
	skeleton = Skeleton3D.new()
	skeleton.name = "DawnSkeleton"
	model.add_child(skeleton)
	_add_bone(body, "Pelvis", -1)
	_add_bone(upper, "Spine", 0)
	_add_bone(upper.get_node("Head"), "Head", 1)
	for side in ["Left", "Right"]:
		var arm: Node3D = upper.get_node(str(side) + "Arm")
		var elbow: Node3D = arm.get_node("Elbow")
		var ai := _add_bone(arm, str(side) + "Shoulder", 1)
		_add_bone(elbow, str(side) + "Elbow", ai)
		var leg: Node3D = body.get_node(str(side) + "Leg")
		var knee: Node3D = leg.get_node("Knee")
		var li := _add_bone(leg, str(side) + "Hip", 0)
		var ki := _add_bone(knee, str(side) + "Knee", li)
		skirt_hips.append(leg)
		skirt_knees.append(knee)
		var ankle := Node3D.new()
		ankle.name = "Ankle"
		knee.add_child(ankle)
		ankle.position.y = ANKLE_Y
		ankles.append(ankle)
		_add_bone(ankle, str(side) + "Ankle", ki)
		# Preserve the exact neutral geometry, moving only the shoe assembly to the ankle.
		for group_name in ["pajamas", "school", "cardigan", "casual"]:
			var old := knee.get_node("Outfit_" + str(group_name)) as Node3D
			var group := Node3D.new()
			group.name = old.name
			group.visible = old.visible
			ankle.add_child(group)
			for child in old.get_children():
				if str(child.name) in ["Slipper", "Loafer", "LoaferBand", "Sneaker", "Sole", "ToeCap", "Lace0", "Lace1", "Lace2"]:
					(child as Node3D).reparent(group, true)
	skin = Skin.new()
	for i in range(drivers.size()):
		skin.add_bind(i, rest_global[i].affine_inverse())
	for side in ["Left", "Right"]:
		var arm: Node3D = upper.get_node(str(side) + "Arm")
		var elbow: Node3D = arm.get_node("Elbow")
		var leg: Node3D = body.get_node(str(side) + "Leg")
		var knee: Node3D = leg.get_node("Knee")
		var ankle: Node3D = knee.get_node("Ankle")
		var ai := drivers.find(arm)
		var ei := drivers.find(elbow)
		var li := drivers.find(leg)
		var ki := drivers.find(knee)
		var fi := drivers.find(ankle)
		for outfit in ["pajamas", "school", "cardigan", "casual"]:
			var group: String = "Outfit_" + str(outfit)
			if outfit != "casual":
				_bind_mesh(model, arm.get_node_or_null(group + "/FlexSleeve") as MeshInstance3D, ai, ei, -0.175, 0.065)
			else:
				_bind_mesh(model, arm.get_node_or_null(group + "/Sleeve") as MeshInstance3D, ai, ei, -0.175, 0.055)
				_bind_mesh(model, elbow.get_node_or_null(group + "/Forearm") as MeshInstance3D, ai, ei, -0.175, 0.055)
			if outfit == "pajamas":
				_bind_mesh(model, leg.get_node_or_null(group + "/FlexPants") as MeshInstance3D, li, ki, -0.230625, 0.08)
			else:
				_bind_mesh(model, leg.get_node_or_null(group + "/UpperLeg") as MeshInstance3D, li, ki, -0.230625, 0.065)
				_bind_mesh(model, knee.get_node_or_null(group + "/LowerLeg") as MeshInstance3D, li, ki, -0.230625, 0.065)
				# Socks blend at ankle to follow the shoe without twisting the whole shin.
				_bind_mesh(model, knee.get_node_or_null(group + "/KneeSock") as MeshInstance3D, ki, fi, ANKLE_Y, 0.05)
				_bind_mesh(model, knee.get_node_or_null(group + "/Sock") as MeshInstance3D, ki, fi, ANKLE_Y, 0.05)
	_setup_skirts(body)
	sync()
	PerformanceProbe.record_operation("rig.dawn", begin)

func _setup_skirts(body: Node3D) -> void:
	# A per-model material prevents the preview and gameplay actors sharing pose data.
	skirt_material = ShaderMaterial.new()
	skirt_material.shader = SKIRT_SHADER
	for outfit in ["school", "cardigan"]:
		var source := body.get_node_or_null("Outfit_" + str(outfit) + "/PleatedSkirt") as MeshInstance3D
		if source == null:
			continue
		var original_material := source.material_override as StandardMaterial3D
		if original_material != null:
			skirt_material.set_shader_parameter("fabric_color", original_material.albedo_color)
		source.mesh = SKIRT_MESH
		source.material_override = skirt_material
		source.extra_cull_margin = 0.35
		skirt_sources.append(source)

func _sync_skirts() -> void:
	if skirt_material == null or skirt_sources.is_empty():
		return
	var active: MeshInstance3D = null
	for source in skirt_sources:
		if source.is_visible_in_tree():
			active = source
			break
	if active == null:
		return
	var bend := 0.0
	for i in range(2):
		var prefix := "left_" if i == 0 else "right_"
		skirt_material.set_shader_parameter(prefix + "hip", active.to_local(skirt_hips[i].global_position))
		skirt_material.set_shader_parameter(prefix + "knee", active.to_local(skirt_knees[i].global_position))
		skirt_material.set_shader_parameter(prefix + "ankle", active.to_local(ankles[i].global_position))
		bend = maxf(bend, maxf(absf(skirt_hips[i].rotation.x), absf(skirt_knees[i].rotation.x)))
	# Fade smoothly to the original silhouette near the neutral pose.
	skirt_material.set_shader_parameter("pose_amount", smoothstep(0.0, 0.12, bend))

func _add_bone(driver: Node3D, bone_name: String, parent_index: int) -> int:
	var i := drivers.size()
	drivers.append(driver)
	skeleton.add_bone(bone_name)
	skeleton.set_bone_parent(i, parent_index)
	skeleton.set_bone_rest(i, driver.transform)
	rest_global.append(driver.transform if parent_index == -1 else rest_global[parent_index] * driver.transform)
	return i

func _bind_mesh(model: Node3D, source: MeshInstance3D, first: int, second: int, joint_y: float, width: float) -> void:
	if source == null or source.mesh == null:
		return
	var original: Mesh = source.mesh
	var transform_to_rig := model.global_transform.affine_inverse() * source.global_transform
	var cache_key: Array = [original, transform_to_rig, first, second, joint_y, width, rest_global[first]]
	var baked := MemoryLifecycle.dawn_meshes.get(cache_key) as ArrayMesh
	if baked == null:
		baked = ArrayMesh.new()
		var normal_basis := transform_to_rig.basis.inverse().transposed()
		var inverse_first := rest_global[first].affine_inverse()
		for s in range(original.get_surface_count()):
			var arrays: Array = original.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var indices := PackedInt32Array()
			var weights := PackedFloat32Array()
			indices.resize(points.size() * 4)
			weights.resize(points.size() * 4)
			for v in range(points.size()):
				var point := transform_to_rig * points[v]
				var relative := inverse_first * point
				var w := 1.0 - smoothstep(joint_y - width, joint_y + width, relative.y)
				points[v] = point
				if v < normals.size():
					normals[v] = (normal_basis * normals[v]).normalized()
				indices[v * 4 + 0] = first
				indices[v * 4 + 1] = second
				indices[v * 4 + 2] = 0
				indices[v * 4 + 3] = 0
				weights[v * 4 + 0] = 1.0 - w
				weights[v * 4 + 1] = w
				weights[v * 4 + 2] = 0.0
				weights[v * 4 + 3] = 0.0
			arrays[Mesh.ARRAY_VERTEX] = points
			if not normals.is_empty():
				arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TANGENT] = null
			arrays[Mesh.ARRAY_BONES] = indices
			arrays[Mesh.ARRAY_WEIGHTS] = weights
			baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			baked.surface_set_material(s, original.surface_get_material(s))
		if MemoryLifecycle.dawn_meshes.size() < 256:
			MemoryLifecycle.dawn_meshes[cache_key] = baked
	var instance := MeshInstance3D.new()
	instance.name = "Skin_" + str(skinned_meshes.size()) + "_" + str(source.name)
	instance.mesh = baked
	instance.material_override = source.material_override
	instance.skin = skin
	instance.skeleton = NodePath("..")
	instance.extra_cull_margin = 1.0
	skeleton.add_child(instance)
	source_meshes.append(source)
	skinned_meshes.append(instance)
	source.mesh = null # Keep original hierarchy and visibility as the outfit controller.

func sync() -> void:
	if not is_instance_valid(skeleton):
		return
	for i in range(drivers.size()):
		var t := drivers[i].transform
		skeleton.set_bone_pose_position(i, t.origin)
		skeleton.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(i, t.basis.get_scale())
	for i in range(source_meshes.size()):
		skinned_meshes[i].visible = source_meshes[i].is_visible_in_tree()

	_sync_skirts()
