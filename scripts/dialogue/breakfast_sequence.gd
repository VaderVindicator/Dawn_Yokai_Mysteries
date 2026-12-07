extends Node3D
## Orquestração narrativa; reusa o adaptador de poses aprovado no laboratório.
const Pose = preload("res://scripts/player/breakfast_pose.gd")
const MAKOTO = preload("res://scenes/characters/makoto_model.tscn")
const STEVE = preload("res://scenes/characters/steve_model.tscn")
const STAGING := Vector3(0.7, 0.03, 4.10)
const CHAIR_SIDE_BACK := Vector3(-0.27, 0.03, 4.10)
const CHAIR_SIDE := Vector3(-0.27, 0.03, 2.99)
const CHAIR_ENTRY := Vector3(0.7, 0.03, 2.99)
const Departure = preload("res://scripts/dialogue/steve_departure.gd")
const NAMES := ["Dawn", "Makoto", "Steve"]
const CHAIRS := [247, 254, 240]
const GROUPS := [277, 267, 272]
const ANGLES := [PI, PI / 2.0, 0.0]
var area
var poses: Dictionary = {}
var lines: Array = []
var index: int = 0
var active := false
var ready_for_next := false
var finished := false
var dawn_chair_rest: Array[Vector3] = []
var previous_collision_layer: int
var previous_collision_mask: int
var departure: Departure
var geometry: Node3D
var previous_camera_size: float
var previous_camera_center: Vector3
var previous_follow: float
# Layout estático aprovado; a grade não é modificada durante as buscas.

func setup(host: Node3D) -> void:
	var begin := Time.get_ticks_usec()
	area = host
	geometry = area.get_node("Geometry") as Node3D
	lines = Narrative.read_json("res://data/dialogues/chapter_01.json").get("breakfast", [])
	finished = GameState.has_flag("breakfast_completed")
	departure = Departure.new()
	add_child(departure)
	departure.setup(geometry.get_node("FrontDoor") as Node3D, area.passage)
	# Makoto stays in the house. Steve is not recreated after his departure.
	_create_actor(1, MAKOTO)
	var makoto_pose: Pose = poses[1]
	makoto_pose.command("sit")
	makoto_pose.advance(1.25)
	if finished:
		makoto_pose.toast_bites = 1
		makoto_pose.advance(0.0)
		var steve_meal := _place_meal(2, _seat_position(2), ANGLES[2])
		steve_meal[0].scale.x *= 0.83
		var dawn_meal := _place_meal(0, _seat_position(0), ANGLES[0])
		dawn_meal[0].scale.x *= 0.83
		if not GameState.has_flag("steve_departed"):
			GameState.set_flag("steve_departed")
	else:
		_create_actor(2, STEVE)
		var steve_pose: Pose = poses[2]
		steve_pose.command("sit")
		steve_pose.advance(1.25)
	PerformanceProbe.record_operation("cozinha.cafe_setup", begin)

func _create_actor(i: int, scene: PackedScene = null) -> void:
	var begin := Time.get_ticks_usec()
	var actor: Node3D
	if i == 0:
		actor = area.player.model
	else:
		actor = scene.instantiate() as Node3D
		actor.name = NAMES[i] + "Breakfast"
		add_child(actor)
	var seat := dawn_chair_rest[0] if i == 0 else _seat_position(i)
	seat.y = 0.0
	var angle: float = ANGLES[i]
	var meal := _place_meal(i, seat, angle)
	var food: MeshInstance3D = meal[0]
	var cup: MeshInstance3D = meal[1]
	var pose := Pose.new()
	if i == 0:
		pose.setup(actor, seat, angle, NAMES[i], food, cup, area.player)
	else:
		pose.setup(actor, seat, angle, NAMES[i], food, cup)
	var parts := _chair_parts(i)
	if i == 0:
		pose.set_chair(parts, dawn_chair_rest)
	else:
		pose.set_chair(parts)
	poses[i] = pose
	if i == 2:
		actor.call("set_work_outfit", true)
	PerformanceProbe.record_operation("cozinha.ator", begin, NAMES[i])

func _seat_position(i: int) -> Vector3:
	var seat_node := geometry.get_node("Seat" + str(CHAIRS[i])) as Node3D
	var seat := seat_node.global_position
	seat.y = 0.0
	return seat

