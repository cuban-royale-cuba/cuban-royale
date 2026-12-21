class_name CRPersonajeReal
extends RefCounted
## CUBAN ROYALE - personaje real CC0 (Quaternius "Casual Character", ver
## assets/prueba_visual/LICENCIAS.md) integrado al juego: recolor por skin,
## accesorios del repartero enganchados a huesos (corona/gorra/gafas/cadena/
## mochila) y arma en la mano derecha (Wrist.R).
## build() devuelve un diccionario compatible con el de character.gd:
## root (frente hacia -Z, como espera game.gd), gun (holder en la mano),
## skin_mat y anim (AnimationPlayer). actualizar() elige el clip segun
## estado: Idle_Gun_Pointing / Run / Run_Shoot / Idle_Gun_Shoot.

const DIR := "res://assets/prueba_visual/"
const PREFIJO := "CharacterArmature|"
## Emotes jugables con clips CC0 que ya trae el modelo (sin descargar nada).
const EMOTES := [
	{"id": "saludo", "nombre": "¡Asere!", "clip": "Wave", "dur": 2.6},
	{"id": "boxeo", "nombre": "Boxeo", "clip": "Punch_Right", "dur": 2.2},
	{"id": "patada", "nombre": "Patada", "clip": "Kick_Right", "dur": 1.6},
	{"id": "voltereta", "nombre": "Voltereta", "clip": "Roll", "dur": 1.4},
]

static func build(skin: Dictionary) -> Dictionary:
	var root := Node3D.new()
	# El modelo mira hacia +Z; el juego espera frente -Z.
	root.rotation.y = PI
	var cuerpo: Node3D = load(DIR + "personaje.glb").instantiate()
	root.add_child(cuerpo)
	var piel: Color = skin.get("skin", Color(0.72, 0.48, 0.32))
	_recolor(cuerpo, {
		"LightBrown": skin.get("shirt", Color(0.02, 0.72, 0.70)),
		"LightBlue": skin.get("shorts", Color(0.13, 0.32, 0.72)),
		"White": Color(0.98, 0.96, 0.94),
		"Red_Dark": skin.get("accent", Color(0.98, 0.45, 0.05)),
		"Skin": piel,
		"Skin_Darker": piel.darkened(0.18),
		"Hair": Color(0.10, 0.07, 0.05),
		"Eyebrows": Color(0.10, 0.07, 0.05),
	})
	var anim := _buscar_anim(cuerpo)
	if anim:
		for clip in ["Idle_Gun_Pointing", "Idle_Gun", "Idle", "Run", "Walk", "Wave", "Punch_Right", "Punch_Left", "Kick_Right", "Roll"]:
			var nombre: String = PREFIJO + clip
			if anim.has_animation(nombre):
				anim.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		anim.play(PREFIJO + "Idle_Gun_Pointing")
	var parts := {"root": root, "cuerpo": cuerpo, "anim": anim, "real": true,
		"skin_mat": _color(piel, 0.8), "clip": PREFIJO + "Idle_Gun_Pointing"}
	_accesorios(cuerpo, skin)
	parts["gun"] = _enganche(cuerpo, "Wrist.R")
	return parts

## Arma real CC0 (AK47 de Quaternius) ya orientada en el holder de la mano:
## canon al frente, cargador abajo (verificado en prueba_visual).
static func ak_real() -> Node3D:
	var ak: Node3D = load(DIR + "ak47.glb").instantiate()
	ak.transform = Transform3D(
		Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)).scaled(Vector3.ONE * 0.62),
		Vector3(0.02, 0.03, 0.0))
	return ak

