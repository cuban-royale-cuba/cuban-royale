class_name CRCharacter
extends RefCounted
## CUBAN ROYALE v3 - personajes estilo caricatura colorida (estilo 3).
## Proporciones battle royale movil: cabeza y torso presentes, brazos y
## piernas gruesos articulados (codo/rodilla), texturas procedurales
## (camisa con palmeras, short con patron, tatuajes), cadenas con eslabones,
## gorra al reves con visera roja, gafas oscuras con reflejo naranja,
## mochila grande de colores (la vista de juego es de espaldas) y AKM
## grande de madera/metal agarrada con las dos manos en pose de apuntar.
## Sin assets externos: todo primitivas + materiales + texturas por codigo.

const GUN_POS := Vector3(0.30, 1.46, -0.36)
const GUN_ROT := Vector3(0.02, -0.20, -0.03)

static var _tex_cache: Dictionary = {}

# ---------------------------------------------------------------- materiales
static func mat(color: Color, rough: float = 0.65, metal: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.55
	if metal < 0.2 and rough < 0.62:
		m.clearcoat_enabled = true
		m.clearcoat = 0.22
		m.clearcoat_roughness = 0.55
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

static func mat_tex(tex: Texture2D, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

# ------------------------------------------------------- texturas procedurales
static func _line(img: Image, a: Vector2, b: Vector2, color: Color, width: int = 3) -> void:
	var steps := int(max(a.distance_to(b), 1.0))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / float(steps))
		img.fill_rect(Rect2i(int(p.x) - width / 2, int(p.y) - width / 2, width, width), color)

static func _circle(img: Image, c: Vector2, r: float, color: Color) -> void:
	for y in range(int(c.y - r), int(c.y + r) + 1):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			if Vector2(x, y).distance_to(c) <= r and x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, color)

static func _palm(img: Image, base: Vector2, size: float, color: Color, flip: float = 1.0) -> void:
	var top := base + Vector2(10.0 * flip, -size)
	_line(img, base, base + Vector2(4.0 * flip, -size * 0.55), color, 5)
	_line(img, base + Vector2(4.0 * flip, -size * 0.55), top, color, 4)
	for k in range(6):
		var ang := deg_to_rad(-165.0 + k * 32.0)
		var tip := top + Vector2(cos(ang) * size * 0.62 * flip, sin(ang) * size * 0.45 + size * 0.22)
		var mid := top + Vector2(cos(ang) * size * 0.34 * flip, sin(ang) * size * 0.34 - size * 0.10)
		_line(img, top, mid, color, 4)
		_line(img, mid, tip, color, 3)
	_circle(img, top + Vector2(-4, 5), 4.0, color)
	_circle(img, top + Vector2(5, 6), 4.0, color)

static func _star(img: Image, c: Vector2, r: float, color: Color) -> void:
	for k in range(5):
		var a1 := -PI / 2.0 + TAU * float(k) / 5.0
		var a2 := -PI / 2.0 + TAU * float(k + 2) / 5.0
		_line(img, c + Vector2(cos(a1), sin(a1)) * r, c + Vector2(cos(a2), sin(a2)) * r, color, 3)

static func _make_tex(key: String, base: Color, draw: Callable) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(256, 256, true, Image.FORMAT_RGBA8)
	img.fill(base)
	draw.call(img)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func shirt_texture(base: Color, accent: Color) -> Texture2D:
	var key := "shirt" + base.to_html() + accent.to_html()
	return _make_tex(key, base, func(img: Image) -> void:
		var orange := Color(1.0, 0.48, 0.10)
		var pink := Color(1.0, 0.40, 0.55)
		# Franjas suaves diagonales
		for i in range(-4, 10):
			_line(img, Vector2(i * 36, 256), Vector2(i * 36 + 70, 0), Color(accent, 0.08), 10)
		_palm(img, Vector2(52, 120), 62.0, accent)
		_palm(img, Vector2(168, 92), 50.0, orange, -1.0)
		_palm(img, Vector2(96, 236), 58.0, accent, -1.0)
		_palm(img, Vector2(222, 222), 66.0, accent)
		_palm(img, Vector2(18, 250), 44.0, orange)
		# Hibiscus
		for c in [Vector2(122, 52), Vector2(38, 176), Vector2(206, 150), Vector2(150, 196)]:
			for k in range(5):
				var a := TAU * float(k) / 5.0
				_circle(img, c + Vector2(cos(a), sin(a)) * 8.0, 7.0, pink)
			_circle(img, c, 4.0, Color(1.0, 0.85, 0.25))
		# Cenefa inferior turquesa/naranja
		img.fill_rect(Rect2i(0, 240, 256, 8), accent)
		img.fill_rect(Rect2i(0, 248, 256, 8), orange)
	)

static func shorts_texture(base: Color, accent: Color) -> Texture2D:
	var key := "shorts" + base.to_html() + accent.to_html()
	return _make_tex(key, base, func(img: Image) -> void:
		var white := Color(0.97, 0.97, 0.95)
		for i in range(-2, 8):
			_line(img, Vector2(i * 42, 256), Vector2(i * 42 + 46, 0), Color(white, 0.10), 12)
		_palm(img, Vector2(48, 118), 64.0, white)
		_palm(img, Vector2(172, 96), 54.0, white, -1.0)
		_palm(img, Vector2(104, 240), 60.0, white, -1.0)
		_palm(img, Vector2(226, 228), 62.0, white)
		_palm(img, Vector2(16, 252), 46.0, Color(accent, 0.9))
		_star(img, Vector2(126, 46), 13.0, Color(1.0, 0.80, 0.20))
		_star(img, Vector2(52, 196), 10.0, white)
		_star(img, Vector2(214, 158), 11.0, Color(1.0, 0.80, 0.20))
		for c in [Vector2(88, 70), Vector2(196, 52), Vector2(150, 150), Vector2(30, 150), Vector2(240, 96)]:
			_circle(img, c, 3.5, white)
	)

static func tattoo_texture(skin: Color) -> Texture2D:
	var key := "tattoo" + skin.to_html()
	return _make_tex(key, skin, func(img: Image) -> void:
		var ink := Color(0.13, 0.12, 0.20)
		var ink2 := Color(0.25, 0.10, 0.30)
		# Bandas tribales
		img.fill_rect(Rect2i(0, 34, 256, 9), ink)
		img.fill_rect(Rect2i(0, 54, 256, 7), ink2)
		for i in range(8):
			var x := i * 32
			_line(img, Vector2(x, 78), Vector2(x + 16, 52), ink, 5)
			_line(img, Vector2(x + 16, 52), Vector2(x + 32, 78), ink, 5)
		# Nota musical grande
		_circle(img, Vector2(70, 168), 17.0, ink)
		_circle(img, Vector2(128, 156), 15.0, ink)
		_line(img, Vector2(86, 166), Vector2(86, 104), ink, 7)
		_line(img, Vector2(142, 154), Vector2(142, 96), ink, 7)
		_line(img, Vector2(86, 104), Vector2(142, 96), ink, 10)
		# Estrella y palmera pequena
		_star(img, Vector2(196, 128), 24.0, ink)
		_palm(img, Vector2(206, 238), 52.0, ink2, -1.0)
		# Frase en bandas (lineas tipo letra)
		for r in range(3):
			for i in range(6):
				img.fill_rect(Rect2i(24 + i * 18, 202 + r * 14, 11, 5), ink)
		img.fill_rect(Rect2i(0, 244, 256, 6), ink)
	)