func _place_meal(i: int, seat: Vector3, angle: float) -> Array[MeshInstance3D]:
	var meal_basis := Basis(Vector3.UP, angle)
	var first: int = GROUPS[i]
	var table_z := 0.49 if i != 1 else 0.54
	var plate_pos := seat + meal_basis * Vector3(0, 1.05, table_z + 0.07)
	var plate := geometry.get_node("Plate" + str(first)) as MeshInstance3D
	var food := geometry.get_node("Toast" + str(first + 1)) as MeshInstance3D
	var egg := geometry.get_node("EggWhite" + str(first + 2)) as MeshInstance3D
	var yolk := geometry.get_node("Yolk" + str(first + 3)) as MeshInstance3D
	var cup := geometry.get_node("Mug" + str(first + 4)) as MeshInstance3D
	plate.global_position = plate_pos
	food.global_position = plate_pos + meal_basis * Vector3(0.13, 0.035, -0.09)
	egg.global_position = plate_pos + meal_basis * Vector3(-0.06, 0.035, 0)
	yolk.global_position = egg.global_position + Vector3.UP * 0.035
	cup.global_position = seat + meal_basis * Vector3(0.27, 1.11, table_z - 0.05)
	return [food, cup]

func _chair_parts(i: int) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	var chair: int = CHAIRS[i]
	parts.append(geometry.get_node("Seat" + str(chair)) as Node3D)
	parts.append(geometry.get_node("ChairBack" + str(chair + 1)) as Node3D)
	for leg in range(chair + 2, chair + 6):
		parts.append(geometry.get_node("ChairLeg" + str(leg)) as Node3D)
	parts.append(geometry.get_node("Chair" + str(chair - 1)) as Node3D)
	return parts

func _slide_dawn_chair(pull: float) -> void:
	var parts := _chair_parts(0)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in range(parts.size()):
		tween.tween_property(parts[i], "global_position", dawn_chair_rest[i] + Vector3(0, 0, pull), 0.50)
	await tween.finished

func _process(delta: float) -> void:
	if not active:
		return
	for key in poses:
		var pose: Pose = poses[key]
		pose.advance(minf(delta, 0.05))

func start() -> void:
	if active or finished:
		return
	if lines.size() != 10:
		area._show("dialogue", "Sistema", "Não foi possível carregar os diálogos do café da manhã.", [["next", "Voltar"]])
		return
	# Lock controls throughout the guided approach and dialogue.
	active = true
	area._lock()
	var route := _route(area.player.global_position, STAGING)
	if route.is_empty():
		active = false
		area._unlock()
		area._show("dialogue", "Dawn", "Preciso me aproximar da mesa pelo lado da sala.", [["next", "Continuar"]])
		return
	await _walk_path(route, 1.65)
	# Normal controller's head guard is wider than the gap between chair and table.
	# Only the short, prechecked choreography uses non-physical motion. No hidden actor.
	var player: DawnPlayerController = area.player
	previous_collision_layer = player.collision_layer
	previous_collision_mask = player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	dawn_chair_rest.clear()
	for part in _chair_parts(0):
		dawn_chair_rest.append(part.global_position)
	var side_path: Array[Vector3] = [CHAIR_SIDE_BACK]
	await _walk_path(side_path, 1.05)
	await _slide_dawn_chair(Pose.LIVE_CHAIR_PULL)
	var entry: Array[Vector3] = [CHAIR_SIDE, CHAIR_ENTRY]
	await _walk_path(entry, 1.05)
	await _turn_to(PI)
	previous_camera_size = area.camera.size
	previous_camera_center = area.camera.room_center
	previous_follow = area.camera.follow_amount
	_move_camera(8.6, Vector3(0.7, 1.0, 1.95), 0.0)
	_create_actor(0)
	var dawn_pose: Pose = poses[0]
	dawn_pose.command("sit")
	await _wait_pose(dawn_pose)
	index = 0
	_show_line()

func _move_camera(target_size: float, center: Vector3, follow: float) -> Tween:
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(area.camera, "size", target_size, 0.85)
	tween.tween_property(area.camera, "room_center", center, 0.85)
	tween.tween_property(area.camera, "follow_amount", follow, 0.85)
	return tween

func _walk_path(points: Array[Vector3], speed: float) -> void:
	var player: DawnPlayerController = area.player
	var current_speed := 0.0
	for i in range(points.size()):
		var destination := points[i]
		while player.global_position.distance_to(destination) > 0.006:
			await get_tree().process_frame
			while get_tree().paused:
				await get_tree().process_frame
			var delta := clampf(get_process_delta_time(), 0.001, 0.05)
			var direction := destination - player.global_position
			var distance := direction.length()
			var goal_speed := speed
			if i == points.size() - 1:
				goal_speed = minf(speed, maxf(0.15, sqrt(2.0 * 5.0 * distance)))
			current_speed = move_toward(current_speed, goal_speed, delta * 5.0)
			var step := minf(distance, current_speed * delta)
			player.global_position = player.global_position.move_toward(destination, step)
			if Vector2(direction.x, direction.z).length_squared() > 0.00001:
				player.visual.rotation.y = rotate_toward(player.visual.rotation.y, atan2(direction.x, direction.z), delta * 9.0)
			player.model.update_pose(delta, step / delta, false)
		player.global_position = destination
	# Stop only once, at the destination; no pose reset at intermediate waypoints.
	var settle := 0.0
	while settle < 0.18:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		var delta := clampf(get_process_delta_time(), 0.001, 0.05)
		settle += delta
		player.model.update_pose(delta, 0.0, false)
	player.model.reset_pose()

