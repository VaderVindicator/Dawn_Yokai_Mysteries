extends Node
## Geometria facial imutável; pesos e materiais continuam por instância.
## Surface-aware morphs for the original curved eye and mouth patches.
const PROFILE_MIN: float = -0.29
const PROFILE_STEP: float = 0.005
const PROFILE = [
	Vector3(0.08250895, 0.20935909, 0.19100037),
	Vector3(0.08359633, 0.21655528, 0.19586261),
	Vector3(0.08437480, 0.22318123, 0.20043182),
	Vector3(0.08482707, 0.22930992, 0.20478735),
	Vector3(0.08496427, 0.23500883, 0.20901839),
	Vector3(0.08480482, 0.24020990, 0.21294877),
	Vector3(0.08424484, 0.24498725, 0.21659497),
	Vector3(0.08345342, 0.24940372, 0.21996799),
	Vector3(0.08248878, 0.25352889, 0.22313114),
	Vector3(0.08138264, 0.25740684, 0.22611649),
	Vector3(0.08019351, 0.26106832, 0.22895051),
	Vector3(0.07892279, 0.26453813, 0.23164976),
	Vector3(0.07761321, 0.26783111, 0.23422923),
	Vector3(0.07626499, 0.27096516, 0.23669980),
	Vector3(0.07490848, 0.27394528, 0.23906940),
	Vector3(0.07354557, 0.27678595, 0.24134636),
	Vector3(0.07219792, 0.27948717, 0.24353440),
	Vector3(0.07087221, 0.28205830, 0.24563954),
	Vector3(0.06958024, 0.28450082, 0.24766427),
	Vector3(0.06834033, 0.28681209, 0.24961001),
	Vector3(0.06714962, 0.28900325, 0.25148165),
	Vector3(0.06604290, 0.29105888, 0.25327566),
	Vector3(0.06501116, 0.29298739, 0.25499516),
	Vector3(0.06401846, 0.29486577, 0.25667274),
	Vector3(0.06306052, 0.29670922, 0.25831624),
	Vector3(0.06212689, 0.29851312, 0.25992325),
	Vector3(0.06120523, 0.30028823, 0.26149852),
	Vector3(0.06029898, 0.30202898, 0.26304058),
	Vector3(0.05940436, 0.30371885, 0.26454120),
	Vector3(0.05852176, 0.30536592, 0.26600547),
	Vector3(0.05764870, 0.30695686, 0.26742648),
	Vector3(0.05678351, 0.30848637, 0.26880173),
	Vector3(0.05592646, 0.30996049, 0.27013491),
	Vector3(0.05507467, 0.31135733, 0.27141440),
	Vector3(0.05422849, 0.31268987, 0.27264713),
	Vector3(0.05338671, 0.31394681, 0.27382746),
	Vector3(0.05254729, 0.31510952, 0.27494553),
	Vector3(0.05171110, 0.31620247, 0.27601340),
	Vector3(0.05087606, 0.31719226, 0.27701497),
	Vector3(0.05004126, 0.31808021, 0.27794927),
	Vector3(0.04920703, 0.31888514, 0.27882497),
	Vector3(0.04837093, 0.31954295, 0.27961474),
	Vector3(0.04753341, 0.32011323, 0.28033560),
	Vector3(0.04669334, 0.32056572, 0.28098253),
	Vector3(0.04584832, 0.32081267, 0.28152713),
	Vector3(0.04499915, 0.32096571, 0.28198800),
	Vector3(0.04414414, 0.32107686, 0.28241113),
	Vector3(0.04328116, 0.32116452, 0.28282316),
	Vector3(0.04241136, 0.32123388, 0.28321416),
	Vector3(0.04153804, 0.32129992, 0.28359386),
	Vector3(0.04066068, 0.32136624, 0.28396594),
	Vector3(0.03978060, 0.32142929, 0.28432675),
	Vector3(0.03890097, 0.32148879, 0.28467397),
	Vector3(0.03802049, 0.32154528, 0.28500977),
	Vector3(0.03714164, 0.32159848, 0.28533180),
	Vector3(0.03626649, 0.32164825, 0.28563855),
	Vector3(0.03539387, 0.32169516, 0.28593251),
	Vector3(0.03452713, 0.32173862, 0.28620954),
	Vector3(0.03366687, 0.32177885, 0.28647029),
	Vector3(0.03281303, 0.32181618, 0.28671595),
	Vector3(0.03196942, 0.32184976, 0.28694056),
	Vector3(0.03113490, 0.32188047, 0.28714910),
	Vector3(0.03031140, 0.32190795, 0.28733843),
	Vector3(0.02950243, 0.32193138, 0.28750250),
	Vector3(0.02870583, 0.32195236, 0.28765138),
	Vector3(0.02792582, 0.32196928, 0.28777299),
	Vector3(0.02716407, 0.32198249, 0.28786978),
	Vector3(0.02641931, 0.32199356, 0.28795174),
	Vector3(0.02569941, 0.32199661, 0.28797947),
	Vector3(0.02500250, 0.32195999, 0.28796190),
	Vector3(0.02433088, 0.32187874, 0.28792205),
	Vector3(0.02369134, 0.32171487, 0.28783134),
	Vector3(0.02308054, 0.32129822, 0.28757662),
	Vector3(0.02249230, 0.32076029, 0.28724533),
	Vector3(0.02192537, 0.32011261, 0.28684721),
	Vector3(0.02137719, 0.31930278, 0.28634661),
	Vector3(0.02084053, 0.31840628, 0.28578938),
	Vector3(0.02031742, 0.31737788, 0.28514586),
	Vector3(0.01980081, 0.31624538, 0.28443260),
	Vector3(0.01928711, 0.31502533, 0.28365874),
	Vector3(0.01877669, 0.31369753, 0.28281009),
	Vector3(0.01826002, 0.31229693, 0.28190767),
	Vector3(0.01773921, 0.31080799, 0.28094001),
	Vector3(0.01720722, 0.30924676, 0.27991580),
	Vector3(0.01665892, 0.30762475, 0.27884087),
	Vector3(0.01609391, 0.30593519, 0.27770906),
	Vector3(0.01550243, 0.30420166, 0.27653335),
	Vector3(0.01488404, 0.30241597, 0.27530699),
	Vector3(0.01423039, 0.30059724, 0.27403913),
	Vector3(0.01353670, 0.29875734, 0.27274321),
	Vector3(0.01279602, 0.29688453, 0.27139175),
	Vector3(0.01199612, 0.29498599, 0.26996919),
	Vector3(0.01113229, 0.29304372, 0.26845154),
	Vector3(0.01020192, 0.29096158, 0.26669881),
	Vector3(0.00919500, 0.28873262, 0.26466556),
	Vector3(0.00813316, 0.28637072, 0.26242816),
	Vector3(0.00701076, 0.28386069, 0.25994859),
	Vector3(0.00584052, 0.28120905, 0.25726502),
	Vector3(0.00462364, 0.27840766, 0.25437069),
	Vector3(0.00336666, 0.27545260, 0.25127441),
	Vector3(0.00207580, 0.27233930, 0.24798706),
	Vector3(0.00075424, 0.26905664, 0.24450238),
	Vector3(-0.00058903, 0.26559943, 0.24083681),
	Vector3(-0.00195123, 0.26195151, 0.23697991),
	Vector3(-0.00332195, 0.25810290, 0.23294577),
	Vector3(-0.00469628, 0.25403204, 0.22872489),
	Vector3(-0.00606323, 0.24972010, 0.22432484),
	Vector3(-0.00741144, 0.24513618, 0.21973948),
	Vector3(-0.00872618, 0.24025412, 0.21496920),
]
const TARGETS = ["Smile", "Surprise", "Nightmare", "Blink"]
var patches: Array[MeshInstance3D] = []
var eye_patches: Array[MeshInstance3D] = []
var iris_materials: Array[StandardMaterial3D] = []
var expression: int = 0
var current := Vector3.ZERO
var target := Vector3.ZERO
var blink: float = 0.0
var glow: float = 0.0
var glow_target: float = 0.0
var natural_color: Color
var violet_color: Color
var violet_emission: Color
var violet_energy: float

