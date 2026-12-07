extends Node3D
## Planos 10–12. Atores e materiais privados; nenhuma alteração no estado da partida.
const ROOM = preload("res://assets/environments/bedroom/bedroom_geometry.tscn")
const MODEL = preload("res://scenes/characters/dawn_final_model.tscn")
const SLEEP_PELVIS := Vector3(0.13, 1.02, -2.07)
const SIT_PELVIS := Vector3(0.13, 0.92, -2.07)
const ALARM_PELVIS := Vector3(-0.25, 0.90, -2.90)
var sleeper: DawnPrototypeModel
var room: Node3D
var window_material: StandardMaterial3D
var window_light: OmniLight3D
var bedside_light: OmniLight3D
var fill_light: DirectionalLight3D
var alarm_button: MeshInstance3D
var alarm_digits: Array[MeshInstance3D] = []
var digit_material: StandardMaterial3D
var alarm_top_rest: Vector3

var defer_build := false

func _ready() -> void:
	if not defer_build:
		build_room()
		build_sleeper()
		finish_setup()

func build_room() -> void:
	room = ROOM.instantiate() as Node3D
	add_child(room)

func build_sleeper() -> void:
	sleeper = MODEL.instantiate() as DawnPrototypeModel
	add_child(sleeper)
	sleeper.apply_outfit("pajamas")

func finish_setup() -> void:
	var window_mesh := room.get_node("Window/OutsideView") as MeshInstance3D
	window_material = window_mesh.material_override.duplicate() as StandardMaterial3D
	window_mesh.material_override = window_material
	alarm_button = room.get_node("Nightstand/AlarmTop") as MeshInstance3D
	alarm_top_rest = alarm_button.position
	for path in ["Nightstand/AlarmDigitA", "Nightstand/AlarmDigitB"]:
		alarm_digits.append(room.get_node(path) as MeshInstance3D)
	digit_material = alarm_digits[0].material_override.duplicate() as StandardMaterial3D
	digit_material.emission_enabled = true
	for digit in alarm_digits:
		digit.material_override = digit_material
	window_light = OmniLight3D.new()
	window_light.position = Vector3(1.75, 2.18, -3.10)
	window_light.omni_range = 5.0
	add_child(window_light)
	bedside_light = OmniLight3D.new()
	bedside_light.position = Vector3(-1.32, 1.25, -3.18)
	bedside_light.omni_range = 1.7
	add_child(bedside_light)
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-38, -65, 0)
	fill_light.light_color = Color("e3e8ff")
	add_child(fill_light)
	hide()

func _eyes(closed: bool) -> void:
	for side in ["Left", "Right"]:
		(sleeper.head.get_node(side + "EyeGroup") as Node3D).visible = not closed
		(sleeper.head.get_node(side + "ClosedEye") as Node3D).visible = closed

func _pose(pelvis: Vector3, rise: float, turn: float, alarm_lean: float, breath: float) -> void:
	# Pivot no quadril: evita translação independente da cabeça ao sentar.
	sleeper.reset_pose()
	sleeper.rotation = Vector3(lerpf(-PI/2.0, 0.0, rise), -0.38*turn, 0.0)
	sleeper.position = pelvis - sleeper.transform.basis * Vector3(0, 0.54, 0)
	sleeper.upper_body.rotation.x = breath
	sleeper.upper_body.rotation.z = alarm_lean
	sleeper.head.rotation.x = -breath*0.4
	sleeper.head.rotation.z = -alarm_lean*0.30
	sleeper.head.rotation.y = -alarm_lean*0.75
	for leg in [sleeper.left_leg, sleeper.right_leg]:
		leg.rotation.x = -PI/2.0*rise
	for knee in [sleeper.left_knee, sleeper.right_knee]:
		knee.rotation.x = rise*lerpf(0.12, 0.35, turn)

func _reach_alarm(weight: float, press: float) -> void:
	# Solução de dois segmentos, no espaço do tronco. O alvo é o botão original.
	var arm := sleeper.left_arm
	var elbow := sleeper.left_elbow
	var hand := elbow.get_node("Hand") as Node3D
	var target := alarm_button.global_position + Vector3(0, 0.058-0.012*press, 0)
	var delta := sleeper.upper_body.to_local(target)-arm.position
	var direction := delta.normalized() if delta.length()>0.0001 else Vector3.DOWN
	var a := elbow.position.length()
	var b := hand.position.length()
	var reach := clampf(delta.length(), absf(a-b)+0.0001, a+b-0.0001)
	var along := (a*a-b*b+reach*reach)/(2.0*reach)
	var pole := Vector3.BACK-direction*Vector3.BACK.dot(direction)
	if pole.length_squared()<0.0001:
		pole = Vector3.RIGHT-direction*Vector3.RIGHT.dot(direction)
	var elbow_point := direction*along+pole.normalized()*sqrt(maxf(0.0,a*a-along*along))
	var q1 := Quaternion(elbow.position.normalized(), elbow_point.normalized())
	var q2 := Quaternion(hand.position.normalized(), (q1.inverse()*(direction*reach-elbow_point)).normalized())
	arm.quaternion = arm.quaternion.slerp(q1,weight)
	elbow.quaternion = elbow.quaternion.slerp(q2,weight)