static func backpack_texture(accent: Color) -> Texture2D:
	var key := "pack" + accent.to_html()
	return _make_tex(key, accent, func(img: Image) -> void:
		var dark := accent.darkened(0.35)
		for i in range(6):
			img.fill_rect(Rect2i(0, i * 44, 256, 12), Color(dark, 0.55))
		_palm(img, Vector2(128, 196), 96.0, Color(1.0, 0.85, 0.25))
		_star(img, Vector2(52, 58), 17.0, Color.WHITE)
		_star(img, Vector2(206, 66), 14.0, Color(1.0, 0.48, 0.10))
		_circle(img, Vector2(128, 52), 20.0, Color(1.0, 0.40, 0.55))
		_circle(img, Vector2(128, 52), 11.0, Color(1.0, 0.85, 0.25))
	)


static func fabric_texture(base: Color, accent: Color, style: String) -> Texture2D:
	var key := "fabric" + style + base.to_html() + accent.to_html()
	return _make_tex(key, base, func(img: Image) -> void:
		# Tejido fino + sombreado suave para que la ropa no se vea plana.
		for y in range(0, 256, 4):
			img.fill_rect(Rect2i(0, y, 256, 1), Color(0, 0, 0, 0.045))
		for x in range(0, 256, 4):
			img.fill_rect(Rect2i(x, 0, 1, 256), Color(1, 1, 1, 0.035))
		for i in range(256):
			var a := 0.10 * absf(float(i) / 255.0 - 0.5)
			img.fill_rect(Rect2i(i, 0, 1, 256), Color(0, 0, 0, a))
		if style == "stripes":
			for y in range(8, 256, 42):
				img.fill_rect(Rect2i(0, y, 256, 17), accent)
				img.fill_rect(Rect2i(0, y + 17, 256, 3), Color(0.85, 0.15, 0.20))
		elif style == "floral":
			for c in [Vector2(42,52),Vector2(128,38),Vector2(214,70),Vector2(78,138),Vector2(176,154),Vector2(38,224),Vector2(142,226),Vector2(228,208)]:
				for k in range(6):
					var a := TAU * float(k) / 6.0
					_circle(img, c + Vector2(cos(a), sin(a)) * 13.0, 11.0, accent)
				_circle(img, c, 7.0, Color(1.0, 0.82, 0.20))
			for c in [Vector2(92,92),Vector2(204,118),Vector2(104,188),Vector2(18,168)]:
				_palm(img, c + Vector2(0, 34), 42.0, Color(0.05, 0.55, 0.45))
		elif style == "neon":
			for i in range(-3, 9):
				_line(img, Vector2(i * 38, 256), Vector2(i * 38 + 86, 0), accent, 5)
				_line(img, Vector2(i * 38 + 12, 256), Vector2(i * 38 + 98, 0), Color(1.0, 0.25, 0.75), 3)
		elif style == "work":
			for y in range(20, 256, 46):
				img.fill_rect(Rect2i(0, y, 256, 7), Color(0, 0, 0, 0.18))
			for x in range(24, 256, 58):
				img.fill_rect(Rect2i(x, 0, 5, 256), Color(1, 1, 1, 0.13))
	)

static func skin_texture(base: Color) -> Texture2D:
	var key := "skin" + base.to_html()
	return _make_tex(key, base, func(img: Image) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		for i in range(2600):
			var c := base.lightened(rng.randf_range(-0.055, 0.075))
			img.set_pixel(rng.randi_range(0, 255), rng.randi_range(0, 255), c)
		for i in range(256):
			var a := 0.07 * absf(float(i) / 255.0 - 0.5)
			img.fill_rect(Rect2i(i, 0, 1, 256), Color(0.25, 0.08, 0.02, a))
	)

static func wood_texture() -> Texture2D:
	return _make_tex("akmwood", Color(0.58, 0.30, 0.11), func(img: Image) -> void:
		for y in range(256):
			var wave := sin(float(y) * 0.22) * 0.5 + sin(float(y) * 0.055) * 0.5
			var c := Color(0.58 + wave * 0.10, 0.30 + wave * 0.055, 0.11 + wave * 0.025)
			img.fill_rect(Rect2i(0, y, 256, 1), c)
		for i in range(18):
			_line(img, Vector2(0, i * 15 + 4), Vector2(256, i * 15 - 18), Color(0.30, 0.14, 0.05, 0.55), 2)
	)

