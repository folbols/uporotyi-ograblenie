class_name TexGen
extends RefCounted
## Процедурный генератор PBR-текстур для базы в зимней тайге.
## Каждая функция возвращает {"albedo": Texture2D, "normal": Texture2D, "roughness": Texture2D}.
## Без внешних картинок: только FastNoiseLite + попиксельный синтез.

static func _noise(seed: int, freq: float, octaves: int = 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.frequency = freq
	return n


static func _normal_from_height(hgt: PackedFloat32Array, w: int, h: int, strength := 3.0) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var xl: float = hgt[y * w + (x - 1 + w) % w]
			var xr: float = hgt[y * w + (x + 1) % w]
			var yu: float = hgt[((y - 1 + h) % h) * w + x]
			var yd: float = hgt[((y + 1) % h) * w + x]
			var nx := (xl - xr) * strength
			var ny := (yu - yd) * strength
			var nz := 1.0
			var l := sqrt(nx * nx + ny * ny + nz * nz)
			img.set_pixel(x, y, Color(nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, nz / l * 0.5 + 0.5))
	return ImageTexture.create_from_image(img)


static func _gray_tex(vals: PackedFloat32Array, w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var v: float = clampf(vals[y * w + x], 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)


## 1. Волокнистая рыхлая кора гигантской секвойи
static func sequoia_bark(seed := 1) -> Dictionary:
	var w := 256
	var h := 256
	var fiber := _noise(seed, 0.09, 4)
	var fine := _noise(seed + 7, 0.35, 3)
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	var c_dark := Color(0.23, 0.12, 0.08)
	var c_mid := Color(0.38, 0.20, 0.12)
	var c_light := Color(0.52, 0.30, 0.18)
	for y in h:
		for x in w:
			var f: float = fiber.get_noise_2d(x * 6.0, y * 0.55)
			var g: float = fine.get_noise_2d(x, y)
			var ridge: float = 1.0 - abs(f)
			var t: float = clampf(0.5 + f * 0.6 + ridge * 0.2 + g * 0.08, 0.0, 1.0)
			var col: Color
			if t < 0.35:
				col = c_dark.lerp(c_mid, t / 0.35)
			else:
				col = c_mid.lerp(c_light, (t - 0.35) / 0.65)
			albedo.set_pixel(x, y, col)
			hgt[y * w + x] = ridge * 0.7 + g * 0.3
			rough[y * w + x] = 0.85 + g * 0.12
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 4.0),
		"roughness": _gray_tex(rough, w, h),
	}


## 2. Потёртая оловянная бронза маховика (патина + царапины)
static func bronze_worn(seed := 2) -> Dictionary:
	var w := 256
	var h := 256
	var patina := _noise(seed, 0.05, 4)
	var scratch := _noise(seed + 3, 0.5, 3)
	var grime := _noise(seed + 11, 0.25, 3)
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	var bronze := Color(0.62, 0.42, 0.18)
	var verdigris := Color(0.22, 0.50, 0.40)
	for y in h:
		for x in w:
			var p: float = patina.get_noise_2d(x * 0.9, y * 0.9)
			var s: float = scratch.get_noise_2d(x * 1.2, y * 8.0)
			var gr: float = grime.get_noise_2d(x, y)
			var pat := smoothstep(0.05, 0.30, p)
			var col := bronze.lerp(verdigris, pat)
			var wear := 0.92 + s * 0.12
			col = Color(col.r * wear, col.g * wear, col.b * wear)
			if gr < 0.0:
				col = col.lerp(Color(0.33, 0.30, 0.26), -gr * 0.4)
			albedo.set_pixel(x, y, col)
			hgt[y * w + x] = p * 0.5 + s * 0.1
			rough[y * w + x] = lerpf(0.28, 0.92, pat) + maxf(gr, 0.0) * 0.05
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 2.0),
		"roughness": _gray_tex(rough, w, h),
	}


