class_name DawnPrototypeModel
extends Node3D
## Rig procedural de protótipo: pivôs de quadril, tronco, joelhos e cotovelos.
## Frente local +Z. Somente os nós visuais são animados; as cápsulas físicas não mudam.
@onready var body: Node3D = $Body
@onready var upper_body: Node3D = $Body/UpperBody
@onready var head: Node3D = $Body/UpperBody/Head
@onready var left_arm: Node3D = $Body/UpperBody/LeftArm
@onready var right_arm: Node3D = $Body/UpperBody/RightArm
@onready var left_elbow: Node3D = $Body/UpperBody/LeftArm/Elbow
@onready var right_elbow: Node3D = $Body/UpperBody/RightArm/Elbow
@onready var left_leg: Node3D = $Body/LeftLeg
@onready var right_leg: Node3D = $Body/RightLeg
@onready var left_knee: Node3D = $Body/LeftLeg/Knee
@onready var right_knee: Node3D = $Body/RightLeg/Knee
var phase: float = 0.0
var blend: float = 0.0
var run_blend: float = 0.0
var idle_phase: float = 0.0
var final_rig: bool = false

# Native skeletal skinning for Dawn; Makoto retains the original rig.
const SKELETAL_RIG = preload("res://scripts/player/dawn_skeletal_rig.gd")
var skeletal_rig: SKELETAL_RIG

func _ready() -> void:
	final_rig = has_node("Body/UpperBody/Head/PirateSkullClip")
	if final_rig:
		skeletal_rig = SKELETAL_RIG.new()
		skeletal_rig.setup(self)
	set_process(final_rig)

func _process(_delta: float) -> void:
	if final_rig:
		skeletal_rig.sync()

func update_pose(delta: float, speed: float, running: bool, lean_limit: float = 1.0) -> void:
	# A pose responde à velocidade real: não corre no lugar contra uma parede.
	var weight := clampf(speed / 1.1, 0.0, 1.0) if speed > 0.08 else 0.0
	var run_weight: float = smoothstep(0.9, 3.35, speed) if running else 0.0
	blend = move_toward(blend, weight, delta * 7.0)
	run_blend = move_toward(run_blend, run_weight, delta * 5.0)
	idle_phase = fmod(idle_phase + delta * 2.2, TAU)
	var cadence := lerpf(7.0, 12.0, run_blend)
	if final_rig:
		# Distance-based cadence matches the movement instead of an arbitrary timer.
		cadence = TAU * speed / lerpf(0.96, 1.56, run_blend)
	phase = fmod(phase + delta * cadence * (1.0 if final_rig else blend), TAU)
	var stride := sin(phase)
	var counter := cos(phase)
	var strength := blend
	var sprint := run_blend * blend
	if final_rig:
		_update_final_gait(strength, sprint, lean_limit)
		skeletal_rig.sync()
		return
	# Passadas opostas; o joelho recolhe no retorno da perna.
	var leg_swing := lerpf(0.40, 0.91, run_blend) * strength
	left_leg.rotation.x = stride * leg_swing - 0.12 * sprint
	right_leg.rotation.x = -stride * leg_swing - 0.12 * sprint
	left_knee.rotation.x = maxf(0.0, sin(phase + 0.8)) * (0.10 * strength + 0.94 * sprint)
	right_knee.rotation.x = maxf(0.0, -sin(phase + 0.8)) * (0.10 * strength + 0.94 * sprint)
	# Ombros alternados; cotovelos flexionam para a frente (+Z).
	var arm_swing := lerpf(0.30, 0.70, run_blend) * strength
	left_arm.rotation = Vector3(-stride * arm_swing + 0.23 * sprint, 0.0, deg_to_rad(-11.0 + 5.0 * sprint))
	right_arm.rotation = Vector3(stride * arm_swing + 0.23 * sprint, 0.0, deg_to_rad(11.0 - 5.0 * sprint))
	left_elbow.rotation.x = -(0.08 * strength + (0.98 + 0.15 * stride) * sprint)
	right_elbow.rotation.x = -(0.08 * strength + (0.98 - 0.15 * stride) * sprint)
	# Inclinação do tronco em torno do quadril, não do chão.
	upper_body.rotation = Vector3(deg_to_rad(17.0) * sprint + 0.025 * counter * sprint, -stride * 0.14 * sprint, -stride * 0.055 * sprint) * lean_limit
	head.rotation = Vector3(-deg_to_rad(10.0) * sprint, stride * 0.055 * sprint, stride * 0.025 * sprint) * lean_limit
	# Compensação aproximada da altura das pantufas no ciclo de corrida.
	# Evita que a passada longa deixe os dois pés excessivamente elevados.
	var walk_bob := absf(stride) * 0.045 * strength + sin(idle_phase) * 0.009 * (1.0 - strength)
	var lowest_foot := minf(_foot_bottom(left_leg.rotation.x, left_knee.rotation.x), _foot_bottom(right_leg.rotation.x, right_knee.rotation.x))
	var run_bob := -lowest_foot + 0.065 * absf(stride)
	body.position.y = lerpf(walk_bob, run_bob, sprint)

