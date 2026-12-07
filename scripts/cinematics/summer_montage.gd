extends Node3D
## Quatro planos isolados. Todos os movimentos são função do tempo local.
const MODEL = preload("res://scenes/characters/dawn_final_model.tscn")
var rooms: Array[Node3D] = []
var actors: Array[DawnPrototypeModel] = []
var pc_tiles: Array[MeshInstance3D] = []
var phone_tiles: Array[MeshInstance3D] = []
var ripples: Array[MeshInstance3D] = []
var confetti: Array[MeshInstance3D] = []
var phone: Node3D
var mats: Dictionary = {}
var boxes: Dictionary = {}
var sphere: SphereMesh
var defer_build := false
const BUILD_STEPS := 4

func _ready() -> void:
	if not defer_build:
		for i in range(BUILD_STEPS):
			build_step(i)

func build_step(index: int) -> void:
	match index:
		0: _build_pc()
		1: _build_phone()
		2: _build_pool()
		3: _build_podium()
	select_shot(-1)

func _mat(color_hex: String, glow: bool = false) -> StandardMaterial3D:
	var key := color_hex + str(glow)
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color_hex)
		m.roughness = 0.78
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[key] = m
	return mats[key] as StandardMaterial3D

func _box(parent: Node3D, point: Vector3, dimensions: Vector3, color_hex: String, glow: bool = false) -> MeshInstance3D:
	if not boxes.has(dimensions):
		var shape := BoxMesh.new()
		shape.size = dimensions
		boxes[dimensions] = shape
	var mesh := boxes[dimensions] as BoxMesh
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = _mat(color_hex, glow)
	parent.add_child(obj)
	obj.position = point
	return obj

func _ball(parent: Node3D, point: Vector3, dimensions: Vector3, color_hex: String) -> MeshInstance3D:
	if sphere == null:
		sphere = SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 16
		sphere.rings = 8
	var mesh := sphere
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = _mat(color_hex)
	parent.add_child(obj)
	obj.position = point
	obj.scale = dimensions
	return obj

func _room() -> Node3D:
	var room := Node3D.new()
	add_child(room)
	rooms.append(room)
	return room

func _actor(room: Node3D) -> DawnPrototypeModel:
	var actor := MODEL.instantiate() as DawnPrototypeModel
	room.add_child(actor)
	actor.apply_outfit("casual")
	# Pose and skin are updated explicitly by the cinematic clock.
	actor.set_process(false)
	actors.append(actor)
	return actor

func _interior(room: Node3D) -> void:
	_box(room, Vector3(0,-0.08,0), Vector3(7,0.16,6), "cba781")
	for i in range(15):
		_box(room, Vector3(0,0.006,-2.8+i*0.4), Vector3(7,0.008,0.012), "b38b68")
	_box(room, Vector3(0,1.6,2.45), Vector3(7,3.2,0.18), "e1d2e9")
	_box(room, Vector3(-3.4,1.6,0), Vector3(0.18,3.2,5), "e9dfec")
	_box(room, Vector3(-1.85,1.96,2.33), Vector3(1.6,1.22,0.09), "b8e0f1", true)
	for x in [-2.67,-1.85,-1.03]:
		_box(room, Vector3(x,1.96,2.25), Vector3(0.065,1.32,0.06), "f4eadb")
	for y in [1.32,1.96,2.60]:
		_box(room, Vector3(-1.85,y,2.25), Vector3(1.7,0.065,0.06), "f4eadb")
	_box(room, Vector3(-1.85,1.28,2.19), Vector3(1.82,0.075,0.25), "f3e3d2")
	_box(room, Vector3(-2.1,0.06,0.0), Vector3(1.65,0.09,2.5), "b89bc7")
	_box(room, Vector3(-2.3,0.37,0.2), Vector3(1.32,0.50,2.25), "987bb2")
	_box(room, Vector3(-2.3,0.68,0.2), Vector3(1.34,0.18,2.25), "e4d9ec")
	_box(room, Vector3(-2.3,0.79,-0.17), Vector3(1.32,0.12,1.48), "bba5d2")
	_box(room, Vector3(-2.3,0.81,0.98), Vector3(0.95,0.15,0.38), "f1e6f2")

