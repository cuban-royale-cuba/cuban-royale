class_name CRMaps
extends RefCounted
## Mapas jugables de CUBAN ROYALE generados por codigo (sin assets externos).
## Malecon conserva su mundo detallado en game.gd; aqui van los otros 4.

const Character := preload("res://scripts/character.gd")

const INFO := {
	"malecon": {"name":"Malecón / La Habana Vieja", "bounds":Rect2(-10.2, -100, 21, 200), "spawn":Vector3(0, 0.1, 6), "pack_mb":0,
		"minimap":{"bg":Color(0.85,0.62,0.45), "water":Rect2(0,0,0.30,1), "road":Rect2(0.42,0,0.20,1)}},
	"sierra": {"name":"Sierra Maestra", "bounds":Rect2(-58, -82, 116, 164), "spawn":Vector3(0, 0.1, 58), "pack_mb":18,
		"minimap":{"bg":Color(0.16,0.42,0.20), "water":Rect2(0.46,0,0.08,1), "road":Rect2(0,0.48,1,0.05)}},
	"vinales": {"name":"Viñales", "bounds":Rect2(-58, -82, 116, 164), "spawn":Vector3(0, 0.1, 58), "pack_mb":14,
		"minimap":{"bg":Color(0.45,0.62,0.28), "water":Rect2(0.78,0.72,0.18,0.20), "road":Rect2(0.47,0,0.07,1)}},
	"varadero": {"name":"Varadero", "bounds":Rect2(-58, -82, 116, 164), "spawn":Vector3(0, 0.1, 58), "pack_mb":16,
		"minimap":{"bg":Color(0.94,0.85,0.62), "water":Rect2(0,0,0.34,1), "road":Rect2(0.62,0,0.08,1)}},
	"juragua": {"name":"Juraguá — Zona Nuclear", "bounds":Rect2(-58, -82, 116, 164), "spawn":Vector3(0, 0.1, 46), "pack_mb":15,
		"minimap":{"bg":Color(0.55,0.56,0.52), "water":Rect2(0,0.78,1,0.22), "road":Rect2(0.47,0,0.07,0.82)}},
}
const ORDER := ["malecon", "sierra", "vinales", "varadero", "juragua"]
const LABELS := {"malecon":"MALECÓN", "sierra":"SIERRA MAESTRA", "vinales":"VIÑALES", "varadero":"VARADERO", "juragua":"JURAGUÁ"}