func setup(head_node: Node3D) -> void:
	var natural := head_node.get_node("Leftiris") as MeshInstance3D
	var violet := head_node.get_node("NightmareEyes/LeftVioletIris") as MeshInstance3D
	var natural_mat := natural.material_override as StandardMaterial3D
	var violet_mat := violet.material_override as StandardMaterial3D
	natural_color = natural_mat.albedo_color
	violet_color = violet_mat.albedo_color
	violet_emission = violet_mat.emission
	violet_energy = violet_mat.emission_energy_multiplier
	# Single iris per eye, preventing overlay/z-fighting during transition.
	(head_node.get_node("NightmareEyes") as Node3D).hide()
	for side in ["Left", "Right"]:
		for feature in ["white", "iris", "pupil", "spark", "spark2", "lash", "brow"]:
			var patch := head_node.get_node(side + feature) as MeshInstance3D
			_morph(patch, feature, -1.0 if side == "Left" else 1.0)
			if feature != "lash" and feature != "brow":
				eye_patches.append(patch)
			if feature == "iris":
				var mat := patch.material_override.duplicate() as StandardMaterial3D
				mat.emission_enabled = true
				mat.emission = violet_emission
				mat.emission_energy_multiplier = 0.0
				patch.material_override = mat
				iris_materials.append(mat)
	_morph(head_node.get_node("Smile") as MeshInstance3D, "mouth", 0.0)
	_apply()