# ---------------------------------------------------------------- primitivas
static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 16
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 8
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func cylinder(parent: Node3D, r_top: float, r_bottom: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = height
	mesh.radial_segments = 20
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func torus(parent: Node3D, inner: float, outer: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 36
	mesh.ring_segments = 12
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func rounded_panel(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	# Panel de tela/cuero sin esquinas de caja: capsula aplastada.
	var r := minf(size.x, size.y) * 0.5
	return capsule(parent, r, maxf(size.x, size.y), pos, material, rot,
		Vector3(size.x / (r * 2.0), 1.0, size.z / (r * 2.0)))

static func limb(parent: Node3D, r_top: float, r_bottom: float, length: float, pos: Vector3, material: Material) -> void:
	# Miembro con forma: cilindro ahusado + esferas suaves en los extremos.
	cylinder(parent, r_bottom, r_top, length, pos, material)
	sphere(parent, r_top, pos + Vector3(0, length * 0.5, 0), material, Vector3(1, 0.82, 1))
	sphere(parent, r_bottom, pos - Vector3(0, length * 0.5, 0), material, Vector3(1, 0.82, 1))

# ---------------------------------------------------------------- AKM grande
static func build_akm(parent: Node3D) -> Node3D:
	var gun := Node3D.new()
	parent.add_child(gun)
	var metal := mat(Color(0.10, 0.10, 0.12), 0.32, 0.85)
	var metal2 := mat(Color(0.22, 0.22, 0.25), 0.35, 0.85)
	var wood := mat_tex(wood_texture(), 0.48)
	var wood2 := mat_tex(wood_texture(), 0.42)
	var tape := mat(Color(0.0, 0.72, 0.78), 0.6)
	# Receptor, tapa, riel y palanca
	box(gun, Vector3(0.065, 0.105, 0.50), Vector3(0, 0, 0), metal)
	box(gun, Vector3(0.07, 0.03, 0.44), Vector3(0, 0.065, -0.01), metal2)
	for i in range(5):
		box(gun, Vector3(0.075, 0.018, 0.03), Vector3(0, 0.088, -0.16 + i * 0.085), metal)
	box(gun, Vector3(0.02, 0.02, 0.11), Vector3(0.05, 0.02, 0.06), metal2, Vector3(0, 0, deg_to_rad(-24)))
	sphere(gun, 0.022, Vector3(0.065, -0.01, 0.10), metal2)
	# Culata de madera con veta y cantonera
	box(gun, Vector3(0.058, 0.13, 0.30), Vector3(0, -0.02, 0.38), wood, Vector3(deg_to_rad(7), 0, 0))
	box(gun, Vector3(0.062, 0.155, 0.055), Vector3(0, -0.045, 0.535), wood2)
	box(gun, Vector3(0.064, 0.16, 0.02), Vector3(0, -0.05, 0.565), metal)
	for i in range(3):
		box(gun, Vector3(0.066, 0.016, 0.20), Vector3(0, -0.055 + i * 0.045, 0.39), wood2, Vector3(deg_to_rad(7), 0, 0))
	box(gun, Vector3(0.066, 0.05, 0.07), Vector3(0, -0.03, 0.30), tape, Vector3(deg_to_rad(7), 0, 0))
	# Guardamanos de madera con ranuras y cinta turquesa
	box(gun, Vector3(0.072, 0.09, 0.28), Vector3(0, -0.008, -0.38), wood2)
	for i in range(4):
		box(gun, Vector3(0.076, 0.02, 0.035), Vector3(0, -0.02, -0.48 + i * 0.07), wood)
	box(gun, Vector3(0.078, 0.096, 0.05), Vector3(0, -0.008, -0.30), tape)
	cylinder(gun, 0.019, 0.019, 0.30, Vector3(0, 0.058, -0.38), metal, Vector3(deg_to_rad(90), 0, 0))
	# Canon, bocacha y mira delantera
	cylinder(gun, 0.016, 0.016, 0.34, Vector3(0, 0.014, -0.66), metal, Vector3(deg_to_rad(90), 0, 0))
	cylinder(gun, 0.027, 0.027, 0.09, Vector3(0, 0.014, -0.85), metal2, Vector3(deg_to_rad(90), 0, 0))
	box(gun, Vector3(0.014, 0.085, 0.014), Vector3(0, 0.09, -0.76), metal)
	torus(gun, 0.021, 0.031, Vector3(0, 0.115, -0.76), metal)
	box(gun, Vector3(0.055, 0.04, 0.035), Vector3(0, 0.10, -0.12), metal)
	sphere(gun, 0.012, Vector3(0, 0.125, -0.12), mat(Color(1, 0.3, 0.1), 0.3, 0, 0.8))
	# Cargador curvo grande con nervios
	box(gun, Vector3(0.055, 0.19, 0.085), Vector3(0, -0.14, -0.07), metal, Vector3(deg_to_rad(-14), 0, 0))
	box(gun, Vector3(0.055, 0.18, 0.078), Vector3(0, -0.28, -0.13), metal2, Vector3(deg_to_rad(-30), 0, 0))
	box(gun, Vector3(0.055, 0.12, 0.07), Vector3(0, -0.395, -0.225), metal, Vector3(deg_to_rad(-48), 0, 0))
	for i in range(3):
		box(gun, Vector3(0.06, 0.018, 0.09), Vector3(0, -0.18 - i * 0.09, -0.09 - i * 0.045), metal2, Vector3(deg_to_rad(-22 - i * 10), 0, 0))
	# Empunadura de madera y guardamonte
	box(gun, Vector3(0.048, 0.16, 0.065), Vector3(0, -0.13, 0.15), wood, Vector3(deg_to_rad(18), 0, 0))
	torus(gun, 0.045, 0.058, Vector3(0, -0.085, 0.035), metal, Vector3(0, deg_to_rad(90), 0))
	# Correa colgando
	torus(gun, 0.19, 0.208, Vector3(0.055, -0.13, 0.02), mat(Color(0.30, 0.20, 0.10), 0.9), Vector3(0, deg_to_rad(90), deg_to_rad(12)))
	return gun

# ---------------------------------------------------------------- personaje
## skin: {skin, shirt, shorts, cap, accent, crown, female, hat, helmet, style}
static func build(skin: Dictionary) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var skin_c: Color = skin.get("skin", Color(0.72, 0.48, 0.32)).lightened(0.06)
	var shirt_c: Color = skin.get("shirt", Color(0.96, 0.94, 0.90))
	var shorts_c: Color = skin.get("shorts", Color(0.08, 0.22, 0.55))
	var cap_c: Color = skin.get("cap", Color(0.95, 0.95, 0.95))
	var accent_c: Color = skin.get("accent", Color(0.0, 0.75, 0.80))
	var style: String = skin.get("style", "repartero")
	var skin_m := mat_tex(skin_texture(skin_c), 0.52)
	var shirt_m := mat_tex(shirt_texture(shirt_c, accent_c), 0.78)
	if style in ["marinero", "guajira", "juragua", "neon", "playero"]:
		var fabric_style: String = {"marinero":"stripes", "guajira":"floral", "juragua":"work", "neon":"neon", "playero":"floral"}[style]
		shirt_m = mat_tex(fabric_texture(shirt_c, accent_c, fabric_style), 0.78)
	var shorts_m := mat_tex(shorts_texture(shorts_c.lightened(0.18), accent_c), 0.8)
	var shirt_plain := mat(shirt_c, 0.8)
	var tattoo_m := mat_tex(tattoo_texture(skin_c), 0.6)
	var cap_m := mat(cap_c, 0.7)
	var accent_m := mat(accent_c, 0.5, 0.0, 0.12)
	var gold := mat(Color(1.0, 0.76, 0.15), 0.2, 0.95, 0.15)
	var dark := mat(Color(0.08, 0.08, 0.10), 0.45)
	var orange := mat(Color(1.0, 0.48, 0.10), 0.55)
	var pink := mat(Color(1.0, 0.40, 0.55), 0.6)
	var female: bool = skin.get("female", false)

	# ---- Piernas articuladas (cadera -> rodilla -> tenis) ----
	var legs: Array = []
	var knees: Array = []
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.155 * side, 0.98, 0)
		body.add_child(hip)
		# Muslo grueso con short estampado y dobladillo
		limb(hip, 0.145, 0.118, 0.38, Vector3(0, -0.20, 0), shorts_m)
		cylinder(hip, 0.14, 0.145, 0.07, Vector3(0, -0.40, 0), accent_m)
		cylinder(hip, 0.146, 0.146, 0.025, Vector3(0, -0.355, 0), orange)
		# Bolsillo lateral
		box(hip, Vector3(0.03, 0.16, 0.14), Vector3(0.135 * side, -0.20, 0), mat(shorts_c.darkened(0.25), 0.8))
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.46, 0)
		hip.add_child(knee)
		sphere(knee, 0.095, Vector3(0, 0.01, -0.02), skin_m, Vector3(0.95, 0.9, 0.9))
		# Pantorrilla marcada
		limb(knee, 0.105, 0.072, 0.34, Vector3(0, -0.19, 0.015), skin_m)
		sphere(knee, 0.105, Vector3(0, -0.10, 0.045), skin_m, Vector3(0.88, 1.15, 0.95))
		# Media alta a rayas
		cylinder(knee, 0.082, 0.078, 0.17, Vector3(0, -0.37, 0), mat(Color.WHITE, 0.85))
		cylinder(knee, 0.084, 0.084, 0.035, Vector3(0, -0.315, 0), mat(Color(0.85, 0.15, 0.20), 0.8))
		cylinder(knee, 0.084, 0.084, 0.035, Vector3(0, -0.355, 0), mat(Color(0.10, 0.25, 0.70), 0.8))
		# Tenis chunky de colores con cordones
		var shoe := Node3D.new()
		shoe.position = Vector3(0, -0.52, 0)
		knee.add_child(shoe)
		capsule(shoe, 0.095, 0.40, Vector3(0, 0.035, -0.06), mat(Color.WHITE, 0.58), Vector3(deg_to_rad(90), 0, 0), Vector3(1.0, 1.0, 0.42))
		capsule(shoe, 0.098, 0.405, Vector3(0, 0.016, -0.06), accent_m, Vector3(deg_to_rad(90), 0, 0), Vector3(1.0, 1.0, 0.28))
		capsule(shoe, 0.085, 0.34, Vector3(0, 0.095, -0.05), mat(Color(0.97, 0.96, 0.94), 0.65), Vector3(deg_to_rad(90), 0, 0), Vector3(0.95, 1.0, 0.72))
		sphere(shoe, 0.082, Vector3(0, 0.085, -0.21), orange, Vector3(0.95, 0.75, 0.8))
		sphere(shoe, 0.085, Vector3(0, 0.10, 0.115), pink, Vector3(0.92, 0.78, 0.55))
		box(shoe, Vector3(0.02, 0.045, 0.22), Vector3(0.082 * side, 0.09, -0.05), orange, Vector3(deg_to_rad(-14), 0, 0))
		for i in range(4):
			box(shoe, Vector3(0.09, 0.016, 0.028), Vector3(0, 0.145 - i * 0.012, -0.155 + i * 0.055), mat(Color.WHITE, 0.7), Vector3(deg_to_rad(18), 0, 0))
		legs.append(hip)
		knees.append(knee)

	# ---- Cadera / short / cinturon ----
	capsule(body, 0.27, 0.46, Vector3(0, 1.03, 0), shorts_m, Vector3.ZERO, Vector3(1.12, 0.72, 0.82))
	cylinder(body, 0.275, 0.285, 0.085, Vector3(0, 1.19, 0), mat(Color(0.30, 0.17, 0.09), 0.65), Vector3.ZERO, Vector3(1.08, 1.0, 0.80))
	box(body, Vector3(0.13, 0.085, 0.03), Vector3(0, 1.19, -0.225), gold)
	box(body, Vector3(0.07, 0.04, 0.035), Vector3(0, 1.19, -0.23), mat(Color(0.85, 0.15, 0.20), 0.4, 0.3, 0.2))

	# ---- Torso ancho: camisa abierta estampada + pecho ----
	capsule(body, 0.285, 0.80, Vector3(0, 1.45, 0.01), shirt_m, Vector3.ZERO, Vector3(1.16, 1.0, 0.72))
	cylinder(body, 0.245, 0.205, 0.34, Vector3(0, 1.22, 0), shirt_m, Vector3.ZERO, Vector3(1.12, 1.0, 0.74))
	sphere(body, 0.20, Vector3(-0.24, 1.66, 0), shirt_m, Vector3(1.15, 0.72, 0.82))
	sphere(body, 0.20, Vector3(0.24, 1.66, 0), shirt_m, Vector3(1.15, 0.72, 0.82))
	# Pecho y abdomen visibles en V
	capsule(body, 0.215, 0.66, Vector3(0, 1.47, -0.10), skin_m, Vector3.ZERO, Vector3(0.80, 1.0, 0.62))
	sphere(body, 0.115, Vector3(-0.105, 1.60, -0.20), skin_m, Vector3(1.05, 0.8, 0.55))
	sphere(body, 0.115, Vector3(0.105, 1.60, -0.20), skin_m, Vector3(1.05, 0.8, 0.55))
	for i in range(3):
		box(body, Vector3(0.16, 0.014, 0.012), Vector3(0, 1.42 - i * 0.09, -0.225 + i * 0.012), mat(skin_c.darkened(0.28), 0.6))
	box(body, Vector3(0.014, 0.30, 0.012), Vector3(0, 1.36, -0.215), mat(skin_c.darkened(0.28), 0.6))
	# Solapas abiertas con borde de color
	for side in [-1.0, 1.0]:
		rounded_panel(body, Vector3(0.17, 0.64, 0.045), Vector3(0.20 * side, 1.48, -0.20), shirt_m,
			Vector3(deg_to_rad(-5), deg_to_rad(-20 * side), deg_to_rad(-9 * side)))
		box(body, Vector3(0.035, 0.58, 0.04), Vector3(0.135 * side, 1.47, -0.225), accent_m,
			Vector3(deg_to_rad(-5), deg_to_rad(-20 * side), deg_to_rad(-9 * side)))
		# Bolsillo de pecho
		box(body, Vector3(0.11, 0.12, 0.025), Vector3(0.24 * side, 1.58, -0.175), mat(shirt_c.darkened(0.08), 0.8),
			Vector3(0, deg_to_rad(-28 * side), 0))
	if female:
		capsule(body, 0.245, 0.42, Vector3(0, 1.54, -0.07), shirt_m, Vector3.ZERO, Vector3(1.02, 0.78, 0.78))
		rounded_panel(body, Vector3(0.34, 0.07, 0.04), Vector3(0, 1.42, -0.245), pink)
		sphere(body, 0.07, Vector3(0, 1.56, -0.255), pink, Vector3(1.25, 0.75, 0.45))
	if style == "juragua":
		# Chaleco tactico con bolsillos y correas sobre la chaqueta amarilla.
		rounded_panel(body, Vector3(0.50, 0.52, 0.10), Vector3(0, 1.47, -0.19), mat(Color(0.16, 0.18, 0.14), 0.82))
		for px in [-0.15, 0.0, 0.15]:
			rounded_panel(body, Vector3(0.115, 0.15, 0.045), Vector3(px, 1.36, -0.255), mat(Color(0.25, 0.28, 0.20), 0.85))
			box(body, Vector3(0.09, 0.018, 0.05), Vector3(px, 1.43, -0.258), accent_m)
		box(body, Vector3(0.46, 0.045, 0.04), Vector3(0, 1.62, -0.25), mat(Color(0.08, 0.09, 0.08), 0.8))
	if style == "marinero":
		# Panuelo azul al cuello con nudo.
		torus(body, 0.13, 0.185, Vector3(0, 1.735, -0.08), mat(Color(0.05, 0.16, 0.48), 0.8), Vector3(deg_to_rad(78), 0, 0))
		sphere(body, 0.055, Vector3(0, 1.63, -0.255), mat(Color(0.05, 0.16, 0.48), 0.8), Vector3(1, 1.25, 0.6))
		rounded_panel(body, Vector3(0.09, 0.22, 0.035), Vector3(0.045, 1.50, -0.26), mat(Color(0.05, 0.16, 0.48), 0.8), Vector3(0, 0, deg_to_rad(-10)))
	if style == "neon":
		for side in [-1.0, 1.0]:
			box(body, Vector3(0.035, 0.58, 0.035), Vector3(0.29 * side, 1.48, -0.18), mat(accent_c, 0.3, 0.1, 1.4), Vector3(0, deg_to_rad(-18 * side), deg_to_rad(5 * side)))
	# Faldon de la camisa por detras (nunca blanco plano: lleva estampado)
	box(body, Vector3(0.52, 0.20, 0.04), Vector3(0, 1.16, 0.215), shirt_m, Vector3(deg_to_rad(6), 0, 0))

	# ---- Mochila grande de colores (protagonista de espaldas) ----
	var pack := Node3D.new()
	pack.position = Vector3(0, 1.47, 0.27)
	body.add_child(pack)
	var pack_m := mat_tex(backpack_texture(accent_c), 0.75)
	capsule(pack, 0.26, 0.62, Vector3.ZERO, pack_m, Vector3.ZERO, Vector3(1.02, 1.0, 0.58))
	rounded_panel(pack, Vector3(0.36, 0.28, 0.10), Vector3(0, -0.14, 0.15), pink)
	box(pack, Vector3(0.34, 0.05, 0.095), Vector3(0, -0.02, 0.15), orange)
	sphere(pack, 0.055, Vector3(0, -0.14, 0.205), gold)
	cylinder(pack, 0.09, 0.09, 0.42, Vector3(0, 0.36, 0.02), orange, Vector3(0, 0, deg_to_rad(90)))
	for side in [-1.0, 1.0]:
		capsule(pack, 0.085, 0.34, Vector3(0.29 * side, -0.10, 0.02), mat(accent_c.darkened(0.2), 0.75))
		cylinder(pack, 0.05, 0.05, 0.20, Vector3(0.29 * side, 0.10, 0.02), mat(Color(0.15, 0.65, 0.85), 0.35, 0.3))
	# Correas al frente sobre el pecho
	for side in [-1.0, 1.0]:
		box(body, Vector3(0.055, 0.52, 0.03), Vector3(0.265 * side, 1.52, -0.19), mat(accent_c.darkened(0.25), 0.8),
			Vector3(deg_to_rad(-4), deg_to_rad(-16 * side), deg_to_rad(4 * side)))
		box(body, Vector3(0.07, 0.06, 0.035), Vector3(0.255 * side, 1.38, -0.22), gold,
			Vector3(0, deg_to_rad(-16 * side), 0))

	# ---- Cadenas doradas gruesas con eslabones y dije isla ----
	for layer in range(2):
		var r := 0.20 - layer * 0.035
		var cy := 1.74 - layer * 0.045
		for i in range(15):
			var a := deg_to_rad(-78.0 + i * (156.0 / 14.0))
			var p := Vector3(sin(a) * r, cy - cos(a) * r * 0.92, -0.155 - cos(a) * 0.075)
			sphere(body, 0.031 - layer * 0.005, p, gold, Vector3(1.0, 1.25, 0.7))
	# Dije: isla dorada con estrella
	var pendant := Node3D.new()
	pendant.position = Vector3(0.01, 1.48, -0.29)
	pendant.rotation = Vector3(deg_to_rad(-8), 0, deg_to_rad(-7))
	body.add_child(pendant)
	box(pendant, Vector3(0.25, 0.075, 0.032), Vector3.ZERO, gold)
	sphere(pendant, 0.045, Vector3(0.085, 0.01, 0), gold, Vector3(1.2, 0.8, 0.5))
	sphere(pendant, 0.038, Vector3(-0.09, -0.005, 0), gold, Vector3(1.1, 0.75, 0.5))
	box(pendant, Vector3(0.05, 0.05, 0.035), Vector3(-0.02, 0.055, 0), gold, Vector3(0, 0, deg_to_rad(45)))
	sphere(pendant, 0.02, Vector3(0.045, 0, -0.02), mat(Color(0.9, 0.1, 0.2), 0.2, 0.3, 0.5))

	# ---- Brazos articulados (hombro -> codo -> mano) ----
	var arms: Array = []
	var elbows: Array = []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.365 * side, 1.68, 0)
		body.add_child(shoulder)
		# Deltoides / hombrera de camisa
		sphere(shoulder, 0.145, Vector3(0.03 * side, -0.02, 0), shirt_plain, Vector3(1.0, 0.95, 1.0))
		cylinder(shoulder, 0.125, 0.135, 0.10, Vector3(0.035 * side, -0.13, 0), accent_m, Vector3(0, 0, deg_to_rad(6 * side)))
		# Brazo superior grueso con tatuaje
		limb(shoulder, 0.118, 0.092, 0.34, Vector3(0.045 * side, -0.25, 0), skin_m)
		sphere(shoulder, 0.118, Vector3(0.045 * side, -0.17, -0.025), skin_m, Vector3(0.95, 1.25, 0.95))
		cylinder(shoulder, 0.112, 0.112, 0.09, Vector3(0.04 * side, -0.20, 0), mat(Color(0.13, 0.12, 0.20), 0.7))
		cylinder(shoulder, 0.110, 0.110, 0.035, Vector3(0.045 * side, -0.285, 0), mat(Color(0.25, 0.10, 0.30), 0.7))
		var elbow := Node3D.new()
		elbow.position = Vector3(0.055 * side, -0.42, 0)
		shoulder.add_child(elbow)
		sphere(elbow, 0.09, Vector3.ZERO, skin_m)
		# Antebrazo tatuado
		limb(elbow, 0.098, 0.070, 0.32, Vector3(0.01 * side, -0.18, 0), tattoo_m)
		# Pulsera dorada / de colores y mano con dedos
		torus(elbow, 0.072, 0.092, Vector3(0.015 * side, -0.33, 0), gold, Vector3(deg_to_rad(90), 0, 0))
		torus(elbow, 0.070, 0.086, Vector3(0.015 * side, -0.285, 0), pink, Vector3(deg_to_rad(90), 0, 0))
		var hand := Node3D.new()
		hand.position = Vector3(0.02 * side, -0.42, 0)
		elbow.add_child(hand)
		sphere(hand, 0.085, Vector3.ZERO, skin_m, Vector3(0.92, 1.12, 0.95))
		for f in range(4):
			var fx := -0.048 + f * 0.032
			sphere(hand, 0.024, Vector3(fx, -0.072, -0.035), skin_m)
			capsule(hand, 0.019, 0.075, Vector3(fx, -0.105, -0.018), skin_m, Vector3(deg_to_rad(52), 0, 0))
			capsule(hand, 0.016, 0.055, Vector3(fx, -0.118, 0.018), skin_m, Vector3(deg_to_rad(96), 0, 0))
		capsule(hand, 0.022, 0.08, Vector3(-0.075 * side, -0.03, -0.03), skin_m, Vector3(deg_to_rad(40), 0, deg_to_rad(35 * side)))
		# Anillo dorado
		torus(hand, 0.024, 0.034, Vector3(0.015, -0.07, -0.01), gold, Vector3(deg_to_rad(70), 0, 0))
		arms.append(shoulder)
		elbows.append(elbow)

	# ---- Cabeza proporcionada con cara completa ----
	var head := Node3D.new()
	head.position = Vector3(0, 1.84, 0)
	body.add_child(head)
	cylinder(head, 0.078, 0.095, 0.18, Vector3(0, -0.035, 0), skin_m)
	sphere(head, 0.085, Vector3(0, -0.10, -0.035), skin_m, Vector3(1.15, 0.65, 0.85))
	torus(head, 0.088, 0.112, Vector3(0, 0.01, 0), gold, Vector3(deg_to_rad(90), 0, 0))
	# Craneo, frente, pomulos y mandibula redondeados (nada de cubo).
	sphere(head, 0.212, Vector3(0, 0.205, 0.005), skin_m, Vector3(0.92, 1.06, 0.96))
	sphere(head, 0.155, Vector3(0, 0.285, -0.075), skin_m, Vector3(1.02, 0.78, 0.82))
	for side in [-1.0, 1.0]:
		sphere(head, 0.082, Vector3(0.112 * side, 0.145, -0.135), skin_m, Vector3(0.82, 0.95, 0.72))
		sphere(head, 0.058, Vector3(0.128 * side, 0.095, -0.145), mat(Color(0.90, 0.42, 0.32), 0.68), Vector3(1.0, 0.68, 0.32))
	sphere(head, 0.145, Vector3(0, 0.035, -0.045), skin_m, Vector3(0.92, 0.82, 0.90))
	sphere(head, 0.075, Vector3(0, -0.025, -0.105), skin_m, Vector3(0.95, 0.72, 0.80))
	if not female:
		# Barba corta siguiendo mandibula y barbilla, con bigote.
		var beard_m := mat(Color(0.16, 0.11, 0.09), 0.92)
		sphere(head, 0.140, Vector3(0, 0.010, -0.062), beard_m, Vector3(0.94, 0.78, 0.86))
		sphere(head, 0.132, Vector3(0, 0.055, -0.105), skin_m, Vector3(0.92, 0.82, 0.82))
		for side in [-1.0, 1.0]:
			capsule(head, 0.018, 0.085, Vector3(0.045 * side, 0.085, -0.205), beard_m, Vector3(0, 0, deg_to_rad(78 * side)))
	# Orejas con pabellon y arete
	for side in [-1.0, 1.0]:
		sphere(head, 0.052, Vector3(0.192 * side, 0.185, 0.005), skin_m, Vector3(0.48, 1.0, 0.78))
		sphere(head, 0.030, Vector3(0.205 * side, 0.19, -0.012), mat(skin_c.darkened(0.22), 0.7), Vector3(0.35, 0.85, 0.65))
		torus(head, 0.026, 0.038, Vector3(0.208 * side, 0.118, 0), gold, Vector3(0, deg_to_rad(90), 0))
	# Nariz con puente, punta y fosas
	capsule(head, 0.026, 0.11, Vector3(0, 0.185, -0.198), skin_m, Vector3(deg_to_rad(18), 0, 0))
	sphere(head, 0.040, Vector3(0, 0.132, -0.218), skin_m, Vector3(0.92, 0.82, 0.88))
	for side in [-1.0, 1.0]:
		sphere(head, 0.013, Vector3(0.021 * side, 0.112, -0.224), mat(Color(0.22, 0.10, 0.07), 0.8), Vector3(1, 0.65, 0.5))
	# Ojos (se ven tras el lente naranja), parpados y cejas con forma
	for side in [-1.0, 1.0]:
		sphere(head, 0.034, Vector3(0.082 * side, 0.235, -0.184), mat(Color.WHITE, 0.28), Vector3(1.15, 0.82, 0.45))
		sphere(head, 0.017, Vector3(0.082 * side, 0.235, -0.205), mat(Color(0.16, 0.08, 0.04), 0.25), Vector3(1, 1, 0.45))
		sphere(head, 0.008, Vector3(0.082 * side, 0.237, -0.218), mat(Color(0.02, 0.02, 0.02), 0.2), Vector3(1, 1, 0.4))
		capsule(head, 0.011, 0.082, Vector3(0.082 * side, 0.262, -0.196), skin_m, Vector3(0, deg_to_rad(-8 * side), deg_to_rad(90)))
		capsule(head, 0.014, 0.105, Vector3(0.086 * side, 0.302, -0.188), mat(Color(0.06, 0.045, 0.035), 0.9),
			Vector3(0, deg_to_rad(-10 * side), deg_to_rad(96 * side)))
	# Labios, sonrisa y dientes separados
	torus(head, 0.058, 0.076, Vector3(0, 0.072, -0.184), mat(Color(0.48, 0.17, 0.13), 0.5), Vector3(deg_to_rad(14), 0, deg_to_rad(180)))
	rounded_panel(head, Vector3(0.105, 0.034, 0.018), Vector3(0, 0.078, -0.202), mat(Color.WHITE, 0.32), Vector3(deg_to_rad(-5), 0, 0))
	for i in range(4):
		box(head, Vector3(0.005, 0.028, 0.02), Vector3(-0.036 + i * 0.024, 0.078, -0.205), mat(Color(0.72, 0.72, 0.68), 0.5))
	sphere(head, 0.035, Vector3(0, 0.043, -0.190), mat(Color(0.62, 0.24, 0.20), 0.55), Vector3(1.45, 0.55, 0.45))
	# Pelo con volumen y mechones bajo gorra/sombrero/casco
	var hair_m := mat(Color(0.065, 0.048, 0.042), 0.92)
	sphere(head, 0.216, Vector3(0, 0.285, 0.055), hair_m, Vector3(0.94, 0.80, 0.98))
	for i in range(7):
		var a := deg_to_rad(-72.0 + i * 24.0)
		sphere(head, 0.052, Vector3(sin(a) * 0.165, 0.335 - absf(sin(a)) * 0.045, -cos(a) * 0.105 + 0.035), hair_m, Vector3(1, 0.78, 1))
	for side in [-1.0, 1.0]:
		rounded_panel(head, Vector3(0.045, 0.16, 0.17), Vector3(0.188 * side, 0.225, -0.015), hair_m)
	if female:
		# Trenzas largas con cuentas de colores.
		for side in [-1.0, 1.0]:
			for i in range(8):
				var sway: float = sin(float(i) * 1.35) * 0.018 * side
				sphere(head, 0.058 - i * 0.004, Vector3(0.215 * side + sway, 0.26 - i * 0.105, -0.035),
					mat(Color(0.10, 0.07, 0.05), 0.88), Vector3(0.92, 1.08, 0.92))
				if i % 2 == 0:
					sphere(head, 0.024, Vector3(0.215 * side + sway, 0.205 - i * 0.105, -0.085), accent_m)
	# Gafas naranjas translucidas redondeadas con montura
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(1.0, 0.42, 0.04, 0.58)
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens.roughness = 0.12
	lens.metallic = 0.25
	lens.emission_enabled = true
	lens.emission = Color(1.0, 0.38, 0.03)
	lens.emission_energy_multiplier = 0.22
	var glare := mat(Color(1.0, 0.78, 0.28), 0.12, 0.3, 0.75)
	for side in [-1.0, 1.0]:
		rounded_panel(head, Vector3(0.145, 0.105, 0.028), Vector3(0.088 * side, 0.232, -0.205), lens, Vector3(0, deg_to_rad(-8 * side), 0))
		capsule(head, 0.010, 0.105, Vector3(0.080 * side, 0.258, -0.222), glare, Vector3(0, deg_to_rad(-8 * side), deg_to_rad(112 * side)))
		capsule(head, 0.012, 0.155, Vector3(0.088 * side, 0.288, -0.202), dark, Vector3(0, deg_to_rad(-8 * side), deg_to_rad(90)))
		capsule(head, 0.011, 0.22, Vector3(0.195 * side, 0.262, -0.095), dark, Vector3(deg_to_rad(90), 0, 0))
	capsule(head, 0.011, 0.055, Vector3(0, 0.255, -0.212), gold, Vector3(0, 0, deg_to_rad(90)))

	if skin.get("hat", false):
		cylinder(head, 0.40, 0.43, 0.03, Vector3(0, 0.345, 0), mat(Color(0.85, 0.70, 0.42), 0.9), Vector3.ZERO, Vector3(1, 1, 0.92))
		cylinder(head, 0.19, 0.23, 0.19, Vector3(0, 0.44, 0), mat(Color(0.88, 0.74, 0.46), 0.9))
		cylinder(head, 0.235, 0.24, 0.06, Vector3(0, 0.375, 0), pink)
		sphere(head, 0.06, Vector3(0.23, 0.42, -0.14), mat(Color(1.0, 0.35, 0.45), 0.7))
		sphere(head, 0.04, Vector3(0.28, 0.38, -0.10), mat(Color(1.0, 0.85, 0.25), 0.7))
	elif skin.get("helmet", false):
		sphere(head, 0.27, Vector3(0, 0.25, 0.015), mat(Color(0.30, 0.34, 0.22), 0.55), Vector3(1, 0.92, 1))
		box(head, Vector3(0.34, 0.055, 0.08), Vector3(0, 0.345, -0.23), mat(Color(0.20, 0.22, 0.16), 0.6))
		box(head, Vector3(0.10, 0.10, 0.03), Vector3(0, 0.42, -0.20), mat(Color(1.0, 0.80, 0.15), 0.4, 0.4, 0.3), Vector3(deg_to_rad(-18), 0, deg_to_rad(45)))
		cylinder(head, 0.08, 0.09, 0.11, Vector3(0, -0.08, -0.18), mat(Color(0.25, 0.27, 0.25), 0.6), Vector3(deg_to_rad(90), 0, 0))
	elif style == "marinero":
		# Bandana roja con nudo y colas, como la referencia.
		sphere(head, 0.228, Vector3(0, 0.30, 0.035), mat(Color(0.82, 0.10, 0.16), 0.82), Vector3(0.96, 0.76, 1.0))
		torus(head, 0.175, 0.215, Vector3(0, 0.315, 0.01), mat(Color(0.72, 0.07, 0.13), 0.82), Vector3(deg_to_rad(84), 0, 0))
		sphere(head, 0.052, Vector3(0.19, 0.30, 0.10), mat(Color(0.82, 0.10, 0.16), 0.82))
		rounded_panel(head, Vector3(0.075, 0.24, 0.03), Vector3(0.235, 0.16, 0.13), mat(Color(0.82, 0.10, 0.16), 0.82), Vector3(0, 0, deg_to_rad(-14)))
		rounded_panel(head, Vector3(0.065, 0.19, 0.03), Vector3(0.175, 0.18, 0.16), mat(Color(0.72, 0.07, 0.13), 0.82), Vector3(0, 0, deg_to_rad(10)))
	else:
		# Gorra al reves: copa, paneles, visera trasera roja, cierre frontal
		sphere(head, 0.228, Vector3(0, 0.305, 0.025), cap_m, Vector3(0.98, 0.80, 1.02))
		for i in range(3):
			var a := deg_to_rad(-42.0 + i * 42.0)
			box(head, Vector3(0.028, 0.02, 0.34), Vector3(sin(a) * 0.16, 0.475 - abs(i - 1) * 0.035, 0.03),
				mat(cap_c.darkened(0.18), 0.7), Vector3(deg_to_rad(-8), a, 0))
		sphere(head, 0.04, Vector3(0, 0.50, 0.03), accent_m)
		# Visera hacia atras, roja por debajo
		cylinder(head, 0.185, 0.20, 0.028, Vector3(0, 0.345, 0.36), cap_m, Vector3(deg_to_rad(-10), 0, 0), Vector3(1.05, 1.0, 1.25))
		cylinder(head, 0.175, 0.19, 0.014, Vector3(0, 0.328, 0.365), mat(Color(0.85, 0.15, 0.20), 0.7), Vector3(deg_to_rad(-10), 0, 0), Vector3(1.05, 1.0, 1.25))
		# Cierre snapback frontal con agujeros
		box(head, Vector3(0.20, 0.055, 0.025), Vector3(0, 0.345, -0.225), mat(cap_c.darkened(0.12), 0.7), Vector3(deg_to_rad(-10), 0, 0))
		for i in range(5):
			sphere(head, 0.011, Vector3(-0.07 + i * 0.035, 0.345, -0.24), dark)
		# Parche bandera cubana
		var patch := Node3D.new()
		patch.position = Vector3(0.145, 0.415, -0.185)
		patch.rotation = Vector3(deg_to_rad(-22), deg_to_rad(28), 0)
		head.add_child(patch)
		box(patch, Vector3(0.11, 0.065, 0.012), Vector3.ZERO, mat(Color.WHITE, 0.7))
		box(patch, Vector3(0.11, 0.016, 0.014), Vector3(0, 0.024, 0), mat(Color(0.10, 0.25, 0.70), 0.7))
		box(patch, Vector3(0.11, 0.016, 0.014), Vector3(0, -0.024, 0), mat(Color(0.10, 0.25, 0.70), 0.7))
		box(patch, Vector3(0.04, 0.065, 0.015), Vector3(-0.035, 0, 0), mat(Color(0.85, 0.15, 0.20), 0.7))
		sphere(patch, 0.011, Vector3(-0.035, 0, -0.01), mat(Color.WHITE, 0.5))

	if skin.get("crown", false):
		var crown := Node3D.new()
		crown.position = Vector3(0.045, 0.525, 0.03)
		crown.rotation.z = deg_to_rad(-8)
		head.add_child(crown)
		cylinder(crown, 0.165, 0.185, 0.105, Vector3.ZERO, gold)
		cylinder(crown, 0.19, 0.19, 0.03, Vector3(0, -0.055, 0), gold)
		for i in range(6):
			var a := TAU * float(i) / 6.0
			var spike := cylinder(crown, 0.001, 0.042, 0.16, Vector3(cos(a) * 0.155, 0.12, sin(a) * 0.155), gold)
			spike.rotation = Vector3(sin(a) * 0.28, 0, -cos(a) * 0.28)
			sphere(crown, 0.027, Vector3(cos(a) * 0.18, 0.21, sin(a) * 0.18), gold)
		sphere(crown, 0.034, Vector3(0, 0, -0.185), mat(Color(0.9, 0.1, 0.2), 0.2, 0.3, 0.5))
		sphere(crown, 0.029, Vector3(-0.13, 0, -0.13), mat(Color(0.1, 0.7, 0.9), 0.2, 0.3, 0.5))
		sphere(crown, 0.029, Vector3(0.13, 0, -0.13), mat(Color(0.1, 0.9, 0.4), 0.2, 0.3, 0.5))

	# AKM grande en las manos, apuntando al frente
	var gun_holder := Node3D.new()
	gun_holder.position = GUN_POS
	gun_holder.rotation = GUN_ROT
	body.add_child(gun_holder)
	# El arma la monta el sistema de armas (scripts/weapons.gd) en este
	# soporte: asi jugador y bots pueden llevar AKM, M4, MP40, etc.

	# Rendimiento: solo las piezas grandes proyectan sombra
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.get_aabb().size.length() < 0.42:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for c in n.get_children():
			stack.append(c)
	return {"root": root, "body": body, "head": head, "arm_l": arms[0], "arm_r": arms[1],
		"elbow_l": elbows[0], "elbow_r": elbows[1],
		"leg_l": legs[0], "leg_r": legs[1], "knee_l": knees[0], "knee_r": knees[1],
		"gun": gun_holder, "skin_mat": skin_m, "style": style}