func _turn_to(angle: float) -> void:
	var player: DawnPlayerController = area.player
	while absf(angle_difference(player.visual.rotation.y, angle)) > 0.01:
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
		var delta := clampf(get_process_delta_time(), 0.001, 0.05)
		player.visual.rotation.y = rotate_toward(player.visual.rotation.y, angle, delta * 7.0)
	player.visual.rotation.y = angle

func _show_line() -> void:
	var line: Dictionary = lines[index]
	var speaker: String = str(line["speaker"])
	var who := NAMES.find(speaker)
	if poses.has(who):
		var pose: Pose = poses[who]
		pose.command("talk")
	area.ui.show_panel("dialogue", speaker, str(line["text"]), [["next", "Continuar  (%d/%d)" % [index + 1, lines.size()]]])
	ready_for_next = true

func next_line() -> void:
	if not active or not ready_for_next:
		return
	ready_for_next = false
	area.ui.close_panel()
	# Interleave the existing eating/drinking clips without replacing original text.
	if index == 2:
		for i in [0, 1, 2]:
			var pose: Pose = poses[i]
			pose.command("eat")
		for i in [0, 1, 2]:
			await _wait_pose(poses[i])
	elif index == 4:
		var dawn_pose: Pose = poses[0]
		var steve_pose: Pose = poses[2]
		dawn_pose.command("drink")
		steve_pose.command("drink")
		await _wait_pose(dawn_pose)
		await _wait_pose(steve_pose)
	elif index == 7:
		var steve_pose: Pose = poses[2]
		steve_pose.command("stand")
		await _wait_pose(steve_pose)
		# Pause the seated adapter for Steve only; it must not overwrite his walking rig.
		poses.erase(2)
		var exit_camera := _move_camera(10.6, Vector3(-1.15, 0.9, 3.0), 0.0)
		await exit_camera.finished
		await departure.depart(steve_pose.model, steve_pose.chair_parts, steve_pose.chair_positions)
		GameState.set_flag("steve_departed")
		var table_camera := _move_camera(8.6, Vector3(0.7, 1.0, 1.95), 0.0)
		await table_camera.finished
	if index + 1 < lines.size():
		index += 1
		_show_line()
	else:
		await _finish()

func _finish() -> void:
	var dawn_pose: Pose = poses[0]
	dawn_pose.command("drink")
	await _wait_pose(dawn_pose)
	dawn_pose.command("stand")
	await _wait_pose(dawn_pose)
	poses.erase(0)
	# The same player stands at CHAIR_ENTRY. Move away before restoring collision.
	var exit_path: Array[Vector3] = [CHAIR_SIDE, CHAIR_SIDE_BACK]
	_move_camera(previous_camera_size, previous_camera_center, previous_follow)
	await _walk_path(exit_path, 1.05)
	await _slide_dawn_chair(0.0)
	var clear_path: Array[Vector3] = [STAGING]
	await _walk_path(clear_path, 1.05)
	var player: DawnPlayerController = area.player
	player.collision_layer = previous_collision_layer
	player.collision_mask = previous_collision_mask
	player.velocity = Vector3.ZERO
	GameState.set_flag("breakfast_completed")
	finished = true
	active = false
	area._unlock()
	area._update_target()
	SaveSystem.request_checkpoint(area)

func _wait_pose(pose: Pose) -> void:
	while absf(pose.seat_amount - pose.seat_goal) > 0.0001 or not pose.action.is_empty() or not pose.queued.is_empty():
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame

