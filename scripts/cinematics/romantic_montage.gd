extends Node3D
## Planos 06–07. Cenários e trajes exclusivos do sonho; sem estado de jogo.
const DAWN_MODEL = preload("res://scenes/characters/dawn_final_model.tscn")
const JUN_MODEL = preload("res://scenes/characters/jun_model.tscn")
const JUN_RIG = preload("res://scripts/player/jun_model.gd")
var garden: Node3D
var wedding: Node3D
var home: Node3D
var adult_group: Node3D
var dawn: DawnPrototypeModel
var jun: JUN_RIG
var adult_dawn: DawnPrototypeModel
var adult_jun: JUN_RIG
var gown: Node3D
var tie: Node3D
var petals: Array[MeshInstance3D] = []
var materials: Dictionary = {}
var dawn_original: Dictionary = {}
var jun_original: Dictionary = {}
var child_figure: Node3D
var wedding_mode := false
var current_shot := -2
var boxes: Dictionary = {}
var cones: Dictionary = {}
var sphere: SphereMesh
var defer_build := false
const BUILD_STEPS := 9

func _ready() -> void:
	if not defer_build:
		for i in range(BUILD_STEPS):
			build_step(i)

func build_step(index: int) -> void:
	match index:
		0:
			garden = _room("Encounter")
			wedding = _room("Wedding")
			home = _room("FutureHome")
			adult_group = _room("AdultActors")
		1: _build_garden(garden, false)
		2: _build_garden(wedding, true)
		3: _build_home()
		4: dawn = _new_dawn(garden)
		5: jun = _new_jun(garden)
		6: adult_dawn = _new_dawn(adult_group)
		7: adult_jun = _new_jun(adult_group)
		8:
			adult_dawn.scale = Vector3.ONE * 1.12
			adult_dawn.head.scale = Vector3.ONE * 0.91
			adult_jun.scale = Vector3.ONE * 1.10
			# A captura do traje deve ver os mesmos estados locais do build original.
			show()
			adult_dawn.skeletal_rig.sync()
			_build_costumes()
			select_shot(-1)

func _room(room_name: String) -> Node3D:
	var result := Node3D.new()
	result.name = room_name
	add_child(result)
	return result

func _new_dawn(parent: Node3D) -> DawnPrototypeModel:
	var actor := DAWN_MODEL.instantiate() as DawnPrototypeModel
	parent.add_child(actor)
	actor.apply_outfit("casual")
	actor.set_process(false)
	return actor

func _new_jun(parent: Node3D) -> JUN_RIG:
	var actor := JUN_MODEL.instantiate() as JUN_RIG
	parent.add_child(actor)
	actor.set_outfit(false)
	actor.set_nightmare_eyes(false, true)
	actor.set_expression(1, true)
	return actor

func _mat(hex: String) -> StandardMaterial3D:
	if not materials.has(hex):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(hex)
		material.roughness = 0.82
		materials[hex] = material
	return materials[hex] as StandardMaterial3D

