extends Node3D
## Reusable, seekable transition. Only operates on supplied private actor instances.
const DURATION := 12.0
const MIST_COUNT := 24
const SPARK_COUNT := 32
var human: Node3D
var monster: Node3D
var human_meshes: Array[MeshInstance3D] = []
var monster_meshes: Array[MeshInstance3D] = []
var mist: Array[MeshInstance3D] = []
var sparks: Array[MeshInstance3D] = []

func setup(human_actor: Node3D, monster_actor: Node3D) -> void:
	human = human_actor
	monster = monster_actor
	for node in human.find_children("*", "MeshInstance3D", true, false):
		human_meshes.append(node as MeshInstance3D)
	for node in monster.find_children("*", "MeshInstance3D", true, false):
		monster_meshes.append(node as MeshInstance3D)
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var r := Vector2((x - 31.5) / 31.5, (y - 31.5) / 31.5).length()
			var alpha := pow(maxf(0.0, 1.0 - r), 1.8)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	var tex := ImageTexture.create_from_image(image)
	for i in range(MIST_COUNT + SPARK_COUNT):
		var puff := i < MIST_COUNT
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.albedo_texture = tex
		material.albedo_color = Color(0.32, 0.12, 0.48, 0.82) if puff else Color(0.83, 0.44, 1.0, 0.95)
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 1.0) if puff else Vector2(0.12, 0.12)
		var instance := MeshInstance3D.new()
		instance.mesh = quad
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		if puff:
			mist.append(instance)
		else:
			sparks.append(instance)
	visible = false

func _fade(meshes: Array[MeshInstance3D], value: float) -> void:
	for mesh_node in meshes:
		mesh_node.transparency = clampf(value, 0.0, 1.0)

func reset_actors() -> void:
	visible = false
	human.scale = Vector3.ONE
	monster.scale = Vector3.ONE
	_fade(human_meshes, 0.0)
	_fade(monster_meshes, 0.0)
	human.call("set_nightmare_eyes", false, true)
	human.call("set_expression", 0, true)
	human.call("set_blink", 0.0)

func sample_aura(seconds: float, intensity: float) -> void:
	var strength := clampf(intensity, 0.0, 1.0)
	visible = strength > 0.001
	for i in range(mist.size()):
		var phase := fposmod(float(i) / float(MIST_COUNT) + seconds * 0.24, 1.0)
		var angle := float(i) * 2.399963 + seconds * 0.72
		var radius := 0.30 + phase * 0.55
		var puff := mist[i]
		puff.position = Vector3(cos(angle) * radius, 0.12 + phase * 2.72, sin(angle) * radius)
		puff.scale = Vector3.ONE * (0.65 + phase * 0.85)
		puff.transparency = 1.0 - strength * sin(PI * phase) * 0.87
	for i in range(sparks.size()):
		var phase := fposmod(float(i) / float(SPARK_COUNT) + seconds * 0.42, 1.0)
		var angle := float(i) * 2.399963 - seconds * 1.15
		var radius := 0.42 + phase * 0.65
		var spark := sparks[i]
		spark.position = Vector3(cos(angle) * radius, 0.18 + phase * 3.0, sin(angle) * radius)
		spark.scale = Vector3.ONE * (0.75 + 0.3 * sin(float(i)))
		spark.transparency = 1.0 - strength * sin(PI * phase)

func sample_transform(seconds: float, aura_enabled: bool = true) -> void:
	var t := clampf(seconds, 0.0, DURATION)
	var glow := smoothstep(2.0, 3.5, t)
	var change := smoothstep(7.0, 10.0, t)
	var shadow := smoothstep(4.0, 7.0, t) * (1.0 - 0.42 * smoothstep(10.0, 12.0, t))
	# Actor roots share the floor origin. Horns and silhouette grow from Jun's height.
	human.position = Vector3.ZERO
	monster.position = Vector3.ZERO
	human.visible = change < 0.999
	monster.visible = change > 0.001
	human.scale = Vector3.ONE * lerpf(1.0, 1.18, change)
	monster.scale = Vector3.ONE * lerpf(0.63, 1.0, change)
	human.call("set_outfit", false)
	human.call("set_test_pose", 3, smoothstep(3.0, 5.0, t) * (1.0 - change))
	# Use the existing isolated face rig; reset and sample analytically for reverse seeks.
	human.call("set_expression", 0, true)
	human.call("set_expression", 3, false)
	human.call("set_blink", 0.0)
	human.call("set_nightmare_eyes", false, true)
	human.call("set_nightmare_eyes", true, false)
	human.call("advance_face", -log(maxf(0.00001, 1.0 - glow)) / 9.0)
	monster.call("sample_motion", 3, clampf(t - 7.0, 0.0, 5.0))
	monster.call("set_energy", lerpf(0.35, 1.0, smoothstep(7.0, 11.0, t)))
	_fade(human_meshes, change)
	_fade(monster_meshes, 1.0 - change)
	position = Vector3.ZERO
	sample_aura(t, shadow if aura_enabled else 0.0)