# Foot trajectory in model-local space, with a constant-speed support phase.
# An analytic two-link IK solves the hip/knee; the ankle is independent.
const THIGH := 0.230625
const SHIN := 0.215
const REST_ANKLE := 0.094375
const HIP_HEIGHT := 0.54

func _foot_target(cycle: float, stance: float, span: float, lift: float) -> Vector2:
	if cycle < stance:
		return Vector2(lerpf(span * 0.5, -span * 0.5, cycle / stance), 0.0)
	var t := (cycle - stance) / (1.0 - stance)
	# Hermite reversal joins the constant backward support velocity on both ends.
	var tangent := -span * (1.0 - stance) / stance
	var z := lerpf(-span * 0.5, span * 0.5, t*t*(3.0-2.0*t)) + tangent * (2.0*t*t*t - 3.0*t*t + t)
	return Vector2(z, lift * pow(sin(PI*t), 1.5))

func _update_final_gait(strength: float, sprint: float, lean_limit: float) -> void:
	var cycle := phase / TAU
	var stance := lerpf(0.56, 0.36, run_blend)
	var span := lerpf(0.96, 1.56, run_blend) * stance
	var lift := lerpf(0.055, 0.12, run_blend)
	var l := _foot_target(cycle, stance, span, lift) * strength
	var r := _foot_target(fmod(cycle + 0.5, 1.0), stance, span, lift) * strength
	# Lower the pelvis enough for both targets to remain inside the reachable envelope.
	var hip_y := HIP_HEIGHT - lerpf(0.018, 0.040, run_blend)*strength
	var reach := THIGH + SHIN - 0.003
	if strength > 0.001:
		for target: Vector2 in [l, r]:
			hip_y = minf(hip_y, REST_ANKLE + target.y + sqrt(maxf(0.0, reach*reach-target.x*target.x)))
		# Tiny flight-phase rise only when both feet are off the ground.
		if cycle >= stance and fmod(cycle+0.5,1.0) >= stance:
			hip_y += minf(l.y, r.y)*0.12*sprint
			for target: Vector2 in [l, r]:
				hip_y = minf(hip_y, REST_ANKLE + target.y + sqrt(maxf(0.0, reach*reach-target.x*target.x)))
	body.position.y = hip_y - HIP_HEIGHT
	_solve_leg(left_leg, left_knee, skeletal_rig.ankles[0], l, hip_y, strength)
	_solve_leg(right_leg, right_knee, skeletal_rig.ankles[1], r, hip_y, strength)
	# Arms oppose the legs; shoulder yaw and elbow flex are separate.
	var stride := clampf((l.x-r.x)/0.56, -1.0, 1.0)
	var swing := lerpf(0.28, 0.61, run_blend)
	left_arm.rotation = Vector3(stride*swing + 0.09*sprint, -stride*0.035*strength, deg_to_rad(-11.0 + 4.0*sprint))
	right_arm.rotation = Vector3(-stride*swing + 0.09*sprint, -stride*0.035*strength, deg_to_rad(11.0 - 4.0*sprint))
	left_elbow.rotation.x = -(0.12*strength + (0.82-0.13*stride)*sprint)
	right_elbow.rotation.x = -(0.12*strength + (0.82+0.13*stride)*sprint)
	upper_body.rotation = Vector3(deg_to_rad(17.0)*sprint, -stride*(0.04*strength+0.065*sprint), -stride*0.025*strength)*lean_limit
	head.rotation = Vector3(-deg_to_rad(10.0)*sprint, stride*0.025*sprint, stride*0.012*strength)*lean_limit

func _solve_leg(hip: Node3D, knee: Node3D, ankle: Node3D, target: Vector2, hip_y: float, strength: float) -> void:
	if strength < 0.001:
		hip.rotation.x = 0.0
		knee.rotation.x = 0.0
		ankle.rotation.x = 0.0
		return
	var down := hip_y - REST_ANKLE - target.y
	var dist := clampf(Vector2(target.x, down).length(), 0.035, THIGH+SHIN-0.00001)
	var direction := atan2(-target.x, down)
	var bend := acos(clampf((dist*dist-THIGH*THIGH-SHIN*SHIN)/(2.0*THIGH*SHIN), -1.0, 1.0))
	var angle := direction - acos(clampf((THIGH*THIGH+dist*dist-SHIN*SHIN)/(2.0*THIGH*dist), -1.0, 1.0))
	hip.rotation.x = angle
	knee.rotation.x = bend
	# Neutral sole pitch in stance and mild toe movement in recovery.
	var foot_pitch := 0.13 * clampf(-target.x/0.3, -1.0, 1.0) * clampf(target.y/0.08, 0.0, 1.0)
	ankle.rotation.x = foot_pitch - angle - bend