func _surface_z(x: float, y: float) -> float:
	var sample := clampf((y - PROFILE_MIN) / PROFILE_STEP, 0.0, float(PROFILE.size() - 1))
	var index := mini(int(floor(sample)), PROFILE.size() - 2)
	var a: Vector3 = PROFILE[index]
	var b: Vector3 = PROFILE[index + 1]
	var row := a.lerp(b, sample - float(index))
	return row.x + row.z * sqrt(maxf(0.002, 1.0 - pow(x / maxf(0.001, row.y), 2.0)))

func _target_vertex(p: Vector3, feature: String, side: float, pose: int, base_depth: float) -> Vector3:
	var q := p
	if feature == "mouth":
		var u := clampf(p.x / 0.056, -1.0, 1.0)
		var original_curve := -0.180 + 0.018 * u * u
		var distance := p.y - original_curve
		match pose:
			0:
				q.x *= 1.18
				q.y = -0.184 + 0.035 * u * u + distance * 1.55
			1:
				q.x *= 0.62
				q.y = -0.178 + distance * (1.0 + 5.5 * sqrt(maxf(0.0, 1.0 - u * u)))
			2:
				q.y = -0.174 + distance
			3:
				return p
	elif feature == "brow":
		match pose:
			0: q.y += 0.009
			1: q.y += 0.030
			2: q.y += -0.018 + side * (p.x - side * 0.142) * 0.30
			3: return p
	else:
		var center_y := 0.005
		var aperture: float = [0.48, 1.12, 0.68, 0.035][pose]
		q.y = center_y + (p.y - center_y) * aperture
		if pose == 2:
			q.y += side * (p.x - side * 0.142) * 0.10
	# Preserve the patch's original depth above the face; add a little clearance
	# for intermediate blend weights between two points on the convex surface.
	q.z = p.z + _surface_z(q.x, q.y) - base_depth
	q.z += minf(0.009, Vector2(q.x - p.x, q.y - p.y).length() * 0.12)
	return q