func _frame(cam: Camera3D, target: Vector3, offset: Vector3, framing: float) -> void:
	cam.position = target+offset
	cam.look_at(target,Vector3.UP)
	cam.size = framing

func apply_frame(shot: int, t: float, cam: Camera3D) -> void:
	show()
	var daylight := smoothstep(0.4,3.8,t) if shot==11 else (1.0 if shot==12 else 0.0)
	window_material.albedo_color = Color("343b70").lerp(Color.WHITE,daylight)
	window_material.emission_energy_multiplier = lerpf(0.015,0.10,daylight)
	window_light.light_color = Color("99b0ff").lerp(Color(1.0,0.78,0.48),daylight)
	window_light.light_energy = lerpf(0.26,0.62,daylight)
	bedside_light.light_color = Color("ffd38a").lerp(Color(1.0,0.75,0.37),daylight)
	bedside_light.light_energy = lerpf(0.10,0.23,daylight)
	fill_light.light_color = Color("e3e8ff").lerp(Color(0.89,0.91,1.0),daylight)
	fill_light.light_energy = lerpf(0.17,0.28,daylight)
	alarm_button.position = alarm_top_rest
	digit_material.emission = Color("91e5ad")
	digit_material.emission_energy_multiplier = 0.45
	if shot==10:
		var rise := smoothstep(0.30,1.22,t)*(1.0-smoothstep(4.35,5.85,t))
		var breathing := sin(t*7.0)*0.025*rise*(1.0-smoothstep(3.5,5.5,t))
		_pose(SLEEP_PELVIS.lerp(SIT_PELVIS,rise),rise,0.0,0.0,breathing)
		_eyes(t<0.35 or t>=5.65)
		sleeper.left_arm.rotation.x = -0.55*rise
		sleeper.right_arm.rotation.x = -0.42*rise
		sleeper.left_elbow.rotation.x = -0.65*rise
		sleeper.right_elbow.rotation.x = -0.60*rise
		sleeper.head.rotation.y = sin(t*2.5)*0.15*rise
		_frame(cam,Vector3(0.13,1.05,-2.34),Vector3(2.4,2.65,3.3),lerpf(3.15,2.65,smoothstep(0.2,1.5,t)))
	elif shot==11:
		_pose(SLEEP_PELVIS,0.0,0.0,0.0,sin(t*2.2)*0.008)
		_eyes(true)
		_frame(cam,Vector3(0.55,1.28,-2.55),Vector3(4.3,3.5,5.4),5.15)
	else:
		var rise := smoothstep(0.82,1.64,t)*(1.0-smoothstep(4.5,5.45,t))
		var turn := smoothstep(1.64,2.45,t)*(1.0-smoothstep(3.95,4.5,t))
		var weight := smoothstep(2.42,3.10,t)*(1.0-smoothstep(3.40,3.95,t))
		var press := smoothstep(3.10,3.25,t)*(1.0-smoothstep(3.30,3.48,t))
		var pelvis := SLEEP_PELVIS.lerp(SIT_PELVIS,rise).lerp(ALARM_PELVIS,turn)
		_pose(pelvis,rise,turn,0.86*weight,0.0)
		_eyes(t<0.45)
		alarm_button.position.y -= 0.012*press
		_reach_alarm(weight,press)
		if t<3.25:
			digit_material.emission_energy_multiplier = 0.65+0.22*sin(t*TAU*1.3)
		# Câmera acompanha a aproximação ao criado-mudo e retorna ao leito.
		var close := smoothstep(1.65,2.65,t)*(1.0-smoothstep(3.65,5.1,t))
		_frame(cam,Vector3(0.13,1.05,-2.34).lerp(Vector3(-0.51,1.03,-2.91),close),Vector3(2.4,2.65,3.3).lerp(Vector3(0.95,1.8,2.15),close),lerpf(3.15,2.15,close))
	# A pose final é amostrada diretamente, inclusive após seek reverso.
	sleeper.skeletal_rig.sync()