func _foot_bottom(hip_angle: float, knee_angle: float) -> float:
	# Medidas da pantufa e dos segmentos em dawn_prototype_model.tscn.
	var angle := hip_angle + knee_angle
	var center_y := 0.48 - 0.205 * cos(hip_angle) - 0.20 * cos(angle) - 0.055 * sin(angle)
	var extent := sqrt(pow(0.075 * cos(angle), 2.0) + pow(0.17 * sin(angle), 2.0))
	return center_y - extent

func reset_pose() -> void:
	phase = 0.0
	blend = 0.0
	run_blend = 0.0
	idle_phase = 0.0
	body.position.y = 0.0
	upper_body.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	left_arm.rotation = Vector3(0.0, 0.0, deg_to_rad(-11.0))
	right_arm.rotation = Vector3(0.0, 0.0, deg_to_rad(11.0))
	left_leg.rotation = Vector3.ZERO
	right_leg.rotation = Vector3.ZERO
	left_elbow.rotation = Vector3.ZERO
	right_elbow.rotation = Vector3.ZERO
	left_knee.rotation = Vector3.ZERO
	right_knee.rotation = Vector3.ZERO
	if final_rig and skeletal_rig != null:
		for ankle in skeletal_rig.ankles:
			(ankle as Node3D).rotation = Vector3.ZERO
		skeletal_rig.sync()

## Seleção de malhas de vestimenta. O caminho legado permanece para atores provisórios.
func apply_outfit(id: String) -> void:
	if has_node("Body/UpperBody/Head/PirateSkullClip"):
		var outfit_group := str({"pajamas": "pajamas", "school_navy": "school", "school_cardigan": "cardigan", "casual": "casual"}.get(id, "pajamas"))
		for part in find_children("Outfit_*", "Node3D", true, false):
			(part as Node3D).visible = str(part.name) == "Outfit_" + outfit_group
		if skeletal_rig != null:
			skeletal_rig.sync()
		return
	if id not in ["school_navy", "school_cardigan"]:
		return
	var top := StandardMaterial3D.new()
	top.albedo_color = Color("334566") if id == "school_navy" else Color("c6a27e")
	top.roughness = 0.82
	var pants := StandardMaterial3D.new()
	pants.albedo_color = Color("29354b")
	pants.roughness = 0.82
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("f5eee2")
	var shoes := StandardMaterial3D.new()
	shoes.albedo_color = Color("493631")
	var tie := StandardMaterial3D.new()
	tie.albedo_color = Color("9a3b53")
	for part in ["Body/UpperBody/Torso", "Body/UpperBody/LeftArm/Sleeve", "Body/UpperBody/RightArm/Sleeve", "Body/UpperBody/LeftArm/Elbow/Forearm", "Body/UpperBody/RightArm/Elbow/Forearm"]:
		(get_node(part) as MeshInstance3D).material_override = top
	for part in ["Body/Hips", "Body/LeftLeg/Pants", "Body/RightLeg/Pants", "Body/LeftLeg/Knee/LowerPants", "Body/RightLeg/Knee/LowerPants"]:
		(get_node(part) as MeshInstance3D).material_override = pants
	for part in ["Body/UpperBody/Collar", "Body/UpperBody/LeftArm/Elbow/Cuff", "Body/UpperBody/RightArm/Elbow/Cuff"]:
		(get_node(part) as MeshInstance3D).material_override = trim
	for part in ["Body/LeftLeg/Knee/Slipper", "Body/RightLeg/Knee/Slipper"]:
		(get_node(part) as MeshInstance3D).material_override = shoes
	for i in range(3):
		(get_node("Body/UpperBody/Button%d" % i) as MeshInstance3D).material_override = tie
	# Colarinho branco e detalhe de gravata, dentro do envelope do tronco.
	var accent := upper_body.get_node_or_null("SchoolTie") as MeshInstance3D
	if accent == null:
		accent = MeshInstance3D.new()
		accent.name = "SchoolTie"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.065, 0.19, 0.025)
		accent.mesh = mesh
		accent.position = Vector3(0, 0.29, 0.18)
		upper_body.add_child(accent)
	accent.material_override = tie