func _morph(patch: MeshInstance3D, feature: String, side: float) -> void:
	var original: Mesh = patch.mesh
	var key: Array = [original, feature, side]
	var mesh := MemoryLifecycle.jun_faces.get(key) as ArrayMesh
	if mesh == null:
		mesh = ArrayMesh.new()
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for label in TARGETS:
			mesh.add_blend_shape(label)
		for surface in range(original.get_surface_count()):
			var base_arrays: Array = original.surface_get_arrays(surface)
			base_arrays[Mesh.ARRAY_TANGENT] = null
			var points: PackedVector3Array = base_arrays[Mesh.ARRAY_VERTEX]
			var shapes: Array[Array] = []
			var has_normals := base_arrays[Mesh.ARRAY_NORMAL] != null
			var depths := PackedFloat64Array()
			depths.resize(points.size())
			for i in range(points.size()):
				depths[i] = _surface_z(points[i].x, points[i].y)
			for pose in range(TARGETS.size()):
				var target_points := PackedVector3Array()
				var normals := PackedVector3Array()
				target_points.resize(points.size())
				if has_normals:
					normals.resize(points.size())
				for i in range(points.size()):
					var q := _target_vertex(points[i], feature, side, pose, depths[i])
					target_points[i] = q
					if has_normals:
						var dx := (_surface_z(q.x + 0.001, q.y) - _surface_z(q.x - 0.001, q.y)) / 0.002
						var dy := (_surface_z(q.x, q.y + 0.001) - _surface_z(q.x, q.y - 0.001)) / 0.002
						normals[i] = Vector3(-dx, -dy, 1).normalized()
				var shape_arrays: Array = []
				shape_arrays.resize(Mesh.ARRAY_MAX)
				shape_arrays[Mesh.ARRAY_VERTEX] = target_points
				if not normals.is_empty():
					shape_arrays[Mesh.ARRAY_NORMAL] = normals
				shapes.append(shape_arrays)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base_arrays, shapes)
			mesh.surface_set_material(surface, original.surface_get_material(surface))
		if MemoryLifecycle.jun_faces.size() < 64:
			MemoryLifecycle.jun_faces[key] = mesh
	patch.mesh = mesh
	patch.extra_cull_margin = 0.15
	patches.append(patch)

func set_expression(value: int, immediate: bool = false) -> void:
	expression = clampi(value, 0, 3)
	target = Vector3.ZERO
	if expression > 0:
		target[expression - 1] = 1.0
	if immediate:
		current = target
	_apply()

func set_glow(enabled: bool, immediate: bool = false) -> void:
	glow_target = 1.0 if enabled else 0.0
	if immediate:
		glow = glow_target
		_apply()

func set_blink(value: float) -> void:
	var next_blink := clampf(value, 0.0, 1.0)
	if is_equal_approx(blink, next_blink):
		return
	blink = next_blink
	_apply()

func advance(delta: float) -> void:
	if current == target and glow == glow_target:
		return
	var weight := 1.0 - exp(-maxf(0.0, delta) * 9.0)
	current = current.lerp(target, weight)
	glow = lerpf(glow, glow_target, weight)
	if current.distance_to(target) < 0.0001:
		current = target
	if absf(glow - glow_target) < 0.0001:
		glow = glow_target
	_apply()

func _apply() -> void:
	for patch in patches:
		var eye := not (str(patch.name).ends_with("brow") or str(patch.name) == "Smile")
		var opening := 1.0 - blink if eye else 1.0
		for i in range(3):
			patch.set_blend_shape_value(i, current[i] * opening)
		patch.set_blend_shape_value(3, blink if eye else 0.0)
	for patch in eye_patches:
		patch.visible = blink < 0.92
	for mat in iris_materials:
		mat.albedo_color = natural_color.lerp(violet_color, glow)
		mat.emission_energy_multiplier = violet_energy * glow
