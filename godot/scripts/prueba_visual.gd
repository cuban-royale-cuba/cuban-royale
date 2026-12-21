extends Node3D
## Prueba visual separada (no toca la v4): personaje real CC0 + esquina del
## Malecon con texturas PBR CC0, para juzgar si el salto visual vale la pena.
## Capturas: --shot=personaje | --shot=esquina

const DIR := "res://assets/prueba_visual/"

var cam: Camera3D
var personaje: Node3D

func _ready() -> void:
	# Captura en nube sin GPU: sin MSAA y escala menor (en telefono va completo).
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 0.8
	_entorno()
	_calle_y_mar()
	_edificios()
	_props()
	_personaje()
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	var modo := "esquina"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			modo = arg.trim_prefix("--shot=")
	if modo in ["personaje", "corriendo"]:
		cam.position = Vector3(0.95, 1.62, 2.75)
		cam.look_at(Vector3(-0.05, 1.02, 0))
	else:
		cam.position = Vector3(7.2, 2.7, 10.5)
		cam.look_at(Vector3(-1.5, 1.6, -3.5))
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var fname := "prueba-" + modo + ".png"
	img.save_png("res://capturas/" + fname)
	print("CAPTURA ", fname, " ", img.get_size())
	get_tree().quit()

# ------------------------------------------------------------------ entorno
func _entorno() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color(0.16, 0.42, 0.78)
	m.sky_horizon_color = Color(0.98, 0.62, 0.38)
	m.sky_curve = 0.12
	m.ground_bottom_color = Color(0.10, 0.38, 0.55)
	m.ground_horizon_color = Color(0.95, 0.58, 0.36)
	m.sun_angle_max = 18.0
	m.sun_curve = 0.08
	sky.sky_material = m
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.05
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-34, -122, 0)
	sol.light_color = Color(1.0, 0.72, 0.48)
	sol.light_energy = 2.6
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 90.0
	add_child(sol)
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-42, 145, 0)
	relleno.light_color = Color(0.55, 0.75, 1.0)
	relleno.light_energy = 1.15
	add_child(relleno)