func _mesh(parent: Node3D, shape: Mesh, point: Vector3, tint: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = _mat(tint)
	parent.add_child(item)
	item.position = point
	return item

func _box(parent: Node3D, point: Vector3, dimensions: Vector3, tint: String) -> MeshInstance3D:
	if not boxes.has(dimensions):
		var shape := BoxMesh.new()
		shape.size = dimensions
		boxes[dimensions] = shape
	return _mesh(parent, boxes[dimensions] as Mesh, point, tint)

func _ball(parent: Node3D, point: Vector3, dimensions: Vector3, tint: String) -> MeshInstance3D:
	if sphere == null:
		sphere = SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 20
		sphere.rings = 10
	var item := _mesh(parent, sphere, point, tint)
	item.scale = dimensions
	return item

func _cone(parent: Node3D, point: Vector3, top: float, bottom: float, height: float, tint: String) -> MeshInstance3D:
	var key := Vector3(top, bottom, height)
	if not cones.has(key):
		var shape := CylinderMesh.new()
		shape.top_radius = top
		shape.bottom_radius = bottom
		shape.height = height
		shape.radial_segments = 32
		cones[key] = shape
	return _mesh(parent, cones[key] as Mesh, point, tint)

func _tree(parent: Node3D, p: Vector3, index: int) -> void:
	_cone(parent, p + Vector3(0,0.82,0), 0.10,0.16,1.64,"89624b")
	for j in range(4):
		var angle := float(j)*TAU/4.0
		_ball(parent,p+Vector3(0.48*cos(angle),1.66+0.12*sin(angle),0.48*sin(angle)),Vector3(1.2,1.0,1.2),["c894a4","edb7c7","dba7b8","e8c2cd"][(index+j)%4])
	_ball(parent,p+Vector3(0,2.18,0),Vector3(1.35,1.0,1.3),"edc5cd")

func _flowers(parent: Node3D, p: Vector3, count: int) -> void:
	for i in range(count):
		var a := float(i)*2.39996
		var offset := Vector3(cos(a)*0.14,0.09+0.02*(i%3),sin(a)*0.14)
		_ball(parent,p+offset,Vector3(0.14,0.11,0.14),["f8e9dc","e7b0bd","e2b772"][i%3])

func _build_garden(room: Node3D, ceremony: bool) -> void:
	_box(room,Vector3(0,-0.12,0),Vector3(13,0.24,12),"a5bd85")
	_box(room,Vector3(0,0.006,0),Vector3(3.2,0.012,10),"e5cba6" if not ceremony else "ece3d6")
	for i in range(6):
		var side := -1.0 if i%2==0 else 1.0
		_tree(room,Vector3(side*(2.9+0.35*(i%3)),0,-4.0+floorf(float(i)*0.5)*1.6),i)
	for side in [-1.0,1.0]:
		for i in range(8):
			_flowers(room,Vector3(side*1.85,0,-4.1+float(i)*0.8),3)
	if ceremony:
		# Arco floral e bancos; sem símbolos religiosos ou convidados canonizados.
		for x in [-1.30,1.30]:
			_box(room,Vector3(x,1.23,-1.35),Vector3(0.13,2.46,0.13),"f1e5d6")
			for i in range(7):
				_flowers(room,Vector3(x,0.37+0.29*i,-1.25),4)
		_box(room,Vector3(0,2.46,-1.35),Vector3(2.73,0.14,0.16),"f1e5d6")
		for i in range(8):
			_flowers(room,Vector3(-1.20+0.34*i,2.47,-1.24),4)
		for x in [-2.35,2.35]:
			for z in [1.4,2.7]:
				_box(room,Vector3(x,0.38,z),Vector3(1.1,0.12,0.46),"e9ddc9")
				_box(room,Vector3(x,0.68,z-0.20),Vector3(1.1,0.45,0.085),"e9ddc9")
	else:
		for x in [-2.3,2.3]:
			_box(room,Vector3(x,0.45,-1.4),Vector3(0.96,0.12,0.45),"b58a61")
			_box(room,Vector3(x,0.73,-1.61),Vector3(0.96,0.40,0.08),"b58a61")
			for offset in [-0.35,0.35]:
				_box(room,Vector3(x+offset,0.20,-1.4),Vector3(0.10,0.40,0.30),"77796c")
		for i in range(20):
			petals.append(_box(room,Vector3.ZERO,Vector3(0.055,0.015,0.085),["edb5c7","f5d2d5","f6e0c9"][i%3]))

func _build_home() -> void:
	_box(home,Vector3(0,-0.1,0),Vector3(8,0.2,6),"c8a27c")
	for i in range(13):
		_box(home,Vector3(0,0.003,-2.9+0.46*i),Vector3(8,0.006,0.012),"b58c69")
	_box(home,Vector3(0,1.65,-2.7),Vector3(8,3.3,0.15),"e8d7c1")
	_box(home,Vector3(-2.25,1.95,-2.59),Vector3(2.1,1.55,0.045),"9ec6d6")
	for x in [-3.30,-2.25,-1.20]:
		_box(home,Vector3(x,1.95,-2.55),Vector3(0.08,1.65,0.08),"f5ead9")
	for y in [1.14,1.95,2.76]:
		_box(home,Vector3(-2.25,y,-2.55),Vector3(2.18,0.08,0.08),"f5ead9")
	_box(home,Vector3(0,0.035,0.1),Vector3(3.5,0.07,2.55),"d1b5c4")
	_box(home,Vector3(0,0.38,-1.65),Vector3(2.65,0.48,0.84),"9caf93")
	_box(home,Vector3(0,0.76,-2.0),Vector3(2.65,0.67,0.23),"9caf93")
	for x in [-1.23,1.23]:
		_box(home,Vector3(x,0.61,-1.62),Vector3(0.25,0.40,0.82),"8a9d84")
	_box(home,Vector3(2.1,0.5,-2.05),Vector3(0.75,1.0,0.42),"b28c66")
	_cone(home,Vector3(2.1,1.15,-2.05),0.16,0.12,0.27,"d3a783")
	_ball(home,Vector3(2.1,1.43,-2.05),Vector3(0.45,0.55,0.40),"88a475")
	# Figura infantil simbólica; sem nome, sexo ou papel futuro estabelecido.
	child_figure = Node3D.new()
	home.add_child(child_figure)
	_ball(child_figure,Vector3(0,0.38,0),Vector3(0.32,0.39,0.25),"d6ad79")
	_ball(child_figure,Vector3(0,0.69,0.015),Vector3(0.43,0.43,0.40),"edc5a6")
	_ball(child_figure,Vector3(0,0.80,-0.025),Vector3(0.45,0.25,0.43),"443039")
	for side in [-1.0,1.0]:
		_ball(child_figure,Vector3(side*0.075,0.70,0.202),Vector3(0.035,0.054,0.025),"563c2e")
		_ball(child_figure,Vector3(side*0.09,0.14,0),Vector3(0.12,0.23,0.14),"758ba3")
		_ball(child_figure,Vector3(side*0.09,0.045,0.035),Vector3(0.14,0.09,0.20),"f0e4d6")
		_ball(child_figure,Vector3(side*0.19,0.39,0.01),Vector3(0.10,0.25,0.11),"edc5a6")
	_ball(child_figure,Vector3(0,0.63,0.207),Vector3(0.058,0.02,0.013),"a26356")

func _build_costumes() -> void:
	gown = Node3D.new()
	adult_dawn.body.add_child(gown)
	gown.name = "DreamWeddingDress"
	_cone(gown,Vector3(0,0.30,0),0.205,0.43,0.54,"fff4e4")
	_cone(gown,Vector3(0,0.56,0),0.225,0.21,0.075,"e0c3bb")
	# Soft scalloped hem with a second short layer, contained inside the skirt.
	_cone(gown,Vector3(0,0.075,0),0.407,0.44,0.09,"e9dfd6")
	for i in range(7):
		_ball(gown,Vector3(-0.12+0.04*i,0.56,0.196),Vector3(0.055,0.055,0.035),"f4d8d8")
	for node in adult_dawn.find_children("*", "MeshInstance3D", true, false):
		var item := node as MeshInstance3D
		if str(item.get_path()).contains("Outfit_casual"):
			dawn_original[item] = [item.material_override, item.visible]
	for i in range(adult_dawn.skeletal_rig.source_meshes.size()):
		var source := adult_dawn.skeletal_rig.source_meshes[i]
		if str(source.get_path()).contains("Outfit_casual"):
			var item := adult_dawn.skeletal_rig.skinned_meshes[i]
			dawn_original[item] = [item.material_override,item.visible]
	for i in range(adult_jun.sources.size()):
		if str(adult_jun.sources[i].get_path()).contains("/Casual/") or str(adult_jun.sources[i].name).begins_with("Forearm"):
			var item := adult_jun.skinned[i]
			jun_original[item] = item.material_override
	# Attachment follows Jun's existing Spine, independent of the mesh materials.
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "Spine"
	adult_jun.skeleton.add_child(attachment)
	tie = Node3D.new()
	attachment.add_child(tie)
	tie.position = Vector3(0,0.25,0.148)
	for side in [-1.0,1.0]:
		var bow := _ball(tie,Vector3(side*0.045,0,0),Vector3(0.085,0.065,0.035),"30303f")
		bow.rotation.z = side*0.23
	_ball(tie,Vector3.ZERO,Vector3(0.043,0.052,0.04),"292733")
	_set_wedding(false)

func _set_wedding(enabled: bool) -> void:
	wedding_mode = enabled
	gown.visible = enabled
	tie.visible = enabled
	for key in dawn_original:
		var item := key as MeshInstance3D
		var original: Array = dawn_original[item]
		item.material_override = original[0]
		item.visible = original[1]
		if not enabled:
			continue
		var part := str(item.name)
		if "UpperLeg" in part or "ShortHem" in part or "Hips" in part or "LowerLeg" in part or "Sock" in part:
			item.hide()
		elif "Jacket" in part or "Hem" in part or "Sleeve" in part or "NeckTrim" in part or "Sneaker" in part or "ToeCap" in part or "Sole" in part:
			item.material_override = _mat("fff4e4")
	for key in jun_original:
		var item := key as MeshInstance3D
		item.material_override = jun_original[item]
		if enabled:
			var part := str(item.name)
			if "Overshirt" in part or "Collar" in part or "Sleeve" in part or "Cuff" in part or "Hip" in part or "Leg" in part or "Shoe" in part or "Sole" in part or "Lace" in part or "Forearm" in part:
				item.material_override = _mat("30303f")

func select_shot(index: int) -> void:
	if index == current_shot:
		return
	current_shot = index
	garden.visible = index == 0
	wedding.visible = index == 1
	home.visible = false
	adult_group.visible = index == 1

# Analytic two-link pose in the parent coordinate frame. Clamps reach, no stretching.
func _arm_solution(origin: Vector3, target: Vector3, upper: Vector3, lower: Vector3) -> Array[Quaternion]:
	var delta := target - origin
	var direction := delta.normalized() if delta.length() > 0.0001 else Vector3.DOWN
	var a := upper.length()
	var b := lower.length()
	var reach := clampf(delta.length(),absf(a-b)+0.0001,a+b-0.0001)
	var along := (a*a-b*b+reach*reach)/(2.0*reach)
	var pole := Vector3.BACK - direction*Vector3.BACK.dot(direction)
	if pole.length_squared() < 0.0001:
		pole = Vector3.RIGHT - direction*Vector3.RIGHT.dot(direction)
	var elbow_point := direction*along+pole.normalized()*sqrt(maxf(0.0,a*a-along*along))
	var q1 := Quaternion(upper.normalized(),elbow_point.normalized())
	var q2 := Quaternion(lower.normalized(),(q1.inverse()*(direction*reach-elbow_point)).normalized())
	return [q1,q2]

func _reach_dawn(actor: DawnPrototypeModel, target: Vector3, weight: float) -> void:
	var arm := actor.right_arm
	var elbow := actor.right_elbow
	var palm := elbow.get_node("Hand") as Node3D
	var solution := _arm_solution(arm.position,actor.upper_body.to_local(target),elbow.position,palm.position)
	arm.quaternion = arm.quaternion.slerp(solution[0],weight)
	elbow.quaternion = elbow.quaternion.slerp(solution[1],weight)

func _reach_jun(actor: JUN_RIG, target: Vector3, weight: float) -> void:
	var skel := actor.skeleton
	var chest := skel.get_bone_global_pose(1)
	var local_target := chest.affine_inverse()*actor.to_local(target)
	var upper := actor.rest_local[4].origin
	var lower := Vector3(-0.325,0.673,0.015)-actor.rest_global[4].origin
	var solution := _arm_solution(actor.rest_local[3].origin,local_target,upper,lower)
	skel.set_bone_pose_rotation(3,skel.get_bone_pose_rotation(3).slerp(solution[0],weight))
	skel.set_bone_pose_rotation(4,skel.get_bone_pose_rotation(4).slerp(solution[1],weight))
	skel.set_bone_pose_rotation(5,Quaternion.IDENTITY)
	skel.force_update_all_bone_transforms()

func _camera(cam: Camera3D, point: Vector3, target: Vector3, framing: float) -> void:
	cam.position = point
	cam.look_at(target,Vector3.UP)
	cam.size = framing

func apply_frame(index: int, t: float, cam: Camera3D) -> void:
	select_shot(index)
	if index == 0:
		_encounter(t,cam)
	else:
		_future(t,cam)

func _encounter(t: float, cam: Camera3D) -> void:
	# Walk in parallel, then stop and bring the inside hands together.
	var walk_time := minf(t,2.4)
	var braking := clampf((walk_time-1.90)/0.50,0.0,1.0)
	var distance := 0.66*(minf(walk_time,1.90)+0.50*(braking-0.5*braking*braking))
	var settled := smoothstep(1.90,2.40,t)
	var hand_weight := smoothstep(2.65,3.70,t)
	dawn.position = Vector3(-0.43,0,-1.60+distance)
	jun.position = Vector3(0.43,0,-1.60+distance)
	dawn.rotation = Vector3(0,0.13*settled,0)
	jun.rotation = Vector3(0,-0.13*settled,0)
	dawn.reset_pose()
	dawn.phase = fposmod(TAU*distance/0.96,TAU)
	dawn.blend = 1.0-settled
	dawn.update_pose(0.0,0.66,false)
	if t < 2.4:
		jun.sample_motion(1,fposmod(distance/0.38*0.60,1.0)*jun.motion_duration(1)/2.0)
		for i in range(jun.rest_local.size()):
			jun.skeleton.set_bone_pose_position(i,jun.skeleton.get_bone_pose_position(i).lerp(jun.rest_local[i].origin,settled))
			jun.skeleton.set_bone_pose_rotation(i,jun.skeleton.get_bone_pose_rotation(i).slerp(Quaternion.IDENTITY,settled))
		jun.skeleton.force_update_all_bone_transforms()
		var jun_head := jun.get_node("Head") as Node3D
		jun_head.transform = jun.skeleton.get_bone_global_pose(2)*jun.rest_global[2].affine_inverse()*jun.head_rest
	else:
		jun.sample_motion(0,fposmod(t-2.4,4.0))
	# Use actual skeleton and arm drivers to reach two adjacent palm centers.
	var contact := Vector3(0,0.755,dawn.position.z+0.12)
	_reach_dawn(dawn,contact+Vector3(-0.043,0,0),hand_weight)
	_reach_jun(jun,contact+Vector3(0.043,0,0),hand_weight)
	dawn.head.rotation.y = 0.19*settled
	jun.set_blink(0.0)
	dawn.skeletal_rig.sync()
	for i in range(petals.size()):
		var phase_value := fposmod(float(i)*0.13+t*0.21,1.0)
		petals[i].position = Vector3(sin(i*2.17+t*0.4)*2.2,0.08+2.7*(1.0-phase_value),cos(i*1.59)*2.6)
		petals[i].rotation = Vector3(t*0.7+i,t*0.8+i*0.2,t*1.1)
	var target := Vector3(0,1.04,dawn.position.z)
	_camera(cam,target+Vector3(1.7-0.9*settled,1.05-0.5*settled,4.6),target,lerpf(3.4,2.75,smoothstep(0.0,6.0,t)))

func _future(t: float, cam: Camera3D) -> void:
	var ceremony := t < 3.5
	wedding.visible = ceremony
	home.visible = not ceremony
	if wedding_mode != ceremony:
		_set_wedding(ceremony)
	adult_dawn.position = Vector3(-0.58 if ceremony else -0.70,0,0)
	adult_jun.position = Vector3(0.58 if ceremony else 0.70,0,0)
	adult_dawn.rotation = Vector3(0,0.16 if ceremony else 0.10,0)
	adult_jun.rotation = Vector3(0,-0.16 if ceremony else -0.10,0)
	adult_dawn.reset_pose()
	adult_dawn.head.scale = Vector3.ONE*0.91
	adult_dawn.head.rotation = Vector3(0.04,0.13,0.05)
	adult_jun.sample_motion(0,fposmod(t,4.0))
	var head_node := adult_jun.get_node("Head") as Node3D
	head_node.scale *= 0.91
	adult_jun.set_blink(0.0)
	adult_dawn.skeletal_rig.sync()
	if ceremony:
		_camera(cam,Vector3(1.65-0.32*t,1.85,4.9),Vector3(0,1.15,-0.1),3.55-0.10*t)
	else:
		var local_time := t-3.5
		child_figure.position = Vector3(0,0.035+0.012*absf(sin(local_time*4.0)),0.57)
		child_figure.rotation.y = 0.12*sin(local_time*1.4)
		adult_dawn.head.rotation.x = 0.12
		adult_dawn.skeletal_rig.sync()
		_camera(cam,Vector3(1.1-0.22*local_time,1.85,4.6),Vector3(0,1.06,0.0),3.3)
