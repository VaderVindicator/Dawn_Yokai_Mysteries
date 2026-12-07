class_name WakeupSequence
extends Node3D
## Encenação de despertar. Atores visuais, sem interferir na física aprovada.
const MODEL = preload("res://scenes/characters/dawn_final_model.tscn")
const MAKOTO_MODEL = preload("res://scenes/characters/makoto_model.tscn")
var dawn: DawnPlayerController
var sleeper: DawnPrototypeModel
var makoto: Node3D
var passage: DawnAnimatedDoor
var spawn_position: Vector3

func enter(player: DawnPlayerController, door_passage: DawnAnimatedDoor, spawn: Vector3, after_opening: bool = false) -> void:
	passage = door_passage
	dawn = player
	spawn_position = spawn
	dawn.hide()
	dawn.set_physics_process(false)
	# Dawn deitada, cabeça próxima ao travesseiro esquerdo.
	sleeper = MODEL.instantiate() as DawnPrototypeModel
	add_child(sleeper)
	sleeper.reset_pose()
	sleeper.global_position = Vector3(0.13, 1.02, -1.53)
	sleeper.rotation.x = -PI / 2.0
	# A abertura já mostrou o alarme; Dawn está acordada no travesseiro.
	_set_eyes_closed(not after_opening)
	if after_opening:
		await passage.fade_to_black(false)
	await get_tree().create_timer(0.55, false).timeout
	await passage.animate_open(true)
	await passage.fade_to_black(true)
	var actor_begin := Time.get_ticks_usec()
	makoto = MAKOTO_MODEL.instantiate() as Node3D
	add_child(makoto)
	_customize_makoto()
	PerformanceProbe.record_operation("quarto.makoto", actor_begin)
	makoto.global_position = Vector3(-3.04, 0.03, 2.32)
	makoto.rotation.y = PI / 2.0
	await passage.fade_to_black(false)
	await _walk_to(Vector3(-2.60, 0.03, 2.32))
	await passage.animate_open(false)
	await _walk_to(Vector3(-1.65, 0.02, 1.10))
	await _walk_to(Vector3(-1.08, 0.02, -0.23))
	_face(makoto, sleeper.global_position)
	if makoto.has_method("reset_pose"):
		makoto.call("reset_pose")

func finish() -> void:
	# A mãe volta ao corredor. Dawn abre os olhos, senta e sai da cama.
	_set_eyes_closed(false)
	await _walk_to(Vector3(-1.65, 0.02, 1.10))
	await _walk_to(Vector3(-2.60, 0.03, 2.32))
	# Gesto afastado da folha, sem virar o corpo junto ao batente.
	_face(makoto, Vector3(-3.74, 0.03, 2.32))
	await passage.reach(makoto)
	await passage.animate_open(true)
	await passage.release(makoto)
	await _walk_to(Vector3(-3.04, 0.03, 2.32))
	await passage.fade_to_black(true)
	makoto.hide()
	await passage.fade_to_black(false)
	await passage.animate_open(false)
	# Senta na extremidade do colchão, com pernas dobradas para baixo.
	var sit := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sit.tween_property(sleeper, "global_position", Vector3(0.13, 0.25, -1.13), 0.65)
	sit.tween_property(sleeper, "rotation:x", 0.0, 0.65)
	for leg in [sleeper.left_leg, sleeper.right_leg]:
		sit.tween_property(leg, "rotation:x", -PI / 2.0, 0.65)
	for knee in [sleeper.left_knee, sleeper.right_knee]:
		sit.tween_property(knee, "rotation:x", PI / 2.0, 0.65)
	await sit.finished
	await get_tree().create_timer(0.22, false).timeout
	var stand := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stand.tween_property(sleeper, "global_position", spawn_position, 0.5)
	for limb in [sleeper.left_leg, sleeper.right_leg, sleeper.left_knee, sleeper.right_knee]:
		stand.tween_property(limb, "rotation:x", 0.0, 0.5)
	stand.tween_property(sleeper, "rotation:y", 0.65, 0.5)
	await stand.finished
	sleeper.hide()
	dawn.reset_at(spawn_position)
	dawn.show()
	dawn.set_physics_process(true)

func _face(actor: Node3D, target: Vector3) -> void:
	passage.face(actor, actor, target)

func _walk_to(target: Vector3) -> void:
	await passage.walk(makoto, makoto, makoto, target)

func _set_eyes_closed(closed: bool) -> void:
	for side in ["Left", "Right"]:
		(sleeper.head.get_node(side + "EyeGroup") as Node3D).visible = not closed
		(sleeper.head.get_node(side + "ClosedEye") as Node3D).visible = closed

func _customize_makoto() -> void:
	# Usa o modelo definitivo aprovado da Makoto também na cena do quarto.
	makoto.scale = Vector3(1.04, 1.04, 1.04)
	if makoto.has_method("set_work_outfit"):
		makoto.call("set_work_outfit", true)
	if makoto.has_method("reset_pose"):
		makoto.call("reset_pose")
