extends Node3D
## Choreography inside the existing house. The exterior is only a temporary landing.
## Steve is a scripted Node3D, not a player; the closed-door player barrier stays active.
const CHAIR_PULL := 1.04
const BACK_STEP := Vector3(0.7, 0.0, 0.70)
const AISLE_START := Vector3(-1.40, 0.0, 0.70)
const AISLE_END := Vector3(-1.40, 0.0, 3.75)
const DOOR_WAIT := Vector3(-2.45, 0.0, 4.22)
const DOOR_THRESHOLD := Vector3(-2.45, 0.0, 5.22)
const LANDING_END := Vector3(-2.45, 0.0, 6.12)
const WALK_SPEED := 0.88 # Matches the existing adult walk cycle (0.40 span, 1.15 Hz).
var passage: DawnAnimatedDoor

func setup(door: Node3D, door_passage: DawnAnimatedDoor) -> void:
	passage = door_passage
	passage.configure_shared(door)
	# +Z leads out of the house; open outward to keep the interior aisle free.
	passage.opened_angle = -PI / 2.0
	passage.add_landing(Vector3(-2.45, -0.10, 5.68), Vector3(1.76, 0.20, 1.36), Color("b98b64"))

func depart(actor: Node3D, chair_parts: Array[Node3D], chair_rest: Array[Vector3]) -> void:
	# BreakfastPose has already finished standing and restored the food/cup.
	# It is removed from the active pose dictionary before this routine runs.
	actor.call("reset_pose")
	await _slide_chair(chair_parts, chair_rest, CHAIR_PULL)
	# Back away from the tabletop without rotating into it. Then turn into the aisle.
	await _walk(actor, BACK_STEP, 0.55, true)
	await _walk(actor, AISLE_START, WALK_SPEED)
	await _slide_chair(chair_parts, chair_rest, 0.0)
	await _walk(actor, AISLE_END, WALK_SPEED)
	await _walk(actor, DOOR_WAIT, WALK_SPEED)
	await _turn(actor, 0.0)
	# Stylized reach, not finger-level IK. The door leaf opens away from Steve.
	await _reach(actor, 0.0, 1.0)
	passage.show_landing(true)
	await passage.animate_open(true)
	await _reach(actor, 1.0, 0.0)
	await _walk(actor, DOOR_THRESHOLD, WALK_SPEED)
	await _walk(actor, LANDING_END, WALK_SPEED)
	# Leave the visible house only after crossing the threshold. No screen-wide fade.
	# Dissolve visible skinned meshes on the temporary exterior landing.
	var fade := create_tween().set_parallel(true)
	for child in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh != null and mesh.is_visible_in_tree():
			fade.tween_property(mesh, "transparency", 1.0, 0.30)
	# The model always has visible meshes, but allow a missing visual safely.
	fade.tween_interval(0.30)
	await fade.finished
	actor.hide()
	actor.queue_free()
	await passage.animate_open(false)
	passage.show_landing(false)

func _slide_chair(parts: Array[Node3D], rest: Array[Vector3], pull: float) -> void:
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in range(parts.size()):
		tween.tween_property(parts[i], "global_position", rest[i] - Vector3(0, 0, pull), 0.55)
	await tween.finished

func _turn(actor: Node3D, angle: float) -> void:
	while absf(angle_difference(actor.rotation.y, angle)) > 0.01:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		var delta := clampf(get_process_delta_time(), 0.001, 0.05)
		actor.rotation.y = rotate_toward(actor.rotation.y, angle, delta * 7.0)
	actor.rotation.y = angle

func _walk(actor: Node3D, destination: Vector3, speed: float, backward: bool = false) -> void:
	var direction := destination - actor.global_position
	if direction.length() < 0.006:
		return
	var yaw := atan2(direction.x, direction.z)
	await _turn(actor, yaw + PI if backward else yaw)
	var current_speed := 0.0
	while actor.global_position.distance_to(destination) > 0.006:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		var delta := clampf(get_process_delta_time(), 0.001, 0.05)
		var distance := actor.global_position.distance_to(destination)
		var goal_speed := minf(speed, maxf(0.12, sqrt(2.0 * 3.5 * distance)))
		current_speed = move_toward(current_speed, goal_speed, delta * 3.5)
		var step := minf(distance, current_speed * delta)
		actor.global_position = actor.global_position.move_toward(destination, step)
		# Walking poses were approved in 8.3; reverse phase for a short backward step.
		if backward:
			actor.set("phase", fposmod(float(actor.get("phase")) - delta * 2.30, 1.0))
		actor.call("advance_pose", delta, 1)
	actor.global_position = destination
	var settle := 0.0
	while settle < 0.18:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		var delta := clampf(get_process_delta_time(), 0.001, 0.05)
		settle += delta
		actor.call("advance_pose", delta, 0)
	actor.call("reset_pose")

func _reach(actor: Node3D, from_weight: float, to_weight: float) -> void:
	var rig := actor.get("skeleton") as Skeleton3D
	var shoulders: Array = actor.get("shoulders")
	var elbows: Array = actor.get("elbows")
	var elapsed := 0.0
	while elapsed < 0.28:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		elapsed += clampf(get_process_delta_time(), 0.001, 0.05)
		var weight := lerpf(from_weight, to_weight, smoothstep(0.0, 0.28, elapsed))
		rig.set_bone_pose_rotation(shoulders[1], Basis.from_euler(Vector3(-0.90 * weight, 0, -0.18 * weight)).get_rotation_quaternion())
		rig.set_bone_pose_rotation(elbows[1], Basis.from_euler(Vector3(-0.44 * weight, 0, 0)).get_rotation_quaternion())