## Orienta un arma de weapons.gd (frente -Z, arriba +Y) dentro del holder
## de la mano. En la pose de apuntar el holder de Wrist.R queda con +Y al
## frente del personaje, +Z a su derecha y -X arriba (verificado en captura
## escuadra5: giro PI = canon de lado, giro PI/2 = canon hacia arriba).
## Base: X del arma -> +Z holder, Y -> -X, Z -> -Y (canon -Z -> +Y frente).
static func orientar_arma(w: Node3D) -> void:
	# Las armas de weapons.gd miden ~1,1 m (pensadas para primitivas x1,28);
	# en el modelo real a 0,78 quedan de tamano de rifle de verdad.
	w.transform = Transform3D(
		Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)).scaled(Vector3.ONE * 0.78),
		Vector3(0, 0.05, 0))

static func actualizar(parts: Dictionary, moviendo: bool, disparando: bool,
		en_aire: bool, agachado: bool, factor: float, emote: String = "") -> void:
	var anim: AnimationPlayer = parts.get("anim")
	if anim == null:
		return
	# Durante el emote el arma se guarda (como en los BR moviles).
	var gun: Node3D = parts.get("gun")
	if gun:
		gun.visible = emote == ""
	var clip := "Idle_Gun_Pointing"
	if emote != "":
		clip = emote
	elif moviendo and disparando:
		clip = "Run_Shoot"
	elif moviendo:
		clip = "Run"
	elif disparando:
		clip = "Idle_Gun_Shoot"
	elif en_aire:
		clip = "Idle_Gun"
	var nombre: String = PREFIJO + clip
	if parts.get("clip", "") != nombre and anim.has_animation(nombre):
		parts["clip"] = nombre
		anim.play(nombre, 0.18)
	anim.speed_scale = clampf(factor, 0.7, 1.25) if moviendo else 1.0
	var cuerpo: Node3D = parts["cuerpo"]
	var objetivo_y := 0.80 if agachado else 1.0
	cuerpo.scale.y = move_toward(cuerpo.scale.y, objetivo_y, 0.06)

# ------------------------------------------------------------------ internos
static var _grano_tex: Texture2D

## Grano de tela procedural (ruido fino) en triplanar: rompe el color liso
## de ropa/mochila sin depender de los UV del modelo CC0.
static func _grano() -> Texture2D:
	if _grano_tex:
		return _grano_tex
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido.frequency = 0.55
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(256):
			var v := 0.80 + 0.20 * (ruido.get_noise_2d(x, y) * 0.5 + 0.5)
			var hilo := 0.97 if (x + y) % 2 == 0 else 1.0
			img.set_pixel(x, y, Color(v * hilo, v * hilo, v * hilo))
	_grano_tex = ImageTexture.create_from_image(img)
	return _grano_tex

static func _con_grano(mat: StandardMaterial3D) -> StandardMaterial3D:
	mat.albedo_texture = _grano()
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(7, 7, 7)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

