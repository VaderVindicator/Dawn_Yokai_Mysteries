extends Node3D
## Planos 08–09: instâncias privadas, amostragem por tempo, sem estado de jogo.
const DAWN_MODEL = preload("res://scenes/characters/dawn_final_model.tscn")
const JUN_MODEL = preload("res://scenes/characters/jun_model.tscn")
const CREATURE_MODEL = preload("res://scenes/characters/creature_model.tscn")
const JUN_RIG = preload("res://scripts/player/jun_model.gd")
const TRANSITION = preload("res://scripts/player/creature_transformation.gd")
var dawn: DawnPrototypeModel
var jun: JUN_RIG
var creature: Node3D
var transformation: TRANSITION
var garden: Node3D
var petals: Array[Node3D] = []
var violet_light: OmniLight3D
var fear_mouth: MeshInstance3D

func setup(source_garden: Node3D, original_dawn: Node3D, original_jun: Node3D, source_petals: Array[MeshInstance3D]) -> void:
	build_garden(source_garden, original_dawn, original_jun, source_petals)
	build_dawn()
	build_jun()
	build_creature()
	finish_setup()

func build_garden(source_garden: Node3D, original_dawn: Node3D, original_jun: Node3D, source_petals: Array[MeshInstance3D]) -> void:
	# Copy only the scenery, never the live rigs or shared material properties.
	garden = Node3D.new()
	add_child(garden)
	for child in source_garden.get_children():
		if child == original_dawn or child == original_jun:
			continue
		var copy := child.duplicate(0) as Node3D
		if copy == null:
			continue
		garden.add_child(copy)
		if child in source_petals:
			petals.append(copy)

func build_dawn() -> void:
	dawn = DAWN_MODEL.instantiate() as DawnPrototypeModel
	add_child(dawn)
	dawn.apply_outfit("casual")
	dawn.set_process(false)
	fear_mouth = MeshInstance3D.new()
	var mouth_shape := SphereMesh.new()
	mouth_shape.radius = 0.5
	mouth_shape.height = 1.0
	mouth_shape.radial_segments = 16
	mouth_shape.rings = 8
	fear_mouth.mesh = mouth_shape
	fear_mouth.material_override = (dawn.head.get_node("Smile") as MeshInstance3D).material_override
	dawn.head.add_child(fear_mouth)
	fear_mouth.position = Vector3(0.0, -0.172, 0.357)
	fear_mouth.hide()

func build_jun() -> void:
	jun = JUN_MODEL.instantiate() as JUN_RIG
	add_child(jun)
	jun.set_outfit(false)

func build_creature() -> void:
	creature = CREATURE_MODEL.instantiate() as Node3D
	add_child(creature)

func finish_setup() -> void:
	transformation = TRANSITION.new()
	add_child(transformation)
	transformation.setup(jun, creature)
	violet_light = OmniLight3D.new()
	violet_light.light_color = Color("b66bfa")
	violet_light.omni_range = 4.2
	violet_light.light_energy = 0.0
	violet_light.position = Vector3(0.0, 1.4, 0.6)
	add_child(violet_light)
	hide()

func _frame(cam: Camera3D, target: Vector3, offset: Vector3, framing: float) -> void:
	cam.position = target + offset
	cam.look_at(target, Vector3.UP)
	cam.size = framing

func _dawn_eyes(closed: bool) -> void:
	for side in ["Left", "Right"]:
		(dawn.head.get_node(side + "EyeGroup") as Node3D).visible = not closed
		(dawn.head.get_node(side + "ClosedEye") as Node3D).visible = closed

