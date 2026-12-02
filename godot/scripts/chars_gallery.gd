extends Node3D
## Демо-галерея персонажей: инженер, разведчик, радистка и собака Лора.
## ЛКМ-перетаскивание — орбита, колесо — зум, Space — ходьба/покой.

var camera: Camera3D
var chars_root: Node3D
var chars: Array = []
var cam_yaw := 0.4
var cam_pitch := -0.18
var cam_dist := 9.0
var walk_mode := false
var t := 0.0


func _ready() -> void:
	_build_environment()
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	_build_chars()
	_update_camera()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.75, 0.82, 0.90)
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.86, 0.95)
	env.fog_density = 0.010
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


func _snow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex := TexGen.snow_crust(7)
	m.albedo_texture = tex["albedo"]
	m.normal_enabled = true
	m.normal_texture = tex["normal"]
	m.roughness_texture = tex["roughness"]
	m.uv1_scale = Vector3(12, 12, 1)
	return m


func _build_chars() -> void:
	chars_root = Node3D.new()
	add_child(chars_root)

	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(80, 80)
	ground.mesh = gm
	ground.material_override = _snow_mat()
	ground.position.y = -0.01
	chars_root.add_child(ground)

	var seed_val := 42
	for spec in [
		{"pos": Vector3(-4.5, 0, 0), "kind": "human", "rig": CharFactory.build_engineer(seed_val)},
		{"pos": Vector3(-1.5, 0, 0), "kind": "human", "rig": CharFactory.build_scout(seed_val + 1)},
		{"pos": Vector3(1.5, 0, 0), "kind": "human", "rig": CharFactory.build_radio(seed_val + 2)},
		{"pos": Vector3(4.5, 0, 0), "kind": "dog", "rig": CharFactory.build_dog(seed_val + 3)},
	]:
		var rig: Dictionary = spec["rig"]
		var root: Node3D = rig["root"]
		root.position = spec["pos"]
		root.rotation.y = 0.15
		chars_root.add_child(root)
		var label := Label3D.new()
		label.text = rig["label"]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1, 1, 0.85)
		label.font_size = 40
		label.position = spec["pos"] + Vector3(0, 2.3, 0)
		chars_root.add_child(label)
		chars.append({"rig": rig, "kind": spec["kind"]})

	var hint := Label3D.new()
	hint.text = "ЛКМ — орбита | колесо — зум | Space — ходьба/покой"
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.modulate = Color(0.9, 0.95, 1.0)
	hint.font_size = 32
	hint.position = Vector3(0, 3.2, 0)
	chars_root.add_child(hint)


func _animate_human(rig: Dictionary, phase: float, amp: float, bob: float) -> void:
	var body: Node3D = rig["body"]
	var arm_l: Node3D = rig["arm_l"]
	var arm_r: Node3D = rig["arm_r"]
	var leg_l: Node3D = rig["leg_l"]
	var leg_r: Node3D = rig["leg_r"]
	var head: Node3D = rig["head"]
	body.position.y = bob
	arm_l.rotation.x = sin(phase) * amp
	arm_r.rotation.x = -sin(phase) * amp
	leg_l.rotation.x = -sin(phase) * amp * 0.9
	leg_r.rotation.x = sin(phase) * amp * 0.9
	arm_l.rotation.z = 0.08
	arm_r.rotation.z = -0.08
	head.rotation.y = sin(t * 0.6) * 0.4
	head.rotation.x = sin(t * 1.1) * 0.06


func _animate_dog(rig: Dictionary, phase: float, amp: float) -> void:
	var legs: Array = rig["legs"]
	var dog_phases := [0.0, PI, PI, 0.0]
	for i in legs.size():
		legs[i].rotation.x = sin(phase + dog_phases[i]) * amp * 0.7
	rig["tail"].rotation.y = sin(t * 8.0) * 0.5
	rig["ear_l"].rotation.x = sin(t * 5.0) * 0.12
	rig["ear_r"].rotation.x = sin(t * 5.0 + 0.7) * 0.12
	rig["head"].rotation.y = sin(t * 0.9) * 0.3
	rig["body"].position.y = absf(sin(phase)) * amp * 0.03


func _process(delta: float) -> void:
	t += delta
	var phase := t * 7.0 if walk_mode else t * 1.5
	var amp := 0.75 if walk_mode else 0.06
	var bob := absf(sin(phase)) * 0.04 if walk_mode else 0.0
	for c in chars:
		if c["kind"] == "human":
			_animate_human(c["rig"], phase, amp, bob)
		else:
			_animate_dog(c["rig"], phase * 0.8, amp)


func _update_camera() -> void:
	var pivot := Vector3(0, 1.3, 0)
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
			cam_dist = maxf(3.0, cam_dist - 1.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = minf(25.0, cam_dist + 1.0)
			_update_camera()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		walk_mode = not walk_mode