static func _color(c: Color, rug := 0.85, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rug
	mat.metallic = metal
	return _con_grano(mat) if metal < 0.3 else mat

static func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	padre.add_child(mi)
	return mi

static func _cilindro(padre: Node3D, pos: Vector3, radio: float, alto: float, mat: Material) -> MeshInstance3D:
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

static func _recolor(raiz: Node, mapa: Dictionary) -> void:
	for hijo in raiz.get_children():
		_recolor(hijo, mapa)
	if raiz is MeshInstance3D:
		var mi := raiz as MeshInstance3D
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(s)
			if mat and mapa.has(mat.resource_name):
				var nuevo := StandardMaterial3D.new()
				nuevo.albedo_color = mapa[mat.resource_name]
				nuevo.roughness = 0.82
				_con_grano(nuevo)
				mi.set_surface_override_material(s, nuevo)

static func _buscar_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for hijo in n.get_children():
		var r := _buscar_anim(hijo)
		if r:
			return r
	return null

static func _buscar_esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for hijo in n.get_children():
		var r := _buscar_esqueleto(hijo)
		if r:
			return r
	return null

static func _enganche(cuerpo: Node3D, hueso: String) -> Node3D:
	# BoneAttachment3D sigue al hueso en cualquier animacion; el esqueleto
	# viene a escala 100, el holder compensa a metros (ejes: X der, Y arriba,
	# Z frente del personaje).
	var sk := _buscar_esqueleto(cuerpo)
	var ba := BoneAttachment3D.new()
	ba.bone_name = hueso
	sk.add_child(ba)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * 0.01
	ba.add_child(holder)
	return holder

static func _accesorios(cuerpo: Node3D, skin: Dictionary) -> void:
	var dorado := _color(Color(1.0, 0.78, 0.18), 0.35, 0.35)
	dorado.emission_enabled = true
	dorado.emission = Color(0.55, 0.38, 0.05)
	dorado.emission_energy_multiplier = 0.35
	var acento: Color = skin.get("accent", Color(1.0, 0.45, 0.05))
	var mat_acento := _color(acento, 0.35)
	var estilo: String = skin.get("style", "repartero")
	var cabeza := _enganche(cuerpo, "Head")
	if skin.get("hat", false):
		# Sombrero guajiro de ala ancha (paja clara + cinta del acento).
		var paja := _color(Color(0.92, 0.82, 0.55), 0.9)
		_cilindro(cabeza, Vector3(0, 0.185, 0), 0.27, 0.025, paja)
		_cilindro(cabeza, Vector3(0, 0.24, 0), 0.145, 0.11, paja)
		_cilindro(cabeza, Vector3(0, 0.20, 0), 0.15, 0.045, mat_acento)
	elif skin.get("helmet", false):
		# Casco de Juragua: cupula del acento con borde.
		var casco := MeshInstance3D.new()
		var cm2 := SphereMesh.new()
		cm2.radius = 0.165
		cm2.height = 0.24
		cm2.material = mat_acento
		casco.mesh = cm2
		casco.position = Vector3(0, 0.16, -0.01)
		casco.scale = Vector3(1, 0.78, 1.05)
		cabeza.add_child(casco)
		_cilindro(cabeza, Vector3(0, 0.135, -0.01), 0.185, 0.03, mat_acento)
	else:
		var gorra := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.145
		gm.height = 0.20
		gm.material = _color(skin.get("cap", Color(0.96, 0.96, 0.98)), 0.7)
		gorra.mesh = gm
		gorra.position = Vector3(0, 0.17, -0.01)
		gorra.scale = Vector3(1, 0.72, 1)
		cabeza.add_child(gorra)
		# Visera atras solo repartero/neon/playero; marinero la lleva al frente.
		var visera_z := 0.20 if estilo == "marinero" else -0.20
		_caja(cabeza, Vector3(0, 0.15, visera_z), Vector3(0.17, 0.025, 0.16), mat_acento)
	if skin.get("crown", false):
		_cilindro(cabeza, Vector3(0, 0.30, -0.01), 0.10, 0.085, dorado) # corona
		for i in range(6):
			var a := i * TAU / 6.0
			_caja(cabeza, Vector3(cos(a) * 0.10, 0.38, sin(a) * 0.095 - 0.01), Vector3(0.045, 0.09, 0.045), dorado)
	if estilo in ["repartero", "neon", "playero"]:
		_caja(cabeza, Vector3(-0.062, 0.105, 0.125), Vector3(0.095, 0.055, 0.03), mat_acento) # gafas
		_caja(cabeza, Vector3(0.062, 0.105, 0.125), Vector3(0.095, 0.055, 0.03), mat_acento)
		_caja(cabeza, Vector3(0, 0.12, 0.125), Vector3(0.05, 0.02, 0.03), mat_acento)
	var pecho := _enganche(cuerpo, "Chest")
	for i in range(9 if estilo == "repartero" else 0): # cadena dorada, solo repartero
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
	if estilo == "repartero":
		_cilindro(pecho, Vector3(0, -0.12, 0.19), 0.045, 0.015, dorado).rotation_degrees.x = 90
	# --- Ropa con diseno (los UV del modelo son degenerados: geometria
	# pegada a los huesos en vez de textura pintada) ---
	var piel: Color = skin.get("skin", Color(0.72, 0.48, 0.32))
	# Cara: nariz, boca y orejas (antes cara plana sin rasgos).
	_caja(cabeza, Vector3(0, 0.035, 0.135), Vector3(0.035, 0.055, 0.035),
		_color(piel.darkened(0.10), 0.75))
	_caja(cabeza, Vector3(0, -0.035, 0.125), Vector3(0.075, 0.018, 0.02),
		_color(Color(0.45, 0.16, 0.14), 0.6))
	for lado in [-1.0, 1.0]:
		var oreja := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.035
		om.height = 0.07
		om.material = _color(piel.darkened(0.05), 0.75)
		oreja.mesh = om
		oreja.position = Vector3(lado * 0.135, 0.045, 0)
		oreja.scale = Vector3(0.45, 1, 0.7)
		cabeza.add_child(oreja)
	# Cuello de camiseta del color de acento.
	var cuello := MeshInstance3D.new()
	var cum := TorusMesh.new()
	cum.inner_radius = 0.062
	cum.outer_radius = 0.088
	cum.material = mat_acento
	cuello.mesh = cum
	cuello.position = Vector3(0, 0.205, 0.01)
	cuello.scale = Vector3(1, 1, 0.85)
	pecho.add_child(cuello)
	# Franja de pecho curvada (segmentos siguiendo el torso) + filete fino.
	# Marinero: doble raya marina; Juragua: banda reflectante plateada;
	# neon: brilla; guajira/playero: franja con lunares blancos.
	var franja := mat_acento
	if estilo == "juragua":
		franja = _color(Color(0.85, 0.88, 0.90), 0.25, 0.6)
	elif estilo == "neon":
		franja = _color(acento, 0.3)
		franja.emission_enabled = true
		franja.emission = acento
		franja.emission_energy_multiplier = 0.8
	for i in range(7):
		var x := -0.165 + i * 0.055
		var z := 0.145 - 1.15 * x * x
		var seg := _caja(pecho, Vector3(x, 0.015, z), Vector3(0.058, 0.075, 0.018), franja)
		seg.rotation.y = -x * 2.4
		var seg2 := _caja(pecho, Vector3(x, -0.055, z - 0.004),
			Vector3(0.050, 0.0182, 0.018),
			dorado if estilo == "repartero" else _color(Color(0.96, 0.94, 0.90), 0.7))
		seg2.rotation.y = -x * 2.4
		if estilo in ["guajira", "playero"] and i % 2 == 0:
			_cilindro(pecho, Vector3(x, 0.015, z + 0.012), 0.016, 0.01,
				_color(Color(0.98, 0.96, 0.92), 0.7)).rotation_degrees.x = 90
	# Correas de la mochila sobre los hombros, con hebilla dorada.
	var correa := _color(Color(0.16, 0.16, 0.20), 0.85)
	for lado in [-1.0, 1.0]:
		_caja(pecho, Vector3(lado * 0.115, 0.045, 0.145), Vector3(0.05, 0.34, 0.02), correa)
		_caja(pecho, Vector3(lado * 0.115, -0.06, 0.16), Vector3(0.055, 0.045, 0.015), dorado)
	# Cinturon con hebilla en la cadera.
	var cadera := _enganche(cuerpo, "Hips")
	var cinturon := MeshInstance3D.new()
	var cim := TorusMesh.new()
	cim.inner_radius = 0.145
	cim.outer_radius = 0.175
	cim.material = correa
	cinturon.mesh = cim
	cinturon.position = Vector3(0, 0.06, 0)
	cinturon.scale = Vector3(1, 1, 0.78)
	cadera.add_child(cinturon)
	_caja(cadera, Vector3(0, 0.06, 0.14), Vector3(0.07, 0.05, 0.02), dorado)
	# --- Cabeza con pelo/barba/cejas (antes calva bajo la gorra) ---
	var pelo := _color(Color(0.09, 0.06, 0.04), 0.9)
	var nuca := MeshInstance3D.new()
	var num := SphereMesh.new()
	num.radius = 0.135
	num.height = 0.27
	num.material = pelo
	nuca.mesh = num
	nuca.position = Vector3(0, 0.085, -0.035)
	nuca.scale = Vector3(1.02, 1.05, 1.02)
	cabeza.add_child(nuca)
	for lado in [-1.0, 1.0]: # patillas
		_caja(cabeza, Vector3(lado * 0.128, 0.02, 0.045), Vector3(0.025, 0.11, 0.05), pelo)
	if estilo == "guajira": # trenzas con lazo del acento
		for lado in [-1.0, 1.0]:
			var trenza := _cilindro(cabeza, Vector3(lado * 0.155, -0.10, -0.02), 0.032, 0.30, pelo)
			trenza.rotation_degrees.z = lado * 7.0
			_cilindro(cabeza, Vector3(lado * 0.175, -0.24, -0.02), 0.038, 0.035, mat_acento)
	if estilo in ["repartero", "neon", "playero", "juragua"]: # barba corta
		var barba := MeshInstance3D.new()
		var bam := SphereMesh.new()
		bam.radius = 0.082
		bam.height = 0.164
		bam.material = pelo
		barba.mesh = bam
		barba.position = Vector3(0, -0.105, 0.048)
		barba.scale = Vector3(1.10, 0.62, 0.85)
		cabeza.add_child(barba)
		_caja(cabeza, Vector3(0, -0.018, 0.132), Vector3(0.085, 0.022, 0.018), pelo) # bigote
	if estilo not in ["repartero", "neon", "playero"]: # cejas (sin gafas)
		for lado in [-1.0, 1.0]:
			var ceja := _caja(cabeza, Vector3(lado * 0.058, 0.148, 0.128),
				Vector3(0.075, 0.018, 0.018), pelo)
			ceja.rotation_degrees.z = -lado * 10.0
	if estilo == "repartero": # arete dorado + gemas en la corona
		var arete := MeshInstance3D.new()
		var arm := TorusMesh.new()
		arm.inner_radius = 0.016
		arm.outer_radius = 0.026
		arm.material = dorado
		arete.mesh = arm
		arete.position = Vector3(-0.145, -0.025, 0)
		arete.rotation_degrees.y = 90
		cabeza.add_child(arete)
		var gemas := [Color(0.90, 0.10, 0.20), Color(0.05, 0.75, 0.80), Color(0.15, 0.85, 0.35)]
		for i in range(3):
			var a := -0.8 + i * 0.8
			var gema := MeshInstance3D.new()
			var gem := SphereMesh.new()
			gem.radius = 0.022
			gem.height = 0.044
			gem.material = _color(gemas[i], 0.15, 0.2)
			gema.mesh = gem
			gema.position = Vector3(sin(a) * 0.102, 0.30, cos(a) * 0.102 - 0.01)
			cabeza.add_child(gema)
	# Bolsillo de cinturon + granada colgando (detalle de battle royale).
	_caja(cadera, Vector3(0.20, -0.02, 0.03), Vector3(0.09, 0.14, 0.07), correa)
	_caja(cadera, Vector3(0.20, 0.045, 0.03), Vector3(0.095, 0.035, 0.075), mat_acento)
	var granada := MeshInstance3D.new()
	var grm := SphereMesh.new()
	grm.radius = 0.042
	grm.height = 0.09
	grm.material = _color(Color(0.22, 0.38, 0.18), 0.55, 0.25)
	granada.mesh = grm
	granada.position = Vector3(-0.185, -0.03, 0.07)
	cadera.add_child(granada)
	_cilindro(cadera, Vector3(-0.185, 0.035, 0.07), 0.016, 0.035,
		_color(Color(0.55, 0.57, 0.60), 0.35, 0.7))
	# Mochila a la espalda (lo que mas se ve en tercera persona): turquesa el
	# repartero, del color de acento el resto de la escuadra. Detalle v11:
	# solapa, asa, cremalleras, emblema, bolsillos laterales con botella,
	# esterilla enrollada abajo y bocinas en la del repartero.
	var mochila: Color = Color(0.02, 0.62, 0.66) if estilo == "repartero" else acento.darkened(0.15)
	var moch_oscura := _color(mochila.darkened(0.30), 0.85)
	var moch_clara := _color(Color(0.98, 0.55, 0.10) if estilo == "repartero"
		else Color(0.95, 0.93, 0.88), 0.8)
	_caja(pecho, Vector3(0, -0.02, -0.215), Vector3(0.28, 0.36, 0.13), _color(mochila.darkened(0.12), 0.88))
	_caja(pecho, Vector3(0, 0.145, -0.22), Vector3(0.30, 0.08, 0.15), moch_oscura) # solapa
	_caja(pecho, Vector3(0, 0.10, -0.30), Vector3(0.30, 0.02, 0.012), dorado) # cierre
	for lado in [-1.0, 1.0]: # asa superior
		_caja(pecho, Vector3(lado * 0.05, 0.21, -0.215), Vector3(0.02, 0.05, 0.03), correa)
	_caja(pecho, Vector3(0, 0.24, -0.215), Vector3(0.12, 0.022, 0.032), correa)
	_caja(pecho, Vector3(0, -0.08, -0.29), Vector3(0.20, 0.18, 0.035), moch_clara) # bolsillo
	_caja(pecho, Vector3(0, 0.005, -0.31), Vector3(0.20, 0.016, 0.012), correa) # cremallera
	_caja(pecho, Vector3(0.06, -0.025, -0.315), Vector3(0.016, 0.04, 0.012), dorado) # tirador
	# Emblema redondo con estrella (disco + cruz girada) sobre el bolsillo.
	_cilindro(pecho, Vector3(0, -0.09, -0.312), 0.05, 0.014, dorado).rotation_degrees.x = 90
	_cilindro(pecho, Vector3(0, -0.09, -0.319), 0.038, 0.010,
		_color(Color(0.75, 0.08, 0.14), 0.5)).rotation_degrees.x = 90
	for giro in [0.0, 60.0, 120.0]:
		var punta := _caja(pecho, Vector3(0, -0.09, -0.326),
			Vector3(0.013, 0.058, 0.008), _color(Color(0.98, 0.96, 0.92), 0.5))
		punta.rotation_degrees.z = giro
	_caja(pecho, Vector3(0, -0.175, -0.30), Vector3(0.24, 0.024, 0.012),
		_color(Color(0.88, 0.90, 0.92), 0.25, 0.5)) # banda reflectante
	# Costuras y correas verticales de la mochila (detalle de tela, no caja lisa).
	for sx in [-0.09, 0.09]:
		_caja(pecho, Vector3(sx, -0.02, -0.283), Vector3(0.028, 0.34, 0.010), correa)
		_caja(pecho, Vector3(sx, 0.06, -0.29), Vector3(0.04, 0.035, 0.012), dorado)
	for sy in [0.085, -0.145]:
		_caja(pecho, Vector3(0, sy, -0.282), Vector3(0.27, 0.008, 0.008), moch_oscura)
	for lado in [-1.0, 1.0]: # bolsillos laterales
		_caja(pecho, Vector3(lado * 0.17, -0.10, -0.215), Vector3(0.06, 0.16, 0.11), moch_oscura)
		_caja(pecho, Vector3(lado * 0.17, -0.03, -0.215), Vector3(0.065, 0.026, 0.115), correa)
	# Botella en el bolsillo derecho, con tapa.
	_cilindro(pecho, Vector3(0.17, 0.02, -0.215), 0.03, 0.12,
		_color(Color(0.10, 0.65, 0.85), 0.25))
	_cilindro(pecho, Vector3(0.17, 0.095, -0.215), 0.018, 0.026, mat_acento)
	# Esterilla enrollada bajo la mochila, amarrada con dos correas.
	var esterilla := _cilindro(pecho, Vector3(0, -0.26, -0.22), 0.05, 0.32, moch_clara)
	esterilla.rotation_degrees.z = 90
	for lado in [-1.0, 1.0]:
		var amarre := MeshInstance3D.new()
		var amm := TorusMesh.new()
		amm.inner_radius = 0.042
		amm.outer_radius = 0.056
		amm.material = correa
		amarre.mesh = amm
		amarre.position = Vector3(lado * 0.10, -0.26, -0.22)
		amarre.rotation_degrees.y = 90
		pecho.add_child(amarre)
	if estilo == "repartero": # bocinas de la mochila-bocina del reparto
		for lado in [-1.0, 1.0]:
			_cilindro(pecho, Vector3(lado * 0.085, 0.04, -0.29), 0.042, 0.026,
				_color(Color(0.10, 0.10, 0.13), 0.6)).rotation_degrees.x = 90
			_cilindro(pecho, Vector3(lado * 0.085, 0.04, -0.305), 0.024, 0.012,
				_color(Color(0.98, 0.55, 0.10), 0.5)).rotation_degrees.x = 90

	# --- Equipo de combate en brazos/piernas (v35): bandas y protecciones
	# pegadas a los huesos de las extremidades. En estos huesos el eje Y va
	# a lo largo de la extremidad, asi que cilindros (eje Y) envuelven bien
	# en cualquier animacion. Antes brazos y piernas eran color liso.
	var equipo := _color(Color(0.13, 0.14, 0.18), 0.85)
	var equipo_claro := _color(Color(0.32, 0.34, 0.38), 0.8)
	for lado in ["L", "R"]:
		var brazo := _enganche(cuerpo, "UpperArm." + lado)
		_cilindro(brazo, Vector3(0, 0.045, 0), 0.078, 0.07, equipo) # hombrera/manga
		_cilindro(brazo, Vector3(0, 0.105, 0), 0.075, 0.024, mat_acento) # franja
		var antebrazo := _enganche(cuerpo, "LowerArm." + lado)
		_cilindro(antebrazo, Vector3(0, 0.035, 0), 0.070, 0.06, equipo) # codera
		_cilindro(antebrazo, Vector3(0, 0.145, 0), 0.062, 0.11, equipo_claro) # protector
		_cilindro(antebrazo, Vector3(0, 0.145, 0), 0.065, 0.022, mat_acento)
		var muneca := _enganche(cuerpo, "Wrist." + lado)
		_cilindro(muneca, Vector3(0, 0.015, 0), 0.052, 0.05, equipo) # guante/munhequera
		_cilindro(muneca, Vector3(0, 0.05, 0), 0.050, 0.018, dorado if estilo == "repartero" else mat_acento)
		var muslo := _enganche(cuerpo, "UpperLeg." + lado)
		_cilindro(muslo, Vector3(0, 0.30, 0), 0.095, 0.04, equipo) # correa de muslo
		_cilindro(muslo, Vector3(0, 0.335, 0), 0.093, 0.018, mat_acento)
		var pierna := _enganche(cuerpo, "LowerLeg." + lado)
		_cilindro(pierna, Vector3(0, 0.055, 0), 0.090, 0.09, equipo) # rodillera
		_cilindro(pierna, Vector3(0, 0.055, 0), 0.093, 0.026, mat_acento)
		_cilindro(pierna, Vector3(0, 0.24, 0), 0.078, 0.13, equipo_claro) # espinillera/calcetin
		_cilindro(pierna, Vector3(0, 0.335, 0), 0.075, 0.03, _color(Color(0.96, 0.95, 0.92), 0.7))