func _chair(room: Node3D, point: Vector3) -> void:
	_box(room, point+Vector3(0,0.32,0), Vector3(0.56,0.08,0.54), "a68ac0")
	_box(room, point+Vector3(0,0.60,-0.25), Vector3(0.54,0.46,0.08), "9275ac")
	for x in [-0.22,0.22]:
		for z in [-0.21,0.21]:
			_box(room, point+Vector3(x,0.15,z), Vector3(0.07,0.3,0.07), "8a745e")

func _build_pc() -> void:
	var room := _room()
	_interior(room)
	_chair(room,Vector3.ZERO)
	_box(room, Vector3(0,0.70,0.79),Vector3(1.8,0.085,0.90),"c49a74")
	for x in [-0.79,0.79]:
		_box(room,Vector3(x,0.34,0.79),Vector3(0.10,0.68,0.78),"ad805c")
	_box(room,Vector3(0,0.80,1.02),Vector3(0.47,0.08,0.25),"484654")
	_box(room,Vector3(0,0.98,1.04),Vector3(0.12,0.30,0.12),"484654")
	_box(room,Vector3(0,1.29,1.05),Vector3(1.13,0.77,0.15),"34343f")
	_box(room,Vector3(0,1.29,0.963),Vector3(1.03,0.66,0.028),"223b58",true)
	for row in range(3):
		for col in range(7):
			pc_tiles.append(_box(room,Vector3(-0.42+col*0.14,1.08+row*0.17,0.94),Vector3(0.115,0.14,0.016),["7dc6d4","efc37d","a98dd1","e794ae"][ (row+col)%4 ],true))
	_box(room,Vector3(0,0.765,0.46),Vector3(0.57,0.045,0.25),"3c3d49")
	for row in range(3):
		for col in range(10):
			_box(room,Vector3(-0.245+col*0.054,0.793,0.39+row*0.065),Vector3(0.046,0.012,0.044),"777783")
	_box(room,Vector3(0.70,0.78,0.55),Vector3(0.13,0.06,0.21),"51505d")
	_box(room,Vector3(0.68,0.28,1.02),Vector3(0.30,0.56,0.42),"42424c")
	_box(room,Vector3(0.68,0.45,0.802),Vector3(0.17,0.04,0.01),"98c6a2",true)
	_actor(room)

func _build_phone() -> void:
	var room := _room()
	_interior(room)
	_chair(room,Vector3.ZERO)
	_actor(room)
	phone = Node3D.new()
	room.add_child(phone)
	_box(phone,Vector3.ZERO,Vector3(0.31,0.42,0.045),"34343e")
	_box(phone,Vector3(0,0.014,-0.026),Vector3(0.27,0.33,0.008),"25475b",true)
	for row in range(4):
		for col in range(3):
			phone_tiles.append(_box(phone,Vector3(-0.083+col*0.083,-0.095+row*0.071,-0.033),Vector3(0.067,0.059,0.008),["efb77b","83c6c5","c899dc","e68da1"][(row+col)%4],true))
	_box(phone,Vector3(0,-0.185,-0.028),Vector3(0.065,0.023,0.009),"a8a8ae")

func _pool_deck(room: Node3D) -> void:
	_box(room,Vector3(0,-0.30,0),Vector3(9,0.24,15),"cce0e2")
	for x in [-3.7,3.7]:
		_box(room,Vector3(x,0.02,0),Vector3(1.5,0.42,15),"e8eee6")
	for z in [-6.75,6.75]:
		_box(room,Vector3(0,0.02,z),Vector3(6,0.42,1.5),"e8eee6")
	for x in [-3.0,-1.0,1.0,3.0]:
		for i in range(40):
			_box(room,Vector3(x,0.055,-5.85+i*0.30),Vector3(0.10,0.10,0.24),"d9e8ee" if i%2==0 else "5589b7")
	for x in [-2.0,0.0,2.0]:
		_box(room,Vector3(x,-0.165,0),Vector3(0.095,0.015,11.5),"437ca5")
	var water := _box(room,Vector3(0,-0.035,0),Vector3(6.0,0.025,12),"7bc8e4")
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = Color(0.32,0.68,0.83,0.58)
	liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	liquid.roughness = 0.25
	water.material_override = liquid
	for x in [-4.35,4.35]:
		_box(room,Vector3(x,1.4,0),Vector3(0.13,2.8,15),"d7e4e5")
		for i in range(7):
			_box(room,Vector3(x*0.98,1.95,-6+i*2),Vector3(0.08,0.95,1.55),"a9d6e7",true)
	for x in [-2.0,0.0,2.0]:
		_box(room,Vector3(x,0.27,-6.15),Vector3(0.65,0.16,0.68),"456f96")

