extends Node3D
## Демо-галерея: показывает все материалы TexGen на образцах.
## ЛКМ-перетаскивание — орбита, колесо — зум, R — пересгенерировать с новым сидом.

var camera: Camera3D
var samples_root: Node3D
var cam_yaw := -0.7
var cam_pitch := -0.30
var cam_dist := 13.0
var tex_seed := 1

func _ready() -> void:
	_build_environment()
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	_build_samples()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.75, 0.82, 0.90)
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.86, 0.95)
	env.fog_density = 0.012
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.65, 0.75)
	env.ambient_light_energy = 0.7
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.9)
	add_child(sun)

func _mat(tex: Dictionary, metallic := 0.0, transparent := false, uv := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex["albedo"]
	m.normal_enabled = true
	m.normal_texture = tex["normal"]
	m.roughness_texture = tex["roughness"]
	m.metallic = metallic
	m.uv1_scale = uv
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _add_sample(title: String, mesh: Mesh, mat: StandardMaterial3D, pos: Vector3, label_h: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	samples_root.add_child(mi)
	var label := Label3D.new()
	label.text = title
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 1, 0.85)
	label.font_size = 40
	label.position = pos + Vector3(0, label_h, 0)
	samples_root.add_child(label)

func _build_samples() -> void:
	samples_root = Node3D.new()
	add_child(samples_root)

	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(80, 80)
	ground.mesh = gm
	ground.material_override = _mat(TexGen.snow_crust(tex_seed), 0.0, false, Vector3(10, 10, 1))
	ground.position.y = -1.5
	samples_root.add_child(ground)

	var bark := CylinderMesh.new()
	bark.top_radius = 0.9
	bark.bottom_radius = 1.1
	bark.height = 4.5
	_add_sample("Кора секвойи", bark,
		_mat(TexGen.sequoia_bark(tex_seed), 0.0, false, Vector3(4, 2, 1)),
		Vector3(-8, 0.75, 0), 3.0)

	var bronze := CylinderMesh.new()
	bronze.top_radius = 1.3
	bronze.bottom_radius = 1.3
	bronze.height = 0.5
	_add_sample("Бронза маховика", bronze,
		_mat(TexGen.bronze_worn(tex_seed), 1.0),
		Vector3(-4, 0.25, 0), 1.6)

	var camo := BoxMesh.new()
	camo.size = Vector3(2.2, 1.2, 1.2)
	_add_sample("Камуфляж БТР-152", camo,
		_mat(TexGen.camo_btr(tex_seed), 0.0, false, Vector3(2, 1, 1)),
		Vector3(0, 0.6, 0), 1.6)

	var poly := BoxMesh.new()
	poly.size = Vector3(2.2, 2.0, 0.08)
	_add_sample("Поликарбонат", poly,
		_mat(TexGen.polycarbonate(tex_seed), 0.0, true, Vector3(2, 2, 1)),
		Vector3(4, 1.0, 0), 2.4)

	var wool := CapsuleMesh.new()
	wool.radius = 0.7
	wool.height = 2.2
	_add_sample("Вязка свитера", wool,
		_mat(TexGen.wool_knit(Color(0.45, 0.30, 0.20), tex_seed), 0.0, false, Vector3(3, 3, 1)),
		Vector3(8, 1.1, 0), 2.4)

	var snow := PlaneMesh.new()
	snow.size = Vector2(3, 3)
	_add_sample("Снег с коркой", snow,
		_mat(TexGen.snow_crust(tex_seed + 100), 0.0, false, Vector3(2, 2, 1)),
		Vector3(12, 0.05, 0), 1.2)

func _regenerate() -> void:
	tex_seed = randi() % 100000
	for c in samples_root.get_children():
		c.queue_free()
	_build_samples()

func _update_camera() -> void:
	var pivot := Vector3(0, 1.5, 0)
	var cp := cos(cam_pitch)
	camera.position = pivot + Vector3(sin(cam_yaw) * cp, sin(-cam_pitch), cos(cam_yaw) * cp) * cam_dist
	camera.look_at(pivot)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		cam_yaw -= event.relative.x * 0.005
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.005, -1.3, -0.05)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = maxf(4.0, cam_dist - 1.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = minf(30.0, cam_dist + 1.0)
			_update_camera()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_regenerate()