# ---------------------------------------------------------------- poses
## Brazos agarrando la AKM: derecha en la empunadura, izquierda en el
## guardamanos. OJO: rotation.x POSITIVA lleva el brazo hacia el frente (-Z).
static func _aim_arms(parts: Dictionary, sway: float, bob: float) -> void:
	var arm_l: Node3D = parts["arm_l"]
	var arm_r: Node3D = parts["arm_r"]
	var elbow_l: Node3D = parts["elbow_l"]
	var elbow_r: Node3D = parts["elbow_r"]
	arm_r.rotation = Vector3(0.72 + sway, -0.18, -0.30)
	elbow_r.rotation = Vector3(-0.42 - sway * 0.6, 0.0, -0.12)
	arm_l.rotation = Vector3(1.02 - sway, 0.38, 0.26)
	elbow_l.rotation = Vector3(-0.30 + sway * 0.6, 0.0, 0.10)
	var gun: Node3D = parts["gun"]
	gun.position = GUN_POS + Vector3(0.0, bob, 0.0)
	gun.rotation = GUN_ROT + Vector3(sway * 0.5, 0.0, sway * 0.35)

static func pose_idle(parts: Dictionary, t: float) -> void:
	var body: Node3D = parts["body"]
	body.position.y = sin(t * 2.2) * 0.018
	body.rotation = Vector3(-0.03, sin(t * 0.7) * 0.06, sin(t * 1.1) * 0.015)
	_aim_arms(parts, sin(t * 2.2) * 0.025, sin(t * 2.2) * 0.012)
	(parts["leg_l"] as Node3D).rotation.x = 0.06
	(parts["leg_r"] as Node3D).rotation.x = -0.09
	(parts["knee_l"] as Node3D).rotation.x = -0.08
	(parts["knee_r"] as Node3D).rotation.x = -0.14
	(parts["head"] as Node3D).rotation = Vector3(0.02, sin(t * 0.55) * 0.14, sin(t * 0.9) * 0.03)