func _sport_outfit(actor: DawnPrototypeModel) -> void:
	# Roupa esportiva provisória exclusiva da cinemática, sem alterar recursos compartilhados.
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var item := node as MeshInstance3D
		if not str(item.get_path()).contains("Outfit_casual"):
			continue
		if str(item.name) in ["Sneaker","Sole","ToeCap","Lace0","Lace1","Lace2","Sock"]:
			item.hide()
		elif str(item.name) in ["Jacket","Hem","Hips","UpperLeg","ShortHem","Sleeve","SleeveTrim","NeckTrim"]:
			item.material_override = _mat("315d86" if str(item.name) not in ["SleeveTrim","NeckTrim"] else "9ce1e0")
	for i in range(actor.skeletal_rig.source_meshes.size()):
		var source := actor.skeletal_rig.source_meshes[i]
		if str(source.get_path()).contains("Outfit_casual") and str(source.name) in ["UpperLeg","Sleeve"]:
			actor.skeletal_rig.skinned_meshes[i].material_override = _mat("315d86")
	for ankle in actor.skeletal_rig.ankles:
		_ball(ankle,Vector3(0,-0.025,0.045),Vector3(0.16,0.12,0.25),"edc0a3")
	actor.skeletal_rig.sync()

func _build_pool() -> void:
	var room := _room()
	_pool_deck(room)
	var actor := _actor(room)
	_sport_outfit(actor)
	for i in range(12):
		ripples.append(_box(room,Vector3.ZERO,Vector3(0.15+0.035*i,0.012,0.045),"d5f4f7",true))

func _build_podium() -> void:
	var room := _room()
	_box(room,Vector3(0,-0.10,0),Vector3(9,0.2,7),"dbe9eb")
	_box(room,Vector3(0,1.75,-2.3),Vector3(7,3.5,0.12),"a5c8dd")
	_box(room,Vector3(0,1.98,-2.20),Vector3(4.9,0.95,0.06),"426c91")
	var banner_label := Label3D.new()
	banner_label.text = "COMPETIÇÃO DE NATAÇÃO"
	banner_label.font_size = 56
	banner_label.pixel_size = 0.005
	banner_label.modulate = Color("f5f2dc")
	room.add_child(banner_label)
	banner_label.position = Vector3(0,2.0,-2.15)
	# Pódio sem número/medalha: classificação ainda não definida no roteiro.
	for x in [-1.30,0.0,1.30]:
		_box(room,Vector3(x,0.19,0),Vector3(1.22,0.38,1.25),"668db0")
		_box(room,Vector3(x,0.40,0),Vector3(1.22,0.055,1.25),"e2eef0")
		_box(room,Vector3(x,0.21,0.64),Vector3(0.95,0.16,0.035),"a4d7d9")
	var actor := _actor(room)
	_sport_outfit(actor)
	for i in range(28):
		confetti.append(_box(room,Vector3.ZERO,Vector3(0.065,0.032,0.025),["e6b667","a38acb","e995ac","91d2cc"][i%4],true))

func select_shot(index: int) -> void:
	for i in range(rooms.size()):
		rooms[i].visible = i == index

func _seated(actor: DawnPrototypeModel) -> void:
	actor.reset_pose()
	actor.position = Vector3.ZERO
	actor.rotation = Vector3.ZERO
	actor.body.position.y = -0.16
	actor.left_leg.rotation.x = -1.32
	actor.right_leg.rotation.x = -1.32
	actor.left_knee.rotation.x = 1.32
	actor.right_knee.rotation.x = 1.32
	actor.left_arm.rotation = Vector3(-0.80,0,0.15)
	actor.right_arm.rotation = Vector3(-0.80,0,-0.15)
	actor.left_elbow.rotation.x = -0.75
	actor.right_elbow.rotation.x = -0.75

func _camera(cam: Camera3D, point: Vector3, target: Vector3, framing: float) -> void:
	cam.position = point
	cam.look_at(target,Vector3.UP)
	cam.size = framing

