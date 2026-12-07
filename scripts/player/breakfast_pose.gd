extends RefCounted
## Independent seated-pose adapter. Does not modify the locomotion rigs.
var model: Node3D
var position_owner: Node3D
var live_dawn := false
const LIVE_CHAIR_PULL := 0.62
var is_dawn: bool
var is_makoto: bool
var rig: Skeleton3D
var offsets: Array[Vector3] = []
var rotations: Array[Quaternion] = []
var parents: Array[int] = []
var shoulder_ids: Array = []
var elbow_ids: Array = []
var wrist_ids: Array = []
var hip_ids: Array = []
var knee_ids: Array = []
var ankle_ids: Array = []
var rest_hip: float = 0.0
var seat_hip: float = 0.0
var thigh: float = 0.0
var shin: float = 0.0
var ankle_y: float = 0.0
var seat: Vector3
var forward: Vector3
var right: Vector3
var seat_amount: float = 0.0
var seat_goal: float = 0.0
var action: String = ""
var queued: String = ""
var elapsed: float = 0.0
var toast: MeshInstance3D
var mug: MeshInstance3D
var toast_rest: Transform3D
var mug_rest: Transform3D
var toast_bites: int = 0
var chair_parts: Array[Node3D] = []
var chair_positions: Array[Vector3] = []

func setup(actor: Node3D, seat_position: Vector3, yaw: float, kind: String, food: MeshInstance3D, cup: MeshInstance3D, controlled_actor: Node3D = null) -> void:
	model = actor
	live_dawn = controlled_actor != null
	position_owner = controlled_actor if live_dawn else actor
	seat = seat_position
	if live_dawn:
		seat.y = 0.03
		# Player's Visual already faces the table; never rotate the child a second time.
	else:
		model.rotation.y = yaw
	var facing := Basis(Vector3.UP, yaw)
	forward = facing.z.normalized()
	right = facing.x.normalized()
	is_dawn = kind == "Dawn"
	is_makoto = kind == "Makoto"
	toast = food
	mug = cup
	toast_rest = toast.global_transform
	mug_rest = mug.global_transform
	if is_dawn:
		if not live_dawn:
			model.call("apply_outfit", "school_navy")
		rest_hip = 0.54
		seat_hip = 0.54
		thigh = 0.230625
		shin = 0.215
		ankle_y = 0.094375
	else:
		rig = model.get("skeleton") as Skeleton3D
		rest_hip = float(model.get("hip_y"))
		seat_hip = 0.60 if is_makoto else 0.59
		thigh = float(model.get("upper_length"))
		shin = float(model.get("lower_length"))
		ankle_y = 0.12
		for i in range(rig.get_bone_count()):
			offsets.append(rig.get_bone_rest(i).origin)
			rotations.append(Quaternion.IDENTITY)
			parents.append(rig.get_bone_parent(i))
		shoulder_ids = model.get("shoulders")
		elbow_ids = model.get("elbows")
		wrist_ids = model.get("wrists")
		hip_ids = model.get("hips")
		knee_ids = model.get("knees")
		ankle_ids = model.get("ankles")
	reset()

func set_chair(parts: Array[Node3D], original_positions: Array[Vector3] = []) -> void:
	chair_parts = parts
	chair_positions.clear()
	for i in range(chair_parts.size()):
		chair_positions.append(original_positions[i] if original_positions.size() == chair_parts.size() else chair_parts[i].global_position)
	_apply()

func reset() -> void:
	seat_amount = 0.0
	seat_goal = 0.0
	action = ""
	queued = ""
	elapsed = 0.0
	toast_bites = 0
	model.call("reset_pose")
	_restore_props()
	_apply()

func command(value: String) -> void:
	if value == "stand" or value == "sit":
		action = ""
		queued = ""
		elapsed = 0.0
		seat_goal = 0.0 if value == "stand" else 1.0
		_restore_props()
	elif value in ["eat", "drink", "talk"]:
		action = ""
		queued = value
		elapsed = 0.0
		seat_goal = 1.0
		_restore_props()

func advance(delta: float) -> void:
	seat_amount = move_toward(seat_amount, seat_goal, delta / (2.0 if live_dawn else 1.25))
	if seat_amount >= 0.999 and not queued.is_empty():
		action = queued
		queued = ""
		elapsed = 0.0
	if not action.is_empty():
		elapsed += delta
		if elapsed >= 3.2:
			if action == "eat":
				toast_bites = mini(toast_bites + 1, 3)
			action = ""
			elapsed = 0.0
			_restore_props()
	_apply()

func _restore_props() -> void:
	toast.global_transform = toast_rest
	toast.scale *= Vector3(1.0 - 0.17 * float(toast_bites), 1.0, 1.0)
	mug.global_transform = mug_rest

func _rot(x: float, y: float = 0.0, z: float = 0.0) -> Quaternion:
	return Basis.from_euler(Vector3(x, y, z)).get_rotation_quaternion()

func _fk(i: int) -> Transform3D:
	var local := Transform3D(Basis(rotations[i]), offsets[i])
	if parents[i] < 0:
		return local
	return _fk(parents[i]) * local

