class_name DawnAnimatedDoor
extends Node3D
## Porta compartilhada e caminhada dirigida para transições cinematográficas.
## A barreira física fechada permanece ativa: somente o ator dirigido atravessa
## o vão durante a sequência, com a física do controlador temporariamente pausada.
const SHARED_VISUAL = preload("res://scenes/interaction/bedroom_door_visual.tscn")
var transition_rect: ColorRect
var pivot: Node3D
var opened_angle: float
var landing: MeshInstance3D
var walking_model: Node3D
var walking_speed: float = 0.0

func configure(door: Node3D, parts: Array, hinge: Vector3, angle: float) -> void:
	opened_angle = angle
	pivot = Node3D.new()
	pivot.name = "AnimatedDoorPivot"
	door.add_child(pivot)
	pivot.position = hinge
	for part_name in parts:
		var piece := door.get_node(str(part_name)) as Node3D
		piece.reparent(pivot, true)

func configure_shared(door: Node3D) -> void:
	var visual := door.get_node_or_null("BedroomDoorVisual") as Node3D
	if visual == null:
		visual = SHARED_VISUAL.instantiate() as Node3D
		door.add_child(visual)
	configure(visual, ["DoorLeaf", "InsetTop", "InsetBottom", "HandlePlate", "Knob", "InsetTopBack", "InsetBottomBack", "HandlePlateBack", "KnobBack"], Vector3(-0.79, 0, 0), PI / 2.0)

func _ensure_transition() -> void:
	if is_instance_valid(transition_rect):
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	transition_rect = ColorRect.new()
	transition_rect.color = Color(0.045, 0.035, 0.055, 0.0)
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(transition_rect)
	transition_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_black_instant() -> void:
	_ensure_transition()
	transition_rect.color.a = 1.0

func fade_to_black(active: bool) -> void:
	_ensure_transition()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(transition_rect, "color:a", 1.0 if active else 0.0, 0.28)
	await tween.finished

func add_landing(center: Vector3, dimensions: Vector3, color: Color) -> void:
	landing = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	mesh.material = material
	landing.mesh = mesh
	add_child(landing)
	landing.global_position = center
	landing.hide()

func show_landing(active: bool) -> void:
	if is_instance_valid(landing):
		landing.visible = active

func set_open_instant() -> void:
	pivot.rotation.y = opened_angle

func animate_open(active: bool) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(pivot, "rotation:y", opened_angle if active else 0.0, 0.55)
	await tween.finished

func _process(delta: float) -> void:
	if is_instance_valid(walking_model):
		if walking_model.has_method("update_pose"):
			walking_model.call("update_pose", delta, walking_speed, false)
		elif walking_model.has_method("advance_pose"):
			walking_model.call("advance_pose", delta, 2 if walking_speed > 2.0 else 1)

func face(actor: Node3D, facing: Node3D, target: Vector3) -> void:
	var direction := target - actor.global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.0001:
		facing.rotation.y = atan2(direction.x, direction.z)

func walk(actor: Node3D, model: Node3D, facing: Node3D, destination: Vector3, speed: float = 1.65) -> void:
	face(actor, facing, destination)
	var distance := actor.global_position.distance_to(destination)
	if distance < 0.025:
		return
	walking_model = model
	walking_speed = speed
	var tween := create_tween()
	tween.tween_property(actor, "global_position", destination, maxf(distance / speed, 0.10))
	await tween.finished
	walking_model = null
	if model.has_method("reset_pose"):
		model.call("reset_pose")

func reach(model: Node3D) -> void:
	# Gesto estilizado de acionar a maçaneta; suporta Dawn e o modelo definitivo da Makoto.
	if model.has_method("reset_pose"):
		model.call("reset_pose")
	if model is DawnPrototypeModel:
		var dawn_model := model as DawnPrototypeModel
		var gesture := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		gesture.tween_property(dawn_model.right_arm, "rotation:x", -0.85, 0.24)
		gesture.parallel().tween_property(dawn_model.right_elbow, "rotation:x", -0.5, 0.24)
		await gesture.finished
		return
	await _family_reach(model, 0.0, 1.0)

func release(model: Node3D) -> void:
	if model is DawnPrototypeModel:
		var dawn_model := model as DawnPrototypeModel
		var gesture := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		gesture.tween_property(dawn_model.right_arm, "rotation:x", 0.0, 0.20)
		gesture.parallel().tween_property(dawn_model.right_elbow, "rotation:x", 0.0, 0.20)
		await gesture.finished
		dawn_model.reset_pose()
		return
	await _family_reach(model, 1.0, 0.0)
	if model.has_method("reset_pose"):
		model.call("reset_pose")

func _family_reach(model: Node3D, from_weight: float, to_weight: float) -> void:
	var rig := model.get("skeleton") as Skeleton3D
	var shoulders: Array = model.get("shoulders")
	var elbows: Array = model.get("elbows")
	if rig == null or shoulders.size() < 2 or elbows.size() < 2:
		return
	var elapsed := 0.0
	while elapsed < 0.28:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		elapsed += clampf(get_process_delta_time(), 0.001, 0.05)
		var weight := lerpf(from_weight, to_weight, smoothstep(0.0, 0.28, elapsed))
		rig.set_bone_pose_rotation(int(shoulders[1]), Basis.from_euler(Vector3(-0.82 * weight, 0, -0.18 * weight)).get_rotation_quaternion())
		rig.set_bone_pose_rotation(int(elbows[1]), Basis.from_euler(Vector3(-0.42 * weight, 0, 0)).get_rotation_quaternion())