static func pose_run(parts: Dictionary, t: float, speed_factor: float) -> void:
	var phase := t * 11.5
	var s := sin(phase)
	var body: Node3D = parts["body"]
	body.position.y = abs(cos(phase)) * 0.085 * speed_factor
	body.rotation = Vector3(-0.13 * speed_factor, s * 0.10 * speed_factor, s * 0.045 * speed_factor)
	# Piernas con rodilla que se dobla al recoger
	(parts["leg_l"] as Node3D).rotation.x = s * 0.95 * speed_factor
	(parts["leg_r"] as Node3D).rotation.x = -s * 0.95 * speed_factor
	(parts["knee_l"] as Node3D).rotation.x = -(0.25 + max(0.0, -cos(phase)) * 1.05) * speed_factor
	(parts["knee_r"] as Node3D).rotation.x = -(0.25 + max(0.0, cos(phase)) * 1.05) * speed_factor
	# Brazos firmes en el arma, con balanceo de carrera
	_aim_arms(parts, s * 0.055 * speed_factor, abs(cos(phase)) * 0.035 * speed_factor)
	(parts["head"] as Node3D).rotation = Vector3(0.06 * speed_factor, -s * 0.05, 0.0)

## Retroceso al disparar: amount 1 -> 0. Llamar despues de pose_idle/run.
static func pose_shoot(parts: Dictionary, amount: float) -> void:
	if amount <= 0.001:
		return
	var gun: Node3D = parts["gun"]
	gun.position += Vector3(0.0, 0.035 * amount, 0.09 * amount)
	gun.rotation.x -= 0.14 * amount
	(parts["arm_r"] as Node3D).rotation.x -= 0.10 * amount
	(parts["arm_l"] as Node3D).rotation.x -= 0.07 * amount
	(parts["head"] as Node3D).rotation.x -= 0.05 * amount
	(parts["body"] as Node3D).rotation.x += 0.04 * amount