## Two-segment reach; clamps unreachable targets rather than stretching arms.
## Returns elbow and end positions, in the same coordinates as the shoulder.
func _solve(start: Vector3, target: Vector3, len_a: float, len_b: float, pole: Vector3) -> Array[Vector3]:
	var ray := target - start
	var d := clampf(ray.length(), absf(len_a - len_b) + 0.002, len_a + len_b - 0.002)
	var direction := ray.normalized() if ray.length() > 0.0001 else Vector3.FORWARD
	var bend := pole - direction * pole.dot(direction)
	if bend.length_squared() < 0.00001:
		bend = Vector3.RIGHT - direction * direction.x
	bend = bend.normalized()
	var along := (len_a * len_a + d * d - len_b * len_b) / (2.0 * d)
	var height := sqrt(maxf(0.0, len_a * len_a - along * along))
	return [start + direction * along + bend * height, start + direction * d]

func _adult_arm(side: int, target: Vector3) -> Vector3:
	var a: int = shoulder_ids[side]
	var b: int = elbow_ids[side]
	var c: int = wrist_ids[side]
	var parent_pose := _fk(1)
	var start := parent_pose * offsets[a]
	var points := _solve(start, target, offsets[b].length(), offsets[c].length(), Vector3(-0.7 if side == 0 else 0.7, -1.0, -0.15))
	var dir_a := parent_pose.basis.inverse() * (points[0] - start)
	rotations[a] = Quaternion(offsets[b].normalized(), dir_a.normalized())
	var shoulder_pose := _fk(a)
	var dir_b := shoulder_pose.basis.inverse() * (points[1] - points[0])
	rotations[b] = Quaternion(offsets[c].normalized(), dir_b.normalized())
	# Keep the wrist generally aligned with its forearm; prop remains independently upright.
	rotations[c] = Quaternion.IDENTITY
	return model.to_global(points[1])

func _dawn_arm(side: int, target: Vector3) -> Vector3:
	var arm := model.get_node("Body/UpperBody/" + ("LeftArm" if side == 0 else "RightArm")) as Node3D
	var elbow := arm.get_node("Elbow") as Node3D
	var hand := elbow.get_node("Hand") as Node3D
	var parent := arm.get_parent() as Node3D
	var start := arm.global_position
	var pole := model.global_transform.basis * Vector3(-0.7 if side == 0 else 0.7, -1.0, -0.15)
	var points := _solve(start, model.to_global(target), elbow.position.length(), hand.position.length(), pole)
	var dir_a := parent.global_transform.basis.inverse() * (points[0] - start)
	arm.quaternion = Quaternion(elbow.position.normalized(), dir_a.normalized())
	var dir_b := arm.global_transform.basis.inverse() * (points[1] - points[0])
	elbow.quaternion = Quaternion(hand.position.normalized(), dir_b.normalized())
	return hand.global_position