func apply_frame(seconds: float, cam: Camera3D) -> void:
	show()
	var t := clampf(seconds, 0.0, 12.0)
	# Reuse the approved transform clock (0..12); no accumulated animation state.
	transformation.sample_transform(t, true)
	var approach := smoothstep(0.0, 1.18, t)
	var release := smoothstep(2.55, 4.85, t)
	var retreat := smoothstep(4.85, 7.0, t)
	var affection := approach * (1.0 - release)
	# Both face each other in profile. The kiss is stylized, with a small offset
	# between the faces to avoid intersecting the chibi noses.
	dawn.position = Vector3(lerpf(-1.05, -0.71, approach) - 0.72 * release - 0.08 * retreat, 0.0, 0.055 + 0.13 * release + 0.79 * retreat)
	dawn.rotation = Vector3(0.0, atan2(-dawn.position.x, -dawn.position.z), 0.0)
	dawn.reset_pose()
	if t < 1.18 or (t > 2.55 and t < 7.0):
		var distance := 0.34 * approach + 0.72 * release + 0.79 * retreat
		var walking := sin(PI * approach) if t < 1.18 else maxf(sin(PI * release), sin(PI * retreat))
		dawn.phase = fposmod(TAU * distance / 0.96, TAU)
		dawn.blend = 0.46 * walking
		dawn.update_pose(0.0, 0.52, false)
	# Lower Jun's gaze, raise Dawn's; after the kiss she recoils and raises her arms.
	var fear := smoothstep(2.55, 4.65, t)
	dawn.head.rotation.x = -0.24 * affection - 0.20 * fear
	dawn.head.rotation.z = -0.06 * affection + 0.08 * fear
	dawn.upper_body.rotation.x = -0.08 * fear
	dawn.left_arm.rotation.x = -0.50 * fear
	dawn.right_arm.rotation.x = -0.62 * fear
	dawn.left_elbow.rotation.x = -0.87 * fear
	dawn.right_elbow.rotation.x = -0.98 * fear
	_dawn_eyes(t >= 1.05 and t < 2.35)
	(dawn.head.get_node("Smile") as MeshInstance3D).visible = fear < 0.20
	fear_mouth.visible = fear >= 0.20
	fear_mouth.scale = Vector3(0.048, lerpf(0.015, 0.065, fear), 0.016)
	dawn.skeletal_rig.sync()
	# Human pose during the kiss is sampled on top of the transition. The
	# approved transformation controls face, scale, opacity and emergence later.
	jun.rotation = Vector3(0.0, lerpf(-PI * 0.5, -0.48, smoothstep(3.5, 6.5, t)), 0.0)
	creature.rotation = Vector3(0.0, -0.48, 0.0)
	if t < 4.85:
		# Blend the kiss pose back into the approved transform pose, with no hard cut.
		var baseline_rotations: Array[Quaternion] = []
		var baseline_positions: Array[Vector3] = []
		for i in range(jun.rest_local.size()):
			baseline_rotations.append(jun.skeleton.get_bone_pose_rotation(i))
			baseline_positions.append(jun.skeleton.get_bone_pose_position(i))
		jun.set_test_pose(2, 0.30 * affection)
		jun.skeleton.set_bone_pose_rotation(2, Quaternion.from_euler(Vector3(0.15 * affection, 0.0, 0.055 * affection)))
		for i in range(jun.rest_local.size()):
			jun.skeleton.set_bone_pose_rotation(i, baseline_rotations[i].slerp(jun.skeleton.get_bone_pose_rotation(i), 1.0 - release))
			jun.skeleton.set_bone_pose_position(i, baseline_positions[i].lerp(jun.skeleton.get_bone_pose_position(i), 1.0 - release))
		jun.skeleton.force_update_all_bone_transforms()
		var human_head := jun.get_node("Head") as Node3D
		human_head.transform = jun.skeleton.get_bone_global_pose(2) * jun.rest_global[2].affine_inverse() * jun.head_rest
		var glow := smoothstep(2.0, 3.5, t)
		jun.set_expression(1, true)
		jun.set_expression(3, false)
		jun.set_nightmare_eyes(false, true)
		jun.set_nightmare_eyes(true, false)
		jun.advance_face(-log(maxf(0.00001, 1.0 - glow)) / 9.0)
		jun.set_blink(1.0 if t >= 1.05 and t < 2.0 else 0.0)
	violet_light.light_energy = 0.85 * smoothstep(2.0, 3.5, t) + 0.60 * smoothstep(7.0, 10.0, t)
	for i in range(petals.size()):
		var phase_value := fposmod(float(i) * 0.13 + t * 0.21, 1.0)
		petals[i].position = Vector3(sin(i * 2.17 + t * 0.4) * 2.2, 0.08 + 2.7 * (1.0 - phase_value), cos(i * 1.59) * 2.6)
		petals[i].rotation = Vector3(t * 0.7 + i, t * 0.8 + i * 0.2, t * 1.1)
	if t < 2.0:
		_frame(cam, Vector3(-0.42, 1.16, 0.05), Vector3(0.12, 0.25, 4.8), lerpf(2.65, 1.62, approach))
	elif t < 3.5:
		# Close-up from the unobstructed front-quarter of Jun's face.
		var head_node := jun.get_node("Head") as Node3D
		_frame(cam, head_node.to_global(Vector3(0.0, 0.025, 0.18)), Vector3(-2.7, 0.12, 3.8), lerpf(0.98, 0.83, smoothstep(2.0, 3.5, t)))
	elif t < 5.0:
		_frame(cam, Vector3(-0.55, 1.04, 0.10), Vector3(0.75, 0.65, 5.0), lerpf(2.85, 3.65, smoothstep(3.5, 5.0, t)))
	else:
		var reveal := smoothstep(5.0, 11.5, t)
		_frame(cam, Vector3(-0.50, lerpf(1.04, 1.25, reveal), 0.30), Vector3(0.75 + 0.70 * reveal, 0.65 + 0.40 * reveal, 5.0 + reveal), lerpf(3.65, 4.65, reveal))
