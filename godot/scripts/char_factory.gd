class_name CharFactory
extends RefCounted
## Фабрика низкополигональных персонажей из составных иерархических мешей.
## Каждый builder возвращает {"root": Node3D, "kind": String, "arm_l": Node3D, ...} —
## набор пивотов для процедурной анимации.

const SKIN := Color(0.87, 0.70, 0.58)


static func _mat(albedo: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	return m


static func _tex_mat(tex: Dictionary, uv := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex["albedo"]
	m.normal_enabled = true
	m.normal_texture = tex["normal"]
	m.roughness_texture = tex["roughness"]
	m.uv1_scale = uv
	return m


static func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	return mi


static func _capsule(r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	mi.mesh = m
	mi.material_override = mat
	return mi


static func _sphere(r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	mi.mesh = m
	mi.material_override = mat
	return mi


static func _cyl(r_top: float, r_bot: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	mi.mesh = m
	mi.material_override = mat
	return mi


static func _torus(inner: float, outer: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	mi.mesh = m
	mi.material_override = mat
	return mi


static func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p


## Общий скелет человека ~1.75 м: торс, голова, руки на плечевых пивотах, ноги на бедренных
static func _base_rig(sweater: Material, pants: Material, boots: Material) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var torso := _capsule(0.24, 0.62, sweater)
	torso.position.y = 1.22
	body.add_child(torso)
	var hips := _cyl(0.22, 0.20, 0.22, pants)
	hips.position.y = 0.98
	body.add_child(hips)

	var head_p := _pivot(body, Vector3(0, 1.50, 0))
	var neck := _cyl(0.06, 0.07, 0.10, sweater)
	neck.position.y = -0.02
	head_p.add_child(neck)
	var head := _sphere(0.115, _mat(SKIN, 0.7))
	head.position.y = 0.10
	head_p.add_child(head)
	var nose := _sphere(0.02, _mat(Color(0.8, 0.62, 0.5)))
	nose.position = Vector3(0, 0.09, 0.11)
	head_p.add_child(nose)

	var rig := {"root": root, "body": body, "head": head_p, "kind": "human"}
	for pair in [["arm_l", -1], ["arm_r", 1]]:
		var ap := _pivot(body, Vector3(pair[1] * 0.27, 1.40, 0))
		var arm := _capsule(0.055, 0.60, sweater)
		arm.position.y = -0.30
		ap.add_child(arm)
		var hand := _sphere(0.065, _mat(SKIN, 0.8))
		hand.position.y = -0.62
		ap.add_child(hand)
		rig[pair[0]] = ap
	for pair in [["leg_l", -1], ["leg_r", 1]]:
		var lp := _pivot(body, Vector3(pair[1] * 0.12, 0.92, 0))
		var leg := _capsule(0.075, 0.78, pants)
		leg.position.y = -0.39
		lp.add_child(leg)
		var boot := _box(Vector3(0.14, 0.12, 0.26), boots)
		boot.position = Vector3(0, -0.80, 0.04)
		lp.add_child(boot)
		rig[pair[0]] = lp
	return rig


## 1. Инженер-комендант: объёмный вязаный свитер, тёплые штаны, варежки
static func build_engineer(tex_seed: int) -> Dictionary:
	var knit := TexGen.wool_knit(Color(0.55, 0.28, 0.15), tex_seed)
	var rig := _base_rig(_tex_mat(knit, Vector3(2.5, 2.5, 1)), _mat(Color(0.30, 0.33, 0.38)), _mat(Color(0.15, 0.13, 0.11)))
	var body: Node3D = rig["body"]
	var mitten_mat := _mat(Color(0.42, 0.24, 0.14), 1.0)
	for arm_name in ["arm_l", "arm_r"]:
		var ap: Node3D = rig[arm_name]
		var mitt := _box(Vector3(0.13, 0.17, 0.13), mitten_mat)
		mitt.position.y = -0.63
		ap.add_child(mitt)
	var collar := _cyl(0.15, 0.17, 0.10, _tex_mat(knit, Vector3(2, 2, 1)))
	collar.position.y = 1.48
	body.add_child(collar)
	var belt := _box(Vector3(0.44, 0.08, 0.30), _mat(Color(0.24, 0.18, 0.12), 0.6))
	belt.position.y = 1.00
	body.add_child(belt)
	var wrench := _box(Vector3(0.03, 0.22, 0.05), _mat(Color(0.5, 0.5, 0.55), 0.35))
	wrench.position = Vector3(-0.24, 0.94, -0.12)
	body.add_child(wrench)
	rig["label"] = "Инженер-комендант"
	return rig


## 2. Разведчик: бушлат с меховым воротником, ушанка, Ruger American Rimfire за спиной
static func build_scout(tex_seed: int) -> Dictionary:
	var coat := _mat(Color(0.22, 0.24, 0.28))
	var rig := _base_rig(coat, _mat(Color(0.26, 0.28, 0.26)), _mat(Color(0.12, 0.12, 0.12)))
	var body: Node3D = rig["body"]
	var skirt := _cyl(0.24, 0.33, 0.45, coat)
	skirt.position.y = 0.78
	body.add_child(skirt)
	var fur_collar := _torus(0.13, 0.27, _mat(Color(0.78, 0.75, 0.68), 1.0))
	fur_collar.position.y = 1.47
	fur_collar.scale.y = 0.6
	body.add_child(fur_collar)
	var buttons := _box(Vector3(0.03, 0.4, 0.02), _mat(Color(0.6, 0.55, 0.4), 0.4))
	buttons.position = Vector3(0, 1.2, 0.235)
	body.add_child(buttons)
	var hat_mat := _mat(Color(0.32, 0.30, 0.26), 1.0)
	var head_p: Node3D = rig["head"]
	var hat := _cyl(0.135, 0.145, 0.11, hat_mat)
	hat.position.y = 0.19
	head_p.add_child(hat)
	var dome := _sphere(0.125, hat_mat)
	dome.scale.y = 0.55
	dome.position.y = 0.24
	head_p.add_child(dome)
	for side in [-1, 1]:
		var flap := _box(Vector3(0.03, 0.14, 0.11), hat_mat)
		flap.position = Vector3(side * 0.13, 0.10, 0)
		head_p.add_child(flap)
	var rifle := build_ruger()
	rifle.position = Vector3(0.02, 1.18, -0.20)
	rifle.rotation_degrees = Vector3(8, 12, -52)
	body.add_child(rifle)
	rig["label"] = "Разведчик"
	return rig


## Ruger American Rimfire: ложе, ствол, оптика с кольцами, затвор, магазин
static func build_ruger() -> Node3D:
	var g := Node3D.new()
	var wood := _mat(Color(0.36, 0.23, 0.13), 0.55)
	var steel := _mat(Color(0.16, 0.16, 0.18), 0.35)
	var stock := _box(Vector3(0.045, 0.10, 0.52), wood)
	stock.position = Vector3(0, -0.03, -0.30)
	g.add_child(stock)
	var grip := _box(Vector3(0.04, 0.09, 0.10), wood)
	grip.position = Vector3(0, -0.09, -0.10)
	grip.rotation_degrees.x = 20
	g.add_child(grip)
	var receiver := _box(Vector3(0.05, 0.07, 0.20), steel)
	receiver.position = Vector3(0, 0.01, -0.02)
	g.add_child(receiver)
	var barrel := _cyl(0.012, 0.012, 0.52, steel)
	barrel.rotation_degrees.x = 90
	barrel.position = Vector3(0, 0.02, 0.30)
	g.add_child(barrel)
	var scope := _cyl(0.02, 0.02, 0.24, steel)
	scope.rotation_degrees.x = 90
	scope.position = Vector3(0, 0.10, 0.02)
	g.add_child(scope)
	for z_off in [-0.06, 0.08]:
		var ring := _box(Vector3(0.03, 0.05, 0.02), steel)
		ring.position = Vector3(0, 0.07, z_off)
		g.add_child(ring)
	var bolt := _cyl(0.008, 0.008, 0.05, steel)
	bolt.rotation_degrees.z = 90
	bolt.position = Vector3(0.045, 0.02, -0.06)
	g.add_child(bolt)
	var knob := _sphere(0.016, steel)
	knob.position = Vector3(0.075, 0.02, -0.06)
	g.add_child(knob)
	var mag := _box(Vector3(0.035, 0.08, 0.06), steel)
	mag.position = Vector3(0, -0.07, 0.02)
	g.add_child(mag)
	return g


## 3. Радистка: утеплённая куртка, рюкзак, трансивер с антенной и индикатором
static func build_radio(tex_seed: int) -> Dictionary:
	var jacket := _mat(Color(0.18, 0.40, 0.32))
	var rig := _base_rig(jacket, _mat(Color(0.22, 0.24, 0.28)), _mat(Color(0.14, 0.14, 0.14)))
	var body: Node3D = rig["body"]
	var head_p: Node3D = rig["head"]
	var hair := _sphere(0.125, _mat(Color(0.20, 0.14, 0.10), 0.85))
	hair.scale = Vector3(1.08, 0.95, 1.08)
	hair.position.y = 0.12
	head_p.add_child(hair)
	var ponytail := _capsule(0.045, 0.26, _mat(Color(0.20, 0.14, 0.10), 0.85))
	ponytail.position = Vector3(0, 0.0, -0.14)
	ponytail.rotation_degrees.x = -18
	head_p.add_child(ponytail)
	var hood := _torus(0.15, 0.26, _mat(Color(0.13, 0.30, 0.24)))
	hood.position.y = 1.50
	hood.scale.y = 0.5
	body.add_child(hood)
	var backpack := _box(Vector3(0.36, 0.46, 0.22), _mat(Color(0.38, 0.30, 0.20), 0.8))
	backpack.position = Vector3(0, 1.22, -0.26)
	body.add_child(backpack)
	var flap := _box(Vector3(0.38, 0.14, 0.24), _mat(Color(0.30, 0.24, 0.16), 0.8))
	flap.position = Vector3(0, 1.40, -0.26)
	body.add_child(flap)
	for side in [-1, 1]:
		var strap := _box(Vector3(0.05, 0.4, 0.02), _mat(Color(0.25, 0.20, 0.14)))
		strap.position = Vector3(side * 0.13, 1.28, 0.13)
		body.add_child(strap)
	var radio := build_transceiver()
	radio.position.y = -0.66
	radio.rotation_degrees.x = -30
	rig["arm_r"].add_child(radio)
	rig["label"] = "Радистка"
	return rig


## Трансивер: корпус, антенна, светящийся индикатор, ручки
static func build_transceiver() -> Node3D:
	var g := Node3D.new()
	var body := _box(Vector3(0.10, 0.17, 0.055), _mat(Color(0.20, 0.24, 0.20), 0.7))
	g.add_child(body)
	var face := _box(Vector3(0.08, 0.05, 0.01), _mat(Color(0.06, 0.08, 0.06), 0.3))
	face.position = Vector3(0, 0.04, 0.03)
	g.add_child(face)
	var ind := _box(Vector3(0.06, 0.025, 0.005), _mat(Color(0.2, 1.0, 0.4), 0.2))
	ind.position = Vector3(0, 0.04, 0.036)
	var ind_mat: StandardMaterial3D = ind.material_override
	ind_mat.emission_enabled = true
	ind_mat.emission = Color(0.2, 1.0, 0.4)
	ind_mat.emission_energy_multiplier = 2.5
	g.add_child(ind)
	var light := OmniLight3D.new()
	light.light_color = Color(0.2, 1.0, 0.4)
	light.light_energy = 0.5
	light.omni_range = 0.7
	light.position = Vector3(0, 0.04, 0.08)
	g.add_child(light)
	var antenna := _cyl(0.004, 0.004, 0.36, _mat(Color(0.1, 0.1, 0.1), 0.4))
	antenna.position.y = 0.26
	g.add_child(antenna)
	var tip := _sphere(0.008, _mat(Color(0.85, 0.85, 0.85), 0.3))
	tip.position.y = 0.44
	g.add_child(tip)
	for i in 2:
		var knob := _cyl(0.012, 0.012, 0.02, _mat(Color(0.35, 0.35, 0.35), 0.5))
		knob.rotation_degrees.x = 90
		knob.position = Vector3(-0.03 + i * 0.06, -0.04, 0.03)
		g.add_child(knob)
	return g


## 4. Собака Лора: чёрный ньюфаундленд, слои шерсти, висячие уши, хвост, шлейка
static func build_dog(tex_seed: int) -> Dictionary:
	var fur := _mat(Color(0.09, 0.09, 0.11), 1.0)
	var fur_shell := _mat(Color(0.15, 0.15, 0.18), 1.0)
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var torso := _capsule(0.26, 0.95, fur)
	torso.rotation_degrees.x = 90
	torso.position = Vector3(0, 0.62, 0.05)
	body.add_child(torso)
	var torso_fur := _capsule(0.30, 1.0, fur_shell)
	torso_fur.rotation_degrees.x = 90
	torso_fur.position = Vector3(0, 0.64, 0.05)
	body.add_child(torso_fur)
	var chest := _sphere(0.28, fur)
	chest.position = Vector3(0, 0.60, 0.30)
	body.add_child(chest)
	var rump := _sphere(0.24, fur)
	rump.position = Vector3(0, 0.64, -0.38)
	body.add_child(rump)

	var head_p := _pivot(body, Vector3(0, 0.82, 0.52))
	var skull := _sphere(0.17, fur)
	head_p.add_child(skull)
	var skull_fur := _sphere(0.20, fur_shell)
	skull_fur.position.z = -0.02
	head_p.add_child(skull_fur)
	var muzzle := _box(Vector3(0.14, 0.11, 0.17), fur)
	muzzle.position = Vector3(0, -0.03, 0.16)
	head_p.add_child(muzzle)
	var nose := _sphere(0.028, _mat(Color(0.05, 0.05, 0.05), 0.3))
	nose.position = Vector3(0, -0.01, 0.25)
	head_p.add_child(nose)
	for side in [-1, 1]:
		var eye := _sphere(0.02, _mat(Color(0.02, 0.02, 0.02), 0.2))
		eye.position = Vector3(side * 0.07, 0.06, 0.13)
		head_p.add_child(eye)
	var rig := {"root": root, "body": body, "head": head_p, "kind": "dog", "legs": [], "label": "Лора (ньюфаундленд)"}
	for side in [-1, 1]:
		var ear_p := _pivot(head_p, Vector3(side * 0.13, 0.10, -0.02))
		var ear := _capsule(0.05, 0.20, fur_shell)
		ear.position.y = -0.10
		ear.scale.z = 0.5
		ear_p.add_child(ear)
		ear_p.rotation_degrees.z = side * 14
		if side < 0:
			rig["ear_l"] = ear_p
		else:
			rig["ear_r"] = ear_p
	for corner in [[-1, 1], [1, 1], [-1, -1], [1, -1]]:
		var lp := _pivot(body, Vector3(corner[0] * 0.17, 0.45, corner[1] * 0.34))
		var upper := _capsule(0.055, 0.26, fur)
		upper.position.y = -0.13
		lp.add_child(upper)
		var lower := _capsule(0.045, 0.24, fur)
		lower.position.y = -0.34
		lp.add_child(lower)
		var paw := _sphere(0.055, fur)
		paw.scale.y = 0.7
		paw.position.y = -0.46
		lp.add_child(paw)
		rig["legs"].append(lp)
	var tail_p := _pivot(body, Vector3(0, 0.74, -0.46))
	tail_p.rotation_degrees.x = -42
	var tail1 := _capsule(0.055, 0.30, fur_shell)
	tail1.position.y = 0.15
	tail_p.add_child(tail1)
	var tail2_p := _pivot(tail_p, Vector3(0, 0.30, 0))
	var tail2 := _capsule(0.045, 0.26, fur_shell)
	tail2.position.y = 0.13
	tail2_p.add_child(tail2)
	rig["tail"] = tail_p
	var strap := _box(Vector3(0.46, 0.05, 0.34), _mat(Color(0.75, 0.25, 0.15), 0.8))
	strap.position = Vector3(0, 0.88, 0.12)
	body.add_child(strap)
	var chest_strap := _box(Vector3(0.06, 0.4, 0.05), _mat(Color(0.75, 0.25, 0.15), 0.8))
	chest_strap.position = Vector3(0, 0.66, 0.42)
	chest_strap.rotation_degrees.x = 24
	body.add_child(chest_strap)
	var pouch := _box(Vector3(0.14, 0.12, 0.10), _mat(Color(0.30, 0.22, 0.14), 0.9))
	pouch.position = Vector3(0, 0.86, 0.02)
	body.add_child(pouch)
	return rig