static func _static(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	parent.add_child(body)
	var mi := Character.box(body, size, Vector3.ZERO, material)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return mi

# --- PBR CC0 y modelos CC0 (mismos assets del Malecon, ver LICENCIAS.md) ---
const DIR_CC0 := "res://assets/prueba_visual/"

static func _pbr(nombre: String, tinte: Color, uv: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tinte
	mat.albedo_texture = load(DIR_CC0 + "tex/" + nombre + "_dif.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(DIR_CC0 + "tex/" + nombre + "_nor.jpg")
	mat.roughness_texture = load(DIR_CC0 + "tex/" + nombre + "_rough.jpg")
	mat.set("texture_repeat", 1)
	mat.uv1_scale = uv
	return mat

# Follaje con textura (v36): hojas procedurales propias en triplanar mundial;
# el color por instancia tine la textura (verde sierra/vinales, seco juragua).
static func _hojas_mat(escala: float = 0.4, tinte: Color = Color(1.25, 1.25, 1.25)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tinte
	m.albedo_texture = load(DIR_CC0 + "hojas_detalle.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.set("texture_repeat", 1)
	m.roughness = 0.94
	return m

# Copa irregular (v38): malla propia tipo esfera deformada con ruido angular
# y caras planas, para que los arboles dejen de leerse como bolas perfectas.
# Diametro unidad (radio 0,5) igual que la esfera que sustituye en MultiMesh;
# la variedad sale de escala no uniforme y inclinacion por instancia.
static func _copa_mesh() -> ArrayMesh:
	var seg := 14
	var lats := [-1.35, -0.95, -0.55, -0.18, 0.18, 0.55, 0.95, 1.35]
	var anillos: Array = []
	for lat in lats:
		var fila: Array = []
		for i in range(seg):
			var th := TAU * float(i) / float(seg)
			var ruido := 1.0 + 0.20 * sin(3.0 * th + 1.7 + 2.2 * sin(lat * 2.0)) \
				+ 0.13 * sin(5.0 * th - 0.6 + lat * 3.0) + 0.07 * cos(8.0 * th + lat * 4.0)
			var r := 0.5 * ruido * cos(lat)
			fila.append(Vector3(cos(th) * r, 0.5 * sin(lat) * (1.0 + 0.10 * sin(4.0 * th + 0.9)), sin(th) * r))
		anillos.append(fila)
	var polo_inf := Vector3(0.03, -0.52, -0.02)
	var polo_sup := Vector3(-0.04, 0.54, 0.03)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tris: Array = []
	for i in range(seg):
		var j := (i + 1) % seg
		tris.append([polo_inf, anillos[0][j], anillos[0][i]])
		tris.append([polo_sup, anillos[lats.size() - 1][i], anillos[lats.size() - 1][j]])
		for a in range(lats.size() - 1):
			tris.append([anillos[a][i], anillos[a][j], anillos[a + 1][j]])
			tris.append([anillos[a][i], anillos[a + 1][j], anillos[a + 1][i]])
	for t in tris:
		var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		n = n.normalized() if n.length() > 0.0001 else Vector3.UP
		for v in t:
			verts.append(v)
			norms.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# Pino en capas (v39): malla propia de 4 pisos de ramas caidas con ruido
# angular y caras planas, en vez del cono liso. Altura unidad centrada
# (y -0,5..0,5) y radio maximo 0,5, igual que el CylinderMesh que sustituye
# en MultiMesh; la variedad sale de rotacion/escala por instancia.
static func _pino_mesh() -> ArrayMesh:
	var seg := 12
	# [y_base, radio_base, y_tope, radio_tope] por piso, de abajo a arriba.
	var pisos := [
		[-0.50, 0.50, -0.16, 0.30],
		[-0.26, 0.42, 0.06, 0.24],
		[-0.04, 0.33, 0.27, 0.17],
		[0.16, 0.23, 0.50, 0.02],
	]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tris: Array = []
	for pi in range(pisos.size()):
		var piso: Array = pisos[pi]
		var base: Array = []
		var tope: Array = []
		for i in range(seg):
			var th := TAU * float(i) / float(seg)
			var ruido := 1.0 + 0.22 * sin(3.0 * th + pi * 1.9) + 0.12 * sin(6.0 * th - pi * 0.7)
			var rb: float = piso[1] * ruido
			var rt: float = piso[3] * (1.0 + 0.15 * sin(4.0 * th + pi * 2.3))
			# Borde caido: la punta de la rama baja un poco, irregular.
			var caida := 0.05 * (0.5 + 0.5 * sin(5.0 * th + pi * 1.3))
			base.append(Vector3(cos(th) * rb, piso[0] - caida, sin(th) * rb))
			tope.append(Vector3(cos(th) * rt, piso[2], sin(th) * rt))
		for i in range(seg):
			var j := (i + 1) % seg
			tris.append([base[i], base[j], tope[j]])
			tris.append([base[i], tope[j], tope[i]])
			# Falda inferior del piso (se ve desde abajo en ladera).
			var centro := Vector3(0, piso[0] + 0.07, 0)
			tris.append([centro, base[j], base[i]])
	for t in tris:
		var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		n = n.normalized() if n.length() > 0.0001 else Vector3.UP
		for v in t:
			verts.append(v)
			norms.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# Montana irregular (v37): malla propia por anillos con ruido angular y
# deriva de la cima, caras planas, textura de hojas en triplanar y color
# por vertice (verde profundo abajo, roca calida arriba, sin nieve: es
# Cuba). Devuelve transformadas de pinos para poblar la ladera que mira
# al centro del mapa. tono tine todo (fondo azulado = lejania).
static func _montana(parent: Node3D, pos: Vector3, h: float, radio: float, rng: RandomNumberGenerator, tono: Color) -> Array:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(DIR_CC0 + "hojas_detalle.jpg")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.07, 0.07, 0.07)
	mat.set("texture_repeat", 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	var seg := 38
	var perfil_r := [1.0, 0.90, 0.79, 0.68, 0.58, 0.48, 0.39, 0.30, 0.21, 0.12, 0.04]
	var perfil_y := [0.0, 0.08, 0.18, 0.30, 0.42, 0.54, 0.65, 0.76, 0.86, 0.94, 1.0]
	var fase := rng.randf() * TAU
	var fase2 := rng.randf() * TAU
	var elip := Vector2(rng.randf_range(0.82, 1.18), rng.randf_range(0.82, 1.18))
	var giro := rng.randf() * TAU
	var deriva := Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.16, 0.16)) * radio
	var verts: Array = []
	var cols: Array = []
	for a in range(perfil_r.size()):
		var fila_v: Array = []
		var fila_c: Array = []
		var t: float = perfil_y[a]
		for s in range(seg):
			var ang := TAU * float(s) / float(seg)
			var ruido := 1.0 + 0.24 * sin(ang * 3.0 + fase + t * 2.6) \
				+ 0.15 * sin(ang * 6.0 - fase2 - t * 3.8) \
				+ 0.08 * sin(ang * 11.0 + fase * 1.7 + t * 6.0)
			var r: float = radio * perfil_r[a] * ruido
			var p := Vector3(cos(ang + giro) * r * elip.x + deriva.x * t * t,
				h * t, sin(ang + giro) * r * elip.y + deriva.y * t * t)
			fila_v.append(p)
			# Color: selva abajo, roca en crestas y cima, parches por ruido.
			var parche := sin(ang * 4.0 + fase2 + t * 6.0) * 0.5 + sin(ang * 7.0 - fase) * 0.5
			var selva := Color(0.09, 0.42, 0.19).lerp(Color(0.16, 0.54, 0.26), t)
			var roca := Color(0.50, 0.47, 0.39)
			var mezcla_roca := clampf((t - 0.68) * 1.6 + maxf(parche - 0.55, 0.0) * 0.8, 0.0, 0.78)
			var c := selva.lerp(roca, mezcla_roca)
			c = c.lightened(0.10 * sin(ang * 6.0 + fase + t * 4.0))
			fila_c.append(Color(c.r * tono.r, c.g * tono.g, c.b * tono.b))
		verts.append(fila_v)
		cols.append(fila_c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in range(perfil_r.size() - 1):
		for s in range(seg):
			var s2 := (s + 1) % seg
			for tri in [[a, s], [a + 1, s], [a, s2], [a, s2], [a + 1, s], [a + 1, s2]]:
				st.set_color(cols[tri[0]][tri[1]])
				st.add_vertex(verts[tri[0]][tri[1]])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	# Pinos en la ladera que mira al centro (la visible jugando).
	var pinos: Array = []
	var hacia_centro := atan2(-pos.z, -pos.x)
	for i in range(16):
		var ang := hacia_centro + rng.randf_range(-1.15, 1.15)
		var frac := rng.randf_range(0.42, 0.94)
		var py := h * pow(1.0 - frac, 1.15)
		if py > h * 0.62:
			continue
		var esc := rng.randf_range(1.5, 2.6)
		pinos.append(_tf(pos + Vector3(cos(ang) * radio * frac * elip.x, py + esc * 0.42, sin(ang) * radio * frac * elip.y),
			Vector3(esc, esc * 1.9, esc), Vector3(0, rng.randf() * TAU, 0)))
	return pinos

static func _tf(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(size), pos)

static func _multimesh(parent: Node3D, transforms: Array, mesh: Mesh, mat: Material, colores: Array = []) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if not colores.is_empty():
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if not colores.is_empty():
			mm.set_instance_color(i, colores[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not colores.is_empty() and mat is StandardMaterial3D:
		var con_color := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		con_color.vertex_color_use_as_albedo = true
		mmi.material_override = con_color
	else:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

static func _visibilidad(raiz: Node) -> void:
	for hijo in raiz.get_children():
		_visibilidad(hijo)
	if raiz is MeshInstance3D:
		(raiz as MeshInstance3D).visibility_range_end = 95.0

static func _palma_cc0(parent: Node3D, pos: Vector3, rot_y: float, escala: float) -> void:
	var escena: PackedScene = load(DIR_CC0 + "palma.glb")
	var n: Node3D = escena.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * escala
	parent.add_child(n)
	_visibilidad(n)
	detallar_palma(n)

static func _carro_cc0(parent: Node3D, pos: Vector3, rot_y: float, modelo: String, color: Color) -> void:
	var escena: PackedScene = load(DIR_CC0 + modelo + ".glb")
	var carro: Node3D = escena.instantiate()
	carro.position = pos
	carro.rotation.y = rot_y
	parent.add_child(carro)
	_visibilidad(carro)
	detallar_carro(carro, modelo, color)
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.5, 4.6)
	col.shape = shape
	col.position.y = 0.75
	body.add_child(col)

static func _recolor(raiz: Node, color: Color) -> void:
	for hijo in raiz.get_children():
		_recolor(hijo, color)
	if raiz is MeshInstance3D:
		var mi := raiz as MeshInstance3D
		for si in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(si)
			if mat and mat.resource_name in ["LightBlue", "Blue"]:
				var nuevo := StandardMaterial3D.new()
				nuevo.albedo_color = color
				nuevo.roughness = 0.32
				nuevo.metallic = 0.25
				mi.set_surface_override_material(si, nuevo)

# --- Detalle almendron/palma (v33): textura real + cromo, sin descargas ---
static func _mat_detalle(nombre: String, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	match nombre:
		"LightBlue", "Blue":
			m.albedo_color = color
			m.albedo_texture = load(DIR_CC0 + "pintura_detalle.png")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.85, 0.85, 0.85)
			m.set("texture_repeat", 1)
			m.roughness = 0.26
			m.metallic = 0.32
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.25
		"Windows":
			m.albedo_texture = load(DIR_CC0 + "cristal_detalle.png")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.30, 0.30, 0.30)
			m.set("texture_repeat", 1)
			m.roughness = 0.08
			m.metallic = 0.65
			m.emission_enabled = true
			m.emission = Color(0.10, 0.22, 0.34)
			m.emission_energy_multiplier = 0.35
		"Black":
			m.albedo_color = Color(0.05, 0.05, 0.06)
			m.albedo_texture = load(DIR_CC0 + "pintura_detalle.png")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(2.4, 2.4, 2.4)
			m.set("texture_repeat", 1)
			m.roughness = 0.96
		"Grey":
			m.albedo_color = Color(0.82, 0.86, 0.90)
			m.roughness = 0.16
			m.metallic = 0.92
		"Headlights":
			m.albedo_color = Color(1.0, 0.92, 0.68)
			m.roughness = 0.15
			m.emission_enabled = true
			m.emission = Color(1.0, 0.85, 0.50)
			m.emission_energy_multiplier = 1.15
		"TailLights":
			m.albedo_color = Color(0.75, 0.06, 0.08)
			m.roughness = 0.25
			m.emission_enabled = true
			m.emission = Color(0.85, 0.05, 0.06)
			m.emission_energy_multiplier = 0.85
		_:
			m.albedo_color = Color(0.16, 0.17, 0.19)
			m.roughness = 0.55
			m.metallic = 0.35
	return m

static func _aplicar_detalle(raiz: Node, color: Color) -> void:
	for hijo in raiz.get_children():
		_aplicar_detalle(hijo, color)
	if raiz is MeshInstance3D:
		var mi := raiz as MeshInstance3D
		for si in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(si)
			if mat:
				mi.set_surface_override_material(si, _mat_detalle(mat.resource_name, color))

static func detallar_carro(carro: Node3D, modelo: String, color: Color) -> void:
	_aplicar_detalle(carro, color)
	var largo := 4.22 if modelo == "carro2" else 3.27
	var ancho := 1.81 if modelo == "carro2" else 1.64
	var alto := 1.18 if modelo == "carro2" else 1.12
	var frente := largo * 0.5
	var d := Node3D.new()
	d.name = "detalle33"
	carro.add_child(d)
	var cromo := Character.mat(Color(0.86, 0.90, 0.94), 0.16, 0.92)
	var oscuro := Character.mat(Color(0.07, 0.08, 0.10), 0.5, 0.4)
	var blanco := _mat_detalle("Blue", Color(0.96, 0.95, 0.90))
	# Techo blanco bicolor, parachoques y parrilla cromados
	Character.box(d, Vector3(ancho * 0.74, 0.055, largo * 0.44), Vector3(0, alto + 0.015, -largo * 0.06), blanco)
	for lado_z in [1.0, -1.0]:
		Character.box(d, Vector3(ancho * 0.94, 0.15, 0.13), Vector3(0, 0.30, lado_z * (frente + 0.045)), cromo)
		Character.box(d, Vector3(0.36, 0.12, 0.025), Vector3(0, 0.30, lado_z * (frente + 0.12)), blanco)
		Character.box(d, Vector3(0.30, 0.035, 0.028), Vector3(0, 0.335, lado_z * (frente + 0.122)), Character.mat(Color(0.08, 0.30, 0.75), 0.4))
	Character.box(d, Vector3(ancho * 0.54, 0.27, 0.06), Vector3(0, 0.47, frente + 0.015), oscuro)
	for i in range(7):
		Character.box(d, Vector3(0.035, 0.24, 0.03), Vector3(-ancho * 0.24 + i * ancho * 0.08, 0.47, frente + 0.05), cromo)
	# Faros redondos con aro cromado y lente encendida
	for lado_x in [1.0, -1.0]:
		Character.torus(d, 0.088, 0.122, Vector3(lado_x * ancho * 0.37, 0.48, frente + 0.02), cromo, Vector3(PI * 0.5, 0, 0))
		Character.sphere(d, 0.088, Vector3(lado_x * ancho * 0.37, 0.48, frente + 0.03), _mat_detalle("Headlights", color), Vector3(1, 1, 0.45))
		Character.box(d, Vector3(0.16, 0.07, 0.04), Vector3(lado_x * ancho * 0.37, 0.66, -frente - 0.01), _mat_detalle("TailLights", color))
		# Franja lateral cromada, manillas y espejo
		Character.box(d, Vector3(0.028, 0.075, largo * 0.80), Vector3(lado_x * (ancho * 0.5 + 0.008), 0.60, 0), cromo)
		Character.box(d, Vector3(0.03, 0.035, 0.20), Vector3(lado_x * (ancho * 0.5 + 0.015), 0.80, largo * 0.10), cromo)
		Character.box(d, Vector3(0.03, 0.035, 0.20), Vector3(lado_x * (ancho * 0.5 + 0.015), 0.80, -largo * 0.20), cromo)
		Character.cylinder(d, 0.018, 0.018, 0.16, Vector3(lado_x * (ancho * 0.5 + 0.06), 0.90, largo * 0.20), cromo, Vector3(0, 0, PI * 0.5))
		Character.box(d, Vector3(0.05, 0.13, 0.20), Vector3(lado_x * (ancho * 0.5 + 0.15), 0.94, largo * 0.20), cromo)
	# Banda blanca y tapa cromada en las 4 ruedas
	var ruedas_z := [largo * 0.285, -largo * 0.295]
	for lado_x in [1.0, -1.0]:
		for rz in ruedas_z:
			Character.torus(d, 0.155, 0.238, Vector3(lado_x * (ancho * 0.5 - 0.035), 0.25, rz), blanco, Vector3(0, PI * 0.5, 0))
			Character.sphere(d, 0.115, Vector3(lado_x * (ancho * 0.5 - 0.02), 0.25, rz), cromo, Vector3(0.35, 1, 1))
	# Escape y antena
	Character.cylinder(d, 0.035, 0.04, 0.22, Vector3(ancho * 0.28, 0.16, -frente - 0.08), cromo, Vector3(PI * 0.5, 0, 0))
	Character.cylinder(d, 0.006, 0.009, 0.62, Vector3(-ancho * 0.42, alto - 0.05, -largo * 0.40), cromo, Vector3(0.12, 0, 0.10))
	Character.sphere(d, 0.022, Vector3(-ancho * 0.42 + 0.06, alto + 0.26, -largo * 0.40 - 0.07), cromo)
	for hijo in d.get_children():
		if hijo is MeshInstance3D:
			(hijo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(hijo as MeshInstance3D).visibility_range_end = 95.0

static func detallar_palma(palma: Node3D) -> void:
	for hijo in palma.get_children():
		if hijo is MeshInstance3D:
			var mi := hijo as MeshInstance3D
			for si in range(mi.mesh.get_surface_count()):
				var m := StandardMaterial3D.new()
				m.albedo_texture = load(DIR_CC0 + "palma_detalle.png")
				m.roughness = 0.92
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mi.set_surface_override_material(si, m)
	var d := Node3D.new()
	d.name = "detalle33"
	palma.add_child(d)
	# Cocos bajo la copa y falda de pencas secas
	for i in range(7):
		var a := TAU * float(i) / 7.0
		var col := Color(0.35, 0.55, 0.16) if i % 2 == 0 else Color(0.45, 0.32, 0.16)
		Character.sphere(d, 0.10, Vector3(cos(a) * 0.22, 1.98 - (i % 3) * 0.07, sin(a) * 0.22), Character.mat(col, 0.85))
	for i in range(8):
		var a2 := TAU * float(i) / 8.0 + 0.3
		Character.cylinder(d, 0.02, 0.13, 0.62, Vector3(cos(a2) * 0.26, 1.76, sin(a2) * 0.26), Character.mat(Color(0.55, 0.42, 0.20), 0.95), Vector3(sin(a2) * 0.85, 0, -cos(a2) * 0.85), Vector3(1, 1, 0.35))
	# Piedras y hierba en la base
	for i in range(6):
		var a3 := TAU * float(i) / 6.0 + 0.7
		Character.sphere(d, 0.13 + (i % 3) * 0.035, Vector3(cos(a3) * 0.38, 0.05, sin(a3) * 0.38), Character.mat(Color(0.52, 0.50, 0.46), 0.95), Vector3(1, 0.55, 1))
		Character.cylinder(d, 0.012, 0.085, 0.38, Vector3(cos(a3 + 0.5) * 0.30, 0.17, sin(a3 + 0.5) * 0.30), Character.mat(Color(0.16, 0.48, 0.14), 0.95), Vector3(sin(a3) * 0.35, 0, -cos(a3) * 0.35))
	for hijo in d.get_children():
		if hijo is MeshInstance3D:
			(hijo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(hijo as MeshInstance3D).visibility_range_end = 95.0

static func _tree(parent: Node3D, pos: Vector3, scl: float, leaf: Color) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * scl
	parent.add_child(t)
	Character.cylinder(t, 0.16, 0.24, 2.6, Vector3(0, 1.3, 0), Character.mat(Color(0.42, 0.30, 0.18), 0.95))
	var copa := _copa_mesh()
	for i in range(4):
		var a := TAU * float(i) / 4.0 + 0.4
		# Rama inclinada del tronco a cada bulto de la copa
		Character.cylinder(t, 0.045, 0.085, 1.25, Vector3(cos(a) * 0.36, 2.72, sin(a) * 0.36),
			Character.mat(Color(0.40, 0.28, 0.16), 0.95), Vector3(sin(a) * 0.72, 0, -cos(a) * 0.72))
		var mi := MeshInstance3D.new()
		mi.mesh = copa
		mi.position = Vector3(cos(a) * 0.78, 3.18 + (i % 2) * 0.45, sin(a) * 0.78)
		mi.scale = Vector3(2.35, 1.85, 2.05) * (1.0 + 0.09 * float(i % 3))
		mi.rotation = Vector3(0.14 * sin(a * 2.0), a * 1.7, 0.12 * cos(a * 2.0))
		mi.material_override = _hojas_mat(0.4, leaf.lightened(0.06 * i) * 2.1)
		t.add_child(mi)
	var cima := MeshInstance3D.new()
	cima.mesh = copa
	cima.position = Vector3(0.08, 3.92, -0.05)
	cima.scale = Vector3(2.85, 2.20, 2.55)
	cima.rotation = Vector3(0.10, 2.3, -0.08)
	cima.material_override = _hojas_mat(0.4, leaf * 2.1)
	t.add_child(cima)

static func _palm(parent: Node3D, pos: Vector3, scl: float) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * scl
	parent.add_child(t)
	for i in range(4):
		Character.cylinder(t, 0.15 - i * 0.02, 0.19 - i * 0.02, 1.25, Vector3(i * 0.10, 0.6 + i * 1.1, 0),
			Character.mat(Color(0.55, 0.42, 0.30), 0.95), Vector3(0, 0, deg_to_rad(-6)))
	for i in range(9):
		var pivot := Node3D.new()
		pivot.position = Vector3(0.42, 4.85, 0)
		pivot.rotation.y = -TAU * float(i) / 9.0
		t.add_child(pivot)
		var frond := Character.capsule(pivot, 0.09, 2.8, Vector3(1.3, 0.25, 0),
			Character.mat(Color(0.12, 0.62, 0.28), 0.85), Vector3(0, 0, deg_to_rad(102)), Vector3(1, 1, 2.4))
		frond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _house(parent: Node3D, pos: Vector3, rot_y: float, wall: Color, roof: Color, w: float = 7.0, h: float = 3.4, d: float = 6.0) -> void:
	var house := Node3D.new()
	house.position = pos
	house.rotation.y = rot_y
	parent.add_child(house)
	_static(house, Vector3(w, h, d), Vector3(0, h * 0.5, 0), Character.mat(wall, 0.9))
	# Techo a dos aguas con dos paneles inclinados
	for side in [-1.0, 1.0]:
		Character.box(house, Vector3(w * 0.62, 0.18, d + 0.9), Vector3(w * 0.25 * side, h + 0.75, 0),
			Character.mat(roof, 0.9), Vector3(0, 0, deg_to_rad(-32 * side)))
	Character.box(house, Vector3(1.0, 2.1, 0.12), Vector3(0, 1.05, -d * 0.5 - 0.04), Character.mat(Color(0.35, 0.20, 0.10), 0.85))
	for side in [-1.0, 1.0]:
		Character.box(house, Vector3(1.15, 1.05, 0.10), Vector3(w * 0.28 * side, 1.85, -d * 0.5 - 0.04),
			Character.mat(Color(0.12, 0.30, 0.45), 0.25, 0.4))

static func _bohio(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = rot_y
	parent.add_child(b)
	_static(b, Vector3(6.4, 2.7, 5.2), Vector3(0, 1.35, 0), Character.mat(Color(0.78, 0.64, 0.42), 0.95))
	# Techo de guano (cono aplastado) y portal con horcones
	Character.cylinder(b, 0.4, 4.6, 2.2, Vector3(0, 3.8, 0), Character.mat(Color(0.72, 0.56, 0.30), 0.98), Vector3.ZERO, Vector3(1, 1, 0.82))
	for x in [-2.6, 0.0, 2.6]:
		Character.cylinder(b, 0.09, 0.11, 2.5, Vector3(x, 1.25, -3.4), Character.mat(Color(0.45, 0.32, 0.18), 0.95))
	Character.box(b, Vector3(6.6, 0.16, 1.6), Vector3(0, 2.62, -3.3), Character.mat(Color(0.66, 0.50, 0.27), 0.98))
	Character.box(b, Vector3(1.0, 2.0, 0.12), Vector3(0, 1.0, -2.64), Character.mat(Color(0.30, 0.18, 0.09), 0.9))

static func _shop(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var shop := Node3D.new()
	shop.position = pos
	shop.rotation.y = rot_y
	parent.add_child(shop)
	_static(shop, Vector3(1.4, 2.4, 1.0), Vector3(0, 1.2, 0), Character.mat(Color(0.95, 0.25, 0.55), 0.4, 0.2, 0.15))
	Character.box(shop, Vector3(1.0, 1.5, 0.06), Vector3(-0.08, 1.4, -0.53), Character.mat(Color(0.10, 0.30, 0.45), 0.15, 0.5, 0.3))
	Character.box(shop, Vector3(1.45, 0.42, 1.02), Vector3(0, 2.62, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.4, 0, 0.5))
	var label := Label3D.new()
	label.text = "TIENDA"
	label.font_size = 128
	label.pixel_size = 0.004
	label.modulate = Color(0.1, 0.1, 0.2)
	label.position = Vector3(0, 2.62, -0.54)
	label.rotation.y = PI
	shop.add_child(label)

static func _drop(parent: Node3D, pos: Vector3) -> void:
	var drop := Node3D.new()
	drop.position = pos
	parent.add_child(drop)
	Character.box(drop, Vector3(1.9, 1.6, 1.9), Vector3.ZERO, Character.mat(Color(0.85, 0.60, 0.15), 0.6))
	Character.box(drop, Vector3(1.95, 0.22, 1.95), Vector3(0, 0.85, 0), Character.mat(Color(0.95, 0.30, 0.35), 0.6))
	Character.sphere(drop, 2.7, Vector3(0, 2.8, 0), Character.mat(Color(0.95, 0.30, 0.35), 0.8), Vector3(1, 0.45, 1))
	for a in range(4):
		var ang := TAU * a / 4.0 + 0.4
		Character.cylinder(drop, 0.015, 0.015, 2.7, Vector3(cos(ang) * 1.15, 1.45, sin(ang) * 1.15),
			Character.mat(Color.WHITE, 0.9), Vector3(sin(ang) * 0.45, 0, -cos(ang) * 0.45))
	var smoke := Character.cylinder(drop, 0.22, 0.55, 7.0, Vector3(0, -4.5, 0),
		Character.mat(Color(0.95, 0.35, 0.15, 0.45), 0.9))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _zone(parent: Node3D, radius: float) -> void:
	var zone := MeshInstance3D.new()
	var zm := CylinderMesh.new()
	zm.top_radius = radius
	zm.bottom_radius = radius
	zm.height = 48.0
	zm.radial_segments = 64
	zone.mesh = zm
	zone.position = Vector3(0, 22, 0)
	var zmat := StandardMaterial3D.new()
	zmat.albedo_color = Color(0.3, 0.7, 1.0, 0.10)
	zmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	zmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zone.material_override = zmat
	parent.add_child(zone)

static func _cover(parent: Node3D, rng: RandomNumberGenerator) -> void:
	for i in range(16):
		var pos := Vector3(rng.randf_range(-48, 48), 0, rng.randf_range(-72, 72))
		if absf(pos.x) < 5.0:
			pos.x += 9.0 * signf(pos.x + 0.1)
		if i % 3 == 0:
			Character.cylinder(parent, 0.45, 0.45, 1.2, pos + Vector3(0, 0.6, 0), Character.mat(Color(0.10, 0.55, 0.70), 0.45, 0.5))
			Character.torus(parent, 0.43, 0.48, pos + Vector3(0, 1.0, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.4, 0.6), Vector3(deg_to_rad(90), 0, 0))
		else:
			_static(parent, Vector3(1.5, 1.5, 1.5), pos + Vector3(0, 0.75, 0), Character.mat(Color(0.62, 0.45, 0.28), 0.9), rng.randf())

static func build(parent: Node3D, map_id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id)
	match map_id:
		"sierra": _build_sierra(parent, rng)
		"vinales": _build_vinales(parent, rng)
		"varadero": _build_varadero(parent, rng)
		"juragua": _build_juragua(parent, rng)
	_cover(parent, rng)
	# La zona segura real la construye game.gd (_build_zona).
	return INFO[map_id]

static func _ground(parent: Node3D, color: Color) -> void:
	_static(parent, Vector3(130, 1, 180), Vector3(0, -0.5, 0), Character.mat(color, 0.97))


static func _colision(parent: Node3D, size: Vector3, pos: Vector3, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

static func _tienda_campana(parent: Node3D, pos: Vector3, rot_y: float, color: Color) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = rot_y
	parent.add_child(t)
	_colision(t, Vector3(3.1, 1.65, 3.9), Vector3(0, 0.82, 0))
	Character.box(t, Vector3(3.5, 0.08, 4.3), Vector3(0, 0.04, 0), Character.mat(color.darkened(0.35), 0.97))
	for lado in [-1.0, 1.0]:
		Character.box(t, Vector3(2.15, 0.13, 4.05), Vector3(lado * 0.84, 1.08, 0),
			Character.mat(color.lightened(0.05 if lado > 0.0 else -0.04), 0.94), Vector3(0, 0, deg_to_rad(-39.0 * lado)))
		Character.box(t, Vector3(2.35, 2.35, 0.10), Vector3(0, 0.72, lado * 1.98),
			Character.mat(color.darkened(0.16), 0.96), Vector3(0, 0, deg_to_rad(45.0)))
		for esquina in [-1.0, 1.0]:
			Character.cylinder(t, 0.025, 0.025, 1.55, Vector3(esquina * 1.85, 0.48, lado * 2.18),
				Character.mat(Color(0.88, 0.80, 0.62), 0.9), Vector3(deg_to_rad(38.0 * lado), 0, deg_to_rad(-34.0 * esquina)))
			Character.cylinder(t, 0.045, 0.06, 0.42, Vector3(esquina * 2.25, 0.16, lado * 2.48),
				Character.mat(Color(0.42, 0.29, 0.16), 0.95), Vector3(deg_to_rad(18.0 * lado), 0, deg_to_rad(-14.0 * esquina)))
	Character.cylinder(t, 0.055, 0.055, 4.45, Vector3(0, 1.92, 0), Character.mat(Color(0.45, 0.32, 0.18), 0.92), Vector3(deg_to_rad(90), 0, 0))
	Character.box(t, Vector3(1.05, 1.42, 0.08), Vector3(0, 0.72, -2.06), Character.mat(Color(0.08, 0.11, 0.07), 0.98))
	Character.box(t, Vector3(0.72, 1.28, 0.07), Vector3(0.48, 0.70, -2.11), Character.mat(color.lightened(0.18), 0.94), Vector3(0, deg_to_rad(-18), 0))
	Character.sphere(t, 0.34, Vector3(-1.25, 0.30, -2.25), Character.mat(Color(0.72, 0.24, 0.14), 0.9), Vector3(1, 0.82, 1.25))
	Character.box(t, Vector3(0.62, 0.72, 0.42), Vector3(1.28, 0.38, -2.22), Character.mat(Color(0.16, 0.42, 0.48), 0.9), Vector3(0, deg_to_rad(14), 0))
	Character.cylinder(t, 0.16, 0.20, 0.34, Vector3(0.92, 0.20, -2.55), Character.mat(Color(1.0, 0.72, 0.22), 0.55, 0.15, 0.75))

static func _hamaca(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = rot_y
	parent.add_child(h)
	for lado in [-1.0, 1.0]:
		Character.cylinder(h, 0.13, 0.19, 2.55, Vector3(lado * 2.35, 1.27, 0), Character.mat(Color(0.42, 0.29, 0.16), 0.95), Vector3(0, 0, deg_to_rad(-7.0 * lado)))
		var copa_h := MeshInstance3D.new()
		copa_h.mesh = _copa_mesh()
		copa_h.position = Vector3(lado * 2.55, 3.05, 0)
		copa_h.scale = Vector3(2.25, 1.70, 1.95)
		copa_h.rotation = Vector3(0.12 * lado, lado * 1.9, -0.10 * lado)
		copa_h.material_override = _hojas_mat(0.4, Color(0.15, 0.80, 0.30))
		h.add_child(copa_h)
		for cuerda in [-0.42, 0.0, 0.42]:
			Character.cylinder(h, 0.018, 0.018, 1.05, Vector3(lado * 1.92, 1.34, cuerda * 0.55),
				Character.mat(Color(0.90, 0.82, 0.64), 0.9), Vector3(deg_to_rad(cuerda * 28.0), 0, deg_to_rad(72.0 * lado)))
	var colores := [Color(0.88, 0.20, 0.18), Color(0.98, 0.78, 0.22), Color(0.08, 0.55, 0.58), Color(0.96, 0.92, 0.82), Color(0.88, 0.20, 0.18)]
	for i in range(5):
		var x := -1.28 + i * 0.64
		var y := 1.02 + absf(float(i) - 2.0) * 0.13
		Character.box(h, Vector3(0.68, 0.07, 1.18), Vector3(x, y, 0), Character.mat(colores[i], 0.94),
			Vector3(0, 0, deg_to_rad((float(i) - 2.0) * -9.0)))
	Character.capsule(h, 0.20, 0.85, Vector3(-0.95, 1.28, 0), Character.mat(Color(0.96, 0.92, 0.82), 0.95), Vector3(0, 0, deg_to_rad(90)))

static func _mula_carga(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var m := Node3D.new()
	m.position = pos
	m.rotation.y = rot_y
	parent.add_child(m)
	_colision(m, Vector3(2.25, 1.55, 1.05), Vector3(0, 0.95, 0))
	var pelaje := Character.mat(Color(0.48, 0.34, 0.24), 0.96)
	var oscuro := Character.mat(Color(0.25, 0.17, 0.12), 0.97)
	Character.capsule(m, 0.52, 2.05, Vector3(0, 1.22, 0), pelaje, Vector3(0, 0, deg_to_rad(90)), Vector3(1, 1, 0.92))
	Character.cylinder(m, 0.27, 0.38, 1.05, Vector3(1.12, 1.62, 0), pelaje, Vector3(0, 0, deg_to_rad(-42)))
	Character.capsule(m, 0.30, 1.05, Vector3(1.62, 1.94, 0), pelaje, Vector3(0, 0, deg_to_rad(78)), Vector3(1, 1, 0.82))
	Character.sphere(m, 0.27, Vector3(1.98, 1.82, 0), Character.mat(Color(0.72, 0.58, 0.46), 0.96), Vector3(1.15, 0.78, 0.82))
	for lado in [-1.0, 1.0]:
		Character.cylinder(m, 0.035, 0.11, 0.62, Vector3(1.42, 2.42, lado * 0.20), pelaje, Vector3(deg_to_rad(18.0 * lado), 0, deg_to_rad(-12)))
		Character.sphere(m, 0.065, Vector3(1.78, 2.03, lado * 0.25), oscuro)
		for x in [-0.72, 0.72]:
			Character.cylinder(m, 0.105, 0.13, 1.08, Vector3(x, 0.55, lado * 0.31), pelaje)
			Character.box(m, Vector3(0.30, 0.14, 0.22), Vector3(x + 0.05, 0.07, lado * 0.31), oscuro)
		Character.box(m, Vector3(0.78, 0.82, 0.34), Vector3(-0.12, 1.34, lado * 0.62), Character.mat(Color(0.66, 0.50, 0.30), 0.96), Vector3(deg_to_rad(4.0 * lado), 0, 0))
		Character.sphere(m, 0.34, Vector3(0.42, 1.72, lado * 0.48), Character.mat(Color(0.82, 0.68, 0.44), 0.97), Vector3(1.05, 0.78, 0.72))
	Character.box(m, Vector3(0.92, 0.18, 0.92), Vector3(-0.05, 1.78, 0), Character.mat(Color(0.62, 0.16, 0.14), 0.94))
	Character.box(m, Vector3(0.72, 0.16, 0.72), Vector3(-0.05, 1.93, 0), Character.mat(Color(0.38, 0.24, 0.14), 0.92))
	Character.cylinder(m, 0.035, 0.075, 1.05, Vector3(-1.18, 1.12, 0), oscuro, Vector3(0, 0, deg_to_rad(18)))
	Character.torus(m, 0.27, 0.315, Vector3(1.88, 1.86, 0), Character.mat(Color(0.72, 0.16, 0.13), 0.85), Vector3(0, deg_to_rad(90), 0))

static func _secadero_cafe(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var d := Node3D.new()
	d.position = pos
	d.rotation.y = rot_y
	parent.add_child(d)
	_static(d, Vector3(6.4, 0.28, 4.2), Vector3(0, 0.42, 0), _pbr("pared", Color(0.78, 0.60, 0.40), Vector3(4, 1, 3)))
	for x in [-2.9, 0.0, 2.9]:
		for z in [-1.85, 1.85]:
			Character.cylinder(d, 0.09, 0.11, 0.62, Vector3(x, 0.20, z), Character.mat(Color(0.42, 0.29, 0.16), 0.95))
	Character.box(d, Vector3(6.05, 0.10, 3.85), Vector3(0, 0.61, 0), Character.mat(Color(0.48, 0.16, 0.10), 0.97))
	var granos: Array = []
	var granos_col: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	for i in range(150):
		granos.append(_tf(Vector3(rng.randf_range(-2.85, 2.85), 0.70, rng.randf_range(-1.75, 1.75)),
			Vector3(0.16, 0.07, 0.11), Vector3(0, rng.randf() * TAU, 0)))
		granos_col.append(Color(0.72, 0.12, 0.10) if i % 3 == 0 else Color(0.42, 0.20, 0.10))
	var grano_mesh := SphereMesh.new()
	grano_mesh.radius = 0.5
	grano_mesh.height = 1.0
	grano_mesh.radial_segments = 7
	grano_mesh.rings = 4
	_multimesh(d, granos, grano_mesh, Character.mat(Color.WHITE, 0.95), granos_col)
	for i in range(5):
		Character.sphere(d, 0.48, Vector3(-3.85 + (i % 2) * 0.75, 0.38 + int(i / 2) * 0.55, -1.15 + (i % 3) * 0.72),
			Character.mat(Color(0.78, 0.64, 0.42), 0.97), Vector3(1, 0.78, 1))
	var letrero := Label3D.new()
	letrero.text = "CAFÉ DE LA SIERRA"
	letrero.font_size = 96
	letrero.pixel_size = 0.0038
	letrero.modulate = Color(0.98, 0.90, 0.68)
	letrero.outline_size = 12
	letrero.outline_modulate = Color(0.18, 0.10, 0.04, 0.92)
	letrero.position = Vector3(0, 1.35, -2.18)
	letrero.rotation.y = PI
	d.add_child(letrero)

static func _trinchera_sierra(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = rot_y
	parent.add_child(t)
	_colision(t, Vector3(6.8, 1.05, 1.0), Vector3(0, 0.52, 0))
	var sacos: Array = []
	var sacos_col: Array = []
	for fila in range(3):
		for i in range(11):
			sacos.append(_tf(Vector3(-3.05 + i * 0.61 + (0.28 if fila % 2 == 1 else 0.0), 0.24 + fila * 0.34, sin(float(i) * 0.55) * 0.16),
				Vector3(0.68, 0.36, 0.52), Vector3(0, sin(float(i + fila)) * 0.12, 0)))
			sacos_col.append(Color(0.48, 0.44, 0.28).lightened(0.05 * float((i + fila) % 3)))
	var saco_mesh := SphereMesh.new()
	saco_mesh.radius = 0.5
	saco_mesh.height = 1.0
	saco_mesh.radial_segments = 9
	saco_mesh.rings = 5
	_multimesh(t, sacos, saco_mesh, Character.mat(Color.WHITE, 0.97), sacos_col)
	for x in [-4.15, 4.15]:
		_static(t, Vector3(1.05, 1.05, 1.05), Vector3(x, 0.52, 0.45), _pbr("pared", Color(0.62, 0.46, 0.28), Vector3(1, 1, 1)), 0.18)
		Character.box(t, Vector3(1.12, 0.14, 0.22), Vector3(x, 1.02, 0.45), Character.mat(Color(0.24, 0.34, 0.18), 0.9), Vector3(0, 0.18, 0))
	for x in [-2.4, 0.0, 2.4]:
		Character.cylinder(t, 0.07, 0.09, 1.55, Vector3(x, 0.78, 3.4), Character.mat(Color(0.42, 0.29, 0.16), 0.95))
		Character.cylinder(t, 0.62, 0.62, 0.12, Vector3(x, 1.62, 3.4), Character.mat(Color(0.96, 0.94, 0.88), 0.9), Vector3(deg_to_rad(90), 0, 0))
		Character.cylinder(t, 0.42, 0.42, 0.14, Vector3(x, 1.62, 3.32), Character.mat(Color(0.82, 0.14, 0.14), 0.9), Vector3(deg_to_rad(90), 0, 0))
		Character.cylinder(t, 0.20, 0.20, 0.16, Vector3(x, 1.62, 3.30), Character.mat(Color(0.98, 0.82, 0.20), 0.9), Vector3(deg_to_rad(90), 0, 0))

static func _puesto_mando(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = rot_y
	parent.add_child(p)
	_static(p, Vector3(3.4, 0.18, 1.45), Vector3(0, 0.92, 0), _pbr("pared", Color(0.70, 0.52, 0.34), Vector3(3, 1, 1)))
	for x in [-1.5, 1.5]:
		for z in [-0.58, 0.58]:
			Character.cylinder(p, 0.07, 0.09, 0.92, Vector3(x, 0.46, z), Character.mat(Color(0.42, 0.29, 0.16), 0.95))
	Character.box(p, Vector3(1.55, 0.045, 1.05), Vector3(-0.62, 1.04, 0), Character.mat(Color(0.88, 0.84, 0.66), 0.96), Vector3(0, deg_to_rad(-7), 0))
	for i in range(4):
		Character.box(p, Vector3(1.28 - i * 0.16, 0.025, 0.09), Vector3(-0.62, 1.075, -0.34 + i * 0.22),
			Character.mat(Color(0.16, 0.48, 0.24) if i % 2 == 0 else Color(0.10, 0.52, 0.66), 0.9), Vector3(0, deg_to_rad(-7 + i * 5), 0))
	Character.box(p, Vector3(0.92, 0.58, 0.62), Vector3(1.08, 1.31, -0.12), Character.mat(Color(0.20, 0.32, 0.20), 0.72, 0.25))
	for i in range(3):
		Character.cylinder(p, 0.09, 0.09, 0.07, Vector3(0.82 + i * 0.27, 1.38, -0.46), Character.mat(Color(0.92, 0.78, 0.36), 0.55, 0.35), Vector3(deg_to_rad(90), 0, 0))
	Character.box(p, Vector3(0.58, 0.20, 0.06), Vector3(1.08, 1.58, -0.46), Character.mat(Color(0.35, 0.95, 0.55), 0.45, 0.1, 0.65))
	Character.cylinder(p, 0.025, 0.045, 5.8, Vector3(1.72, 3.15, 0.48), Character.mat(Color(0.72, 0.74, 0.72), 0.45, 0.65))
	for i in range(3):
		Character.cylinder(p, 0.022, 0.022, 1.45 - i * 0.28, Vector3(1.72, 5.15 + i * 0.48, 0.48), Character.mat(Color(0.72, 0.74, 0.72), 0.45, 0.65), Vector3(0, 0, deg_to_rad(90)))
	Character.sphere(p, 0.10, Vector3(1.72, 6.12, 0.48), Character.mat(Color(1.0, 0.20, 0.14), 0.5, 0, 0.9))
	for x in [-0.85, 0.25]:
		Character.box(p, Vector3(0.62, 0.10, 0.55), Vector3(x, 0.52, 1.12), Character.mat(Color(0.52, 0.38, 0.22), 0.94))
		Character.box(p, Vector3(0.62, 0.72, 0.10), Vector3(x, 0.92, 1.38), Character.mat(Color(0.52, 0.38, 0.22), 0.94))
	_static(p, Vector3(0.95, 0.95, 0.95), Vector3(-2.15, 0.48, 0.72), _pbr("pared", Color(0.58, 0.44, 0.27), Vector3(1, 1, 1)), 0.22)
	Character.cylinder(p, 0.34, 0.38, 0.82, Vector3(2.25, 0.41, 0.82), Character.mat(Color(0.16, 0.42, 0.24), 0.62, 0.35))

static func _build_sierra(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Suelo de hierba con grano PBR (antes verde plano)
	_static(parent, Vector3(130, 1, 180), Vector3(0, -0.5, 0), _pbr("hierba", Color(0.85, 1.02, 0.80), Vector3(40, 56, 40)))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 10
	esfera.rings = 6
	# Manchas de hierba clara/oscura para romper el plano
	var manchas: Array = []
	var manchas_col: Array = []
	for i in range(140):
		var mp := Vector3(rng.randf_range(-56, 56), 0.03, rng.randf_range(-82, 82))
		if absf(mp.x - 4.0) < 5.0:
			continue
		var esc := rng.randf_range(2.5, 6.5)
		manchas.append(_tf(mp, Vector3(esc, 0.06, esc * rng.randf_range(0.6, 1.0)), Vector3(0, rng.randf() * TAU, 0)))
		manchas_col.append(Color(0.15, 0.29, 0.11) if i % 2 == 0 else Color(0.24, 0.37, 0.15))
	_multimesh(parent, manchas, esfera, Character.mat(Color.WHITE, 0.97), manchas_col)
	# Rio central animado con shader: corriente, espuma en orillas y brillo
	var rio := MeshInstance3D.new()
	var rio_mesh := PlaneMesh.new()
	rio_mesh.size = Vector2(7, 190)
	rio_mesh.subdivide_width = 14
	rio_mesh.subdivide_depth = 64
	rio.mesh = rio_mesh
	rio.position = Vector3(4, 0.02, 0)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
varying float crest;
void vertex() {
	float w = sin(VERTEX.z * 0.55 - TIME * 2.4 + VERTEX.x * 0.8) * 0.045;
	VERTEX.y += w;
	crest = w / 0.045;
}
void fragment() {
	vec3 col = mix(vec3(0.02, 0.34, 0.48), vec3(0.08, 0.68, 0.72), UV.x);
	float flow = sin(UV.y * 260.0 - TIME * 3.2 + sin(UV.x * 22.0) * 1.6) * 0.5 + 0.5;
	float edge = smoothstep(0.16, 0.0, UV.x) + smoothstep(0.84, 1.0, UV.x);
	float foam = smoothstep(0.78, 0.99, flow) * (0.18 + edge * 0.65);
	float caps = smoothstep(0.75, 1.0, crest) * 0.16;
	col = mix(col, vec3(1.0), clamp(foam + caps, 0.0, 0.7));
	ALBEDO = col;
	ROUGHNESS = 0.22;
	METALLIC = 0.05;
	SPECULAR = 0.45;
}
"""
	var rio_mat := ShaderMaterial.new()
	rio_mat.shader = sh
	rio.material_override = rio_mat
	parent.add_child(rio)
	# Orillas de tierra y rocas de rio (MultiMesh con colores)
	for lado in [-1.0, 1.0]:
		Character.box(parent, Vector3(1.7, 0.07, 180), Vector3(4 + lado * 4.1, 0.035, 0),
			_pbr("asfalto", Color(1.25, 1.02, 0.68), Vector3(1, 70, 1)))
	var rocas: Array = []
	var rocas_col: Array = []
	for i in range(150):
		var rz := rng.randf_range(-86, 86)
		var rx := 4.0 + (rng.randf_range(3.4, 5.0) * (1.0 if i % 2 == 0 else -1.0))
		if absf(rz - 8.0) < 3.0:
			continue
		var rs := rng.randf_range(0.5, 1.5)
		rocas.append(_tf(Vector3(rx, rs * 0.22, rz), Vector3(rs, rs * 0.62, rs * rng.randf_range(0.7, 1.1)), Vector3(0, rng.randf() * TAU, 0)))
		rocas_col.append(Color(0.52, 0.54, 0.50).lightened(rng.randf_range(-0.12, 0.16)))
	_multimesh(parent, rocas, esfera, _pbr("pared", Color(0.95, 0.95, 0.92), Vector3(1, 1, 1)), rocas_col)
	# Sendero de tierra PBR cruzando el mapa y bajando al puente
	Character.box(parent, Vector3(120, 0.06, 4.4), Vector3(0, 0.03, 8), _pbr("asfalto", Color(1.35, 1.05, 0.70), Vector3(46, 2, 2)))
	Character.box(parent, Vector3(3.6, 0.06, 76), Vector3(-12, 0.03, 42), _pbr("asfalto", Color(1.28, 1.0, 0.68), Vector3(2, 30, 2)))
	# Puente de madera: tablones, barandas y pilotes (con colision de paso)
	_static(parent, Vector3(13, 0.30, 3.6), Vector3(4, 0.52, 8), _pbr("pared", Color(0.72, 0.54, 0.36), Vector3(5, 1, 2)))
	var tablones: Array = []
	var tablones_col: Array = []
	for i in range(22):
		tablones.append(_tf(Vector3(-1.9 + i * 0.56, 0.72, 8), Vector3(0.48, 0.10, 3.7)))
		tablones_col.append(Color(0.58, 0.42, 0.26).lightened(rng.randf_range(-0.08, 0.12)))
	_multimesh(parent, tablones, caja, _pbr("pared", Color(1.0, 0.95, 0.9), Vector3(1, 1, 1)), tablones_col)
	var postes: Array = []
	for i in range(9):
		for lado in [-1.72, 1.72]:
			postes.append(_tf(Vector3(-1.6 + i * 1.4, 1.22, 8 + lado), Vector3(0.11, 1.05, 0.11)))
	_multimesh(parent, postes, caja, Character.mat(Color(0.42, 0.29, 0.16), 0.92))
	for lado in [-1.72, 1.72]:
		Character.box(parent, Vector3(12.4, 0.11, 0.13), Vector3(4, 1.78, 8 + lado), Character.mat(Color(0.50, 0.35, 0.20), 0.92))
		Character.box(parent, Vector3(12.4, 0.08, 0.09), Vector3(4, 1.28, 8 + lado), Character.mat(Color(0.46, 0.32, 0.18), 0.92))
	for px in [-1.0, 4.0, 9.0]:
		for lado in [-1.5, 1.5]:
			Character.cylinder(parent, 0.17, 0.20, 1.15, Vector3(px, 0.05, 8 + lado), Character.mat(Color(0.40, 0.28, 0.16), 0.95))
	# Montanas irregulares con textura y pinos de ladera (v37, antes conos
	# menta con caperuza blanca) + cordillera de fondo azulada para dar
	# profundidad y lomas cercanas anchas.
	var pinos_ladera: Array = []
	var pinos_ladera_col: Array = []
	for i in range(12):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(42, 58), 0, -80 + i * 14.5)
		pinos_ladera.append_array(_montana(parent, pos, rng.randf_range(15, 26),
			rng.randf_range(12, 17), rng, Color(1.0, 1.0, 1.0)))
	for i in range(11):
		var side := -1.0 if i % 2 == 0 else 1.0
		_montana(parent, Vector3(side * rng.randf_range(80, 98), 0, -100 + i * 20.0),
			rng.randf_range(30, 46), rng.randf_range(24, 34), rng, Color(0.80, 0.98, 1.05))
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		_montana(parent, Vector3(-75 + i * 30.0, 0, side * rng.randf_range(104, 122)),
			rng.randf_range(28, 42), rng.randf_range(24, 32), rng, Color(0.80, 0.98, 1.05))
	for pos in [Vector3(-34, 0, -70), Vector3(34, 0, -64), Vector3(-36, 0, 68), Vector3(36, 0, 72)]:
		pinos_ladera.append_array(_montana(parent, pos, rng.randf_range(7.5, 9.5), 15.0, rng, Color(1.08, 1.05, 0.95)))
	for i in range(pinos_ladera.size()):
		pinos_ladera_col.append(Color(0.04, 0.26, 0.12).lightened(rng.randf_range(-0.02, 0.08)))
	_multimesh(parent, pinos_ladera, _pino_mesh(), _hojas_mat(0.55), pinos_ladera_col)
	print("SIERRA montanas v37 pinos_ladera=", pinos_ladera.size())
	# Cascada desde la loma al rio, con poza de espuma
	var cascada := MeshInstance3D.new()
	var casc_mesh := PlaneMesh.new()
	casc_mesh.size = Vector2(3.2, 13)
	casc_mesh.subdivide_depth = 20
	cascada.mesh = casc_mesh
	cascada.position = Vector3(-2.5, 4.6, -52)
	cascada.rotation = Vector3(deg_to_rad(-58), deg_to_rad(90), 0)
	var csh := Shader.new()
	csh.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
void fragment() {
	float streak = sin(UV.x * 46.0 + sin(UV.y * 30.0 - TIME * 7.0) * 1.4) * 0.5 + 0.5;
	float flow = sin(UV.y * 52.0 - TIME * 8.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.55, 0.85, 0.95), vec3(1.0), streak * 0.55 + flow * 0.30);
	ALBEDO = col;
	ALPHA = 0.72;
	ROUGHNESS = 0.25;
	EMISSION = col * 0.12;
}
"""
	var casc_mat := ShaderMaterial.new()
	casc_mat.shader = csh
	cascada.material_override = casc_mat
	cascada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cascada)
	Character.cylinder(parent, 4.4, 5.2, 0.16, Vector3(2.5, 0.10, -52), Character.mat(Color(0.92, 0.98, 0.98, 0.80), 0.5))
	_montana(parent, Vector3(-10.5, 0, -52), 10.5, 8.0, rng, Color(1.05, 1.02, 0.95))
	# Selva en MultiMesh: troncos, copas de colores y pinos de la sierra
	var troncos: Array = []
	var copas: Array = []
	var copas_col: Array = []
	var pinos: Array = []
	var pinos_col: Array = []
	var puestos := 0
	var intentos := 0
	while puestos < 110 and intentos < 420:
		intentos += 1
		var pos := Vector3(rng.randf_range(-54, 54), 0, rng.randf_range(-80, 80))
		if absf(pos.x - 4.0) < 6.5 or absf(pos.z - 8.0) < 4.2 or absf(pos.x + 12.0) < 3.4 or (pos.x > -29.0 and pos.x < -3.0 and pos.z > 3.0 and pos.z < 35.0):
			continue
		puestos += 1
		var esc := rng.randf_range(0.9, 1.7)
		troncos.append(_tf(pos + Vector3(0, 1.35 * esc, 0), Vector3(0.34 * esc, 2.7 * esc, 0.34 * esc), Vector3(deg_to_rad(rng.randf_range(-3, 3)), 0, deg_to_rad(rng.randf_range(-3, 3)))))
		if puestos % 3 == 0:
			pinos.append(_tf(pos + Vector3(0, 4.1 * esc, 0), Vector3(2.5 * esc, 4.6 * esc, 2.5 * esc)))
			pinos.append(_tf(pos + Vector3(0, 5.6 * esc, 0), Vector3(1.7 * esc, 3.2 * esc, 1.7 * esc)))
			pinos_col.append(Color(0.04, 0.28, 0.13))
			pinos_col.append(Color(0.06, 0.34, 0.16))
		else:
			for c in range(3):
				var ang := rng.randf() * TAU
				var cs := rng.randf_range(1.9, 2.9) * esc
				copas.append(_tf(pos + Vector3(cos(ang) * 0.65 * esc, (3.15 + c * 0.55) * esc, sin(ang) * 0.65 * esc),
					Vector3(cs * rng.randf_range(0.88, 1.22), cs * rng.randf_range(0.70, 0.90), cs * rng.randf_range(0.88, 1.22)),
					Vector3(rng.randf_range(-0.20, 0.20), rng.randf() * TAU, rng.randf_range(-0.20, 0.20))))
				copas_col.append(Color(0.05, 0.33, 0.12).lightened(rng.randf_range(-0.02, 0.09)))
	var tronco_mesh := CylinderMesh.new()
	tronco_mesh.top_radius = 0.5
	tronco_mesh.bottom_radius = 0.62
	tronco_mesh.height = 1.0
	tronco_mesh.radial_segments = 7
	_multimesh(parent, troncos, tronco_mesh, _pbr("pared", Color(0.62, 0.48, 0.34), Vector3(1, 2, 1)))
	_multimesh(parent, copas, _copa_mesh(), _hojas_mat(), copas_col)
	_multimesh(parent, pinos, _pino_mesh(), _hojas_mat(0.55), pinos_col)
	print("SIERRA arboles=", puestos, " copas=", copas.size(), " pinos=", pinos.size(), " rocas=", rocas.size())
	# Cafetales en hileras cerca de las cabanas
	var cafe: Array = []
	var cafe_col: Array = []
	for base in [Vector3(-27, 0, -14), Vector3(27, 0, 34)]:
		Character.box(parent, Vector3(15, 0.07, 13), base + Vector3(0, 0.035, 0), _pbr("asfalto", Color(0.95, 0.72, 0.48), Vector3(6, 5, 6)))
		for fila in range(5):
			for col_i in range(7):
				var cp: Vector3 = base + Vector3(-6 + col_i * 2.0, 0.55, -4.8 + fila * 2.4)
				cafe.append(_tf(cp, Vector3(1.25, 1.05, 1.25), Vector3(0, rng.randf() * TAU, 0)))
				cafe_col.append(Color(0.06, 0.36, 0.13).lightened(rng.randf_range(0.0, 0.08)))
	_multimesh(parent, cafe, _copa_mesh(), _hojas_mat(0.9), cafe_col)
	# Cabanas del campamento con cerca, barriles y fogata
	_house(parent, Vector3(-18, 0, -24), deg_to_rad(18), Color(0.62, 0.46, 0.30), Color(0.35, 0.22, 0.12))
	_house(parent, Vector3(20, 0, -40), deg_to_rad(-24), Color(0.55, 0.42, 0.28), Color(0.30, 0.20, 0.11))
	_house(parent, Vector3(-24, 0, 34), deg_to_rad(8), Color(0.66, 0.50, 0.34), Color(0.38, 0.25, 0.13))
	_house(parent, Vector3(24, 0, 44), deg_to_rad(160), Color(0.58, 0.44, 0.30), Color(0.33, 0.21, 0.12))
	var cerca: Array = []
	for i in range(26):
		cerca.append(_tf(Vector3(-30 + i * 1.05, 0.5, 27.5), Vector3(0.10, 1.0, 0.10), Vector3(0, 0, deg_to_rad(rng.randf_range(-4, 4)))))
		cerca.append(_tf(Vector3(14 + i * 1.05, 0.5, -31.5), Vector3(0.10, 1.0, 0.10), Vector3(0, 0, deg_to_rad(rng.randf_range(-4, 4)))))
	_multimesh(parent, cerca, caja, Character.mat(Color(0.48, 0.35, 0.20), 0.94))
	for pos in [Vector3(-14, 0, -19), Vector3(16.5, 0, 39), Vector3(-20, 0, 40)]:
		Character.cylinder(parent, 0.42, 0.42, 1.05, pos + Vector3(0, 0.52, 0), Character.mat(Color(0.12, 0.45, 0.62), 0.5, 0.45))
		Character.torus(parent, 0.40, 0.45, pos + Vector3(0, 0.82, 0), Character.mat(Color(0.85, 0.85, 0.82), 0.5, 0.5), Vector3(deg_to_rad(90), 0, 0))
	var fogata := Vector3(-15, 0, 20)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		Character.sphere(parent, 0.30, fogata + Vector3(cos(ang) * 0.85, 0.16, sin(ang) * 0.85), Character.mat(Color(0.48, 0.48, 0.46), 0.95), Vector3(1, 0.7, 1))
		Character.cylinder(parent, 0.07, 0.09, 1.15, fogata + Vector3(cos(ang + 0.4) * 0.32, 0.20, sin(ang + 0.4) * 0.32),
			Character.mat(Color(0.36, 0.23, 0.12), 0.95), Vector3(deg_to_rad(72), -ang, 0))
	Character.cylinder(parent, 0.06, 0.46, 1.15, fogata + Vector3(0, 0.72, 0), Character.mat(Color(1.0, 0.48, 0.10), 0.6, 0, 0.95))
	Character.cylinder(parent, 0.03, 0.26, 0.85, fogata + Vector3(0.14, 0.82, 0.08), Character.mat(Color(1.0, 0.78, 0.22), 0.6, 0, 1.0))
	# Torres de vigia con baranda, escalera y bandera cubana
	for pos in [Vector3(-14, 0, -58), Vector3(16, 0, 24)]:
		for dx in [-1.6, 1.6]:
			for dz in [-1.6, 1.6]:
				Character.cylinder(parent, 0.14, 0.17, 4.6, pos + Vector3(dx, 2.3, dz), Character.mat(Color(0.43, 0.30, 0.17), 0.95))
		_static(parent, Vector3(4.5, 0.3, 4.5), pos + Vector3(0, 4.6, 0), _pbr("pared", Color(0.74, 0.56, 0.38), Vector3(2, 1, 2)))
		for lado in [-2.15, 2.15]:
			Character.box(parent, Vector3(4.5, 0.09, 0.10), pos + Vector3(0, 5.55, lado), Character.mat(Color(0.48, 0.34, 0.19), 0.92))
			Character.box(parent, Vector3(0.10, 0.09, 4.5), pos + Vector3(lado, 5.55, 0), Character.mat(Color(0.48, 0.34, 0.19), 0.92))
		Character.cylinder(parent, 0.3, 3.5, 1.7, pos + Vector3(0, 6.65, 0), Character.mat(Color(0.68, 0.52, 0.28), 0.98))
		for r in range(7):
			Character.box(parent, Vector3(0.85, 0.08, 0.10), pos + Vector3(0, 0.65 + r * 0.58, 2.35), Character.mat(Color(0.50, 0.36, 0.20), 0.92))
		Character.cylinder(parent, 0.035, 0.045, 3.1, pos + Vector3(1.85, 6.9, -1.85), Character.mat(Color(0.85, 0.85, 0.82), 0.5, 0.6))
		for f in range(3):
			Character.box(parent, Vector3(1.55, 0.30, 0.04), pos + Vector3(1.05, 8.15 - f * 0.31, -1.85),
				Character.mat(Color(0.05, 0.35, 0.75) if f % 2 == 0 else Color(0.97, 0.97, 0.95), 0.85))
		Character.box(parent, Vector3(0.52, 0.92, 0.05), pos + Vector3(1.58, 7.84, -1.85), Character.mat(Color(0.85, 0.12, 0.16), 0.85))
	# Letrero de entrada al campamento
	for lado in [-3.4, 3.4]:
		Character.cylinder(parent, 0.13, 0.16, 4.4, Vector3(-12 + lado, 2.2, 52), Character.mat(Color(0.42, 0.29, 0.16), 0.95))
	Character.box(parent, Vector3(8.2, 1.35, 0.22), Vector3(-12, 4.35, 52), _pbr("pared", Color(0.58, 0.42, 0.28), Vector3(4, 1, 1)))
	var letrero := Label3D.new()
	letrero.text = "SIERRA MAESTRA"
	letrero.font_size = 192
	letrero.pixel_size = 0.0062
	letrero.modulate = Color(0.98, 0.92, 0.72)
	letrero.outline_size = 16
	letrero.outline_modulate = Color(0.16, 0.10, 0.05, 0.9)
	letrero.position = Vector3(-12, 4.48, 51.86)
	letrero.rotation.y = PI
	parent.add_child(letrero)
	var sub := Label3D.new()
	sub.text = "Pico Turquino · 1974 m"
	sub.font_size = 96
	sub.pixel_size = 0.0042
	sub.modulate = Color(0.75, 0.95, 0.80)
	sub.position = Vector3(-12, 3.92, 51.86)
	sub.rotation.y = PI
	parent.add_child(sub)
	# Vida de campamento: tiendas, hamaca, mula, cafe, mando y trinchera
	_tienda_campana(parent, Vector3(-22, 0, 19), deg_to_rad(24), Color(0.24, 0.42, 0.20))
	_tienda_campana(parent, Vector3(-21, 0, 28), deg_to_rad(-16), Color(0.38, 0.44, 0.22))
	_tienda_campana(parent, Vector3(-7.5, 0, 27), deg_to_rad(142), Color(0.20, 0.38, 0.30))
	_hamaca(parent, Vector3(-16.2, 0, 24.8), deg_to_rad(63))
	_mula_carga(parent, Vector3(-6.2, 0, 18.5), deg_to_rad(-18))
	_secadero_cafe(parent, Vector3(-20.5, 0, 10.5), deg_to_rad(10))
	_puesto_mando(parent, Vector3(-14.5, 0, 31), deg_to_rad(178))
	_trinchera_sierra(parent, Vector3(16, 0, 17), deg_to_rad(-90))
	_shop(parent, Vector3(-10, 0, 14), deg_to_rad(90))
	_drop(parent, Vector3(18, 20, -62))

static func _build_vinales(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Valle con hierba PBR (antes verde plano) y manchas
	_static(parent, Vector3(130, 1, 180), Vector3(0, -0.5, 0), _pbr("hierba", Color(0.95, 1.08, 0.78), Vector3(40, 56, 40)))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 10
	esfera.rings = 6
	var manchas: Array = []
	var manchas_col: Array = []
	for i in range(150):
		var mp := Vector3(rng.randf_range(-56, 56), 0.03, rng.randf_range(-82, 82))
		if absf(mp.x) < 5.0:
			continue
		var esc := rng.randf_range(2.5, 7.0)
		manchas.append(_tf(mp, Vector3(esc, 0.06, esc * rng.randf_range(0.6, 1.0)), Vector3(0, rng.randf() * TAU, 0)))
		manchas_col.append(Color(0.18, 0.34, 0.13) if i % 2 == 0 else Color(0.28, 0.42, 0.17))
	_multimesh(parent, manchas, esfera, Character.mat(Color.WHITE, 0.97), manchas_col)
	# Camino de tierra roja PBR con rodadas y piedras
	Character.box(parent, Vector3(6.4, 0.07, 180), Vector3(0, 0.035, 0), _pbr("asfalto", Color(1.55, 0.92, 0.58), Vector3(3, 70, 3)))
	for lado in [-1.55, 1.55]:
		Character.box(parent, Vector3(0.85, 0.03, 180), Vector3(lado, 0.085, 0), _pbr("asfalto", Color(1.18, 0.68, 0.42), Vector3(1, 70, 1)))
	var piedras: Array = []
	var piedras_col: Array = []
	for i in range(120):
		var rs := rng.randf_range(0.14, 0.42)
		piedras.append(_tf(Vector3(rng.randf_range(-3.0, 3.0), rs * 0.3, rng.randf_range(-86, 86)),
			Vector3(rs, rs * 0.6, rs), Vector3(0, rng.randf() * TAU, 0)))
		piedras_col.append(Color(0.62, 0.56, 0.48).lightened(rng.randf_range(-0.1, 0.14)))
	_multimesh(parent, piedras, esfera, _pbr("pared", Color(0.95, 0.92, 0.88), Vector3(1, 1, 1)), piedras_col)
	# Mogotes: roca caliza PBR con estratos y vegetacion en la cima/laderas
	var veg: Array = []
	var veg_col: Array = []
	for pos in [Vector3(-38, 0, -58), Vector3(40, 0, -44), Vector3(-44, 0, 6), Vector3(44, 0, 22), Vector3(-36, 0, 58), Vector3(38, 0, 66), Vector3(-20, 0, -84), Vector3(24, 0, -86)]:
		var h := rng.randf_range(17, 26)
		var r := rng.randf_range(9, 12.5)
		Character.capsule(parent, r, h, pos + Vector3(0, h * 0.42, 0),
			_pbr("pared", Color(0.40, 0.54, 0.42), Vector3(7, 5, 7)), Vector3.ZERO, Vector3(1, 1, 0.82))
		for banda in range(3):
			var by := h * (0.30 + banda * 0.20)
			var br := r * (0.90 - banda * 0.09)
			Character.cylinder(parent, br, br * 1.02, 0.5, pos + Vector3(0, by, 0),
				_pbr("pared", Color(0.56, 0.60, 0.52), Vector3(8, 1, 8)), Vector3.ZERO, Vector3(1, 1, 0.82))
		Character.sphere(parent, r * 0.68, pos + Vector3(0, h * 0.84, 0),
			_pbr("asfalto", Color(0.30, 0.80, 0.30), Vector3(6, 4, 6)), Vector3(1, 0.42, 0.82))
		for v in range(26):
			var ang := rng.randf() * TAU
			var vy := h * rng.randf_range(0.58, 0.94)
			var vr := r * rng.randf_range(0.50, 0.78)
			var vs := rng.randf_range(1.1, 2.2)
			veg.append(_tf(pos + Vector3(cos(ang) * vr, vy, sin(ang) * vr * 0.82), Vector3(vs, vs * 0.62, vs), Vector3(0, rng.randf() * TAU, 0)))
			veg_col.append(Color(0.08, 0.40, 0.14).lightened(rng.randf_range(0.0, 0.10)))
	_multimesh(parent, veg, esfera, _hojas_mat(0.6), veg_col)
	# Mural de la Prehistoria pintado en la pared de un mogote
	var mural := Node3D.new()
	mural.position = Vector3(-27.5, 7.5, -54)
	mural.rotation = Vector3(deg_to_rad(-6), deg_to_rad(38), 0)
	parent.add_child(mural)
	Character.box(mural, Vector3(13, 9, 0.35), Vector3.ZERO, Character.mat(Color(0.92, 0.86, 0.70), 0.95))
	var mural_cols := [Color(0.85, 0.30, 0.18), Color(0.95, 0.62, 0.15), Color(0.15, 0.55, 0.70), Color(0.25, 0.65, 0.30), Color(0.55, 0.35, 0.75)]
	for i in range(5):
		Character.box(mural, Vector3(12.2, 1.15, 0.12), Vector3(0, 3.2 - i * 1.55, -0.24), Character.mat(mural_cols[i], 0.9))
	Character.sphere(mural, 1.7, Vector3(-3.4, 0.4, -0.35), Character.mat(Color(0.95, 0.80, 0.25), 0.85), Vector3(1, 1, 0.25))
	Character.sphere(mural, 1.05, Vector3(-3.4, 0.4, -0.45), Character.mat(Color(0.85, 0.35, 0.15), 0.85), Vector3(1, 1, 0.25))
	Character.capsule(mural, 0.55, 3.6, Vector3(2.8, -0.6, -0.35), Character.mat(Color(0.20, 0.45, 0.25), 0.9), Vector3(0, 0, deg_to_rad(90)), Vector3(1, 1, 0.3))
	Character.capsule(mural, 0.32, 2.2, Vector3(4.6, 0.9, -0.35), Character.mat(Color(0.20, 0.45, 0.25), 0.9), Vector3(0, 0, deg_to_rad(38)), Vector3(1, 1, 0.3))
	# Campos de tabaco: tierra roja, surcos y plantas en MultiMesh con flor
	var plantas: Array = []
	var plantas_col: Array = []
	var flores: Array = []
	var flores_col: Array = []
	var surcos: Array = []
	for field_x in [-24.0, 24.0]:
		Character.box(parent, Vector3(34, 0.09, 52), Vector3(field_x, 0.045, -4), _pbr("asfalto", Color(1.30, 0.72, 0.44), Vector3(14, 20, 14)))
		for row in range(10):
			var fx: float = field_x - 14.4 + row * 3.2
			surcos.append(_tf(Vector3(fx, 0.14, -4), Vector3(1.15, 0.20, 50)))
			for col_i in range(14):
				var pp := Vector3(fx + rng.randf_range(-0.2, 0.2), 0.62, -27 + col_i * 3.55)
				var ps := rng.randf_range(1.15, 1.55)
				plantas.append(_tf(pp, Vector3(ps, ps * 0.95, ps), Vector3(0, rng.randf() * TAU, 0)))
				plantas_col.append(Color(0.10, 0.52, 0.18).lightened(rng.randf_range(-0.02, 0.10)))
				if (row + col_i) % 3 == 0:
					flores.append(_tf(pp + Vector3(0, 0.72, 0), Vector3(0.34, 0.30, 0.34)))
					flores_col.append(Color(0.98, 0.55, 0.72))
	_multimesh(parent, surcos, caja, _pbr("asfalto", Color(1.05, 0.58, 0.36), Vector3(1, 24, 1)))
	_multimesh(parent, plantas, esfera, _hojas_mat(1.2), plantas_col)
	_multimesh(parent, flores, esfera, Character.mat(Color.WHITE, 0.85), flores_col)
	print("VINALES plantas=", plantas.size(), " flores=", flores.size(), " veg_mogotes=", veg.size())
	# Bohios con cerca y tendales de hojas de tabaco secandose
	_bohio(parent, Vector3(-16, 0, -34), deg_to_rad(14))
	_bohio(parent, Vector3(17, 0, -38), deg_to_rad(-18))
	_bohio(parent, Vector3(-15, 0, 34), deg_to_rad(6))
	_bohio(parent, Vector3(16, 0, 46), deg_to_rad(168))
	var cerca: Array = []
	var hojas: Array = []
	var hojas_col: Array = []
	for base in [Vector3(-15, 0, 26), Vector3(15, 0, -30)]:
		for i in range(16):
			cerca.append(_tf(base + Vector3(-7.5 + i * 1.0, 0.5, 0), Vector3(0.10, 1.0, 0.10), Vector3(0, 0, deg_to_rad(rng.randf_range(-4, 4)))))
		for t in range(3):
			var tz: float = base.z - 3.0 - t * 1.8
			for lado in [-4.2, 4.2]:
				Character.cylinder(parent, 0.07, 0.09, 2.3, Vector3(base.x + lado, 1.15, tz), Character.mat(Color(0.45, 0.32, 0.18), 0.95))
			Character.box(parent, Vector3(8.8, 0.06, 0.06), Vector3(base.x, 2.28, tz), Character.mat(Color(0.40, 0.28, 0.16), 0.95))
			for hoja_i in range(11):
				hojas.append(_tf(Vector3(base.x - 3.8 + hoja_i * 0.76, 1.72, tz), Vector3(0.52, 1.05, 0.07), Vector3(deg_to_rad(rng.randf_range(-7, 7)), 0, deg_to_rad(rng.randf_range(-9, 9)))))
				hojas_col.append(Color(0.55, 0.42, 0.16) if hoja_i % 2 == 0 else Color(0.38, 0.52, 0.16))
	_multimesh(parent, cerca, caja, Character.mat(Color(0.50, 0.37, 0.22), 0.94))
	_multimesh(parent, hojas, caja, Character.mat(Color.WHITE, 0.94), hojas_col)
	# Casa de tabaco: tablones, puerta grande, guano PBR y letrero
	var barn := Node3D.new()
	barn.position = Vector3(-19, 0, -64)
	barn.rotation.y = deg_to_rad(12)
	parent.add_child(barn)
	_static(barn, Vector3(9.5, 4.8, 21), Vector3(0, 2.4, 0), _pbr("pared", Color(0.86, 0.68, 0.44), Vector3(4, 2, 8)))
	var tablones: Array = []
	for i in range(15):
		tablones.append(_tf(Vector3(4.82, 2.4, -9.8 + i * 1.4), Vector3(0.10, 4.7, 0.22)))
		tablones.append(_tf(Vector3(-4.82, 2.4, -9.8 + i * 1.4), Vector3(0.10, 4.7, 0.22)))
	_multimesh(barn, tablones, caja, Character.mat(Color(0.52, 0.38, 0.22), 0.94))
	Character.cylinder(barn, 0.5, 6.4, 3.4, Vector3(0, 6.3, 0), _pbr("asfalto", Color(1.35, 1.02, 0.55), Vector3(8, 3, 8)), Vector3.ZERO, Vector3(1, 1, 2.4))
	for lado in [-1.55, 1.55]:
		Character.box(barn, Vector3(2.9, 3.7, 0.16), Vector3(lado, 1.85, -10.58), Character.mat(Color(0.42, 0.28, 0.15), 0.92))
		Character.box(barn, Vector3(2.9, 0.24, 0.10), Vector3(lado, 3.35, -10.70), Character.mat(Color(0.30, 0.19, 0.10), 0.92), Vector3(0, 0, deg_to_rad(24 * signf(lado))))
	var barn_sign := Label3D.new()
	barn_sign.text = "CASA DE TABACO"
	barn_sign.font_size = 128
	barn_sign.pixel_size = 0.005
	barn_sign.modulate = Color(0.98, 0.90, 0.68)
	barn_sign.outline_size = 14
	barn_sign.outline_modulate = Color(0.25, 0.15, 0.06, 0.9)
	barn_sign.position = Vector3(0, 4.35, -10.72)
	barn_sign.rotation.y = PI
	barn.add_child(barn_sign)
	# Palmas reales CC0 bordeando el camino y arboles del valle en MultiMesh
	for i in range(16):
		var lado := -1.0 if i % 2 == 0 else 1.0
		var pz := -72.0 + i * 9.6
		if lado < 0.0 and pz > 35.0 and pz < 53.0:
			pz = 55.5  # que la palma no tape el puesto de puros de la finca
		_palma_cc0(parent, Vector3(lado * rng.randf_range(7.5, 10.5), 0, pz), rng.randf() * TAU, rng.randf_range(1.35, 1.75))
	var troncos: Array = []
	var copas: Array = []
	var copas_col: Array = []
	var puestos := 0
	var intentos := 0
	while puestos < 64 and intentos < 300:
		intentos += 1
		var pos := Vector3(rng.randf_range(-54, 54), 0, rng.randf_range(-80, 80))
		if absf(pos.x) < 11.0 or (absf(absf(pos.x) - 24.0) < 19.0 and absf(pos.z + 4.0) < 28.0):
			continue
		if pos.x > -21.0 and pos.x < -8.0 and pos.z > 35.0 and pos.z < 53.0:
			continue  # claro de la finca campesina (puesto de puros)
		puestos += 1
		var esc := rng.randf_range(0.9, 1.6)
		troncos.append(_tf(pos + Vector3(0, 1.35 * esc, 0), Vector3(0.34 * esc, 2.7 * esc, 0.34 * esc)))
		for c in range(3):
			var ang := rng.randf() * TAU
			var cs := rng.randf_range(1.9, 2.9) * esc
			copas.append(_tf(pos + Vector3(cos(ang) * 0.65 * esc, (3.15 + c * 0.55) * esc, sin(ang) * 0.65 * esc), Vector3(cs * rng.randf_range(0.88, 1.22), cs * rng.randf_range(0.70, 0.90), cs * rng.randf_range(0.88, 1.22)), Vector3(rng.randf_range(-0.20, 0.20), rng.randf() * TAU, rng.randf_range(-0.20, 0.20))))
			copas_col.append(Color(0.09, 0.44, 0.15).lightened(rng.randf_range(-0.02, 0.09)))
	var tronco_mesh := CylinderMesh.new()
	tronco_mesh.top_radius = 0.5
	tronco_mesh.bottom_radius = 0.62
	tronco_mesh.height = 1.0
	tronco_mesh.radial_segments = 7
	_multimesh(parent, troncos, tronco_mesh, _pbr("pared", Color(0.62, 0.48, 0.34), Vector3(1, 2, 1)))
	_multimesh(parent, copas, _copa_mesh(), _hojas_mat(), copas_col)
	# Carreta de bueyes con pacas de tabaco junto al camino
	var carreta := Node3D.new()
	carreta.position = Vector3(8.2, 0, 16)
	carreta.rotation.y = deg_to_rad(-14)
	parent.add_child(carreta)
	Character.box(carreta, Vector3(2.5, 0.22, 3.6), Vector3(0, 1.28, 0), _pbr("pared", Color(0.74, 0.56, 0.36), Vector3(2, 1, 3)))
	for lado in [-1.18, 1.18]:
		Character.box(carreta, Vector3(0.12, 0.75, 3.6), Vector3(lado, 1.75, 0), Character.mat(Color(0.52, 0.37, 0.21), 0.92))
		Character.torus(carreta, 0.78, 0.95, Vector3(lado * 1.12, 0.95, 0.4), Character.mat(Color(0.45, 0.30, 0.16), 0.9), Vector3(0, deg_to_rad(90), 0))
		for rayo in range(4):
			Character.cylinder(carreta, 0.045, 0.045, 1.72, Vector3(lado * 1.12, 0.95, 0.4), Character.mat(Color(0.55, 0.39, 0.22), 0.9), Vector3(deg_to_rad(rayo * 45.0), 0, 0))
	for paca in range(4):
		Character.box(carreta, Vector3(1.05, 0.72, 1.45), Vector3(-0.58 + (paca % 2) * 1.16, 1.78 + int(paca / 2) * 0.74, -0.5), _pbr("asfalto", Color(1.25, 0.95, 0.52), Vector3(2, 1, 2)), Vector3(0, rng.randf_range(-0.08, 0.08), 0))
	for lado in [-0.85, 0.85]:
		Character.cylinder(carreta, 0.06, 0.075, 3.4, Vector3(lado, 1.05, -3.2), Character.mat(Color(0.48, 0.34, 0.19), 0.92), Vector3(deg_to_rad(88), 0, 0))
		var buey := Node3D.new()
		buey.position = Vector3(lado, 0, -5.6)
		carreta.add_child(buey)
		Character.capsule(buey, 0.52, 2.15, Vector3(0, 1.18, 0), Character.mat(Color(0.88, 0.84, 0.78), 0.92), Vector3(deg_to_rad(90), 0, 0))
		Character.sphere(buey, 0.34, Vector3(0, 1.62, -0.75), Character.mat(Color(0.82, 0.78, 0.72), 0.92), Vector3(0.9, 0.85, 1.1))
		Character.box(buey, Vector3(0.52, 0.42, 0.62), Vector3(0, 1.18, -1.42), Character.mat(Color(0.78, 0.72, 0.66), 0.92))
		for cuerno in [-1.0, 1.0]:
			Character.cylinder(buey, 0.015, 0.055, 0.72, Vector3(cuerno * 0.42, 1.48, -1.30), Character.mat(Color(0.95, 0.92, 0.85), 0.8), Vector3(0, 0, deg_to_rad(-58 * cuerno)))
			Character.sphere(buey, 0.20, Vector3(cuerno * 0.38, 1.28, -1.12), Character.mat(Color(0.72, 0.66, 0.60), 0.92), Vector3(1, 0.55, 0.7))
		for dx in [-0.32, 0.32]:
			for dz in [-0.72, 0.72]:
				Character.cylinder(buey, 0.10, 0.12, 1.05, Vector3(dx, 0.52, dz), Character.mat(Color(0.84, 0.80, 0.74), 0.92))
		Character.cylinder(buey, 0.035, 0.05, 1.25, Vector3(0, 1.05, 1.22), Character.mat(Color(0.80, 0.76, 0.70), 0.92), Vector3(deg_to_rad(14), 0, 0))
	Character.box(carreta, Vector3(2.3, 0.16, 0.16), Vector3(0, 1.58, -4.55), Character.mat(Color(0.42, 0.29, 0.16), 0.92))
	# Lagunita animada con juncos, rocas y muellecito
	var laguna := MeshInstance3D.new()
	var lag_mesh := CylinderMesh.new()
	lag_mesh.top_radius = 9.5
	lag_mesh.bottom_radius = 9.5
	lag_mesh.height = 0.14
	lag_mesh.radial_segments = 36
	laguna.mesh = lag_mesh
	laguna.position = Vector3(34, 0.07, 58)
	laguna.scale = Vector3(1, 1, 0.72)
	var lsh := Shader.new()
	lsh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
void fragment() {
	vec3 col = mix(vec3(0.04, 0.38, 0.50), vec3(0.12, 0.72, 0.72), UV.y);
	float ripple = sin(UV.x * 90.0 + TIME * 1.8) * sin(UV.y * 70.0 - TIME * 1.4) * 0.5 + 0.5;
	col = mix(col, vec3(1.0), smoothstep(0.86, 1.0, ripple) * 0.28);
	ALBEDO = col;
	ROUGHNESS = 0.20;
	SPECULAR = 0.5;
}
"""
	var lag_mat := ShaderMaterial.new()
	lag_mat.shader = lsh
	laguna.material_override = lag_mat
	parent.add_child(laguna)
	var juncos: Array = []
	var juncos_col: Array = []
	var junco_mesh := CylinderMesh.new()
	junco_mesh.top_radius = 0.02
	junco_mesh.bottom_radius = 0.5
	junco_mesh.height = 1.0
	junco_mesh.radial_segments = 6
	for i in range(90):
		var ang := rng.randf() * TAU
		var jp := Vector3(34 + cos(ang) * rng.randf_range(8.6, 10.0), 0.55, 58 + sin(ang) * rng.randf_range(6.0, 7.1))
		juncos.append(_tf(jp, Vector3(0.16, rng.randf_range(0.9, 1.5), 0.16), Vector3(deg_to_rad(rng.randf_range(-6, 6)), 0, deg_to_rad(rng.randf_range(-6, 6)))))
		juncos_col.append(Color(0.14, 0.50, 0.20).lightened(rng.randf_range(0.0, 0.10)))
	_multimesh(parent, juncos, junco_mesh, Character.mat(Color.WHITE, 0.92), juncos_col)
	_static(parent, Vector3(7, 0.28, 2.0), Vector3(28.5, 0.55, 58), _pbr("pared", Color(0.70, 0.54, 0.36), Vector3(4, 1, 1)))
	# Letrero de entrada al valle
	for lado in [-4.0, 4.0]:
		Character.cylinder(parent, 0.14, 0.17, 4.6, Vector3(lado, 2.3, 24), Character.mat(Color(0.44, 0.31, 0.18), 0.95))
	Character.box(parent, Vector3(9.6, 1.45, 0.24), Vector3(0, 4.55, 24), _pbr("pared", Color(0.60, 0.44, 0.28), Vector3(5, 1, 1)))
	var letrero := Label3D.new()
	letrero.text = "VIÑALES"
	letrero.font_size = 224
	letrero.pixel_size = 0.0050
	letrero.modulate = Color(0.98, 0.93, 0.72)
	letrero.outline_size = 18
	letrero.outline_modulate = Color(0.18, 0.12, 0.05, 0.9)
	letrero.position = Vector3(0, 4.70, 24.16)
	parent.add_child(letrero)
	var sub := Label3D.new()
	sub.text = "Valle del Tabaco · Mogotes"
	sub.font_size = 96
	sub.pixel_size = 0.0033
	sub.modulate = Color(0.82, 0.97, 0.78)
	sub.position = Vector3(0, 4.08, 24.16)
	parent.add_child(sub)
	# Finca campesina junto al camino: puesto de puros y cafe, mesa de
	# torcido, caballo ensillado, pozo, gallinas y cerca con tranquera.
	Character.sphere(parent, 7.5, Vector3(-14.5, 0.02, 44.5),
		_pbr("asfalto", Color(1.28, 0.88, 0.56), Vector3(6, 2, 6)), Vector3(1, 0.018, 1.15))
	_puesto_puros(parent, Vector3(-15.5, 0, 42.5))
	_mesa_torcido(parent, Vector3(-11.8, 0, 47.8), deg_to_rad(-18))
	_caballo_ensillado(parent, Vector3(-11.2, 0, 38.8), deg_to_rad(24))
	_pozo_campesino(parent, Vector3(-17.5, 0, 48.8))
	_gallinas(parent)
	_cerca_finca(parent)
	_shop(parent, Vector3(-8.5, 0, 8), deg_to_rad(90))
	_drop(parent, Vector3(-24, 20, 52))


# --- Finca campesina de Vinales: puros, torcido, caballo, pozo, gallinas ---
static func _puesto_puros(parent: Node3D, pos: Vector3) -> void:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	var madera := _pbr("pared", Color(0.78, 0.58, 0.36), Vector3(3, 2, 3))
	var madera_osc := Character.mat(Color(0.42, 0.28, 0.15), 0.92)
	_colision(p, Vector3(3.0, 2.3, 5.4), Vector3(-0.2, 1.15, 0))
	# Paredes de tablones, fondo oscuro y mostrador al camino (+x)
	Character.box(p, Vector3(0.18, 2.55, 5.4), Vector3(-1.55, 1.27, 0), madera)
	for lado in [-1.0, 1.0]:
		Character.box(p, Vector3(3.2, 2.55, 0.18), Vector3(0, 1.27, lado * 2.65), madera)
		Character.cylinder(p, 0.10, 0.12, 3.05, Vector3(1.72, 1.52, lado * 2.58), madera_osc)
	Character.box(p, Vector3(0.10, 1.70, 4.9), Vector3(0.45, 1.78, 0), Character.mat(Color(0.16, 0.10, 0.06), 0.97))
	Character.box(p, Vector3(0.75, 1.02, 5.25), Vector3(1.32, 0.51, 0), madera)
	Character.box(p, Vector3(0.95, 0.12, 5.45), Vector3(1.34, 1.08, 0), madera_osc)
	# Techo de guano y letrero de frente al camino
	Character.cylinder(p, 0.35, 2.95, 1.35, Vector3(0, 3.55, 0),
		_pbr("asfalto", Color(1.32, 1.0, 0.54), Vector3(7, 3, 7)), Vector3.ZERO, Vector3(0.80, 1, 1.04))
	Character.box(p, Vector3(0.12, 0.74, 4.7), Vector3(1.80, 2.66, 0), madera_osc)
	var sign := Label3D.new()
	sign.text = "PUROS · CAFÉ"
	sign.font_size = 128
	sign.pixel_size = 0.0044
	sign.modulate = Color(0.99, 0.92, 0.70)
	sign.outline_size = 12
	sign.outline_modulate = Color(0.20, 0.11, 0.04, 0.92)
	sign.position = Vector3(1.89, 2.66, 0)
	sign.rotation.y = PI * 0.5
	p.add_child(sign)
	# Estantes con cajas de puros de colores y mazos sobre el mostrador
	var caja_cols := [Color(0.72, 0.16, 0.14), Color(0.10, 0.42, 0.30), Color(0.85, 0.62, 0.18),
		Color(0.16, 0.30, 0.62), Color(0.55, 0.30, 0.12), Color(0.92, 0.86, 0.70)]
	for fila in range(2):
		var sy := 1.52 + fila * 0.62
		Character.box(p, Vector3(0.42, 0.07, 4.7), Vector3(0.72, sy - 0.20, 0), madera_osc)
		for i in range(6):
			Character.box(p, Vector3(0.36, 0.34, 0.66), Vector3(0.72, sy, -1.95 + i * 0.78),
				Character.mat(caja_cols[(i + fila * 3) % 6], 0.72), Vector3(0, deg_to_rad((i % 3 - 1) * 4.0), 0))
			Character.box(p, Vector3(0.38, 0.10, 0.68), Vector3(0.72, sy + 0.10, -1.95 + i * 0.78),
				Character.mat(Color(0.96, 0.82, 0.42), 0.55, 0.25))
	for mazo in range(3):
		for i in range(5):
			Character.cylinder(p, 0.045, 0.045, 0.58, Vector3(1.30, 1.19 + int(i / 3) * 0.085, -1.55 + mazo * 1.15 + (i % 3) * 0.11),
				Character.mat(Color(0.48, 0.30, 0.16), 0.82), Vector3(deg_to_rad(90), 0, 0))
		Character.box(p, Vector3(0.10, 0.20, 0.34), Vector3(1.30, 1.22, -1.44 + mazo * 1.15),
			Character.mat(caja_cols[mazo], 0.7))
	# Cafetera, tacitas, sombreros de yarey y banderines cubanos
	Character.cylinder(p, 0.17, 0.21, 0.34, Vector3(1.28, 1.31, 1.95), Character.mat(Color(0.82, 0.84, 0.86), 0.35, 0.75))
	Character.cylinder(p, 0.10, 0.16, 0.20, Vector3(1.28, 1.58, 1.95), Character.mat(Color(0.72, 0.74, 0.76), 0.35, 0.75))
	Character.sphere(p, 0.055, Vector3(1.28, 1.72, 1.95), Character.mat(Color(0.10, 0.10, 0.12), 0.7))
	for i in range(4):
		Character.cylinder(p, 0.085, 0.065, 0.11, Vector3(1.42, 1.20, 1.15 + i * 0.24), Character.mat(Color(0.97, 0.96, 0.92), 0.5))
	for lado in [-1.0, 1.0]:
		Character.cylinder(p, 0.44, 0.44, 0.05, Vector3(1.86, 1.98, lado * 2.05),
			Character.mat(Color(0.88, 0.74, 0.44), 0.95), Vector3(0, 0, deg_to_rad(90)))
		Character.sphere(p, 0.24, Vector3(1.90, 1.98, lado * 2.05), Character.mat(Color(0.82, 0.66, 0.36), 0.95), Vector3(0.55, 0.8, 1))
	var band_cols := [Color(0.10, 0.32, 0.72), Color(0.97, 0.97, 0.95), Color(0.88, 0.16, 0.18)]
	for i in range(11):
		Character.box(p, Vector3(0.04, 0.34, 0.40), Vector3(1.88, 3.02, -2.35 + i * 0.47),
			Character.mat(band_cols[i % 3], 0.85), Vector3(deg_to_rad((i % 2) * 10.0 - 5.0), 0, 0))
	# Pacas y sacos de cafe a los lados (cobertura baja)
	for i in range(3):
		Character.box(p, Vector3(0.95, 0.68, 1.30), Vector3(0.9, 0.34 + int(i / 2) * 0.70, 3.35 + (i % 2) * 0.25),
			_pbr("asfalto", Color(1.22, 0.94, 0.52), Vector3(2, 1, 2)), Vector3(0, deg_to_rad(i * 7.0), 0))
		Character.sphere(p, 0.46, Vector3(1.15, 0.36, -3.30 + i * 0.62),
			Character.mat(Color(0.76, 0.62, 0.40), 0.97), Vector3(1, 0.80, 1))

static func _mesa_torcido(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var m := Node3D.new()
	m.position = pos
	m.rotation.y = rot_y
	parent.add_child(m)
	var madera := _pbr("pared", Color(0.72, 0.52, 0.32), Vector3(3, 1, 2))
	_colision(m, Vector3(2.7, 0.95, 1.25), Vector3(0, 0.47, 0))
	Character.box(m, Vector3(2.75, 0.14, 1.28), Vector3(0, 0.94, 0), madera)
	for sx in [-1.22, 1.22]:
		for sz in [-0.50, 0.50]:
			Character.cylinder(m, 0.065, 0.08, 0.90, Vector3(sx, 0.45, sz), Character.mat(Color(0.44, 0.30, 0.17), 0.94))
	# Hojas extendidas, puros torcidos en fila y prensa de madera
	var hoja_cols := [Color(0.42, 0.30, 0.13), Color(0.30, 0.48, 0.16), Color(0.55, 0.40, 0.17)]
	for i in range(7):
		Character.box(m, Vector3(0.78, 0.025, 0.42), Vector3(-0.95 + (i % 3) * 0.30, 1.03 + i * 0.012, -0.28 + int(i / 3) * 0.30),
			Character.mat(hoja_cols[i % 3], 0.94), Vector3(0, deg_to_rad(i * 23.0), 0))
	for i in range(8):
		Character.cylinder(m, 0.042, 0.042, 0.56, Vector3(0.55, 1.06, -0.42 + i * 0.12),
			Character.mat(Color(0.50, 0.32, 0.17), 0.82), Vector3(0, 0, deg_to_rad(90)))
		Character.cylinder(m, 0.047, 0.047, 0.09, Vector3(0.72, 1.06, -0.42 + i * 0.12),
			Character.mat(Color(0.90, 0.70, 0.24), 0.5, 0.35), Vector3(0, 0, deg_to_rad(90)))
	Character.box(m, Vector3(0.62, 0.30, 0.48), Vector3(1.05, 1.17, 0.28), Character.mat(Color(0.52, 0.36, 0.20), 0.9))
	Character.cylinder(m, 0.035, 0.035, 0.72, Vector3(1.05, 1.42, 0.28), Character.mat(Color(0.36, 0.24, 0.13), 0.9), Vector3(0, 0, deg_to_rad(90)))
	Character.box(m, Vector3(0.34, 0.03, 0.10), Vector3(0.08, 1.04, 0.42), Character.mat(Color(0.78, 0.80, 0.82), 0.35, 0.7), Vector3(0, deg_to_rad(28), 0))
	# Taburetes y cesto de hojas junto a la mesa
	for sx in [-0.75, 0.45]:
		Character.cylinder(m, 0.34, 0.34, 0.09, Vector3(sx, 0.56, 1.02), madera)
		for a in range(3):
			var ang := TAU * float(a) / 3.0
			Character.cylinder(m, 0.04, 0.05, 0.56, Vector3(sx + cos(ang) * 0.24, 0.28, 1.02 + sin(ang) * 0.24),
				Character.mat(Color(0.44, 0.30, 0.17), 0.94))
	Character.cylinder(m, 0.42, 0.32, 0.55, Vector3(-1.55, 0.28, 0.55), Character.mat(Color(0.74, 0.56, 0.30), 0.96))
	for i in range(4):
		Character.sphere(m, 0.30, Vector3(-1.62 + (i % 2) * 0.28, 0.62, 0.42 + int(i / 2) * 0.28),
			Character.mat(hoja_cols[i % 3], 0.94), Vector3(1, 0.55, 1))

static func _caballo_ensillado(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = rot_y
	parent.add_child(c)
	_colision(c, Vector3(2.7, 1.65, 1.05), Vector3(0, 0.95, 0))
	var pelaje := Character.mat(Color(0.55, 0.34, 0.20), 0.92)
	var oscuro := Character.mat(Color(0.20, 0.12, 0.08), 0.96)
	Character.capsule(c, 0.50, 2.35, Vector3(0, 1.38, 0), pelaje, Vector3(0, 0, deg_to_rad(90)), Vector3(1, 1, 0.90))
	Character.sphere(c, 0.50, Vector3(0.88, 1.42, 0), pelaje, Vector3(1, 1.02, 0.88))
	Character.sphere(c, 0.52, Vector3(-0.92, 1.44, 0), pelaje, Vector3(1, 1.04, 0.90))
	# Cuello, cabeza baja, crin, orejas y hocico claro
	Character.cylinder(c, 0.26, 0.42, 1.15, Vector3(1.32, 1.86, 0), pelaje, Vector3(0, 0, deg_to_rad(-38)))
	Character.capsule(c, 0.27, 1.05, Vector3(1.86, 2.16, 0), pelaje, Vector3(0, 0, deg_to_rad(62)), Vector3(1, 1, 0.80))
	Character.sphere(c, 0.25, Vector3(2.24, 1.88, 0), Character.mat(Color(0.78, 0.62, 0.48), 0.92), Vector3(1.15, 0.78, 0.82))
	for lado in [-1.0, 1.0]:
		Character.cylinder(c, 0.02, 0.085, 0.34, Vector3(1.58, 2.62, lado * 0.16), pelaje, Vector3(deg_to_rad(14.0 * lado), 0, deg_to_rad(-10)))
		Character.sphere(c, 0.06, Vector3(1.94, 2.30, lado * 0.23), oscuro)
		Character.sphere(c, 0.045, Vector3(2.42, 1.84, lado * 0.12), oscuro)
	for i in range(6):
		Character.box(c, Vector3(0.16, 0.52, 0.10), Vector3(1.02 + i * 0.15, 2.02 + i * 0.10, 0), oscuro,
			Vector3(0, 0, deg_to_rad(-34)))
	# Patas con cascos, cola y mancha blanca en la frente
	for sx in [-0.82, 0.82]:
		for sz in [-0.30, 0.30]:
			Character.cylinder(c, 0.105, 0.13, 1.18, Vector3(sx, 0.62, sz), pelaje)
			Character.box(c, Vector3(0.30, 0.15, 0.22), Vector3(sx + 0.05, 0.08, sz), oscuro)
	Character.cylinder(c, 0.05, 0.13, 1.25, Vector3(-1.48, 1.22, 0), oscuro, Vector3(0, 0, deg_to_rad(16)))
	Character.sphere(c, 0.16, Vector3(1.78, 2.38, 0), Character.mat(Color(0.96, 0.93, 0.86), 0.92), Vector3(0.7, 1.1, 0.55))
	# Manta de colores, silla de cuero y estribos
	Character.box(c, Vector3(1.05, 0.14, 1.06), Vector3(-0.08, 1.84, 0), Character.mat(Color(0.78, 0.16, 0.20), 0.92))
	Character.box(c, Vector3(1.05, 0.15, 0.22), Vector3(-0.08, 1.85, 0), Character.mat(Color(0.0, 0.62, 0.66), 0.92))
	for lado in [-1.0, 1.0]:
		Character.box(c, Vector3(1.0, 0.52, 0.08), Vector3(-0.08, 1.56, lado * 0.52), Character.mat(Color(0.78, 0.16, 0.20), 0.92))
		Character.box(c, Vector3(0.07, 0.62, 0.05), Vector3(0.02, 1.28, lado * 0.58), Character.mat(Color(0.36, 0.22, 0.12), 0.9))
		Character.torus(c, 0.11, 0.16, Vector3(0.02, 0.92, lado * 0.60), Character.mat(Color(0.80, 0.82, 0.84), 0.35, 0.7), Vector3(0, deg_to_rad(90), 0))
	Character.sphere(c, 0.42, Vector3(-0.08, 2.02, 0), Character.mat(Color(0.42, 0.25, 0.13), 0.82), Vector3(1.25, 0.55, 0.95))
	Character.box(c, Vector3(0.16, 0.30, 0.52), Vector3(0.38, 2.12, 0), Character.mat(Color(0.36, 0.21, 0.11), 0.85), Vector3(0, 0, deg_to_rad(-16)))
	Character.box(c, Vector3(0.16, 0.34, 0.54), Vector3(-0.55, 2.14, 0), Character.mat(Color(0.36, 0.21, 0.11), 0.85), Vector3(0, 0, deg_to_rad(14)))
	# Brida, rienda al horcon y paca de heno
	Character.torus(c, 0.24, 0.29, Vector3(2.16, 1.94, 0), Character.mat(Color(0.62, 0.14, 0.14), 0.85), Vector3(0, 0, deg_to_rad(62)))
	Character.cylinder(c, 0.09, 0.11, 1.35, Vector3(3.15, 0.67, 0.55), Character.mat(Color(0.44, 0.30, 0.17), 0.94))
	Character.cylinder(c, 0.022, 0.022, 1.55, Vector3(2.68, 1.62, 0.30), Character.mat(Color(0.80, 0.70, 0.50), 0.9),
		Vector3(deg_to_rad(18), 0, deg_to_rad(58)))
	Character.cylinder(c, 0.52, 0.52, 0.85, Vector3(2.55, 0.52, -0.85),
		_pbr("asfalto", Color(1.30, 1.02, 0.48), Vector3(3, 2, 3)), Vector3(deg_to_rad(90), 0, 0))

static func _pozo_campesino(parent: Node3D, pos: Vector3) -> void:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	_colision(p, Vector3(2.0, 1.05, 2.0), Vector3(0, 0.52, 0))
	Character.cylinder(p, 0.98, 1.08, 0.92, Vector3(0, 0.46, 0), _pbr("pared", Color(0.82, 0.80, 0.74), Vector3(5, 2, 5)))
	Character.cylinder(p, 0.80, 0.80, 0.08, Vector3(0, 0.90, 0), Character.mat(Color(0.04, 0.22, 0.34), 0.25, 0.2))
	Character.torus(p, 0.84, 1.02, Vector3(0, 0.94, 0), _pbr("pared", Color(0.92, 0.90, 0.84), Vector3(5, 1, 5)), Vector3(deg_to_rad(90), 0, 0))
	for lado in [-1.0, 1.0]:
		Character.cylinder(p, 0.09, 0.11, 2.55, Vector3(0, 1.27, lado * 1.12), Character.mat(Color(0.44, 0.30, 0.17), 0.94))
		Character.box(p, Vector3(2.55, 0.13, 1.55), Vector3(0, 2.78, lado * 0.62),
			_pbr("asfalto", Color(1.30, 1.0, 0.54), Vector3(4, 2, 3)), Vector3(deg_to_rad(30.0 * lado), 0, 0))
	Character.cylinder(p, 0.11, 0.11, 2.45, Vector3(0, 2.22, 0), Character.mat(Color(0.52, 0.37, 0.21), 0.92), Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(p, 0.035, 0.035, 0.62, Vector3(0.30, 2.22, 1.42), Character.mat(Color(0.36, 0.24, 0.13), 0.9), Vector3(0, 0, deg_to_rad(90)))
	Character.cylinder(p, 0.022, 0.022, 1.05, Vector3(0, 1.72, 0), Character.mat(Color(0.84, 0.76, 0.56), 0.9))
	Character.cylinder(p, 0.30, 0.24, 0.42, Vector3(0, 1.02, 0), Character.mat(Color(0.16, 0.48, 0.62), 0.55, 0.35))
	Character.torus(p, 0.24, 0.285, Vector3(0, 1.24, 0), Character.mat(Color(0.70, 0.72, 0.74), 0.4, 0.6), Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(p, 0.34, 0.28, 0.48, Vector3(1.45, 0.24, 0.75), Character.mat(Color(0.88, 0.30, 0.16), 0.65, 0.15))

static func _gallinas(parent: Node3D) -> void:
	var datos := [
		[Vector3(-12.6, 0, 44.6), 28.0, Color(0.96, 0.93, 0.86), 1.0],
		[Vector3(-11.7, 0, 45.6), -42.0, Color(0.72, 0.44, 0.24), 0.95],
		[Vector3(-13.4, 0, 46.2), 96.0, Color(0.30, 0.22, 0.18), 0.92],
		[Vector3(-10.8, 0, 43.8), 150.0, Color(0.96, 0.93, 0.86), 0.9],
		[Vector3(-12.1, 0, 41.6), -18.0, Color(0.85, 0.58, 0.30), 0.94],
		[Vector3(-14.0, 0, 45.2), 64.0, Color(0.62, 0.36, 0.20), 0.9],
		[Vector3(-11.2, 0, 46.8), 205.0, Color(0.96, 0.93, 0.86), 0.88],
	]
	for d in datos:
		_gallina(parent, d[0], deg_to_rad(d[1]), d[2], d[3], false)
	# Gallo grande de cola turquesa y naranja junto al puesto
	_gallina(parent, Vector3(-13.1, 0, 43.2), deg_to_rad(-24), Color(0.78, 0.34, 0.16), 1.28, true)
	# Maiz regado en el suelo (MultiMesh)
	var maiz: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1959
	for i in range(46):
		maiz.append(_tf(Vector3(rng.randf_range(-14.2, -10.6), 0.06, rng.randf_range(41.2, 47.2)),
			Vector3(0.09, 0.06, 0.09), Vector3(0, rng.randf() * TAU, 0)))
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 6
	grano.rings = 4
	_multimesh(parent, maiz, grano, Character.mat(Color(1.0, 0.78, 0.16), 0.85))

static func _gallina(parent: Node3D, pos: Vector3, rot_y: float, color: Color, esc: float, gallo: bool) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot_y
	g.scale = Vector3.ONE * esc
	parent.add_child(g)
	var pluma := Character.mat(color, 0.94)
	Character.sphere(g, 0.30, Vector3(0, 0.42, 0), pluma, Vector3(1.25, 0.92, 0.92))
	for lado in [-1.0, 1.0]:
		Character.sphere(g, 0.24, Vector3(-0.05, 0.46, lado * 0.24), pluma, Vector3(1.25, 0.72, 0.35))
		Character.cylinder(g, 0.018, 0.018, 0.30, Vector3(0.05, 0.15, lado * 0.12), Character.mat(Color(0.95, 0.62, 0.14), 0.85))
		Character.box(g, Vector3(0.22, 0.035, 0.13), Vector3(0.10, 0.02, lado * 0.12), Character.mat(Color(0.95, 0.62, 0.14), 0.85))
		Character.sphere(g, 0.035, Vector3(0.48, 0.82, lado * 0.11), Character.mat(Color(0.08, 0.06, 0.05), 0.8))
	# Cola levantada (en el gallo, plumas largas de colores)
	var cola_cols := [Color(0.0, 0.55, 0.58), Color(0.95, 0.48, 0.10), Color(0.16, 0.42, 0.72)] if gallo else [color.darkened(0.18)]
	for i in range(3 if gallo else 2):
		Character.box(g, Vector3(0.62 if gallo else 0.42, 0.07, 0.13), Vector3(-0.42, 0.66 + i * 0.09, (i - 1) * 0.12),
			Character.mat(cola_cols[i % cola_cols.size()], 0.9), Vector3(0, deg_to_rad((i - 1) * 16.0), deg_to_rad(38)))
	Character.cylinder(g, 0.10, 0.15, 0.34, Vector3(0.34, 0.66, 0), pluma, Vector3(0, 0, deg_to_rad(-28)))
	Character.sphere(g, 0.16, Vector3(0.47, 0.82, 0), pluma, Vector3(1.05, 0.95, 0.9))
	for i in range(3):
		Character.sphere(g, 0.075, Vector3(0.40 + i * 0.09, 0.99, 0), Character.mat(Color(0.90, 0.14, 0.16), 0.8), Vector3(1, 1.25, 0.55))
	Character.cylinder(g, 0.008, 0.055, 0.20, Vector3(0.66, 0.80, 0), Character.mat(Color(0.98, 0.68, 0.12), 0.8), Vector3(0, 0, deg_to_rad(-90)))
	Character.sphere(g, 0.07, Vector3(0.54, 0.66, 0), Character.mat(Color(0.90, 0.14, 0.16), 0.8), Vector3(0.8, 1.3, 0.6))

static func _cerca_finca(parent: Node3D) -> void:
	# Cerca de palos frente a la finca con tranquera abierta al camino
	var postes: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1961
	for i in range(17):
		var z := 35.5 + i * 1.05
		if z > 43.2 and z < 46.4:
			continue
		postes.append(_tf(Vector3(-8.8, 0.55, z), Vector3(0.13, 1.12, 0.13),
			Vector3(deg_to_rad(rng.randf_range(-3, 3)), 0, deg_to_rad(rng.randf_range(-3, 3)))))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	_multimesh(parent, postes, caja, Character.mat(Color(0.48, 0.35, 0.20), 0.94))
	for tramo in [[35.5, 43.4], [46.2, 52.3]]:
		var largo: float = tramo[1] - tramo[0]
		_colision(parent, Vector3(0.20, 0.95, largo), Vector3(-8.8, 0.48, (tramo[0] + tramo[1]) * 0.5))
		for y in [0.42, 0.82]:
			Character.box(parent, Vector3(0.09, 0.11, largo), Vector3(-8.8, y, (tramo[0] + tramo[1]) * 0.5),
				Character.mat(Color(0.54, 0.39, 0.22), 0.94))
	# Tranquera entreabierta con aspa
	var tr := Node3D.new()
	tr.position = Vector3(-8.8, 0, 43.4)
	tr.rotation.y = deg_to_rad(-38)
	parent.add_child(tr)
	for y in [0.35, 0.72, 1.05]:
		Character.box(tr, Vector3(0.08, 0.11, 2.75), Vector3(0, y, 1.38), Character.mat(Color(0.58, 0.42, 0.24), 0.94))
	for z in [0.15, 1.38, 2.62]:
		Character.box(tr, Vector3(0.09, 1.18, 0.12), Vector3(0, 0.62, z), Character.mat(Color(0.50, 0.36, 0.20), 0.94))
	Character.box(tr, Vector3(0.07, 0.10, 2.95), Vector3(0, 0.70, 1.38), Character.mat(Color(0.54, 0.39, 0.22), 0.94), Vector3(deg_to_rad(24), 0, 0))


# --- Vida de playa de Varadero: salvavidas, voleibol, alquiler, motos ---
static func _torre_salvavidas(parent: Node3D, pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)
	var madera := Character.mat(Color(0.62, 0.46, 0.30), 0.9)
	var blanco := Character.mat(Color(0.97, 0.97, 0.95), 0.75)
	var rojo := Character.mat(Color(0.92, 0.16, 0.18), 0.65)
	# Patas inclinadas y cruces
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Character.box(t, Vector3(0.18, 3.4, 0.18), Vector3(sx * 1.05, 1.6, sz * 1.05), madera, Vector3(deg_to_rad(9 * sz), 0, deg_to_rad(-9 * sx)))
	for lado in [-1.28, 1.28]:
		Character.box(t, Vector3(0.10, 0.12, 2.7), Vector3(lado, 1.15, 0), madera)
		Character.box(t, Vector3(2.7, 0.12, 0.10), Vector3(0, 1.15, lado), madera)
	# Plataforma y cabina con colision (cobertura jugable)
	Character.box(t, Vector3(3.1, 0.18, 3.1), Vector3(0, 3.25, 0), madera)
	_static(t, Vector3(2.3, 1.9, 2.3), Vector3(0.25, 4.3, 0), blanco)
	# Ventana al mar (-x), cruz roja y letrero
	Character.box(t, Vector3(0.10, 0.85, 1.7), Vector3(-0.93, 4.65, 0), Character.mat(Color(0.10, 0.35, 0.52), 0.2, 0.45))
	Character.box(t, Vector3(0.08, 0.78, 0.26), Vector3(-0.94, 3.78, -0.72), rojo)
	Character.box(t, Vector3(0.08, 0.26, 0.78), Vector3(-0.94, 3.78, -0.72), rojo)
	var sign := Label3D.new()
	sign.text = "SALVAVIDAS"
	sign.font_size = 128
	sign.pixel_size = 0.0038
	sign.modulate = Color(0.85, 0.10, 0.12)
	sign.outline_size = 10
	sign.outline_modulate = Color(1, 1, 1, 0.95)
	sign.position = Vector3(-0.98, 5.02, 0.45)
	sign.rotation.y = -PI * 0.5
	t.add_child(sign)
	# Techo rojo a dos aguas y baranda de la plataforma
	for side in [-1.0, 1.0]:
		Character.box(t, Vector3(1.85, 0.14, 3.0), Vector3(0.25 + side * 0.72, 5.62, 0), rojo, Vector3(0, 0, deg_to_rad(-26 * side)))
	for i in range(7):
		Character.box(t, Vector3(0.06, 0.75, 0.06), Vector3(-1.48, 3.72, -1.35 + i * 0.45), blanco)
	Character.box(t, Vector3(0.07, 0.07, 2.85), Vector3(-1.48, 4.12, 0), blanco)
	# Rampa trasera (+x) con listones
	Character.box(t, Vector3(4.6, 0.14, 1.15), Vector3(3.35, 1.62, 0), madera, Vector3(0, 0, deg_to_rad(35)))
	for i in range(7):
		var f := float(i) / 6.0
		Character.box(t, Vector3(0.16, 0.07, 1.2), Vector3(1.55 + f * 3.6, 3.05 - f * 2.85, 0), Character.mat(Color(0.50, 0.36, 0.22), 0.9), Vector3(0, 0, deg_to_rad(35)))
	# Salvavidas colgando y bandera roja/amarilla
	Character.torus(t, 0.30, 0.46, Vector3(-1.52, 2.55, 0.85), blanco, Vector3(0, deg_to_rad(90), 0))
	Character.torus(t, 0.30, 0.47, Vector3(-1.54, 2.55, 0.85), rojo, Vector3(0, deg_to_rad(90), 0))
	Character.cylinder(t, 0.035, 0.045, 2.6, Vector3(1.35, 5.6, -1.35), blanco)
	Character.box(t, Vector3(0.95, 0.30, 0.05), Vector3(0.86, 6.72, -1.35), rojo)
	Character.box(t, Vector3(0.95, 0.30, 0.05), Vector3(0.86, 6.42, -1.35), Character.mat(Color(1.0, 0.78, 0.12), 0.7))

static func _voleibol(parent: Node3D, pos: Vector3) -> void:
	var v := Node3D.new()
	v.position = pos
	parent.add_child(v)
	var blanco := Character.mat(Color(0.98, 0.98, 0.96), 0.8)
	var azul := Character.mat(Color(0.05, 0.42, 0.78), 0.7)
	# Lineas de la cancha sobre la arena (9 x 6 m aprox.)
	for sx in [-3.0, 3.0]:
		Character.box(v, Vector3(0.16, 0.05, 9.2), Vector3(sx, 0.05, 0), azul)
	for sz in [-4.6, 4.6]:
		Character.box(v, Vector3(6.2, 0.05, 0.16), Vector3(0, 0.05, sz), azul)
	# Postes con proteccion de colores y antenas
	for sx in [-3.45, 3.45]:
		Character.cylinder(v, 0.07, 0.09, 2.75, Vector3(sx, 1.37, 0), Character.mat(Color(0.85, 0.87, 0.88), 0.4, 0.6))
		Character.cylinder(v, 0.17, 0.19, 1.15, Vector3(sx, 0.85, 0), azul if sx < 0 else Character.mat(Color(0.95, 0.45, 0.10), 0.7))
		Character.cylinder(v, 0.025, 0.025, 1.15, Vector3(sx * 0.87, 2.95, 0), Character.mat(Color(0.92, 0.16, 0.18), 0.6))
	# Red translucida con malla de hilos
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.08, 0.16, 0.24, 0.34)
	red_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red := Character.box(v, Vector3(6.9, 0.95, 0.03), Vector3(0, 2.02, 0), red_mat)
	red.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(15):
		Character.box(v, Vector3(0.025, 0.95, 0.04), Vector3(-3.25 + i * 0.465, 2.02, 0), blanco)
	for i in range(4):
		Character.box(v, Vector3(6.9, 0.025, 0.04), Vector3(0, 1.68 + i * 0.24, 0), blanco)
	Character.box(v, Vector3(6.95, 0.13, 0.06), Vector3(0, 2.54, 0), blanco)
	Character.box(v, Vector3(6.95, 0.05, 0.07), Vector3(0, 2.62, 0), Character.mat(Color(0.92, 0.16, 0.18), 0.65))
	# Balon en la arena y banderines de esquina
	Character.sphere(v, 0.34, Vector3(1.7, 0.34, 2.6), blanco)
	Character.torus(v, 0.26, 0.35, Vector3(1.7, 0.34, 2.6), azul, Vector3(deg_to_rad(65), deg_to_rad(20), 0))
	Character.torus(v, 0.26, 0.35, Vector3(1.7, 0.34, 2.6), Character.mat(Color(1.0, 0.75, 0.12), 0.65), Vector3(deg_to_rad(-35), deg_to_rad(70), 0))
	for sx in [-3.0, 3.0]:
		for sz in [-4.6, 4.6]:
			Character.cylinder(v, 0.025, 0.03, 0.85, Vector3(sx, 0.42, sz), blanco)
			Character.box(v, Vector3(0.42, 0.26, 0.04), Vector3(sx + 0.22, 0.72, sz), Character.mat(Color(0.92, 0.16, 0.18), 0.7))

static func _tabla(parent: Node3D, pos: Vector3, rot: Vector3, color: Color) -> void:
	Character.capsule(parent, 0.34, 2.55, pos, Character.mat(color, 0.45), rot, Vector3(1, 1, 0.22))
	Character.box(parent, Vector3(0.16, 2.15, 0.05), pos + Vector3(0, 0, 0.085), Character.mat(Color(0.98, 0.98, 0.96), 0.5), rot)

static func _alquiler_playa(parent: Node3D, pos: Vector3) -> void:
	var k := Node3D.new()
	k.position = pos
	parent.add_child(k)
	var turq := Character.mat(Color(0.0, 0.68, 0.72), 0.7)
	var madera := Character.mat(Color(0.58, 0.42, 0.26), 0.9)
	# Caseta con colision, frente abierto al mar (-x)
	_static(k, Vector3(3.2, 2.55, 5.4), Vector3(0.7, 1.27, 0), Character.mat(Color(0.97, 0.94, 0.86), 0.85))
	Character.box(k, Vector3(0.18, 1.75, 4.7), Vector3(-0.95, 1.55, 0), Character.mat(Color(0.12, 0.34, 0.46), 0.3, 0.3))
	Character.box(k, Vector3(1.15, 0.16, 5.1), Vector3(-1.25, 0.95, 0), madera)
	for sz in [-2.45, 2.45]:
		Character.box(k, Vector3(0.14, 1.9, 0.14), Vector3(-1.72, 1.75, sz), madera)
	# Toldo a rayas y techo de guano
	for i in range(8):
		Character.box(k, Vector3(2.15, 0.10, 0.68), Vector3(-1.35, 2.82, -2.38 + i * 0.68),
			turq if i % 2 == 0 else Character.mat(Color(0.98, 0.98, 0.96), 0.8), Vector3(0, 0, deg_to_rad(-16)))
	Character.cylinder(k, 0.35, 3.15, 1.25, Vector3(0.7, 3.35, 0), Character.mat(Color(0.74, 0.58, 0.32), 0.98), Vector3.ZERO, Vector3(0.78, 1, 1.05))
	var sign := Label3D.new()
	sign.text = "ALQUILER\nTABLAS · KAYAKS"
	sign.font_size = 128
	sign.pixel_size = 0.0042
	sign.modulate = Color(0.02, 0.42, 0.52)
	sign.outline_size = 12
	sign.outline_modulate = Color(1, 1, 1, 0.95)
	sign.position = Vector3(-1.02, 2.28, 0)
	sign.rotation.y = -PI * 0.5
	k.add_child(sign)
	# Tablas apoyadas a ambos lados y chalecos colgando del mostrador
	var cols := [Color(0.98, 0.40, 0.45), Color(0.0, 0.75, 0.80), Color(1.0, 0.75, 0.15), Color(0.55, 0.35, 0.95), Color(0.25, 0.80, 0.40), Color(0.98, 0.55, 0.15)]
	for i in range(6):
		var lado := -1.0 if i < 3 else 1.0
		_tabla(k, Vector3(-0.55 + (i % 3) * 0.55, 1.22, lado * 3.05), Vector3(deg_to_rad(10 * lado), 0, deg_to_rad(-9)), cols[i])
	for i in range(4):
		Character.box(k, Vector3(0.10, 0.72, 0.52), Vector3(-1.86, 1.55, -1.65 + i * 1.1), Character.mat(Color(1.0, 0.48, 0.08), 0.8))
		Character.box(k, Vector3(0.11, 0.10, 0.54), Vector3(-1.86, 1.42, -1.65 + i * 1.1), Character.mat(Color(0.16, 0.18, 0.22), 0.8))
	# Kayaks en caballete junto a la caseta (cobertura baja)
	for i in range(3):
		var ky := 0.48 + i * 0.44
		Character.capsule(k, 0.26, 3.4, Vector3(0.4, ky, 4.35), Character.mat(cols[(i + 2) % 6], 0.5), Vector3(0, 0, deg_to_rad(90)), Vector3(1, 1, 0.72))
		Character.box(k, Vector3(0.80, 0.10, 0.38), Vector3(0.4, ky + 0.19, 4.35), Character.mat(Color(0.14, 0.16, 0.20), 0.8))
	for sx in [-1.25, 1.25]:
		Character.box(k, Vector3(0.14, 1.75, 0.14), Vector3(0.4 + sx, 0.85, 4.35), madera, Vector3(0, 0, deg_to_rad(12 * sx)))
	# Remos apoyados
	for i in range(3):
		Character.cylinder(k, 0.03, 0.03, 1.9, Vector3(-1.95, 0.95, 1.9 + i * 0.38), madera, Vector3(deg_to_rad(14), 0, deg_to_rad(10)))
		Character.box(k, Vector3(0.05, 0.55, 0.24), Vector3(-2.12, 0.32, 2.05 + i * 0.38), Character.mat(cols[i], 0.6), Vector3(deg_to_rad(14), 0, deg_to_rad(10)))

static func _moto_agua(parent: Node3D, pos: Vector3, rot_y: float, color: Color) -> void:
	var m := Node3D.new()
	m.position = pos
	m.rotation.y = rot_y
	parent.add_child(m)
	var cuerpo := Character.mat(color, 0.35, 0.15)
	var negro := Character.mat(Color(0.10, 0.11, 0.14), 0.75)
	# Casco, proa, asiento y manillar; colision de cobertura
	Character.capsule(m, 0.52, 2.9, Vector3(0, 0.48, 0), cuerpo, Vector3(0, 0, deg_to_rad(90)), Vector3(1, 0.78, 1.25))
	Character.capsule(m, 0.40, 1.15, Vector3(1.35, 0.72, 0), cuerpo, Vector3(0, 0, deg_to_rad(72)), Vector3(1, 0.8, 1.15))
	Character.box(m, Vector3(1.75, 0.16, 0.62), Vector3(-0.25, 0.82, 0), Character.mat(Color(0.97, 0.97, 0.95), 0.55))
	Character.box(m, Vector3(1.45, 0.30, 0.52), Vector3(-0.42, 1.02, 0), negro, Vector3(0, 0, deg_to_rad(-4)))
	Character.box(m, Vector3(0.62, 0.34, 0.78), Vector3(0.92, 1.02, 0), negro, Vector3(0, 0, deg_to_rad(18)))
	var cristal_mat := StandardMaterial3D.new()
	cristal_mat.albedo_color = Color(0.45, 0.85, 0.95, 0.45)
	cristal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Character.box(m, Vector3(0.08, 0.52, 0.72), Vector3(1.18, 1.32, 0), cristal_mat, Vector3(0, 0, deg_to_rad(-24)))
	Character.cylinder(m, 0.045, 0.045, 0.78, Vector3(0.82, 1.34, 0), negro, Vector3(deg_to_rad(90), 0, 0))
	for sz in [-0.42, 0.42]:
		Character.cylinder(m, 0.06, 0.06, 0.24, Vector3(0.82, 1.34, sz), negro, Vector3(deg_to_rad(90), 0, 0))
		Character.box(m, Vector3(2.15, 0.13, 0.10), Vector3(-0.05, 0.42, sz * 1.55), Character.mat(Color(0.97, 0.97, 0.95), 0.5))
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.62, 0)
	m.add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.1, 1.25, 1.35)
	col.shape = shape
	body.add_child(col)

static func _build_varadero(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Arena con textura PBR calida (antes color plano)
	_static(parent, Vector3(130, 1, 180), Vector3(0, -0.5, 0), _pbr("arena", Color(1.18, 1.06, 0.88), Vector3(36, 50, 36)))
	# Mar turquesa con shader de olas (TIME: se anima solo, sin game.gd)
	var sea := MeshInstance3D.new()
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(52, 190)
	sea_mesh.subdivide_width = 36
	sea_mesh.subdivide_depth = 48
	sea.mesh = sea_mesh
	sea.position = Vector3(-44, -0.12, 0)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
varying float crest;
void vertex() {
	float w1 = sin(VERTEX.x * 0.35 + TIME * 1.6) * 0.14;
	float w2 = cos(VERTEX.z * 0.28 + TIME * 1.2) * 0.11;
	VERTEX.y += w1 + w2;
	crest = (w1 + w2) / 0.25;
}
void fragment() {
	vec3 col = mix(vec3(0.03, 0.42, 0.62), vec3(0.10, 0.80, 0.80), pow(UV.x, 1.5));
	float band = sin(UV.x * 90.0 + TIME * 2.2 + sin(UV.y * 70.0) * 1.5) * 0.5 + 0.5;
	float foam = smoothstep(0.86, 0.995, band) * smoothstep(0.55, 0.98, UV.x);
	float caps = smoothstep(0.82, 0.99, crest) * 0.22;
	col = mix(col, vec3(1.0), clamp(foam * 0.4 + caps, 0.0, 0.55));
	ALBEDO = col;
	ROUGHNESS = 0.30;
	METALLIC = 0.08;
	SPECULAR = 0.35;
}
"""
	var sea_mat := ShaderMaterial.new()
	sea_mat.shader = sh
	sea.material_override = sea_mat
	parent.add_child(sea)
	# Orilla: franja de espuma y arena mojada
	Character.box(parent, Vector3(3.2, 0.05, 180), Vector3(-18.6, 0.06, 0), Character.mat(Color(0.96, 0.98, 0.96, 0.85), 0.6))
	Character.box(parent, Vector3(2.6, 0.04, 180), Vector3(-15.8, 0.04, 0), Character.mat(Color(0.82, 0.70, 0.50), 0.55))
	# Avenida hotelera con asfalto PBR, aceras y farolas
	_static(parent, Vector3(8, 0.10, 180), Vector3(24, 0.03, 0), _pbr("asfalto", Color(0.55, 0.57, 0.62), Vector3(3, 60, 3)))
	_static(parent, Vector3(2.4, 0.20, 180), Vector3(18.8, 0.10, 0), _pbr("acera", Color(1.02, 0.98, 0.92), Vector3(1, 60, 1)))
	_static(parent, Vector3(2.4, 0.20, 180), Vector3(29.2, 0.10, 0), _pbr("acera", Color(1.02, 0.98, 0.92), Vector3(1, 60, 1)))
	for i in range(20):
		Character.box(parent, Vector3(0.3, 0.02, 2.4), Vector3(24, 0.10, -84 + i * 8.8), Character.mat(Color(0.98, 0.90, 0.65), 0.8))
	var postes: Array = []
	var focos: Array = []
	for i in range(14):
		var lz := -78.0 + i * 12.0
		postes.append(_tf(Vector3(19.4, 2.6, lz), Vector3(0.14, 5.2, 0.14)))
		postes.append(_tf(Vector3(20.3, 5.15, lz), Vector3(1.9, 0.12, 0.12)))
		focos.append(_tf(Vector3(21.1, 5.05, lz), Vector3(0.55, 0.16, 0.30)))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	_multimesh(parent, postes, caja, Character.mat(Color(0.16, 0.30, 0.36), 0.5, 0.6))
	_multimesh(parent, focos, caja, Character.mat(Color(1.0, 0.85, 0.55), 0.4, 0, 0.8))
	# Almendrones CC0 circulando por la avenida
	_carro_cc0(parent, Vector3(21.8, 0.08, -38), 0.0, "carro1", Color(0.98, 0.45, 0.62))
	_carro_cc0(parent, Vector3(26.2, 0.08, -6), PI, "carro2", Color(0.10, 0.75, 0.72))
	_carro_cc0(parent, Vector3(21.8, 0.08, 28), 0.0, "carro2", Color(0.98, 0.80, 0.25))
	_carro_cc0(parent, Vector3(26.2, 0.08, 58), PI, "carro1", Color(0.55, 0.85, 0.55))
	# Hoteles con pared PBR pastel, balcones con baranda y letrero
	var hotel_cols := [Color(0.97, 0.96, 0.93), Color(0.72, 0.87, 0.97), Color(0.98, 0.89, 0.78), Color(0.82, 0.94, 0.90), Color(0.96, 0.82, 0.84)]
	var hotel_nombres := ["HOTEL AZUL", "HOTEL PLAYA", "HOTEL CORAL", "HOTEL BRISA", "HOTEL ARENA"]
	var barrotes: Array = []
	var pasamanos: Array = []
	for i in range(5):
		var z := -66.0 + i * 33.0
		var h := 20.0 + (i % 3) * 6.0
		var col: Color = hotel_cols[i % hotel_cols.size()]
		_static(parent, Vector3(17, h, 24), Vector3(43, h * 0.5, z),
			_pbr("pared", Color(clampf((col.r - 0.5) * 0.9 + 0.58, 0.0, 1.1), clampf((col.g - 0.5) * 0.9 + 0.58, 0.0, 1.1), clampf((col.b - 0.5) * 0.9 + 0.58, 0.0, 1.1)), Vector3(3, 3, 3)))
		Character.box(parent, Vector3(18, 0.7, 25), Vector3(43, h + 0.35, z), Character.mat(Color(0.10, 0.55, 0.72), 0.7))
		Character.box(parent, Vector3(0.5, 1.1, 24.6), Vector3(34.4, h - 0.4, z), Character.mat(Color(0.10, 0.55, 0.72), 0.7))
		var sign := Label3D.new()
		sign.text = hotel_nombres[i]
		sign.font_size = 192
		sign.pixel_size = 0.008
		sign.modulate = Color(0.05, 0.45, 0.62)
		sign.outline_size = 18
		sign.outline_modulate = Color(1, 1, 1, 0.9)
		sign.position = Vector3(34.1, h - 0.4, z)
		sign.rotation.y = -PI * 0.5
		parent.add_child(sign)
		for f in range(int(h / 3.2)):
			for c in range(6):
				var wy := 2.4 + f * 3.2
				var wz := z - 9.5 + c * 3.8
				var encendida := (i + f + c) % 5 == 0
				Character.box(parent, Vector3(0.14, 1.7, 2.2), Vector3(34.4, wy, wz),
					Character.mat(Color(0.98, 0.72, 0.38) if encendida else Color(0.12, 0.38, 0.58), 0.2, 0.45, 0.55 if encendida else 0.0))
				Character.box(parent, Vector3(1.1, 0.14, 2.9), Vector3(33.9, wy - 0.95, wz), Character.mat(Color(0.96, 0.96, 0.93), 0.85))
				for b in range(9):
					barrotes.append(_tf(Vector3(33.42, wy - 0.55, wz - 1.32 + b * 0.33), Vector3(0.04, 0.72, 0.04)))
				pasamanos.append(_tf(Vector3(33.42, wy - 0.18, wz), Vector3(0.07, 0.07, 2.85)))
		# Portal de entrada con toldo a rayas turquesa/blanco
		Character.box(parent, Vector3(0.3, 3.0, 5.2), Vector3(34.4, 1.5, z), Character.mat(Color(0.10, 0.32, 0.45), 0.2, 0.5))
		for t in range(7):
			Character.box(parent, Vector3(2.6, 0.14, 0.85), Vector3(33.2, 3.35, z - 2.55 + t * 0.85),
				Character.mat(Color(0.0, 0.72, 0.78) if t % 2 == 0 else Color(0.97, 0.97, 0.95), 0.8), Vector3(0, 0, deg_to_rad(14)))
	_multimesh(parent, barrotes, caja, Character.mat(Color(0.92, 0.94, 0.95), 0.45, 0.5))
	_multimesh(parent, pasamanos, caja, Character.mat(Color(0.10, 0.55, 0.72), 0.45, 0.4))
	print("VARADERO barrotes=", barrotes.size(), " pasamanos=", pasamanos.size())
	# Sombrillas, tumbonas y toallas en la arena
	var umb_cols := [Color(0.98, 0.35, 0.45), Color(0.0, 0.75, 0.80), Color(1.0, 0.75, 0.15), Color(0.55, 0.35, 0.95)]
	for i in range(22):
		var pos := Vector3(rng.randf_range(-14, 10), 0, rng.randf_range(-78, 78))
		if pos.x > -17.0 and pos.x < 17.0 and pos.z > 6.0 and pos.z < 40.0:
			pos.z -= 34.0 # zona de playa despejada: voleibol/torre/alquiler
		Character.cylinder(parent, 0.035, 0.045, 2.3, pos + Vector3(0, 1.15, 0), Character.mat(Color(0.92, 0.90, 0.85), 0.7))
		Character.cylinder(parent, 0.12, 1.65, 0.55, pos + Vector3(0, 2.45, 0), Character.mat(umb_cols[i % 4], 0.75))
		Character.sphere(parent, 0.16, pos + Vector3(0, 2.82, 0), Character.mat(Color(0.97, 0.97, 0.95), 0.7))
		Character.box(parent, Vector3(0.75, 0.16, 1.9), pos + Vector3(1.25, 0.28, 0.3), Character.mat(Color(0.96, 0.96, 0.94), 0.8), Vector3(0, rng.randf(), 0))
		Character.box(parent, Vector3(0.95, 0.05, 2.1), pos + Vector3(-1.1, 0.06, -0.4), Character.mat(umb_cols[(i + 1) % 4], 0.9), Vector3(0, rng.randf_range(-0.5, 0.5), 0))
	# Muelle de madera con baranda, catamaran y boyas
	_static(parent, Vector3(30, 0.35, 4.2), Vector3(-28, 1.05, -18), _pbr("pared", Color(0.62, 0.48, 0.34), Vector3(10, 1, 2)))
	var mpostes: Array = []
	for i in range(8):
		for side in [-1.95, 1.95]:
			mpostes.append(_tf(Vector3(-42 + i * 4.0, 1.75, -18 + side), Vector3(0.10, 1.1, 0.10)))
	_multimesh(parent, mpostes, caja, Character.mat(Color(0.45, 0.32, 0.20), 0.9))
	for side in [-1.95, 1.95]:
		Character.box(parent, Vector3(29, 0.10, 0.12), Vector3(-28, 2.32, -18 + side), Character.mat(Color(0.58, 0.42, 0.26), 0.9))
	for i in range(7):
		for side in [-1.7, 1.7]:
			Character.cylinder(parent, 0.16, 0.18, 1.6, Vector3(-41 + i * 4.4, 0.35, -18 + side), Character.mat(Color(0.45, 0.32, 0.20), 0.95))
	Character.box(parent, Vector3(5.5, 0.35, 7), Vector3(-44, 1.05, -18), _pbr("pared", Color(0.66, 0.52, 0.38), Vector3(2, 1, 2)))
	var barco := Node3D.new()
	barco.position = Vector3(-48, 0.1, -26)
	barco.rotation.y = deg_to_rad(24)
	parent.add_child(barco)
	for lado in [-1.3, 1.3]:
		Character.capsule(barco, 0.42, 6.4, Vector3(0, 0.25, lado), Character.mat(Color(0.96, 0.96, 0.94), 0.5), Vector3(0, 0, deg_to_rad(90)))
	Character.box(barco, Vector3(4.6, 0.22, 3.4), Vector3(0, 0.75, 0), Character.mat(Color(0.0, 0.72, 0.78), 0.7))
	Character.cylinder(barco, 0.06, 0.08, 6.4, Vector3(0.4, 3.9, 0), Character.mat(Color(0.85, 0.85, 0.82), 0.5, 0.6))
	Character.box(barco, Vector3(0.06, 4.6, 2.6), Vector3(-0.9, 3.6, 0), Character.mat(Color(0.97, 0.97, 0.95), 0.85), Vector3(0, 0, deg_to_rad(-8)))
	for i in range(6):
		Character.sphere(parent, 0.42, Vector3(-24.0 - (i % 2) * 3.0, 0.12, -66 + i * 22.0),
			Character.mat(Color(0.95, 0.30, 0.25) if i % 2 == 0 else Color(0.10, 0.70, 0.35), 0.6), Vector3(1, 0.8, 1))
	# Piscina con carriles y palmas CC0 reales (antes primitivas)
	Character.box(parent, Vector3(15, 0.30, 11), Vector3(14, 0.02, 44), _pbr("acera", Color(1.02, 0.99, 0.94), Vector3(4, 3, 4)))
	Character.box(parent, Vector3(14, 0.16, 10), Vector3(14, 0.16, 44), Character.mat(Color(0.10, 0.65, 0.88), 0.2, 0.25, 0.08))
	for i in range(4):
		Character.box(parent, Vector3(13.4, 0.03, 0.28), Vector3(14, 0.26, 40.6 + i * 2.3), Character.mat(Color(0.05, 0.30, 0.62), 0.6))
	for i in range(26):
		var pos := Vector3(rng.randf_range(-14, 17), 0, rng.randf_range(-80, 80))
		if pos.x > -17.0 and pos.x < 17.0 and pos.z > 6.0 and pos.z < 40.0:
			pos.z += 42.0
		_palma_cc0(parent, pos, rng.randf() * TAU, rng.randf_range(0.9, 1.25))
	# Vida de playa: torres, voleibol, alquiler y motos de agua
	_torre_salvavidas(parent, Vector3(-11, 0, 14))
	_torre_salvavidas(parent, Vector3(-11, 0, -48))
	_voleibol(parent, Vector3(0, 0, 22))
	_alquiler_playa(parent, Vector3(11.5, 0, 17))
	_moto_agua(parent, Vector3(-12.5, 0, 30), deg_to_rad(-32), Color(0.95, 0.30, 0.35))
	_moto_agua(parent, Vector3(-8.5, 0, 34.5), deg_to_rad(18), Color(0.05, 0.65, 0.85))
	_moto_agua(parent, Vector3(-13, 0, -34), deg_to_rad(-12), Color(1.0, 0.75, 0.15))
	# Banderas de seguridad en la orilla y boyas de la zona de bano
	for i in range(9):
		var fz := -64.0 + i * 16.0
		Character.cylinder(parent, 0.035, 0.045, 2.5, Vector3(-15.6, 1.25, fz), Character.mat(Color(0.95, 0.95, 0.93), 0.7))
		Character.box(parent, Vector3(0.05, 0.42, 0.95), Vector3(-15.6, 2.28, fz + 0.5), Character.mat(Color(0.92, 0.16, 0.18) if i % 2 == 0 else Color(1.0, 0.78, 0.12), 0.7))
	for i in range(31):
		Character.sphere(parent, 0.30, Vector3(-23.5, 0.10, -72.0 + i * 4.8), Character.mat(Color(1.0, 0.48, 0.08) if i % 2 == 0 else Color(0.97, 0.97, 0.95), 0.6), Vector3(1, 0.75, 1))
	print("VARADERO playa: 2 torres, voleibol, alquiler, 3 motos, 9 banderas, 31 boyas")
	_bohio(parent, Vector3(12, 0, -32), deg_to_rad(-90))
	_shop(parent, Vector3(16, 0, -4), deg_to_rad(-90))
	_drop(parent, Vector3(-8, 20, 34))

static func _garita_control(parent: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	parent.add_child(g)
	var pared := _pbr("pared", Color(1.02, 0.98, 0.88), Vector3(2, 2, 2))
	var oscuro := Character.mat(Color(0.14, 0.20, 0.26), 0.6, 0.3)
	var amarillo := Character.mat(Color(0.97, 0.78, 0.10), 0.6, 0.2)
	_colision(g, Vector3(2.7, 3.0, 2.7), Vector3(0, 1.5, 0))
	Character.box(g, Vector3(2.7, 3.0, 2.7), Vector3(0, 1.5, 0), pared)
	Character.box(g, Vector3(2.78, 0.55, 2.78), Vector3(0, 0.55, 0), amarillo)
	Character.box(g, Vector3(2.78, 0.22, 2.78), Vector3(0, 2.72, 0), Character.mat(Color(0.10, 0.42, 0.55), 0.65))
	Character.box(g, Vector3(3.4, 0.22, 3.4), Vector3(0, 3.18, 0), oscuro)
	Character.box(g, Vector3(3.0, 0.14, 3.0), Vector3(0, 3.36, 0), Character.mat(Color(0.35, 0.40, 0.44), 0.55, 0.5))
	# Ventanas al camino (-x) y al sur, con luz interior calida
	var cristal := Character.mat(Color(0.98, 0.76, 0.40), 0.25, 0.3, 0.55)
	Character.box(g, Vector3(0.10, 1.15, 2.0), Vector3(-1.38, 1.95, 0), cristal)
	Character.box(g, Vector3(1.7, 1.15, 0.10), Vector3(0, 1.95, 1.38), cristal)
	for dz in [-0.66, 0.0, 0.66]:
		Character.box(g, Vector3(0.14, 1.25, 0.09), Vector3(-1.40, 1.95, dz), oscuro)
	Character.box(g, Vector3(0.14, 0.09, 2.1), Vector3(-1.40, 1.95, 0), oscuro)
	Character.box(g, Vector3(0.10, 2.05, 0.92), Vector3(0.55, 1.05, -1.38), Character.mat(Color(0.12, 0.36, 0.46), 0.5, 0.4))
	# Letrero CONTROL de frente al camino y foco sobre la ventana
	Character.box(g, Vector3(0.12, 0.62, 2.5), Vector3(-1.42, 2.78, 0), oscuro)
	var sign := Label3D.new()
	sign.text = "CONTROL"
	sign.font_size = 128
	sign.pixel_size = 0.0038
	sign.modulate = Color(0.98, 0.82, 0.18)
	sign.outline_size = 10
	sign.outline_modulate = Color(0.05, 0.08, 0.10, 0.9)
	sign.position = Vector3(-1.52, 2.78, 0)
	sign.rotation.y = -PI * 0.5
	g.add_child(sign)
	Character.box(g, Vector3(0.34, 0.18, 0.5), Vector3(-1.55, 2.42, 0), Character.mat(Color(1.0, 0.88, 0.60), 0.4, 0.2, 0.9))
	# Cascos de obrero colgados junto a la puerta
	for i in range(3):
		Character.sphere(g, 0.21, Vector3(-0.75 + i * 0.52, 1.62, -1.42), amarillo, Vector3(1, 0.62, 0.55))
	# Barrera levantada a rayas sobre la entrada, con contrapeso
	Character.box(g, Vector3(0.55, 1.15, 0.55), Vector3(-2.3, 0.58, 2.1), amarillo)
	Character.box(g, Vector3(0.60, 0.28, 0.60), Vector3(-2.3, 0.95, 2.1), oscuro)
	_colision(g, Vector3(0.6, 1.2, 0.6), Vector3(-2.3, 0.6, 2.1))
	var ang := deg_to_rad(47.0)
	for i in range(5):
		var d := 0.55 + i * 0.92
		Character.box(g, Vector3(0.92, 0.17, 0.17),
			Vector3(-2.3 - cos(ang) * d, 1.18 + sin(ang) * d, 2.1),
			Character.mat(Color(0.92, 0.18, 0.16) if i % 2 == 0 else Color(0.97, 0.97, 0.95), 0.6),
			Vector3(0, 0, -ang))
	Character.box(g, Vector3(0.7, 0.5, 0.4), Vector3(-1.85, 0.92, 2.1), oscuro)
	# Semaforo de garita: rojo/verde en poste
	Character.cylinder(g, 0.06, 0.07, 2.6, Vector3(-2.3, 1.3, -1.9), oscuro)
	Character.box(g, Vector3(0.34, 0.85, 0.34), Vector3(-2.3, 2.75, -1.9), oscuro)
	Character.sphere(g, 0.13, Vector3(-2.49, 2.95, -1.9), Character.mat(Color(0.95, 0.20, 0.16), 0.4, 0, 0.8), Vector3(0.5, 1, 1))
	Character.sphere(g, 0.13, Vector3(-2.49, 2.55, -1.9), Character.mat(Color(0.15, 0.85, 0.35), 0.4, 0, 0.9), Vector3(0.5, 1, 1))
	# Conos naranjas alineados hacia la carretera y cartel PARE
	for i in range(5):
		var cp := Vector3(-3.6 - (i % 2) * 0.7, 0, -3.4 + i * 1.7)
		Character.cylinder(g, 0.05, 0.30, 0.78, cp + Vector3(0, 0.39, 0), Character.mat(Color(0.98, 0.45, 0.08), 0.7))
		Character.cylinder(g, 0.17, 0.22, 0.20, cp + Vector3(0, 0.42, 0), Character.mat(Color(0.97, 0.97, 0.95), 0.7))
		Character.box(g, Vector3(0.62, 0.06, 0.62), cp + Vector3(0, 0.03, 0), Character.mat(Color(0.85, 0.38, 0.06), 0.8))
	Character.cylinder(g, 0.05, 0.06, 2.3, Vector3(-3.2, 1.15, 4.6), Character.mat(Color(0.55, 0.58, 0.60), 0.5, 0.6))
	Character.box(g, Vector3(0.08, 0.95, 0.95), Vector3(-3.2, 2.45, 4.6), Character.mat(Color(0.88, 0.14, 0.14), 0.6), Vector3(0, 0, deg_to_rad(45)))
	var pare := Label3D.new()
	pare.text = "PARE"
	pare.font_size = 96
	pare.pixel_size = 0.0032
	pare.modulate = Color(0.98, 0.98, 0.96)
	pare.position = Vector3(-3.30, 2.45, 4.6)
	pare.rotation.y = -PI * 0.5
	g.add_child(pare)

static func _taller_juragua(parent: Node3D, pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)
	var pared := _pbr("pared", Color(0.92, 0.90, 0.84), Vector3(4, 2, 4))
	var acero := Character.mat(Color(0.30, 0.38, 0.44), 0.5, 0.65)
	var oscuro := Character.mat(Color(0.16, 0.18, 0.20), 0.8, 0.3)
	var amarillo := Character.mat(Color(0.97, 0.78, 0.10), 0.6, 0.2)
	# Losa de concreto con manchas de aceite
	Character.box(t, Vector3(8.6, 0.16, 12.4), Vector3(0, 0.08, 0), _pbr("acera", Color(0.96, 0.94, 0.90), Vector3(4, 5, 4)))
	for i in range(4):
		Character.sphere(t, 0.85, Vector3(-2.2 + i * 1.5, 0.17, -3.4 + (i % 2) * 4.6), oscuro, Vector3(1, 0.05, 0.8))
	# Fondo y laterales; frente abierto al camino (-x)
	_static(t, Vector3(0.35, 4.4, 11.4), Vector3(3.4, 2.2, 0), pared)
	for lado in [-1.0, 1.0]:
		_static(t, Vector3(7.0, 4.4, 0.35), Vector3(0, 2.2, lado * 5.6), pared)
		Character.box(t, Vector3(7.1, 0.6, 0.42), Vector3(0, 0.55, lado * 5.6), amarillo)
	Character.box(t, Vector3(0.12, 3.6, 10.8), Vector3(3.18, 2.0, 0), Character.mat(Color(0.24, 0.26, 0.28), 0.95))
	for pz in [-5.4, -1.8, 1.8, 5.4]:
		Character.box(t, Vector3(0.30, 4.6, 0.30), Vector3(-3.4, 2.3, pz), acero)
		_colision(t, Vector3(0.34, 4.6, 0.34), Vector3(-3.4, 2.3, pz))
	# Techo de zinc inclinado por planchas y fascia con letrero
	for i in range(9):
		Character.box(t, Vector3(8.4, 0.12, 1.42), Vector3(0, 4.85, -5.7 + i * 1.42),
			Character.mat(Color(0.62, 0.70, 0.74) if i % 2 == 0 else Color(0.52, 0.62, 0.68), 0.45, 0.65),
			Vector3(0, 0, deg_to_rad(7)))
	Character.box(t, Vector3(0.16, 0.95, 11.6), Vector3(-3.85, 4.55, 0), Character.mat(Color(0.10, 0.34, 0.46), 0.6, 0.3))
	var sign := Label3D.new()
	sign.text = "TALLER · JURAGUÁ"
	sign.font_size = 128
	sign.pixel_size = 0.0042
	sign.modulate = Color(0.98, 0.95, 0.85)
	sign.outline_size = 12
	sign.outline_modulate = Color(0.04, 0.10, 0.14, 0.9)
	sign.position = Vector3(-3.98, 4.55, 0)
	sign.rotation.y = -PI * 0.5
	t.add_child(sign)
	# Banco de trabajo con tornillo, herramientas y lampara
	_colision(t, Vector3(1.1, 1.05, 6.4), Vector3(2.35, 0.55, -1.6))
	Character.box(t, Vector3(1.15, 0.14, 6.4), Vector3(2.35, 1.08, -1.6), _pbr("pared", Color(0.80, 0.60, 0.38), Vector3(1, 3, 1)))
	Character.box(t, Vector3(0.95, 0.95, 6.1), Vector3(2.4, 0.52, -1.6), Character.mat(Color(0.16, 0.42, 0.52), 0.6, 0.4))
	for i in range(5):
		Character.box(t, Vector3(0.06, 0.16, 1.0), Vector3(1.90, 0.78, -4.1 + i * 1.25), acero)
	Character.box(t, Vector3(0.5, 0.42, 0.5), Vector3(2.2, 1.36, -4.2), oscuro)
	Character.cylinder(t, 0.05, 0.05, 0.85, Vector3(2.2, 1.55, -4.2), acero, Vector3(deg_to_rad(90), 0, 0))
	for i in range(7):
		Character.box(t, Vector3(0.07, 0.55, 0.13), Vector3(3.08, 2.75, -4.3 + i * 0.62),
			Character.mat(Color(0.80, 0.82, 0.84), 0.35, 0.8), Vector3(0, 0, deg_to_rad((i % 3 - 1) * 9.0)))
		Character.sphere(t, 0.11, Vector3(3.08, 3.08, -4.3 + i * 0.62), acero, Vector3(0.5, 1, 1))
	Character.cylinder(t, 0.04, 0.04, 1.5, Vector3(2.5, 3.9, -1.6), oscuro, Vector3(0, 0, deg_to_rad(28)))
	Character.cylinder(t, 0.16, 0.34, 0.34, Vector3(2.05, 3.25, -1.6), amarillo)
	Character.sphere(t, 0.15, Vector3(2.05, 3.08, -1.6), Character.mat(Color(1.0, 0.90, 0.62), 0.4, 0, 1.0))
	# Estante con bidones y cajas de repuestos
	for nivel in range(3):
		Character.box(t, Vector3(0.8, 0.08, 3.6), Vector3(2.75, 0.75 + nivel * 0.95, 3.4), acero)
	for lado in [-1.7, 1.7]:
		Character.box(t, Vector3(0.8, 2.9, 0.10), Vector3(2.75, 1.45, 3.4 + lado), acero)
	var bidon_cols := [Color(0.88, 0.22, 0.18), Color(0.12, 0.45, 0.78), Color(0.97, 0.78, 0.10), Color(0.15, 0.65, 0.40)]
	for nivel in range(3):
		for i in range(4):
			if nivel == 2 and i == 3:
				continue
			Character.cylinder(t, 0.24, 0.24, 0.62, Vector3(2.75, 1.12 + nivel * 0.95, 2.15 + i * 0.85),
				Character.mat(bidon_cols[(i + nivel) % 4], 0.55, 0.35))
	# Neumaticos apilados y apoyados (cobertura baja)
	_colision(t, Vector3(1.15, 1.5, 1.15), Vector3(-2.5, 0.75, 4.4))
	for i in range(4):
		Character.torus(t, 0.34, 0.56, Vector3(-2.5, 0.30 + i * 0.34, 4.4), oscuro, Vector3(deg_to_rad(90), 0, 0))
	for i in range(3):
		Character.torus(t, 0.34, 0.56, Vector3(-3.1, 0.56, 2.5 - i * 0.75), oscuro, Vector3(0, deg_to_rad(90), deg_to_rad(8)))
		Character.cylinder(t, 0.30, 0.30, 0.10, Vector3(-3.1, 0.56, 2.5 - i * 0.75), acero, Vector3(0, 0, deg_to_rad(90)))
	# Soldadora con cable, extintor y carretilla
	Character.box(t, Vector3(0.85, 0.95, 0.65), Vector3(0.6, 0.62, 4.6), Character.mat(Color(0.88, 0.45, 0.10), 0.6, 0.35))
	Character.box(t, Vector3(0.6, 0.4, 0.08), Vector3(0.6, 0.85, 4.24), oscuro)
	Character.sphere(t, 0.07, Vector3(0.45, 0.92, 4.18), Character.mat(Color(0.95, 0.25, 0.18), 0.4, 0, 0.8))
	Character.torus(t, 0.30, 0.42, Vector3(1.35, 0.45, 4.6), oscuro, Vector3(0, deg_to_rad(90), 0))
	Character.cylinder(t, 0.17, 0.17, 0.72, Vector3(-3.0, 0.52, -5.0), Character.mat(Color(0.88, 0.16, 0.14), 0.5, 0.35))
	Character.cylinder(t, 0.05, 0.05, 0.30, Vector3(-3.0, 1.02, -5.0), oscuro, Vector3(0, 0, deg_to_rad(24)))
	var carr := Node3D.new()
	carr.position = Vector3(-1.8, 0, -4.3)
	carr.rotation.y = deg_to_rad(-24)
	t.add_child(carr)
	Character.box(carr, Vector3(1.5, 0.42, 0.95), Vector3(0, 0.62, 0), Character.mat(Color(0.15, 0.55, 0.35), 0.6, 0.4), Vector3(0, 0, deg_to_rad(-7)))
	Character.cylinder(carr, 0.30, 0.30, 0.12, Vector3(-0.72, 0.30, 0), oscuro, Vector3(deg_to_rad(90), 0, 0))
	for lado in [-0.34, 0.34]:
		Character.cylinder(carr, 0.035, 0.035, 1.25, Vector3(0.85, 0.55, lado), acero, Vector3(0, 0, deg_to_rad(96)))
		Character.cylinder(carr, 0.04, 0.04, 0.55, Vector3(0.42, 0.27, lado), acero)
	Character.sphere(carr, 0.42, Vector3(-0.1, 0.92, 0), Character.mat(Color(0.62, 0.58, 0.52), 0.95), Vector3(1.25, 0.55, 0.95))
	# Polipasto: viga, cadena y bloque de motor colgando
	Character.box(t, Vector3(6.8, 0.30, 0.34), Vector3(0, 4.25, 0.6), amarillo)
	Character.box(t, Vector3(0.55, 0.5, 0.55), Vector3(-1.1, 3.95, 0.6), oscuro)
	Character.cylinder(t, 0.035, 0.035, 1.5, Vector3(-1.1, 3.0, 0.6), oscuro)
	Character.box(t, Vector3(0.95, 0.75, 0.70), Vector3(-1.1, 1.95, 0.6), Character.mat(Color(0.36, 0.42, 0.46), 0.45, 0.7))
	for i in range(4):
		Character.cylinder(t, 0.13, 0.13, 0.30, Vector3(-1.42 + i * 0.22, 2.42, 0.6), acero)
	# Barriles y cajas de piezas en la entrada del taller
	for i in range(3):
		Character.cylinder(t, 0.44, 0.44, 1.2, Vector3(-3.9, 0.6, -2.6 + i * 1.0),
			Character.mat(bidon_cols[i % 4], 0.55, 0.4))
		Character.cylinder(t, 0.46, 0.46, 0.16, Vector3(-3.9, 0.92, -2.6 + i * 1.0), oscuro)
	_colision(t, Vector3(1.0, 1.2, 3.0), Vector3(-3.9, 0.6, -1.6))
	for i in range(3):
		Character.box(t, Vector3(0.95, 0.62, 0.95), Vector3(-2.9, 0.31 + int(i / 2) * 0.64, -5.9 + (i % 2) * 1.0),
			_pbr("pared", Color(0.82, 0.64, 0.42), Vector3(1, 1, 1)), Vector3(0, deg_to_rad(i * 9.0), 0))

static func _build_juragua(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Suelo industrial con grano PBR (antes gris plano) y manchas de hierba seca
	_static(parent, Vector3(130, 1, 180), Vector3(0, -0.5, 0), _pbr("asfalto", Color(0.62, 0.68, 0.56), Vector3(40, 56, 40)))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 10
	esfera.rings = 6
	var manchas: Array = []
	var manchas_col: Array = []
	for i in range(150):
		var mp := Vector3(rng.randf_range(-56, 56), 0.03, rng.randf_range(-82, 58))
		if absf(mp.x) < 7.0:
			continue
		var esc := rng.randf_range(2.5, 7.0)
		manchas.append(_tf(mp, Vector3(esc, 0.06, esc * rng.randf_range(0.6, 1.0)), Vector3(0, rng.randf() * TAU, 0)))
		manchas_col.append(Color(0.34, 0.44, 0.20) if i % 2 == 0 else Color(0.52, 0.54, 0.34))
	_multimesh(parent, manchas, esfera, Character.mat(Color.WHITE, 0.97), manchas_col)
	# Bahia de Cienfuegos animada con shader, muelle y boyas
	var bahia := MeshInstance3D.new()
	var bahia_mesh := PlaneMesh.new()
	bahia_mesh.size = Vector2(140, 40)
	bahia_mesh.subdivide_width = 40
	bahia_mesh.subdivide_depth = 14
	bahia.mesh = bahia_mesh
	bahia.position = Vector3(0, -0.10, 80)
	var bsh := Shader.new()
	bsh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
varying float crest;
void vertex() {
	float w = sin(VERTEX.x * 0.32 + TIME * 1.5) * 0.10 + cos(VERTEX.z * 0.45 + TIME * 1.1) * 0.08;
	VERTEX.y += w;
	crest = w / 0.18;
}
void fragment() {
	vec3 col = mix(vec3(0.04, 0.36, 0.55), vec3(0.10, 0.72, 0.74), UV.y);
	float band = sin(UV.y * 70.0 + TIME * 2.0 + sin(UV.x * 80.0) * 1.4) * 0.5 + 0.5;
	float foam = smoothstep(0.88, 0.995, band) * smoothstep(0.72, 0.98, UV.y);
	float caps = smoothstep(0.82, 0.99, crest) * 0.20;
	col = mix(col, vec3(1.0), clamp(foam * 0.45 + caps, 0.0, 0.55));
	ALBEDO = col;
	ROUGHNESS = 0.28;
	SPECULAR = 0.4;
}
"""
	var bahia_mat := ShaderMaterial.new()
	bahia_mat.shader = bsh
	bahia.material_override = bahia_mat
	parent.add_child(bahia)
	Character.box(parent, Vector3(130, 0.5, 2.2), Vector3(0, 0.25, 61.5), _pbr("acera", Color(1.0, 0.98, 0.94), Vector3(40, 1, 1)))
	_static(parent, Vector3(4.2, 0.35, 26), Vector3(-24, 0.75, 72), _pbr("pared", Color(0.62, 0.48, 0.34), Vector3(2, 1, 10)))
	for i in range(6):
		Character.sphere(parent, 0.42, Vector3(-44 + i * 17.0, 0.10, 74 + (i % 2) * 7.0),
			Character.mat(Color(0.95, 0.30, 0.25) if i % 2 == 0 else Color(0.10, 0.70, 0.35), 0.6), Vector3(1, 0.8, 1))
	# Carretera central PBR con aceras, lineas, farolas y almendrones CC0
	_static(parent, Vector3(9, 0.10, 150), Vector3(0, 0.03, -8), _pbr("asfalto", Color(0.52, 0.54, 0.60), Vector3(3, 60, 3)))
	for lado in [-5.6, 5.6]:
		_static(parent, Vector3(2.2, 0.20, 150), Vector3(lado, 0.10, -8), _pbr("acera", Color(1.02, 0.98, 0.92), Vector3(1, 55, 1)))
	for i in range(17):
		Character.box(parent, Vector3(0.32, 0.02, 2.6), Vector3(0, 0.10, -76 + i * 8.6), Character.mat(Color(0.98, 0.85, 0.30), 0.8))
	var postes: Array = []
	var focos: Array = []
	for i in range(12):
		var lz := -72.0 + i * 12.5
		var lx := -5.4 if i % 2 == 0 else 5.4
		var dir := 1.0 if i % 2 == 0 else -1.0
		postes.append(_tf(Vector3(lx, 2.6, lz), Vector3(0.14, 5.2, 0.14)))
		postes.append(_tf(Vector3(lx + dir * 0.9, 5.15, lz), Vector3(1.9, 0.12, 0.12)))
		focos.append(_tf(Vector3(lx + dir * 1.7, 5.05, lz), Vector3(0.55, 0.16, 0.30)))
	_multimesh(parent, postes, caja, Character.mat(Color(0.20, 0.26, 0.30), 0.5, 0.6))
	_multimesh(parent, focos, caja, Character.mat(Color(1.0, 0.85, 0.55), 0.4, 0, 0.8))
	_carro_cc0(parent, Vector3(-2.2, 0.08, -26), 0.0, "carro1", Color(0.85, 0.72, 0.30))
	_carro_cc0(parent, Vector3(2.2, 0.08, 6), PI, "carro2", Color(0.45, 0.62, 0.55))
	_carro_cc0(parent, Vector3(-2.2, 0.08, 42), 0.0, "carro2", Color(0.78, 0.42, 0.35))
	# Edificio del reactor: pared PBR, juntas de paneles, ventanas y puerta
	_static(parent, Vector3(30, 13, 30), Vector3(-30, 6.5, -48), _pbr("pared", Color(0.98, 0.97, 0.92), Vector3(6, 3, 6)))
	var juntas: Array = []
	for i in range(9):
		juntas.append(_tf(Vector3(-42 + i * 3.0, 6.5, -32.92), Vector3(0.14, 12.6, 0.10)))
	for f in range(4):
		juntas.append(_tf(Vector3(-30, 2.2 + f * 3.2, -32.92), Vector3(29.6, 0.14, 0.10)))
	_multimesh(parent, juntas, caja, Character.mat(Color(0.42, 0.44, 0.44), 0.9))
	var vent_reactor: Array = []
	var vent_reactor_col: Array = []
	for f in range(3):
		for c in range(8):
			if f == 0 and c in [3, 4]:
				continue
			vent_reactor.append(_tf(Vector3(-41 + c * 3.15, 3.4 + f * 3.4, -32.90), Vector3(1.9, 1.7, 0.12)))
			vent_reactor_col.append(Color(0.98, 0.74, 0.38) if (f + c) % 4 == 0 else Color(0.10, 0.20, 0.30))
	_multimesh(parent, vent_reactor, caja, Character.mat(Color.WHITE, 0.3, 0.4), vent_reactor_col)
	Character.box(parent, Vector3(4.6, 4.4, 0.3), Vector3(-30, 2.2, -32.85), Character.mat(Color(0.16, 0.34, 0.42), 0.45, 0.6))
	Character.box(parent, Vector3(0.16, 4.4, 0.34), Vector3(-30, 2.2, -32.82), Character.mat(Color(0.95, 0.75, 0.10), 0.5, 0.4))
	# Cupula inconclusa con anillos, franja de peligro y simbolo radiactivo
	Character.sphere(parent, 13.5, Vector3(-30, 13.0, -48), _pbr("pared", Color(1.02, 1.0, 0.96), Vector3(8, 5, 8)), Vector3(1, 0.78, 1))
	for anillo in range(3):
		var ay := 15.2 + anillo * 2.9
		var ar := 12.9 - anillo * 2.6
		Character.torus(parent, ar - 0.28, ar + 0.28, Vector3(-30, ay, -48), Character.mat(Color(0.55, 0.57, 0.56), 0.7, 0.3))
	Character.cylinder(parent, 13.8, 14.2, 1.2, Vector3(-30, 12.6, -48), Character.mat(Color(0.95, 0.75, 0.10), 0.65))
	var peligro: Array = []
	var peligro_col: Array = []
	for i in range(36):
		var ang := TAU * float(i) / 36.0
		peligro.append(_tf(Vector3(-30 + cos(ang) * 14.05, 12.6, -48 + sin(ang) * 14.05), Vector3(2.2, 1.25, 0.30), Vector3(0, -ang + PI * 0.5, 0)))
		peligro_col.append(Color(0.12, 0.12, 0.13) if i % 2 == 0 else Color(0.97, 0.78, 0.08))
	_multimesh(parent, peligro, caja, Character.mat(Color.WHITE, 0.65), peligro_col)
	Character.cylinder(parent, 1.1, 1.4, 7, Vector3(-30, 25.5, -48), _pbr("pared", Color(0.80, 0.80, 0.78), Vector3(2, 2, 2)))
	Character.sphere(parent, 0.55, Vector3(-30, 29.4, -48), Character.mat(Color(0.95, 0.25, 0.20), 0.4, 0, 0.9))
	var sign := Label3D.new()
	sign.text = "JURAGUÁ"
	sign.font_size = 256
	sign.pixel_size = 0.009
	sign.modulate = Color(0.10, 0.16, 0.22)
	sign.outline_size = 20
	sign.outline_modulate = Color(0.97, 0.80, 0.15, 0.95)
	sign.position = Vector3(-30, 10.6, -32.80)
	parent.add_child(sign)
	var sub := Label3D.new()
	sub.text = "CENTRAL NUCLEAR · CIENFUEGOS"
	sub.font_size = 96
	sub.pixel_size = 0.0048
	sub.modulate = Color(0.30, 0.34, 0.36)
	sub.position = Vector3(-30, 8.9, -32.80)
	parent.add_child(sub)
	# Simbolo radiactivo geometrico sobre la puerta
	Character.cylinder(parent, 1.55, 1.55, 0.16, Vector3(-30, 6.4, -32.82), Character.mat(Color(0.97, 0.80, 0.08), 0.55), Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(parent, 0.34, 0.34, 0.22, Vector3(-30, 6.4, -32.80), Character.mat(Color(0.10, 0.10, 0.11), 0.6), Vector3(deg_to_rad(90), 0, 0))
	for i in range(3):
		var ang := deg_to_rad(90.0 + i * 120.0)
		Character.box(parent, Vector3(0.62, 1.05, 0.20), Vector3(-30 + cos(ang) * 0.92, 6.4 + sin(ang) * 0.92, -32.80),
			Character.mat(Color(0.10, 0.10, 0.11), 0.6), Vector3(0, 0, ang - PI * 0.5))
	# Torres de enfriamiento PBR con boca oscura, anillos y vapor
	for pos in [Vector3(30, 0, -56), Vector3(46, 0, -34)]:
		Character.cylinder(parent, 6.5, 9.5, 24, pos + Vector3(0, 12, 0), _pbr("pared", Color(1.0, 0.99, 0.95), Vector3(7, 5, 7)))
		Character.cylinder(parent, 6.1, 6.1, 0.5, pos + Vector3(0, 23.9, 0), Character.mat(Color(0.10, 0.13, 0.16), 0.95))
		Character.torus(parent, 6.2, 6.9, pos + Vector3(0, 24.1, 0), Character.mat(Color(0.95, 0.75, 0.10), 0.65))
		for anillo in range(3):
			var ay := 6.0 + anillo * 6.0
			var ar := 8.9 - anillo * 0.85
			Character.torus(parent, ar - 0.16, ar + 0.16, pos + Vector3(0, ay, 0), Character.mat(Color(0.50, 0.52, 0.52), 0.85))
		for v in range(5):
			var vapor_mat := Character.mat(Color(0.97, 0.98, 0.99, 0.42 - v * 0.055), 0.95)
			vapor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var vapor := Character.sphere(parent, 2.2 + v * 0.75, pos + Vector3(v * 0.9, 25.6 + v * 1.9, -v * 0.4),
				vapor_mat, Vector3(1, 0.72, 1))
			vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Chimeneas de ladrillo PBR con bandas y humo
	for pos in [Vector3(18, 0, -70), Vector3(-52, 0, -18)]:
		Character.cylinder(parent, 1.5, 2.3, 30, pos + Vector3(0, 15, 0), _pbr("pared", Color(1.05, 0.55, 0.40), Vector3(3, 8, 3)))
		for banda in range(4):
			Character.cylinder(parent, 1.95 - banda * 0.16, 1.98 - banda * 0.16, 1.5, pos + Vector3(0, 6 + banda * 7.0, 0),
				Character.mat(Color(0.94, 0.93, 0.90), 0.85))
		Character.cylinder(parent, 1.65, 1.65, 2.2, pos + Vector3(0, 29, 0), Character.mat(Color(0.92, 0.92, 0.90), 0.85))
		for v in range(4):
			var humo_mat := Character.mat(Color(0.88, 0.89, 0.90, 0.40 - v * 0.06), 0.95)
			humo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var humo := Character.sphere(parent, 1.3 + v * 0.65, pos + Vector3(v * 1.1, 31.2 + v * 1.8, -v * 0.5),
				humo_mat, Vector3(1, 0.75, 1))
			humo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ciudad Nuclear: bloques PBR con balcones, ropa tendida y tanques en azotea
	var bloque_cols := [Color(0.96, 0.90, 0.78), Color(0.82, 0.88, 0.90), Color(0.94, 0.82, 0.74), Color(0.86, 0.92, 0.82)]
	var barrotes: Array = []
	var ropa: Array = []
	var ropa_col: Array = []
	var ropa_cols := [Color(0.95, 0.35, 0.45), Color(0.15, 0.65, 0.85), Color(0.97, 0.97, 0.95), Color(0.98, 0.78, 0.20), Color(0.35, 0.80, 0.45)]
	for i in range(6):
		var pos := Vector3(-42 + (i % 3) * 20.0, 0, 18 + int(i / 3) * 30.0)
		if i >= 3:
			pos.x += 52.0
		var h := 15.0 + (i % 3) * 4.0
		var col: Color = bloque_cols[i % bloque_cols.size()]
		_static(parent, Vector3(16, h, 11), pos + Vector3(0, h * 0.5, 0),
			_pbr("pared", Color(col.r + 0.18, col.g + 0.18, col.b + 0.18), Vector3(4, 4, 3)))
		Character.box(parent, Vector3(16.8, 0.6, 11.8), pos + Vector3(0, h + 0.3, 0), Character.mat(Color(0.45, 0.47, 0.48), 0.9))
		for tanque in range(3):
			Character.cylinder(parent, 0.85, 0.85, 1.5, pos + Vector3(-5.5 + tanque * 5.5, h + 1.35, -2.5), Character.mat(Color(0.10, 0.45, 0.70), 0.55, 0.25))
		for f in range(int(h / 3.0)):
			for c in range(5):
				var wx: float = pos.x - 6 + c * 3.0
				var wy := 2.2 + f * 3.0
				var lit := (f + c + i) % 5 == 0
				Character.box(parent, Vector3(1.7, 1.5, 0.12), Vector3(wx, wy, pos.z + 5.56),
					Character.mat(Color(0.95, 0.80, 0.35) if lit else Color(0.10, 0.18, 0.26), 0.3, 0.4, 0.5 if lit else 0.0))
				if c % 2 == 0:
					Character.box(parent, Vector3(2.5, 0.14, 1.05), Vector3(wx, wy - 0.92, pos.z + 6.05), Character.mat(Color(0.92, 0.90, 0.86), 0.9))
					for b in range(7):
						barrotes.append(_tf(Vector3(wx - 1.08 + b * 0.36, wy - 0.48, pos.z + 6.52), Vector3(0.04, 0.78, 0.04)))
					barrotes.append(_tf(Vector3(wx, wy - 0.10, pos.z + 6.52), Vector3(2.5, 0.06, 0.06)))
					if (f + c + i) % 3 == 0:
						for r in range(3):
							ropa.append(_tf(Vector3(wx - 0.75 + r * 0.75, wy - 0.55, pos.z + 6.60), Vector3(0.58, 0.78, 0.05), Vector3(0, 0, deg_to_rad(rng.randf_range(-5, 5)))))
							ropa_col.append(ropa_cols[(i + f + r) % ropa_cols.size()])
	_multimesh(parent, barrotes, caja, Character.mat(Color(0.35, 0.42, 0.46), 0.5, 0.55))
	_multimesh(parent, ropa, caja, Character.mat(Color.WHITE, 0.92), ropa_col)
	print("JURAGUA barrotes=", barrotes.size(), " ropa=", ropa.size(), " manchas=", manchas.size())
	# Contenedores con corrugado (costillas MultiMesh) como cobertura alta
	var cont_cols := [Color(0.85, 0.25, 0.20), Color(0.10, 0.45, 0.75), Color(0.10, 0.65, 0.40), Color(0.95, 0.60, 0.10)]
	var costillas: Array = []
	var costillas_col: Array = []
	for i in range(18):
		var pos := Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-72, 52))
		if pos.x > 5.0 and pos.x < 28.0 and pos.z > -11.0 and pos.z < 13.0:
			pos.z -= 26.0 # claro de garita/taller
		if absf(pos.x) < 11.0:
			pos.x += 16.0 * signf(pos.x + 0.1)
		var rot_y := rng.randf_range(-0.25, 0.25)
		var levels := 1 + (i % 3)
		for lv in range(levels):
			var cy := 1.3 + lv * 2.62
			_static(parent, Vector3(6.2, 2.6, 2.5), pos + Vector3(0, cy, 0),
				Character.mat(cont_cols[(i + lv) % 4], 0.62, 0.45), rot_y)
			for k in range(11):
				for lado in [-1.28, 1.28]:
					var lx := -2.75 + k * 0.55
					var wx2: float = pos.x + lx * cos(rot_y) + lado * sin(rot_y)
					var wz2: float = pos.z - lx * sin(rot_y) + lado * cos(rot_y)
					costillas.append(_tf(Vector3(wx2, cy, wz2), Vector3(0.16, 2.45, 0.10), Vector3(0, rot_y, 0)))
					costillas_col.append(cont_cols[(i + lv) % 4].darkened(0.22))
	_multimesh(parent, costillas, caja, Character.mat(Color.WHITE, 0.62, 0.45), costillas_col)
	# Grua de celosia con pluma, contrapeso, cable y contenedor colgando
	var crane := Node3D.new()
	crane.position = Vector3(22, 0, 8)
	parent.add_child(crane)
	var amarillo := Character.mat(Color(0.95, 0.70, 0.10), 0.55, 0.5)
	for dx in [-0.85, 0.85]:
		for dz in [-0.85, 0.85]:
			Character.box(crane, Vector3(0.24, 22, 0.24), Vector3(dx, 11, dz), amarillo)
	var travesanos: Array = []
	for nivel in range(11):
		var ty := 1.0 + nivel * 2.0
		for lado in [-0.85, 0.85]:
			travesanos.append(_tf(Vector3(0, ty, lado), Vector3(1.95, 0.14, 0.14)))
			travesanos.append(_tf(Vector3(lado, ty, 0), Vector3(0.14, 0.14, 1.95)))
			travesanos.append(_tf(Vector3(0, ty + 1.0, lado), Vector3(2.55, 0.11, 0.11), Vector3(0, 0, deg_to_rad(38))))
	_multimesh(crane, travesanos, caja, amarillo)
	Character.box(crane, Vector3(2.6, 2.2, 2.4), Vector3(0, 23.1, 0), Character.mat(Color(0.16, 0.34, 0.42), 0.4, 0.4))
	Character.box(crane, Vector3(21, 0.35, 0.35), Vector3(-6.5, 24.6, -0.55), amarillo)
	Character.box(crane, Vector3(21, 0.35, 0.35), Vector3(-6.5, 24.6, 0.55), amarillo)
	Character.box(crane, Vector3(21, 0.28, 0.28), Vector3(-6.5, 23.5, 0), amarillo)
	var pluma: Array = []
	for k in range(15):
		pluma.append(_tf(Vector3(-16.5 + k * 1.4, 24.05, 0), Vector3(0.12, 1.35, 1.25), Vector3(0, 0, deg_to_rad(30))))
	_multimesh(crane, pluma, caja, amarillo)
	Character.box(crane, Vector3(3.2, 3.4, 2.2), Vector3(5.6, 23.4, 0), Character.mat(Color(0.35, 0.37, 0.38), 0.8, 0.3))
	Character.cylinder(crane, 0.035, 0.035, 11, Vector3(-15, 18.2, 0), Character.mat(Color(0.15, 0.15, 0.16), 0.6, 0.7))
	_static(crane, Vector3(6.2, 2.6, 2.5), Vector3(-15, 11.3, 0), Character.mat(Color(0.10, 0.65, 0.40), 0.62, 0.45))
	# Tuberias industriales con codos, valvulas rojas y tanques
	for tubo in range(3):
		Character.cylinder(parent, 0.42, 0.42, 46, Vector3(-12 + tubo * 1.3, 0.85 + tubo * 0.15, -38), Character.mat(Color(0.62, 0.66, 0.68), 0.4, 0.7), Vector3(deg_to_rad(90), 0, 0))
	for i in range(7):
		Character.box(parent, Vector3(3.4, 0.7, 0.5), Vector3(-10.7, 0.35, -58 + i * 6.5), Character.mat(Color(0.50, 0.52, 0.52), 0.9))
	for pos in [Vector3(-8, 0, -22), Vector3(14, 0, -44), Vector3(16, 0, 34)]:
		Character.cylinder(parent, 2.6, 2.6, 5.5, pos + Vector3(0, 2.75, 0), _pbr("pared", Color(0.95, 0.94, 0.90), Vector3(4, 2, 4)))
		Character.sphere(parent, 2.6, pos + Vector3(0, 5.5, 0), Character.mat(Color(0.95, 0.75, 0.10), 0.6, 0.3), Vector3(1, 0.45, 1))
		Character.torus(parent, 0.42, 0.58, pos + Vector3(2.75, 1.6, 0), Character.mat(Color(0.85, 0.20, 0.16), 0.5, 0.5), Vector3(0, deg_to_rad(90), 0))
	# Barriles radiactivos amarillos con franja negra
	for pos in [Vector3(-14, 0, 2), Vector3(13, 0, -12), Vector3(-18, 0, -30), Vector3(18, 0, 52), Vector3(-13, 0, 48)]:
		for b in range(3):
			var bp: Vector3 = pos + Vector3((b % 2) * 1.05, 0, int(b / 2) * 1.05)
			Character.cylinder(parent, 0.46, 0.46, 1.25, bp + Vector3(0, 0.62, 0), Character.mat(Color(0.97, 0.80, 0.08), 0.55, 0.35))
			Character.cylinder(parent, 0.48, 0.48, 0.30, bp + Vector3(0, 0.85, 0), Character.mat(Color(0.12, 0.12, 0.13), 0.6, 0.3))
	# Valla perimetral con postes, paneles y carteles de aviso
	var valla_postes: Array = []
	for i in range(24):
		valla_postes.append(_tf(Vector3(-55 + i * 4.8, 1.15, -14), Vector3(0.12, 2.3, 0.12)))
	_multimesh(parent, valla_postes, caja, Character.mat(Color(0.42, 0.46, 0.48), 0.5, 0.65))
	Character.box(parent, Vector3(112, 0.10, 0.10), Vector3(0, 2.28, -14), Character.mat(Color(0.42, 0.46, 0.48), 0.5, 0.65))
	var panel_mat := Character.mat(Color(0.55, 0.62, 0.66, 0.28), 0.5, 0.6)
	panel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	panel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var panel := Character.box(parent, Vector3(112, 2.1, 0.05), Vector3(0, 1.15, -14), panel_mat)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for cartel_x in [-34.0, -6.0, 24.0, 48.0]:
		Character.box(parent, Vector3(2.6, 1.5, 0.10), Vector3(cartel_x, 1.45, -13.88), Character.mat(Color(0.97, 0.80, 0.08), 0.6))
		var aviso := Label3D.new()
		aviso.text = "ZONA\nNUCLEAR"
		aviso.font_size = 96
		aviso.pixel_size = 0.0038
		aviso.modulate = Color(0.10, 0.10, 0.11)
		aviso.position = Vector3(cartel_x, 1.45, -13.80)
		parent.add_child(aviso)
	# Vegetacion escasa: arboles MultiMesh, hierba seca y palmas CC0
	var troncos: Array = []
	var copas: Array = []
	var copas_col: Array = []
	var puestos := 0
	var intentos := 0
	while puestos < 46 and intentos < 260:
		intentos += 1
		var pos := Vector3(rng.randf_range(-54, 54), 0, rng.randf_range(-80, 56))
		if absf(pos.x) < 9.0 or (pos.x > 5.0 and pos.x < 28.0 and pos.z > -11.0 and pos.z < 13.0) or (pos.x < -12.0 and pos.x > -48.0 and pos.z < -30.0 and pos.z > -66.0):
			continue
		puestos += 1
		var esc := rng.randf_range(0.8, 1.35)
		troncos.append(_tf(pos + Vector3(0, 1.35 * esc, 0), Vector3(0.34 * esc, 2.7 * esc, 0.34 * esc)))
		for c in range(3):
			var ang := rng.randf() * TAU
			var cs := rng.randf_range(1.8, 2.7) * esc
			copas.append(_tf(pos + Vector3(cos(ang) * 0.65 * esc, (3.1 + c * 0.55) * esc, sin(ang) * 0.65 * esc), Vector3(cs * rng.randf_range(0.88, 1.22), cs * rng.randf_range(0.70, 0.90), cs * rng.randf_range(0.88, 1.22)), Vector3(rng.randf_range(-0.20, 0.20), rng.randf() * TAU, rng.randf_range(-0.20, 0.20))))
			copas_col.append(Color(0.16, 0.42, 0.18).lightened(rng.randf_range(-0.02, 0.08)))
	var tronco_mesh := CylinderMesh.new()
	tronco_mesh.top_radius = 0.5
	tronco_mesh.bottom_radius = 0.62
	tronco_mesh.height = 1.0
	tronco_mesh.radial_segments = 7
	_multimesh(parent, troncos, tronco_mesh, _pbr("pared", Color(0.62, 0.48, 0.34), Vector3(1, 2, 1)))
	_multimesh(parent, copas, _copa_mesh(), _hojas_mat(), copas_col)
	var hierba: Array = []
	var hierba_col: Array = []
	var hierba_mesh := CylinderMesh.new()
	hierba_mesh.top_radius = 0.02
	hierba_mesh.bottom_radius = 0.5
	hierba_mesh.height = 1.0
	hierba_mesh.radial_segments = 6
	for i in range(220):
		var hp := Vector3(rng.randf_range(-56, 56), 0.30, rng.randf_range(-82, 58))
		if absf(hp.x) < 7.0:
			continue
		hierba.append(_tf(hp, Vector3(0.55, rng.randf_range(0.5, 0.95), 0.55), Vector3(deg_to_rad(rng.randf_range(-8, 8)), 0, deg_to_rad(rng.randf_range(-8, 8)))))
		hierba_col.append(Color(0.55, 0.58, 0.28).lightened(rng.randf_range(-0.05, 0.10)))
	_multimesh(parent, hierba, hierba_mesh, _hojas_mat(1.4), hierba_col)
	for i in range(10):
		var lado := -1.0 if i % 2 == 0 else 1.0
		if lado > 0.0 and -64 + i * 13 > -11 and -64 + i * 13 < 13:
			continue # no tapar garita/taller
		_palma_cc0(parent, Vector3(lado * rng.randf_range(9.0, 13.0), 0, -64 + i * 13.0), rng.randf() * TAU, rng.randf_range(1.1, 1.45))
	# Letrero de entrada sobre la carretera
	for lado in [-6.8, 6.8]:
		Character.cylinder(parent, 0.16, 0.20, 6.4, Vector3(lado, 3.2, 14), Character.mat(Color(0.30, 0.36, 0.40), 0.5, 0.65))
	Character.box(parent, Vector3(15.5, 2.1, 0.30), Vector3(0, 6.6, 14), Character.mat(Color(0.10, 0.20, 0.28), 0.6, 0.3))
	Character.box(parent, Vector3(15.5, 0.35, 0.34), Vector3(0, 5.45, 14), Character.mat(Color(0.97, 0.80, 0.08), 0.6))
	var entrada := Label3D.new()
	entrada.text = "JURAGUÁ"
	entrada.font_size = 256
	entrada.pixel_size = 0.0052
	entrada.modulate = Color(0.97, 0.95, 0.88)
	entrada.outline_size = 16
	entrada.outline_modulate = Color(0.05, 0.10, 0.14, 0.9)
	entrada.position = Vector3(0, 6.85, 14.20)
	parent.add_child(entrada)
	var entrada_sub := Label3D.new()
	entrada_sub.text = "Ciudad Nuclear · Cienfuegos"
	entrada_sub.font_size = 96
	entrada_sub.pixel_size = 0.0034
	entrada_sub.modulate = Color(0.97, 0.82, 0.30)
	entrada_sub.position = Vector3(0, 5.95, 14.20)
	parent.add_child(entrada_sub)
	_shop(parent, Vector3(9, 0, 30), deg_to_rad(-90))
	_drop(parent, Vector3(-16, 20, -8))
	# Vida obrera: garita de control y taller junto a la entrada
	_garita_control(parent, Vector3(10.5, 0, 7))
	_taller_juragua(parent, Vector3(19, 0, -3))
	print("JURAGUA vida: garita con barrera/conos y taller con polipasto")