func _apply() -> void:
	var s := smoothstep(0.0, 1.0, seat_amount)
	var chair_pull := 0.36 * (1.0 - s)
	var forward_offset := lerpf(0.14, 0.125 if is_dawn else 0.095, s)
	if live_dawn:
		# First sit on the pulled-out chair, then slide it and the seated player together.
		# Reverse exactly the same continuous trajectory when standing.
		s = smoothstep(0.0, 0.72, seat_amount)
		var slide := smoothstep(0.72, 1.0, seat_amount)
		chair_pull = LIVE_CHAIR_PULL * (1.0 - slide)
		forward_offset = (0.125 - LIVE_CHAIR_PULL) * s + LIVE_CHAIR_PULL * slide
	position_owner.global_position = seat + forward * forward_offset
	for i in range(chair_parts.size()):
		chair_parts[i].global_position = chair_positions[i] - forward * chair_pull
	if s <= 0.0001 and action.is_empty():
		model.call("reset_pose")
		_restore_props()
		return
	var transition_lean := sin(PI * s) * 0.28
	var seated_lean := s * 0.07
	if action == "eat" or action == "drink":
		# Lean in as the hand approaches the tabletop, then return upright to eat.
		var first_reach := maxf(0.0, 1.0 - absf(elapsed - 0.65) / 0.65)
		var second_reach := maxf(0.0, 1.0 - absf(elapsed - 2.55) / 0.65)
		seated_lean += 0.17 * smoothstep(0.0, 1.0, maxf(first_reach, second_reach))
	var nod := 0.0
	if action == "eat" or action == "drink":
		nod = sin(PI * clampf((elapsed - 0.55) / 2.1, 0.0, 1.0)) * 0.12
	elif action == "talk":
		nod = sin(elapsed * 5.0) * 0.035
	var upper_angle: float
	if is_dawn:
		upper_angle = -1.40 * s
	else:
		upper_angle = -acos(clampf((seat_hip - ankle_y - shin) / thigh, -1.0, 1.0)) * s
	# Adult soles remain at their neutral height; Dawn's short legs can hang from the chair.
	var pelvis_y := ankle_y + thigh * cos(upper_angle) + shin
	if is_dawn:
		pelvis_y = lerpf(rest_hip, seat_hip, s) + sin(PI * s) * (-0.035 if live_dawn else 0.025)
	if is_dawn:
		var body := model.get_node("Body") as Node3D
		var torso := body.get_node("UpperBody") as Node3D
		body.position.y = pelvis_y - rest_hip
		torso.rotation = Vector3(transition_lean + seated_lean, 0, 0)
		(torso.get_node("Head") as Node3D).rotation = Vector3(nod - transition_lean * 0.5, 0, 0)
		for side in ["Left", "Right"]:
			var leg := body.get_node(side + "Leg") as Node3D
			var knee := leg.get_node("Knee") as Node3D
			leg.rotation = Vector3(upper_angle, 0, 0)
			knee.rotation = Vector3(-upper_angle, 0, 0)
			(knee.get_node("Ankle") as Node3D).rotation = Vector3.ZERO
	else:
		for i in range(rotations.size()):
			rotations[i] = Quaternion.IDENTITY
		offsets[0] = Vector3(0, pelvis_y, 0)
		rotations[1] = _rot(transition_lean + seated_lean)
		rotations[2] = _rot(nod - transition_lean * 0.5)
		for i in range(2):
			rotations[hip_ids[i]] = _rot(upper_angle)
			rotations[knee_ids[i]] = _rot(-upper_angle)
			rotations[ankle_ids[i]] = Quaternion.IDENTITY
	# Left hand rests near the lap. Right hand reaches the food, cup, or conversational gesture.
	var hand_x := 0.25 if is_dawn else (0.31 if is_makoto else 0.38)
	var standing_y := 0.56 if is_dawn else 0.78
	var left_target := Vector3(-hand_x, lerpf(standing_y, pelvis_y + 0.10, s), s * 0.22)
	var neutral := Vector3(hand_x, lerpf(standing_y, pelvis_y + 0.10, s), s * 0.22)
	var target := neutral
	var held: MeshInstance3D = null
	var pickup := false
	var prop_tilt := 0.0
	if action == "eat" or action == "drink":
		var prop := toast if action == "eat" else mug
		var rest := toast_rest if action == "eat" else mug_rest
		var pick := model.to_local(rest.origin) + Vector3(0, 0.035, 0.015)
		var mouth := _mouth_target()
		if elapsed < 0.65:
			target = neutral.lerp(pick, smoothstep(0.0, 0.65, elapsed))
		elif elapsed < 1.35:
			target = pick.lerp(mouth, smoothstep(0.65, 1.35, elapsed))
		elif elapsed < 1.85:
			target = mouth
		elif elapsed < 2.55:
			target = mouth.lerp(pick, smoothstep(1.85, 2.55, elapsed))
		else:
			target = pick.lerp(neutral, smoothstep(2.55, 3.2, elapsed))
		pickup = elapsed >= 0.65 and elapsed < 2.55
		if pickup:
			held = prop
			prop_tilt = sin(PI * clampf((elapsed - 0.65) / 1.9, 0.0, 1.0)) * (0.38 if action == "drink" else 0.20)
	elif action == "talk":
		var gesture := sin(PI * clampf(elapsed / 3.2, 0.0, 1.0))
		target = neutral.lerp(Vector3(hand_x, pelvis_y + 0.37, 0.30 + 0.05 * sin(elapsed * 5.0)), gesture)
	var hand_pos: Vector3
	if is_dawn:
		_dawn_arm(0, left_target)
		hand_pos = _dawn_arm(1, target)
	else:
		_adult_arm(0, left_target)
		hand_pos = _adult_arm(1, target)
		for i in range(rotations.size()):
			rig.set_bone_pose_position(i, offsets[i])
			rig.set_bone_pose_rotation(i, rotations[i])
	# Attached only during pickup; the approved geometry is not edited.
	_restore_props()
	if held != null:
		var rest_basis := toast_rest.basis if action == "eat" else mug_rest.basis
		var local_tilt := Basis(model.global_transform.basis.x.normalized(), -prop_tilt)
		held.global_transform = Transform3D(local_tilt * rest_basis, hand_pos + forward * 0.045 - Vector3.UP * 0.035)
		if action == "eat":
			var bites := toast_bites + (1 if elapsed >= 1.85 else 0)
			held.scale *= Vector3(1.0 - 0.17 * float(mini(bites, 3)), 1.0, 1.0)
	elif action == "eat" and elapsed >= 2.55:
		toast.scale = toast_rest.basis.get_scale() * Vector3(1.0 - 0.17 * float(mini(toast_bites + 1, 3)), 1.0, 1.0)

func _mouth_target() -> Vector3:
	# Offset the grasp to the side of the mouth, keeping the prop outside the face.
	if is_dawn:
		var head := model.get_node("Body/UpperBody/Head") as Node3D
		return model.to_local(head.to_global(Vector3(0.12, -0.20, 0.27)))
	var head_pose := _fk(2)
	# Derive the mouth from the actual revised head transform (including its scale).
	var adult_head := model.get_node("Head") as Node3D
	var mouth_in_rest := adult_head.transform * Vector3(0.12, -0.20, 0.27)
	return head_pose * (mouth_in_rest - Vector3(0, 1.345, 0))