func _ensure_route_grid() -> bool:
	if MemoryLifecycle.route_grid != null:
		return true
	var begin := Time.get_ticks_usec()
	var data := Narrative.read_json("res://docs/house_layout.json")
	var boxes: Array = data.get("living_kitchen", {}).get("collision_boxes", [])
	if boxes.is_empty():
		return false
	# Filtra uma vez os mesmos obstáculos/alturas, preservando os valores float.
	MemoryLifecycle.route_boxes.clear()
	for box in boxes:
		var n: String = str(box[0])
		if n.begins_with("Floor") or n.begins_with("StairLanding"):
			continue
		var c: Array = box[1]
		var s: Array = box[2]
		if float(c[1]) + float(s[1]) * 0.5 < 0.1 or float(c[1]) - float(s[1]) * 0.5 > 2.13:
			continue
		MemoryLifecycle.route_boxes.append([float(c[0]), float(c[2]), float(s[0]) * 0.5, float(s[2]) * 0.5])
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-64, -44, 129, 89)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	# Examina apenas a vizinhança de cada obstáculo, com margem de um ponto.
	# A decisão final permanece exatamente a distância original < 0.60.
	for box in MemoryLifecycle.route_boxes:
		var min_x := maxi(-64, floori((box[0] - box[2] - 0.60) * 10.0) - 1)
		var max_x := mini(64, ceili((box[0] + box[2] + 0.60) * 10.0) + 1)
		var min_z := maxi(-44, floori((box[1] - box[3] - 0.60) * 10.0) - 1)
		var max_z := mini(44, ceili((box[1] + box[3] + 0.60) * 10.0) + 1)
		for z in range(min_z, max_z + 1):
			for x in range(min_x, max_x + 1):
				var p := Vector2(float(x) / 10.0, float(z) / 10.0)
				if _blocked_by_box(p, box):
					grid.set_point_solid(Vector2i(x, z))
	MemoryLifecycle.route_grid = grid
	PerformanceProbe.record_operation("cozinha.grade_rotas", begin)
	return true

func _route(origin_position: Vector3, destination: Vector3) -> Array[Vector3]:
	var begin := Time.get_ticks_usec()
	var result := _find_route(origin_position, destination)
	PerformanceProbe.record_operation("cozinha.rota", begin, str(destination))
	return result

func _find_route(origin_position: Vector3, destination: Vector3) -> Array[Vector3]:
	var route: Array[Vector3] = []
	if not _ensure_route_grid():
		return route
	var grid := MemoryLifecycle.route_grid
	var boxes := MemoryLifecycle.route_boxes
	var from_id := Vector2i(roundi(origin_position.x * 10.0), roundi(origin_position.z * 10.0))
	var to_id := Vector2i(roundi(destination.x * 10.0), roundi(destination.z * 10.0))
	if not grid.region.has_point(from_id) or not grid.region.has_point(to_id):
		return route
	if grid.is_point_solid(to_id):
		return route
	if grid.is_point_solid(from_id):
		var best := 0.16
		var found := false
		var original_id := from_id
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var candidate := original_id + Vector2i(dx, dz)
				if not grid.region.has_point(candidate) or grid.is_point_solid(candidate):
					continue
				var distance := Vector2(origin_position.x - candidate.x / 10.0, origin_position.z - candidate.y / 10.0).length()
				if distance < best:
					best = distance
					from_id = candidate
					found = true
		if not found:
			return route
		route.append(Vector3(from_id.x / 10.0, 0.03, from_id.y / 10.0))
	var path := grid.get_id_path(from_id, to_id)
	if path.is_empty():
		return []
	# Greedy line-of-sight compression; every shortcut is sampled against the layout.
	var anchor := Vector3(from_id.x / 10.0, 0.03, from_id.y / 10.0)
	if route.is_empty():
		anchor = origin_position
	var cursor := 0
	if route.is_empty() and not _segment_clear(anchor, Vector3(from_id.x / 10.0, 0.03, from_id.y / 10.0), boxes):
		# At the boundary the original origin_position may be slightly closer than the conservative 0.60 radius.
		anchor = Vector3(from_id.x / 10.0, 0.03, from_id.y / 10.0)
		route.append(anchor)
	while cursor < path.size() - 1:
		var next := cursor + 1
		for j in range(path.size() - 1, cursor, -1):
			var candidate := Vector3(path[j].x / 10.0, 0.03, path[j].y / 10.0)
			if _segment_clear(anchor, candidate, boxes):
				next = j
				break
		var point := Vector3(path[next].x / 10.0, 0.03, path[next].y / 10.0)
		if not _segment_clear(anchor, point, boxes):
			return []
		route.append(point)
		anchor = point
		cursor = next
	if route.is_empty():
		route.append(destination)
	return route

func _segment_clear(a: Vector3, b: Vector3, boxes: Array) -> bool:
	var count := maxi(1, ceili(a.distance_to(b) / 0.035))
	for i in range(count + 1):
		var p := a.lerp(b, float(i) / float(count))
		if not _clear(Vector2(p.x, p.z), boxes):
			return false
	return true

func _blocked_by_box(p: Vector2, box: Array) -> bool:
	var dx := maxf(0.0, absf(p.x - float(box[0])) - float(box[2]))
	var dz := maxf(0.0, absf(p.y - float(box[1])) - float(box[3]))
	return Vector2(dx, dz).length() < 0.60

func _clear(p: Vector2, boxes: Array) -> bool:
	for box in boxes:
		if _blocked_by_box(p, box):
			return false
	return true
