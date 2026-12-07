class_name DawnFollowCamera
extends Camera3D
## Câmera ortográfica, sem rotação livre, com seguimento limitado ao quarto.
@export var target_path: NodePath
@export var room_center: Vector3 = Vector3(0, 0.95, 0)
@export var camera_offset: Vector3 = Vector3(8, 9, 10)
@export var follow_amount: float = 0.20
@export var follow_speed: float = 5.0
@export var max_shift: Vector2 = Vector2(0.65, 0.55)
@onready var target: Node3D = get_node_or_null(target_path) as Node3D
var focus: Vector3

func _ready() -> void:
	snap_to_target()

func _process(delta: float) -> void:
	focus = focus.lerp(_desired_focus(), 1.0 - exp(-follow_speed * delta))
	_apply_camera()

func snap_to_target() -> void:
	focus = _desired_focus()
	_apply_camera()

func _desired_focus() -> Vector3:
	if not is_instance_valid(target):
		return room_center
	var shift := (target.global_position - room_center) * follow_amount
	return room_center + Vector3(clampf(shift.x, -max_shift.x, max_shift.x), 0.0, clampf(shift.z, -max_shift.y, max_shift.y))

func _apply_camera() -> void:
	global_position = focus + camera_offset
	look_at(focus, Vector3.UP)