## 3. Камуфляж БТР-152 (четырёхцветный, рваные пятна)
static func camo_btr(seed := 3) -> Dictionary:
	var w := 256
	var h := 256
	var n1 := _noise(seed, 0.045, 3)
	var n2 := _noise(seed + 5, 0.05, 3)
	var n3 := _noise(seed + 9, 0.04, 3)
	var grain := _noise(seed + 13, 0.4, 2)
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	var base := Color(0.45, 0.44, 0.30)
	var olive := Color(0.30, 0.33, 0.19)
	var brown := Color(0.38, 0.28, 0.17)
	var dark := Color(0.20, 0.20, 0.17)
	for y in h:
		for x in w:
			var warp_a: float = n2.get_noise_2d(x * 0.8, y * 0.8)
			var warp_b: float = n3.get_noise_2d(x * 0.8, y * 0.8)
			var v1: float = n1.get_noise_2d(x * 0.9 + warp_a * 30.0, y * 0.9 + warp_b * 30.0)
			var v2: float = n2.get_noise_2d(x * 0.9 + warp_b * 25.0, y * 0.9 + warp_a * 25.0)
			var v3: float = n3.get_noise_2d(x * 0.9 + warp_a * 20.0, y * 0.9)
			var g: float = grain.get_noise_2d(x, y)
			var col := base
			if v1 > 0.25:
				col = olive
			elif v2 > 0.30:
				col = brown
			elif v3 > 0.35:
				col = dark
			var k := 0.95 + g * 0.1
			albedo.set_pixel(x, y, Color(col.r * k, col.g * k, col.b * k))
			var drip: float = grain.get_noise_2d(x * 3.0, y * 0.4)
			hgt[y * w + x] = 0.5 + g * 0.2
			rough[y * w + x] = 0.78 + g * 0.1 + maxf(drip, 0.0) * 0.1
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 1.0),
		"roughness": _gray_tex(rough, w, h),
	}


## 4. Сотовый полупрозрачный поликарбонат теплицы
static func polycarbonate(_seed := 4) -> Dictionary:
	var w := 256
	var h := 256
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	for y in h:
		for x in w:
			var wall := (x % 36) < 3 or (y % 18) < 2
			var sheen := sin(x * 0.2) * 0.05 + sin(y * 0.13) * 0.03
			if wall:
				albedo.set_pixel(x, y, Color(0.50, 0.60, 0.65, 0.88))
				hgt[y * w + x] = 0.9
				rough[y * w + x] = 0.4
			else:
				albedo.set_pixel(x, y, Color(0.75 + sheen, 0.85 + sheen, 0.90 + sheen, 0.30))
				hgt[y * w + x] = 0.1
				rough[y * w + x] = 0.12
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 6.0),
		"roughness": _gray_tex(rough, w, h),
	}


## 5. Шерстяная вязка свитера (рельефные петли)
static func wool_knit(base: Color, seed := 5) -> Dictionary:
	var w := 256
	var h := 256
	var fiber := _noise(seed, 0.5, 3)
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	var cell_w := 14
	var cell_h := 10
	for y in h:
		for x in w:
			var fx := fmod(x, cell_w) / cell_w
			var fy := fmod(y, cell_h) / cell_h
			var v_shape := sin(fx * PI)
			var diag := sin((fx + fy) * PI * 2.0)
			var height := 0.55 + 0.45 * v_shape * (0.6 + 0.4 * diag)
			var f: float = fiber.get_noise_2d(x, y)
			var k := 0.72 + 0.55 * height + f * 0.08
			albedo.set_pixel(x, y, Color(clampf(base.r * k, 0, 1), clampf(base.g * k, 0, 1), clampf(base.b * k, 0, 1)))
			hgt[y * w + x] = height
			rough[y * w + x] = 0.95 + f * 0.05
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 5.0),
		"roughness": _gray_tex(rough, w, h),
	}


## 6. Снег с ледяной коркой (дюны, прожилки, искры)
static func snow_crust(seed := 6) -> Dictionary:
	var w := 256
	var h := 256
	var dunes := _noise(seed, 0.03, 4)
	var crust := _noise(seed + 2, 0.18, 4)
	var sparkle := _noise(seed + 4, 1.2, 1)
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rough := PackedFloat32Array()
	rough.resize(w * h)
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	var snow := Color(0.88, 0.92, 0.98)
	var ice := Color(0.70, 0.85, 1.00)
	for y in h:
		for x in w:
			var d: float = dunes.get_noise_2d(x * 0.7, y * 0.7)
			var c: float = crust.get_noise_2d(x, y)
			var ridge: float = 1.0 - abs(c)
			var sp: float = sparkle.get_noise_2d(x, y)
			var col := snow.lerp(Color(0.78, 0.84, 0.92), maxf(-d, 0.0))
			var r := 0.55 + d * 0.2
			if ridge > 0.88:
				col = ice
				r = 0.22
			if sp > 0.93:
				col = Color(1.0, 1.0, 1.0)
				r = 0.05
			albedo.set_pixel(x, y, col)
			hgt[y * w + x] = d * 0.6 + ridge * 0.15
			rough[y * w + x] = r
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _normal_from_height(hgt, w, h, 3.0),
		"roughness": _gray_tex(rough, w, h),
	}