## Recarga: baja el arma, mano izquierda al cargador y golpe final. amount 0..1.
static func pose_reload(parts: Dictionary, amount: float) -> void:
	if amount <= 0.001:
		return
	var k := sin(clampf(amount, 0.0, 1.0) * PI)
	var gun: Node3D = parts["gun"]
	gun.position += Vector3(-0.03 * k, -0.10 * k, 0.05 * k)
	gun.rotation += Vector3(0.38 * k, 0.25 * k, 0.30 * k)
	(parts["arm_l"] as Node3D).rotation.x -= 0.55 * k
	(parts["elbow_l"] as Node3D).rotation.x -= 0.75 * k
	(parts["head"] as Node3D).rotation.x += 0.16 * k

## Agachado: cuerpo bajo, rodillas dobladas, arma lista. amount 0..1.
static func pose_crouch(parts: Dictionary, amount: float) -> void:
	if amount <= 0.001:
		return
	var body: Node3D = parts["body"]
	body.position.y -= 0.34 * amount
	body.rotation.x -= 0.16 * amount
	(parts["leg_l"] as Node3D).rotation.x += 1.15 * amount
	(parts["leg_r"] as Node3D).rotation.x -= 0.55 * amount
	(parts["knee_l"] as Node3D).rotation.x -= 1.55 * amount
	(parts["knee_r"] as Node3D).rotation.x -= 1.25 * amount

## Salto/caida: piernas recogidas y arma pegada al pecho.
static func pose_jump(parts: Dictionary, amount: float) -> void:
	if amount <= 0.001:
		return
	(parts["leg_l"] as Node3D).rotation.x += 0.55 * amount
	(parts["leg_r"] as Node3D).rotation.x -= 0.35 * amount
	(parts["knee_l"] as Node3D).rotation.x -= 0.95 * amount
	(parts["knee_r"] as Node3D).rotation.x -= 0.65 * amount
	(parts["body"] as Node3D).rotation.x -= 0.08 * amount