func apply_frame(index: int, t: float, cam: Camera3D) -> void:
	select_shot(index)
	var actor := actors[index]
	match index:
		0:
			_seated(actor)
			actor.head.rotation.x = 0.04+0.035*sin(t*3.2)
			actor.left_elbow.rotation.x = -0.64+0.12*sin(t*13.0)
			actor.right_elbow.rotation.x = -0.64+0.12*cos(t*13.0)
			for i in range(pc_tiles.size()):
				pc_tiles[i].visible = (i+int(t*4.0))%7 != 0
			_camera(cam,Vector3(2.7,1.83,-0.55),Vector3(0,0.94,0.46),lerpf(3.0,2.65,t/5.0))
		1:
			_seated(actor)
			actor.head.rotation.x = 0.28
			actor.left_arm.rotation = Vector3(-0.94,0,0.35)
			actor.right_arm.rotation = Vector3(-0.94,0,-0.35)
			actor.left_elbow.rotation.x = -0.85+0.04*sin(t*9)
			actor.right_elbow.rotation.x = -0.85+0.08*sin(t*12)
			var left_hand := actor.left_elbow.get_node("Hand") as Node3D
			var right_hand := actor.right_elbow.get_node("Hand") as Node3D
			phone.position = to_local((left_hand.global_position+right_hand.global_position)*0.5)+Vector3(0,0.055,0.035)
			phone.rotation.x = 0.32
			for i in range(phone_tiles.size()):
				phone_tiles[i].visible = (i+int(t*5.0))%5 != 0
			_camera(cam,Vector3(0.92,1.63,-0.15),phone.position+Vector3(0,0.045,0),1.16)
		2:
			actor.reset_pose()
			var cycle := t*TAU/1.25
			actor.position = Vector3(0,0.10+0.025*cos(cycle*2.0),-4.4+t*1.05)
			actor.rotation = Vector3(PI*0.5,0,0)
			actor.upper_body.rotation.y = 0.23*sin(cycle)
			actor.head.rotation.y = 0.20*sin(cycle)
			actor.left_arm.rotation = Vector3(-PI+fposmod(cycle,TAU),0,-0.17)
			actor.right_arm.rotation = Vector3(-PI+fposmod(cycle+PI,TAU),0,0.17)
			actor.left_elbow.rotation.x = -0.65*maxf(0,sin(cycle))
			actor.right_elbow.rotation.x = -0.65*maxf(0,-sin(cycle))
			actor.left_leg.rotation.x = 0.19*sin(cycle*3.0)
			actor.right_leg.rotation.x = -0.19*sin(cycle*3.0)
			actor.left_knee.rotation.x = 0.21*maxf(0,sin(cycle*3.0))
			actor.right_knee.rotation.x = 0.21*maxf(0,-sin(cycle*3.0))
			for i in range(ripples.size()):
				var p := fposmod(t*1.6+i*0.17,1.0)
				ripples[i].position = Vector3((-1 if i%2==0 else 1)*(0.24+p*0.55),0.015,actor.position.z+0.65-p*1.6)
			var target := actor.position+Vector3(0,0.20,0.85)
			_camera(cam,target+Vector3(3.8,2.45,1.1),target,3.2)
		3:
			actor.reset_pose()
			actor.position = Vector3(0,0.428+0.025*absf(sin(t*4.0)),0)
			actor.rotation = Vector3.ZERO
			var cheer := smoothstep(0.0,0.75,t)
			actor.left_arm.rotation = Vector3(-0.32,0,-0.19-1.90*cheer)
			actor.right_arm.rotation = Vector3(-0.32,0,0.19+1.90*cheer)
			actor.left_elbow.rotation.x = -0.23
			actor.right_elbow.rotation.x = -0.23
			actor.head.rotation.z = 0.05*sin(t*3.0)
			for i in range(confetti.size()):
				var p := fposmod(float(i)*0.137+t*0.38,1.0)
				confetti[i].position = Vector3(sin(i*2.17)*2.6+sin(t+i)*0.12,0.48+3.0*(1.0-p),0.2+cos(i*1.43)*1.15)
				confetti[i].rotation = Vector3(t*2+i,t+i*0.3,t*3+i)
			_camera(cam,Vector3(3.0,2.25+t*0.12,5.2),Vector3(0,1.35,-0.1),4.3)
	actor.skeletal_rig.sync()