# ---------------------------------------------------------------- materiales
func _pbr(nombre: String, tinte: Color, escala_uv: float, rugosidad := 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tinte
	mat.albedo_texture = load(DIR + "tex/" + nombre + "_dif.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(DIR + "tex/" + nombre + "_nor.jpg")
	mat.normal_scale = 1.0
	mat.roughness_texture = load(DIR + "tex/" + nombre + "_rough.jpg")
	mat.roughness = rugosidad
	mat.set("texture_repeat", 1) # TEXTURE_REPEAT_ENABLED
	mat.uv1_scale = Vector3(escala_uv, escala_uv, escala_uv)
	return mat

func _color(c: Color, rug := 0.85, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rug
	mat.metallic = metal
	return mat

func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	padre.add_child(mi)
	return mi

func _cilindro(padre: Node3D, pos: Vector3, radio: float, alto: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radio
	cm.bottom_radius = radio
	cm.height = alto
	cm.radial_segments = 20
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	padre.add_child(mi)
	return mi

# ---------------------------------------------------------------- calle/mar
func _calle_y_mar() -> void:
	var asfalto := _pbr("asfalto", Color(1.08, 0.94, 0.80), 30.0)
	_caja(self, Vector3(0, -0.06, 2.2), Vector3(70, 0.12, 8.6), asfalto)
	var acera := _pbr("acera", Color(1.35, 1.30, 1.24), 10.0)
	_caja(self, Vector3(0, 0.03, -3.4), Vector3(70, 0.18, 3.2), acera)
	_caja(self, Vector3(0, 0.03, 7.6), Vector3(70, 0.18, 2.4), acera)
	# Lineas de la calle
	var blanco := _color(Color(0.95, 0.95, 0.9), 0.9)
	for i in range(-8, 9):
		_caja(self, Vector3(i * 4.0, 0.012, 2.2), Vector3(2.0, 0.012, 0.16), blanco)
	# Muro del Malecon
	var muro := _pbr("acera", Color(0.88, 0.84, 0.78), 6.0)
	_caja(self, Vector3(0, 0.45, 8.9), Vector3(70, 0.9, 0.45), muro)
	_caja(self, Vector3(0, 0.95, 8.9), Vector3(70, 0.12, 0.65), muro)
	# Mar con shader de olas
	var mar := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 70)
	mar.mesh = pm
	mar.position = Vector3(0, -0.25, 46)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.02, 0.30, 0.45);
uniform vec3 shallow : source_color = vec3(0.10, 0.65, 0.70);
void vertex() {
	VERTEX.y += sin(VERTEX.x * 0.35 + TIME * 1.4) * 0.06 + cos(VERTEX.z * 0.5 + TIME) * 0.05;
}
void fragment() {
	float w = sin(UV.x * 220.0 + TIME * 1.2) * sin(UV.y * 160.0 - TIME * 0.9);
	ALBEDO = mix(deep, shallow, 0.5 + 0.28 * w);
	ROUGHNESS = 0.18;
	METALLIC = 0.05;
	SPECULAR = 0.85;
	NORMAL_MAP = vec3(0.5 + 0.12 * sin(UV.x * 400.0 + TIME * 2.0), 0.5 + 0.12 * cos(UV.y * 340.0 - TIME * 1.6), 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	mar.material_override = sm
	add_child(mar)
	# Silueta del Morro a lo lejos
	var silueta := _color(Color(0.32, 0.38, 0.48), 1.0)
	_caja(self, Vector3(-42, 1.0, 42), Vector3(14, 2.0, 5), silueta, 0.3)
	_cilindro(self, Vector3(-38, 4.0, 41), 0.7, 4.4, silueta)
	_cilindro(self, Vector3(-38, 6.4, 41), 0.45, 0.7, _color(Color(1, 0.85, 0.5), 0.4))

# ---------------------------------------------------------------- edificios
func _edificios() -> void:
	var colores := [Color(0.98, 0.72, 0.55), Color(0.55, 0.85, 0.88), Color(0.98, 0.85, 0.45),
		Color(0.96, 0.58, 0.66), Color(0.62, 0.88, 0.66), Color(0.98, 0.80, 0.62), Color(0.70, 0.78, 0.98)]
	var cristal := _color(Color(0.08, 0.16, 0.24), 0.12, 0.65)
	var cristal_calido := _color(Color(0.98, 0.62, 0.28), 0.25, 0.2)
	cristal_calido.emission_enabled = true
	cristal_calido.emission = Color(1.0, 0.55, 0.22)
	cristal_calido.emission_energy_multiplier = 0.7
	var marco := _color(Color(0.96, 0.94, 0.90), 0.7)
	var hierro := _color(Color(0.12, 0.13, 0.15), 0.5, 0.7)
	var x := -21.0
	for idx in range(colores.size()):
		var ancho := 6.0
		var alto := 9.0 + float((idx * 37) % 4) * 1.6
		var pared := _pbr("pared", colores[idx], 2.2)
		var casa := Node3D.new()
		casa.position = Vector3(x + ancho * 0.5, 0, -8.2)
		add_child(casa)
		_caja(casa, Vector3(0, alto * 0.5, 0), Vector3(ancho, alto, 5.6), pared)
		# Cornisa y base
		_caja(casa, Vector3(0, alto + 0.18, 0.1), Vector3(ancho + 0.35, 0.36, 5.9), marco)
		_caja(casa, Vector3(0, 0.35, 2.85), Vector3(ancho, 0.7, 0.18), _pbr("acera", Color(0.8, 0.78, 0.74), 3.0))
		# Portal con columnas
		for c in range(4):
			_cilindro(casa, Vector3(-ancho * 0.5 + 0.5 + c * (ancho - 1.0) / 3.0, 1.7, 3.35), 0.16, 3.4, marco)
		_caja(casa, Vector3(0, 3.55, 3.1), Vector3(ancho + 0.2, 0.3, 1.3), marco)
		# Puerta y ventana baja
		_caja(casa, Vector3(-1.2, 1.35, 2.84), Vector3(1.15, 2.7, 0.1), _color(Color(0.30, 0.16, 0.08), 0.6))
		_caja(casa, Vector3(1.3, 1.6, 2.84), Vector3(1.5, 1.9, 0.08), cristal_calido if idx % 2 == 0 else cristal)
		_caja(casa, Vector3(1.3, 1.6, 2.80), Vector3(1.66, 2.06, 0.05), marco)
		# Pisos: ventanas con marco, balcon y baranda
		var pisos := int((alto - 4.2) / 2.7)
		for p in range(pisos):
			var y := 5.1 + p * 2.7
			for v in range(3):
				var vx := -ancho * 0.32 + v * ancho * 0.32
				_caja(casa, Vector3(vx, y, 2.82), Vector3(1.06, 1.86, 0.07), marco)
				var luz: bool = (idx + p + v) % 4 == 0
				_caja(casa, Vector3(vx, y, 2.87), Vector3(0.9, 1.7, 0.06), cristal_calido if luz else cristal)
				_caja(casa, Vector3(vx, y, 2.91), Vector3(0.05, 1.7, 0.03), marco)
				# Balcon
				_caja(casa, Vector3(vx, y - 1.02, 3.25), Vector3(1.5, 0.12, 0.95), marco)
				for b in range(7):
					_caja(casa, Vector3(vx - 0.66 + b * 0.22, y - 0.62, 3.68), Vector3(0.035, 0.72, 0.035), hierro)
				_caja(casa, Vector3(vx, y - 0.27, 3.68), Vector3(1.5, 0.05, 0.05), hierro)
				# Aire acondicionado en algunos
				if (idx + v + p) % 3 == 0:
					_caja(casa, Vector3(vx + 0.85, y - 0.7, 2.95), Vector3(0.55, 0.45, 0.3), _color(Color(0.85, 0.87, 0.88), 0.6, 0.3))
		x += ancho + 0.15
	# Letrero
	var letrero := Label3D.new()
	letrero.text = "CAFÉ  MALECÓN"
	letrero.font_size = 128
	letrero.pixel_size = 0.006
	letrero.modulate = Color(1.0, 0.82, 0.35)
	letrero.outline_size = 18
	letrero.outline_modulate = Color(0.25, 0.08, 0.02)
	letrero.position = Vector3(-3.0, 4.35, -4.55)
	add_child(letrero)

# -------------------------------------------------------------------- props
func _modelo(nombre: String, pos: Vector3, rot_y: float, escala := 1.0) -> Node3D:
	var escena: PackedScene = load(DIR + nombre + ".glb")
	var n: Node3D = escena.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * escala
	add_child(n)
	return n

func _props() -> void:
	_modelo("palma", Vector3(-5.2, 0, -2.6), 0.4)
	_modelo("palma", Vector3(5.6, 0, -2.8), 2.4, 1.12)
	_modelo("palma", Vector3(-11.5, 0, 6.9), 1.2, 0.95)
	_modelo("palma", Vector3(12.5, 0, 6.9), 5.0, 1.05)
	var carro := _modelo("carro1", Vector3(-6.8, 0.02, 4.6), deg_to_rad(90))
	_recolor(carro, {"LightBlue": Color(0.95, 0.45, 0.55)})
	var carro2 := _modelo("carro2", Vector3(7.6, 0.02, 0.2), deg_to_rad(-90))
	_recolor(carro2, {"Blue": Color(0.10, 0.75, 0.72)})
	# Farolas del Malecon
	var hierro := _color(Color(0.10, 0.22, 0.24), 0.45, 0.7)
	var foco := _color(Color(1.0, 0.80, 0.45), 0.3)
	foco.emission_enabled = true
	foco.emission = Color(1.0, 0.72, 0.35)
	foco.emission_energy_multiplier = 2.2
	for fx in [-13.0, -4.5, 4.5]:
		_cilindro(self, Vector3(fx, 2.3, 7.4), 0.07, 4.6, hierro)
		var bola := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.48
		sm.material = foco
		bola.mesh = sm
		bola.position = Vector3(fx, 4.85, 7.4)
		add_child(bola)
		var luz := OmniLight3D.new()
		luz.position = Vector3(fx, 4.8, 7.4)
		luz.light_color = Color(1.0, 0.75, 0.45)
		luz.light_energy = 0.55
		luz.omni_range = 7.0
		add_child(luz)
	# Cajas y barril de loot con textura de pared/madera procedural
	var madera := _pbr("pared", Color(0.72, 0.50, 0.28), 1.4)
	_caja(self, Vector3(2.6, 0.35, -2.2), Vector3(0.7, 0.7, 0.7), madera, 0.4)
	_caja(self, Vector3(2.75, 1.02, -2.25), Vector3(0.55, 0.55, 0.55), madera, -0.2)
	_cilindro(self, Vector3(-2.8, 0.45, -2.4), 0.34, 0.9, _color(Color(0.10, 0.55, 0.62), 0.4, 0.55))

func _recolor(raiz: Node, mapa: Dictionary) -> void:
	for hijo in raiz.get_children():
		_recolor(hijo, mapa)
	if raiz is MeshInstance3D:
		var mi := raiz as MeshInstance3D
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(s)
			if mat and mapa.has(mat.resource_name):
				var nuevo := StandardMaterial3D.new()
				nuevo.albedo_color = mapa[mat.resource_name]
				nuevo.roughness = 0.32
				nuevo.metallic = 0.25
				mi.set_surface_override_material(s, nuevo)

# ---------------------------------------------------------------- personaje
func _personaje() -> void:
	personaje = Node3D.new()
	personaje.rotation.y = deg_to_rad(-18)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rot="):
			personaje.rotation.y = deg_to_rad(float(arg.trim_prefix("--rot=")))
	add_child(personaje)
	var cuerpo: Node3D = load(DIR + "personaje.glb").instantiate()
	personaje.add_child(cuerpo)
	_recolor(personaje, {
		"LightBrown": Color(0.02, 0.72, 0.70),
		"LightBlue": Color(0.13, 0.32, 0.72),
		"White": Color(0.98, 0.96, 0.94),
		"Red_Dark": Color(0.98, 0.45, 0.05),
	})
	var anim := _buscar_anim(personaje)
	if anim:
		print("ANIMS ", anim.get_animation_list())
		var pedida := ""
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--anim="):
				pedida = "CharacterArmature|" + arg.trim_prefix("--anim=")
		for nombre in [pedida, "CharacterArmature|Idle_Gun_Pointing", "CharacterArmature|Idle_Gun", "CharacterArmature|Idle"]:
			if anim.has_animation(nombre):
				anim.play(nombre)
				anim.seek(0.35, true)
				break
	_accesorios()
	_ak_en_mano()

func _buscar_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for hijo in n.get_children():
		var r := _buscar_anim(hijo)
		if r:
			return r
	return null

func _buscar_esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for hijo in n.get_children():
		var r := _buscar_esqueleto(hijo)
		if r:
			return r
	return null

func _enganche(hueso: String) -> Node3D:
	# BoneAttachment3D sigue al hueso en cualquier animacion; el esqueleto
	# viene a escala 100, el holder compensa a metros (ejes: X der, Y arriba,
	# Z frente del personaje).
	var sk := _buscar_esqueleto(personaje)
	var ba := BoneAttachment3D.new()
	ba.bone_name = hueso
	sk.add_child(ba)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * 0.01
	ba.add_child(holder)
	return holder

func _accesorios() -> void:
	var dorado := _color(Color(1.0, 0.78, 0.18), 0.35, 0.35)
	dorado.emission_enabled = true
	dorado.emission = Color(0.55, 0.38, 0.05)
	dorado.emission_energy_multiplier = 0.35
	var naranja := _color(Color(1.0, 0.45, 0.05), 0.35)
	var cabeza := _enganche("Head")
	var gorra := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.145
	gm.height = 0.20
	gm.material = _color(Color(0.96, 0.96, 0.98), 0.7)
	gorra.mesh = gm
	gorra.position = Vector3(0, 0.17, -0.01)
	gorra.scale = Vector3(1, 0.72, 1)
	cabeza.add_child(gorra)
	_caja(cabeza, Vector3(0, 0.15, -0.20), Vector3(0.17, 0.025, 0.16), naranja) # visera atras
	_cilindro(cabeza, Vector3(0, 0.30, -0.01), 0.10, 0.085, dorado) # corona
	for i in range(6):
		var a := i * TAU / 6.0
		_caja(cabeza, Vector3(cos(a) * 0.10, 0.38, sin(a) * 0.095 - 0.01), Vector3(0.045, 0.09, 0.045), dorado)
	_caja(cabeza, Vector3(-0.062, 0.105, 0.125), Vector3(0.095, 0.055, 0.03), naranja) # gafas
	_caja(cabeza, Vector3(0.062, 0.105, 0.125), Vector3(0.095, 0.055, 0.03), naranja)
	_caja(cabeza, Vector3(0, 0.12, 0.125), Vector3(0.05, 0.02, 0.03), naranja)
	var pecho := _enganche("Chest")
	for i in range(9): # cadena dorada
		var t := i / 8.0
		var ang := lerpf(-1.15, 1.15, t)
		var eslabon := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.018
		tm.outer_radius = 0.030
		tm.material = dorado
		eslabon.mesh = tm
		eslabon.position = Vector3(sin(ang) * 0.16, 0.10 - cos(ang) * 0.10, 0.17)
		eslabon.rotation_degrees.x = 90
		pecho.add_child(eslabon)
	_cilindro(pecho, Vector3(0, -0.12, 0.19), 0.045, 0.015, dorado).rotation_degrees.x = 90
	# Mochila turquesa a la espalda
	_caja(pecho, Vector3(0, -0.02, -0.24), Vector3(0.34, 0.44, 0.16), _color(Color(0.02, 0.62, 0.66), 0.8))
	_caja(pecho, Vector3(0, -0.10, -0.33), Vector3(0.24, 0.22, 0.04), _color(Color(0.98, 0.55, 0.10), 0.8))

func _ak_en_mano() -> void:
	# AK CC0 enganchada al hueso Wrist.R: sigue la mano en Idle/Run/Shoot.
	# En el hueso, +Y apunta al frente; el canon del modelo va hacia -X y
	# su arriba es +Y, de ahi la base (X->-Y, Y->-X, Z->-Z).
	var mano := _enganche("Wrist.R")
	var ak: Node3D = load(DIR + "ak47.glb").instantiate()
	ak.transform = Transform3D(
		Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)).scaled(Vector3.ONE * 0.62),
		Vector3(0.02, 0.03, 0.0))
	mano.add_child(ak)
