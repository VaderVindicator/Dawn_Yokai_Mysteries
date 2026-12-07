class_name DawnPlayerController
extends CharacterBody3D
## Controlador reutilizável: o modelo usa +Z como frente.
@export var walk_speed: float = 2.1
@export var run_speed: float = 3.7
@export var acceleration: float = 15.0
@export var turn_speed: float = 15.0
@onready var visual: Node3D = $Visual
@onready var model: DawnPrototypeModel = $Visual/DawnModel
var input_enabled: bool = true
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
# Envelope maior utilizado somente para testar espaço para a inclinação da corrida.
# A colisão física permanece fixa e simétrica, inclusive durante giros.
var _lean_limit: float = 0.4
var _lean_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _lean_shape: CapsuleShape3D = CapsuleShape3D.new()

func _ready() -> void:
	_lean_query.shape = _lean_shape
	_lean_query.collision_mask = collision_mask
	_lean_query.exclude = [get_rid()]
	_lean_query.collide_with_areas = false

func _physics_process(delta: float) -> void:
	var axes := Vector2.ZERO
	if input_enabled:
		axes = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(axes.x, 0.0, axes.y)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var right := camera.global_transform.basis.x
		var back := camera.global_transform.basis.z
		right.y = 0.0
		back.y = 0.0
		direction = right.normalized() * axes.x + back.normalized() * axes.y
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	var running := input_enabled and Input.is_action_pressed("run")
	var target := direction * (run_speed if running else walk_speed)
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	if direction.length_squared() > 0.001:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-turn_speed * delta))
	move_and_slide()
	var actual := get_real_velocity()
	var speed := Vector2(actual.x, actual.z).length()
	var allowed := 0.4
	if running or model.run_blend > 0.001:
		# Teste depois de move_and_slide: a pose é limitada na posição real deste quadro.
		# O volume maior não bloqueia o deslocamento e não modifica a colisão física.
		if _has_lean_clearance(0.74):
			allowed = 1.0
		elif _has_lean_clearance(0.68):
			allowed = 0.8
		elif _has_lean_clearance(0.63):
			allowed = 0.6
	# Reduz imediatamente se necessário; recupera gradualmente em área livre.
	_lean_limit = minf(allowed, move_toward(_lean_limit, allowed, delta * 5.0))
	model.update_pose(delta, speed, running, _lean_limit)

func _has_lean_clearance(radius: float) -> bool:
	_lean_shape.radius = radius
	_lean_shape.height = 0.61 + 2.0 * radius
	_lean_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 1.225, 0))
	return get_world_3d().direct_space_state.intersect_shape(_lean_query, 1).is_empty()

func reset_at(spawn: Vector3) -> void:
	global_position = spawn
	velocity = Vector3.ZERO
	visual.rotation.y = 0.65
	_lean_limit = 0.4
	model.reset_pose()
