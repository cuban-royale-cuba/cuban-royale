class_name CRWeapons
extends RefCounted
## CUBAN ROYALE - arsenal estilo battle royale movil, modelos por codigo.
## Sin assets externos ni de Free Fire: primitivas + materiales propios.

const Character := preload("res://scripts/character.gd")

const DEFS := {
	"akm": {"name":"AKM", "icon":"AKM", "kind":"rifle", "damage":26.0, "rpm":600.0, "range":95.0, "recoil":1.0, "mag":30, "reserve":120, "reload":1.9, "pellets":1, "spread":0.018, "auto":true, "rarity":"rara"},
	"m4": {"name":"M4", "icon":"M4", "kind":"rifle", "damage":21.0, "rpm":780.0, "range":90.0, "recoil":0.62, "mag":30, "reserve":150, "reload":1.6, "pellets":1, "spread":0.012, "auto":true, "rarity":"rara"},
	"mp40": {"name":"MP40", "icon":"MP40", "kind":"smg", "damage":16.0, "rpm":920.0, "range":48.0, "recoil":0.55, "mag":32, "reserve":160, "reload":1.5, "pellets":1, "spread":0.035, "auto":true, "rarity":"comun"},
	"pump": {"name":"Escopeta de corredera", "icon":"ESC", "kind":"shotgun", "damage":10.0, "rpm":72.0, "range":30.0, "recoil":1.65, "mag":6, "reserve":36, "reload":2.6, "pellets":8, "spread":0.075, "auto":false, "rarity":"comun"},
	"double": {"name":"Doble cañón", "icon":"2C", "kind":"shotgun", "damage":12.0, "rpm":95.0, "range":26.0, "recoil":1.9, "mag":2, "reserve":30, "reload":2.2, "pellets":10, "spread":0.09, "auto":false, "rarity":"rara"},
	"awm": {"name":"Francotirador AWM", "icon":"AWM", "kind":"sniper", "damage":95.0, "rpm":34.0, "range":220.0, "recoil":2.3, "mag":5, "reserve":25, "reload":3.2, "pellets":1, "spread":0.0015, "auto":false, "rarity":"legendaria"},
	"svd": {"name":"Tirador SVD", "icon":"SVD", "kind":"dmr", "damage":52.0, "rpm":170.0, "range":160.0, "recoil":1.25, "mag":10, "reserve":60, "reload":2.4, "pellets":1, "spread":0.004, "auto":false, "rarity":"epica"},
	"pistol": {"name":"Pistola potente", "icon":"PST", "kind":"pistol", "damage":38.0, "rpm":320.0, "range":55.0, "recoil":0.85, "mag":12, "reserve":72, "reload":1.3, "pellets":1, "spread":0.016, "auto":false, "rarity":"comun"},
	"machete": {"name":"Machete cubano", "icon":"MCH", "kind":"melee", "damage":58.0, "rpm":105.0, "range":2.6, "recoil":0.25, "mag":1, "reserve":0, "reload":0.1, "pellets":1, "spread":0.0, "auto":false, "rarity":"rara"},
	"grenade": {"name":"Granada", "icon":"GRN", "kind":"throw", "damage":78.0, "rpm":55.0, "range":34.0, "recoil":0.35, "mag":3, "reserve":0, "reload":0.8, "pellets":1, "spread":0.0, "auto":false, "rarity":"rara"},
	"wall": {"name":"Pared de cobertura", "icon":"PAR", "kind":"deploy", "damage":0.0, "rpm":70.0, "range":4.0, "recoil":0.1, "mag":3, "reserve":0, "reload":0.7, "pellets":1, "spread":0.0, "auto":false, "rarity":"epica"},
}
const ORDER := ["akm", "m4", "mp40", "pump", "double", "awm", "svd", "pistol", "machete", "grenade", "wall"]
const SKIN_NAMES := {"normal":"Normal", "dorada":"Dorada", "neon":"Neón Reparto", "varadero":"Varadero"}
const ATTACH_NAMES := {"scope":"Mira", "silencer":"Silenciador", "mag":"Cargador ampliado", "grip":"Empuñadura"}

static func def(id: String) -> Dictionary:
	return DEFS.get(id, DEFS["akm"])

static func make_state(id: String, skin: String = "normal") -> Dictionary:
	var d := def(id)
	return {"id": id, "skin": skin, "ammo": int(d["mag"]), "reserve": int(d["reserve"]),
		"attachments": {"scope": false, "silencer": false, "mag": false, "grip": false}}

static func effective(state: Dictionary) -> Dictionary:
	var d := def(state["id"]).duplicate()
	var at: Dictionary = state.get("attachments", {})
	if at.get("scope", false):
		d["range"] = float(d["range"]) * 1.25
		d["spread"] = float(d["spread"]) * 0.55
	if at.get("silencer", false):
		d["recoil"] = float(d["recoil"]) * 0.82
		d["damage"] = float(d["damage"]) * 0.96
	if at.get("mag", false):
		d["mag"] = int(ceil(float(d["mag"]) * 1.5))
	if at.get("grip", false):
		d["recoil"] = float(d["recoil"]) * 0.78
		d["spread"] = float(d["spread"]) * 0.78
	return d

static func _mats(skin: String) -> Dictionary:
	match skin:
		"dorada":
			return {"metal": Character.mat(Color(1.0, 0.72, 0.12), 0.18, 0.95, 0.18),
				"dark": Character.mat(Color(0.55, 0.34, 0.05), 0.28, 0.9),
				"wood": Character.mat(Color(0.95, 0.58, 0.10), 0.32, 0.65, 0.08),
				"accent": Character.mat(Color(1.0, 0.25, 0.20), 0.35, 0.3, 0.35)}
		"neon":
			return {"metal": Character.mat(Color(0.08, 0.10, 0.20), 0.30, 0.75),
				"dark": Character.mat(Color(0.04, 0.05, 0.10), 0.35, 0.7),
				"wood": Character.mat(Color(0.12, 0.08, 0.28), 0.45, 0.3),
				"accent": Character.mat(Color(0.0, 0.95, 1.0), 0.25, 0.1, 1.5)}
		"varadero":
			return {"metal": Character.mat(Color(0.12, 0.42, 0.48), 0.32, 0.65),
				"dark": Character.mat(Color(0.08, 0.16, 0.22), 0.35, 0.7),
				"wood": Character.mat_tex(Character.fabric_texture(Color(0.98, 0.55, 0.62), Color(0.0, 0.75, 0.78), "floral"), 0.55),
				"accent": Character.mat(Color(1.0, 0.62, 0.10), 0.4, 0.2, 0.25)}
		_:
			return {"metal": Character.mat(Color(0.11, 0.11, 0.13), 0.32, 0.85),
				"dark": Character.mat(Color(0.23, 0.23, 0.26), 0.36, 0.85),
				"wood": Character.mat_tex(Character.wood_texture(), 0.46),
				"accent": Character.mat(Color(0.0, 0.72, 0.78), 0.55)}

static func _barrel(g: Node3D, m: Dictionary, z0: float, z1: float, r: float = 0.016, y: float = 0.014) -> void:
	Character.cylinder(g, r, r, absf(z1 - z0), Vector3(0, y, (z0 + z1) * 0.5), m["metal"], Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(g, r * 1.7, r * 1.7, 0.075, Vector3(0, y, z1 + 0.03), m["dark"], Vector3(deg_to_rad(90), 0, 0))

static func _grip_mag(g: Node3D, m: Dictionary, mag_len: float = 0.24, curve: float = 0.0) -> void:
	Character.box(g, Vector3(0.05, 0.16, 0.065), Vector3(0, -0.13, 0.15), m["wood"], Vector3(deg_to_rad(18), 0, 0))
	Character.box(g, Vector3(0.055, mag_len, 0.08), Vector3(0, -0.10 - mag_len * 0.5, -0.06 - curve), m["dark"], Vector3(deg_to_rad(-10 - curve * 90.0), 0, 0))
	Character.torus(g, 0.042, 0.055, Vector3(0, -0.085, 0.035), m["metal"], Vector3(0, deg_to_rad(90), 0))

static func _stock(g: Node3D, m: Dictionary, kind: String) -> void:
	if kind == "wood":
		Character.box(g, Vector3(0.058, 0.13, 0.31), Vector3(0, -0.02, 0.39), m["wood"], Vector3(deg_to_rad(7), 0, 0))
		Character.box(g, Vector3(0.064, 0.16, 0.025), Vector3(0, -0.05, 0.56), m["dark"])
	elif kind == "skeleton":
		Character.box(g, Vector3(0.045, 0.045, 0.34), Vector3(0, 0.035, 0.40), m["dark"])
		Character.box(g, Vector3(0.045, 0.16, 0.05), Vector3(0, -0.03, 0.56), m["dark"])
		Character.box(g, Vector3(0.04, 0.04, 0.24), Vector3(0, -0.085, 0.43), m["dark"], Vector3(deg_to_rad(-14), 0, 0))
	else:
		Character.box(g, Vector3(0.055, 0.11, 0.30), Vector3(0, -0.01, 0.39), m["dark"], Vector3(deg_to_rad(4), 0, 0))
		Character.box(g, Vector3(0.06, 0.15, 0.04), Vector3(0, -0.035, 0.545), m["metal"])

static func _receiver(g: Node3D, m: Dictionary, length: float = 0.50, h: float = 0.105) -> void:
	Character.box(g, Vector3(0.065, h, length), Vector3.ZERO, m["metal"])
	Character.box(g, Vector3(0.07, 0.028, length * 0.88), Vector3(0, h * 0.62, -0.01), m["dark"])
	for i in range(5):
		Character.box(g, Vector3(0.075, 0.016, 0.028), Vector3(0, h * 0.62 + 0.022, -length * 0.34 + i * length * 0.17), m["metal"])
	Character.box(g, Vector3(0.068, 0.035, length * 0.30), Vector3(0, -0.01, 0.02), m["accent"])

static func _scope(g: Node3D, m: Dictionary, z: float = -0.02, big: bool = false) -> void:
	var r := 0.042 if big else 0.030
	Character.cylinder(g, r, r, 0.24 if big else 0.17, Vector3(0, 0.135, z), m["dark"], Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(g, r * 1.25, r * 1.25, 0.045, Vector3(0, 0.135, z - (0.13 if big else 0.095)), m["metal"], Vector3(deg_to_rad(90), 0, 0))
	Character.sphere(g, r * 0.82, Vector3(0, 0.135, z - (0.155 if big else 0.12)), Character.mat(Color(0.10, 0.55, 0.95), 0.12, 0.4, 0.7), Vector3(1, 1, 0.35))
	Character.box(g, Vector3(0.035, 0.055, 0.05), Vector3(0, 0.085, z), m["metal"])

# ---------------------------------------------------------- detalle fino
# Pasada de detalle sobre cada arma: placas laterales, pasadores, selector,
# ventana de expulsion, miras, freno de boca con ranuras, nervios de
# cargador/empunadura y gatillo. Sin assets: primitivas y materiales propios.
static func _pin(g: Node3D, m: Dictionary, pos: Vector3, r: float = 0.011) -> void:
	Character.cylinder(g, r, r, 0.082, pos, m["dark"], Vector3(0, 0, deg_to_rad(90)))

static func _trigger(g: Node3D, m: Dictionary, z: float = 0.035) -> void:
	Character.box(g, Vector3(0.016, 0.075, 0.022), Vector3(0, -0.075, z), m["dark"], Vector3(deg_to_rad(16), 0, 0))

static func _muzzle_slots(g: Node3D, m: Dictionary, z: float, y: float = 0.014, r: float = 0.030) -> void:
	for i in range(3):
		Character.box(g, Vector3(r * 2.15, 0.014, 0.020), Vector3(0, y + r * 0.55, z - i * 0.032), m["dark"])
		Character.box(g, Vector3(0.014, r * 1.5, 0.020), Vector3(r * 0.85, y, z - i * 0.032), m["dark"])
		Character.box(g, Vector3(0.014, r * 1.5, 0.020), Vector3(-r * 0.85, y, z - i * 0.032), m["dark"])
	Character.cylinder(g, r * 0.42, r * 0.42, 0.012, Vector3(0, y, z - 0.105), Character.mat(Color(0.01, 0.01, 0.02), 0.9), Vector3(deg_to_rad(90), 0, 0))

static func _sights(g: Node3D, m: Dictionary, front_z: float, rear_z: float, base_y: float = 0.075) -> void:
	# Mira delantera con poste y orejas protectoras; trasera con abertura.
	Character.box(g, Vector3(0.045, 0.030, 0.045), Vector3(0, base_y, front_z), m["dark"])
	Character.box(g, Vector3(0.010, 0.055, 0.010), Vector3(0, base_y + 0.038, front_z), m["metal"])
	Character.sphere(g, 0.009, Vector3(0, base_y + 0.068, front_z), m["accent"])
	for side in [-1.0, 1.0]:
		Character.box(g, Vector3(0.009, 0.052, 0.030), Vector3(0.026 * side, base_y + 0.032, front_z), m["dark"])
	Character.box(g, Vector3(0.052, 0.042, 0.035), Vector3(0, base_y + 0.012, rear_z), m["dark"])
	Character.box(g, Vector3(0.014, 0.020, 0.040), Vector3(0, base_y + 0.030, rear_z), Character.mat(Color(0.02, 0.02, 0.03), 0.9))

static func _mag_ribs(g: Node3D, m: Dictionary, top: Vector3, count: int, step_y: float, step_z: float, ang: float) -> void:
	for i in range(count):
		Character.box(g, Vector3(0.060, 0.016, 0.086), top + Vector3(0, -step_y * i, step_z * i), m["metal"], Vector3(deg_to_rad(ang), 0, 0))

static func _grip_ribs(g: Node3D, m: Dictionary, c: Vector3, ang: float = 18.0) -> void:
	for i in range(4):
		Character.box(g, Vector3(0.056, 0.013, 0.070), c + Vector3(0, -0.045 + i * 0.032, 0.014 - i * 0.010), m["dark"], Vector3(deg_to_rad(ang), 0, 0))

static func _receiver_detail(g: Node3D, m: Dictionary, length: float, y: float = 0.0) -> void:
	for side in [-1.0, 1.0]:
		# Placa lateral rebajada + ventana de expulsion + marca de acento.
		Character.box(g, Vector3(0.006, 0.062, length * 0.72), Vector3(0.035 * side, y + 0.004, -0.01), m["dark"])
		Character.box(g, Vector3(0.008, 0.030, length * 0.24), Vector3(0.036 * side, y + 0.022, -length * 0.10), Character.mat(Color(0.03, 0.03, 0.04), 0.55, 0.6))
		Character.box(g, Vector3(0.008, 0.012, length * 0.34), Vector3(0.037 * side, y - 0.030, length * 0.08), m["accent"])
	_pin(g, m, Vector3(0, y - 0.018, length * 0.34))
	_pin(g, m, Vector3(0, y - 0.018, -length * 0.36))
	# Selector de fuego y palanca de carga.
	Character.box(g, Vector3(0.014, 0.020, 0.085), Vector3(0.044, y - 0.012, length * 0.24), m["metal"], Vector3(deg_to_rad(-28), 0, 0))
	Character.sphere(g, 0.015, Vector3(0.048, y - 0.028, length * 0.30), m["dark"])
	Character.box(g, Vector3(0.070, 0.020, 0.035), Vector3(0, y + 0.045, length * 0.52), m["dark"])

static func _detail(g: Node3D, id: String, m: Dictionary) -> void:
	match id:
		"akm":
			_receiver_detail(g, m, 0.50)
			_sights(g, m, -0.74, 0.16, 0.070)
			_muzzle_slots(g, m, -0.86)
			_mag_ribs(g, m, Vector3(0, -0.22, -0.10), 4, 0.085, -0.038, -24.0)
			_grip_ribs(g, m, Vector3(0, -0.13, 0.15))
			_trigger(g, m)
		"m4":
			_receiver_detail(g, m, 0.46)
			# Punto rojo sobre el riel + torreta.
			Character.box(g, Vector3(0.055, 0.075, 0.11), Vector3(0, 0.145, -0.05), m["dark"])
			Character.cylinder(g, 0.030, 0.030, 0.02, Vector3(0, 0.150, -0.11), Character.mat(Color(0.10, 0.55, 0.95), 0.12, 0.4, 0.7), Vector3(deg_to_rad(90), 0, 0))
			Character.cylinder(g, 0.018, 0.018, 0.030, Vector3(0, 0.195, -0.05), m["metal"])
			_sights(g, m, -0.70, 0.20, 0.062)
			_muzzle_slots(g, m, -0.84, 0.014, 0.026)
			# Respiraderos del guardamanos en ambas caras.
			for side in [-1.0, 1.0]:
				for i in range(5):
					Character.cylinder(g, 0.011, 0.011, 0.012, Vector3(0.052 * side, 0.012, -0.27 - i * 0.055), Character.mat(Color(0.02, 0.02, 0.03), 0.8), Vector3(0, 0, deg_to_rad(90)))
			_mag_ribs(g, m, Vector3(0, -0.20, -0.075), 4, 0.070, -0.016, -14.0)
			_grip_ribs(g, m, Vector3(0, -0.13, 0.15))
			_trigger(g, m)
			Character.box(g, Vector3(0.058, 0.035, 0.16), Vector3(0, 0.055, 0.42), m["metal"])  # carrillera
		"mp40":
			_receiver_detail(g, m, 0.40)
			_sights(g, m, -0.44, 0.14, 0.060)
			_muzzle_slots(g, m, -0.50, 0.014, 0.028)
			for side in [-1.0, 1.0]:
				for i in range(4):
					Character.cylinder(g, 0.010, 0.010, 0.012, Vector3(0.037 * side, 0.010, -0.28 - i * 0.040), Character.mat(Color(0.02, 0.02, 0.03), 0.8), Vector3(0, 0, deg_to_rad(90)))
			_mag_ribs(g, m, Vector3(0, -0.16, -0.10), 5, 0.062, 0.0, 0.0)
			_grip_ribs(g, m, Vector3(0, -0.13, 0.13), 14.0)
			_trigger(g, m, 0.02)
			Character.sphere(g, 0.020, Vector3(0.055, 0.030, 0.02), m["dark"])  # palanca de armar
		"pump":
			_receiver_detail(g, m, 0.42)
			Character.sphere(g, 0.013, Vector3(0, 0.085, -0.74), m["accent"])  # punto de mira
			_muzzle_slots(g, m, -0.80, 0.035, 0.034)
			# Cartuchera en la culata con cartuchos rojos.
			for i in range(4):
				Character.cylinder(g, 0.016, 0.016, 0.075, Vector3(0.042, -0.015, 0.30 + i * 0.055), Character.mat(Color(0.85, 0.12, 0.10), 0.45), Vector3(0, 0, deg_to_rad(8)))
				Character.cylinder(g, 0.017, 0.017, 0.020, Vector3(0.045, 0.028, 0.30 + i * 0.055), Character.mat(Color(0.90, 0.70, 0.25), 0.3, 0.8))
			_grip_ribs(g, m, Vector3(0, -0.13, 0.15))
			_trigger(g, m)
		"double":
			for side in [-1.0, 1.0]:
				Character.box(g, Vector3(0.008, 0.070, 0.16), Vector3(0.041 * side, 0.0, 0.10), m["accent"])  # grabado
				Character.box(g, Vector3(0.018, 0.055, 0.030), Vector3(0.028 * side, 0.075, 0.16), m["dark"], Vector3(deg_to_rad(24), 0, 0))  # martillos
				_muzzle_slots(g, m, -0.66, 0.025, 0.020)
			Character.box(g, Vector3(0.030, 0.018, 0.09), Vector3(0, 0.068, 0.08), m["metal"], Vector3(deg_to_rad(-12), 0, 0))  # palanca de quiebre
			Character.sphere(g, 0.012, Vector3(0, 0.068, -0.60), m["accent"])
			_grip_ribs(g, m, Vector3(0, -0.13, 0.18), 20.0)
			_trigger(g, m, 0.08)
		"awm", "svd":
			_receiver_detail(g, m, 0.52)
			# Torretas de la mira (arriba y lateral) + anillas.
			var sz := -0.03 if id == "awm" else 0.02
			Character.cylinder(g, 0.024, 0.024, 0.045, Vector3(0, 0.195, sz), m["metal"])
			Character.cylinder(g, 0.020, 0.020, 0.040, Vector3(0.055, 0.135, sz), m["metal"], Vector3(0, 0, deg_to_rad(90)))
			for dz in [-0.07, 0.07]:
				Character.torus(g, 0.038, 0.048, Vector3(0, 0.135, sz + dz), m["dark"], Vector3(deg_to_rad(90), 0, 0))
			# Cerrojo con bola, carrillera y freno de boca grande.
			Character.cylinder(g, 0.011, 0.011, 0.09, Vector3(0.055, 0.010, 0.14), m["metal"], Vector3(0, 0, deg_to_rad(65)))
			Character.sphere(g, 0.024, Vector3(0.095, -0.018, 0.14), m["dark"])
			Character.box(g, Vector3(0.062, 0.040, 0.20), Vector3(0, 0.055, 0.42), m["wood"])
			_muzzle_slots(g, m, -1.14 if id == "awm" else -1.04, 0.020, 0.034)
			_mag_ribs(g, m, Vector3(0, -0.19, -0.07), 3, 0.065, -0.020, -16.0)
			_grip_ribs(g, m, Vector3(0, -0.13, 0.15))
			_trigger(g, m)
		"pistol":
			# Estrias de la corredera, martillo, cola de castor y base del cargador.
			for side in [-1.0, 1.0]:
				for i in range(5):
					Character.box(g, Vector3(0.006, 0.055, 0.014), Vector3(0.031 * side, 0.045, 0.015 - i * 0.028), m["dark"], Vector3(deg_to_rad(14), 0, 0))
					Character.box(g, Vector3(0.006, 0.050, 0.013), Vector3(0.031 * side, 0.045, -0.185 - i * 0.026), m["dark"], Vector3(deg_to_rad(14), 0, 0))
				Character.box(g, Vector3(0.006, 0.16, 0.062), Vector3(0.030 * side, -0.10, 0.035), m["dark"], Vector3(deg_to_rad(13), 0, 0))
				_pin(g, m, Vector3(0, -0.055, 0.030), 0.009)
				_pin(g, m, Vector3(0, -0.155, 0.055), 0.009)
			Character.box(g, Vector3(0.030, 0.055, 0.028), Vector3(0, 0.085, 0.085), m["dark"], Vector3(deg_to_rad(32), 0, 0))
			Character.box(g, Vector3(0.045, 0.025, 0.07), Vector3(0, 0.030, 0.085), m["metal"])
			Character.box(g, Vector3(0.062, 0.030, 0.10), Vector3(0, -0.228, 0.062), m["dark"], Vector3(deg_to_rad(13), 0, 0))
			Character.box(g, Vector3(0.016, 0.040, 0.016), Vector3(0, 0.125, 0.045), m["dark"])  # alza
			_muzzle_slots(g, m, -0.40, 0.035, 0.022)
			_trigger(g, m, -0.045)
		"machete":
			# Vaciado de la hoja, filo claro, remaches y cordon.
			Character.box(g, Vector3(0.022, 0.020, 0.62), Vector3(0, 0.038, -0.42), Character.mat(Color(0.55, 0.60, 0.66), 0.25, 0.9), Vector3(deg_to_rad(-4), 0, 0))
			for i in range(3):
				_pin(g, m, Vector3(0, -0.02, 0.03 + i * 0.075), 0.010)
			Character.torus(g, 0.045, 0.056, Vector3(0, -0.075, 0.20), m["accent"], Vector3(deg_to_rad(18), 0, 0))
		"grenade":
			# Segmentos verticales del cuerpo y banda de color.
			for i in range(8):
				var a := TAU * float(i) / 8.0
				Character.box(g, Vector3(0.016, 0.17, 0.016), Vector3(sin(a) * 0.098, -0.02, -0.08 + cos(a) * 0.098), m["dark"], Vector3(0, a, 0))
			Character.torus(g, 0.092, 0.104, Vector3(0, 0.035, -0.08), m["accent"])
		"wall":
			# Marco con pernos, franjas de peligro y rejilla de energia.
			for sx in [-0.17, 0.17]:
				for sy in [-0.20, 0.24]:
					Character.sphere(g, 0.022, Vector3(sx, sy, -0.225), m["dark"])
			for i in range(5):
				Character.box(g, Vector3(0.055, 0.040, 0.090), Vector3(-0.16 + i * 0.08, -0.25, -0.18), Character.mat(Color(1.0, 0.80, 0.10) if i % 2 == 0 else Color(0.05, 0.05, 0.06), 0.5), Vector3(0, 0, deg_to_rad(24)))
			for i in range(3):
				Character.box(g, Vector3(0.40, 0.010, 0.012), Vector3(0, -0.10 + i * 0.13, -0.222), m["accent"])
			for i in range(3):
				Character.box(g, Vector3(0.010, 0.46, 0.012), Vector3(-0.13 + i * 0.13, 0.02, -0.222), m["accent"])


static func build(id: String, skin: String = "normal", attachments: Dictionary = {}) -> Node3D:
	var g := Node3D.new()
	var m := _mats(skin)
	match id:
		"akm":
			if skin == "normal":
				Character.build_akm(g)
			else:
				_receiver(g, m, 0.50)
				_stock(g, m, "wood")
				Character.box(g, Vector3(0.072, 0.09, 0.28), Vector3(0, -0.008, -0.38), m["wood"])
				_barrel(g, m, -0.50, -0.84)
				_grip_mag(g, m, 0.34, 0.10)
		"m4":
			_receiver(g, m, 0.46, 0.095)
			_stock(g, m, "tactical")
			Character.cylinder(g, 0.052, 0.052, 0.34, Vector3(0, 0.0, -0.40), m["dark"], Vector3(deg_to_rad(90), 0, 0))
			for i in range(6):
				Character.torus(g, 0.050, 0.058, Vector3(0, 0, -0.26 - i * 0.055), m["accent"] if i == 3 else m["metal"])
			_barrel(g, m, -0.56, -0.82, 0.014)
			Character.box(g, Vector3(0.02, 0.09, 0.03), Vector3(0, 0.09, -0.30), m["dark"])
			_grip_mag(g, m, 0.27, 0.035)
		"mp40":
			_receiver(g, m, 0.40, 0.09)
			Character.box(g, Vector3(0.04, 0.035, 0.30), Vector3(0, 0.02, 0.36), m["dark"])
			Character.box(g, Vector3(0.045, 0.13, 0.04), Vector3(0, -0.03, 0.50), m["metal"])
			_barrel(g, m, -0.20, -0.48, 0.018)
			Character.cylinder(g, 0.035, 0.035, 0.16, Vector3(0, 0.01, -0.34), m["dark"], Vector3(deg_to_rad(90), 0, 0))
			Character.box(g, Vector3(0.05, 0.34, 0.065), Vector3(0, -0.24, -0.10), m["metal"])
			Character.box(g, Vector3(0.05, 0.15, 0.06), Vector3(0, -0.13, 0.13), m["wood"], Vector3(deg_to_rad(14), 0, 0))
		"pump":
			_receiver(g, m, 0.42, 0.10)
			_stock(g, m, "wood")
			_barrel(g, m, -0.20, -0.78, 0.024, 0.035)
			Character.cylinder(g, 0.020, 0.020, 0.52, Vector3(0, -0.035, -0.46), m["dark"], Vector3(deg_to_rad(90), 0, 0))
			Character.capsule(g, 0.052, 0.26, Vector3(0, -0.045, -0.50), m["wood"], Vector3(deg_to_rad(90), 0, 0), Vector3(1, 1, 0.82))
			for i in range(4):
				Character.torus(g, 0.050, 0.058, Vector3(0, -0.045, -0.58 + i * 0.055), m["dark"])
			Character.box(g, Vector3(0.05, 0.16, 0.065), Vector3(0, -0.13, 0.15), m["wood"], Vector3(deg_to_rad(18), 0, 0))
		"double":
			_stock(g, m, "wood")
			Character.box(g, Vector3(0.075, 0.11, 0.24), Vector3(0, 0, 0.10), m["metal"])
			for side in [-1.0, 1.0]:
				Character.cylinder(g, 0.027, 0.027, 0.62, Vector3(0.032 * side, 0.025, -0.32), m["dark"], Vector3(deg_to_rad(90), 0, 0))
				Character.cylinder(g, 0.031, 0.031, 0.05, Vector3(0.032 * side, 0.025, -0.64), m["metal"], Vector3(deg_to_rad(90), 0, 0))
			Character.capsule(g, 0.045, 0.30, Vector3(0, -0.045, -0.28), m["wood"], Vector3(deg_to_rad(90), 0, 0), Vector3(1.25, 1, 0.75))
			Character.box(g, Vector3(0.05, 0.16, 0.065), Vector3(0, -0.13, 0.18), m["wood"], Vector3(deg_to_rad(20), 0, 0))
		"awm":
			_receiver(g, m, 0.52, 0.10)
			_stock(g, m, "skeleton")
			Character.capsule(g, 0.052, 0.42, Vector3(0, -0.01, -0.46), m["dark"], Vector3(deg_to_rad(90), 0, 0), Vector3(1, 1, 0.8))
			_barrel(g, m, -0.62, -1.12, 0.018, 0.02)
			_scope(g, m, -0.03, true)
			_grip_mag(g, m, 0.20, 0.0)
			for side in [-1.0, 1.0]:
				Character.cylinder(g, 0.011, 0.011, 0.30, Vector3(0.09 * side, -0.16, -0.72), m["metal"], Vector3(0, 0, deg_to_rad(28 * side)))
		"svd":
			_receiver(g, m, 0.52, 0.095)
			_stock(g, m, "wood")
			Character.box(g, Vector3(0.07, 0.085, 0.34), Vector3(0, -0.005, -0.42), m["wood"])
			_barrel(g, m, -0.58, -1.02, 0.015, 0.018)
			_scope(g, m, 0.02, false)
			_grip_mag(g, m, 0.26, 0.06)
		"pistol":
			Character.box(g, Vector3(0.055, 0.085, 0.34), Vector3(0, 0.035, -0.10), m["metal"])
			Character.box(g, Vector3(0.058, 0.035, 0.30), Vector3(0, 0.095, -0.10), m["dark"])
			_barrel(g, m, -0.26, -0.38, 0.018, 0.035)
			Character.box(g, Vector3(0.055, 0.24, 0.085), Vector3(0, -0.10, 0.035), m["wood"], Vector3(deg_to_rad(13), 0, 0))
			Character.torus(g, 0.040, 0.052, Vector3(0, -0.045, -0.055), m["metal"], Vector3(0, deg_to_rad(90), 0))
			Character.box(g, Vector3(0.018, 0.045, 0.018), Vector3(0, 0.135, -0.25), m["accent"])
		"machete":
			Character.cylinder(g, 0.030, 0.034, 0.24, Vector3(0, -0.02, 0.10), m["wood"], Vector3(deg_to_rad(90), 0, 0))
			Character.torus(g, 0.034, 0.044, Vector3(0, -0.02, 0.0), m["accent"])
			var blade := Character.box(g, Vector3(0.018, 0.105, 0.72), Vector3(0, 0.015, -0.42), Character.mat(Color(0.82, 0.86, 0.90), 0.18, 0.95))
			blade.rotation.x = deg_to_rad(-4)
			Character.box(g, Vector3(0.020, 0.018, 0.70), Vector3(0, -0.045, -0.42), m["accent"], Vector3(deg_to_rad(-4), 0, 0))
			Character.cylinder(g, 0.001, 0.052, 0.18, Vector3(0, 0.035, -0.85), Character.mat(Color(0.82, 0.86, 0.90), 0.18, 0.95), Vector3(deg_to_rad(-90), 0, 0), Vector3(0.22, 1, 1))
		"grenade":
			Character.sphere(g, 0.105, Vector3(0, -0.02, -0.08), Character.mat(Color(0.22, 0.34, 0.16), 0.55, 0.35), Vector3(0.92, 1.08, 0.92))
			for i in range(3):
				Character.torus(g, 0.088, 0.100, Vector3(0, -0.075 + i * 0.055, -0.08), m["dark"])
			Character.cylinder(g, 0.035, 0.045, 0.075, Vector3(0, 0.115, -0.08), m["metal"])
			Character.torus(g, 0.045, 0.056, Vector3(0.065, 0.15, -0.08), m["accent"], Vector3(0, deg_to_rad(90), 0))
			Character.box(g, Vector3(0.025, 0.13, 0.045), Vector3(0.085, 0.045, -0.08), m["dark"], Vector3(0, 0, deg_to_rad(-12)))
		"wall":
			Character.rounded_panel(g, Vector3(0.42, 0.52, 0.07), Vector3(0, 0.02, -0.18), Character.mat(Color(0.10, 0.55, 0.72, 0.82), 0.35, 0.2, 0.35))
			Character.box(g, Vector3(0.46, 0.045, 0.085), Vector3(0, 0.29, -0.18), m["accent"])
			Character.box(g, Vector3(0.46, 0.045, 0.085), Vector3(0, -0.25, -0.18), m["dark"])
			Character.sphere(g, 0.075, Vector3(0, 0.02, -0.235), m["accent"], Vector3(1, 1, 0.4))
	_detail(g, id, m)
	# Accesorios visibles (tambien cambian estadisticas en effective()).
	if attachments.get("scope", false) and id not in ["awm", "svd", "machete", "grenade", "wall"]:
		_scope(g, m, -0.02, false)
	if attachments.get("silencer", false) and id not in ["machete", "grenade", "wall"]:
		var mz := -0.92 if id in ["akm", "m4"] else (-1.20 if id in ["awm", "svd"] else (-0.58 if id == "mp40" else -0.48))
		Character.cylinder(g, 0.037, 0.037, 0.24, Vector3(0, 0.018, mz), m["dark"], Vector3(deg_to_rad(90), 0, 0))
		Character.torus(g, 0.035, 0.043, Vector3(0, 0.018, mz - 0.08), m["accent"])
	if attachments.get("mag", false) and id not in ["machete", "grenade", "wall", "double", "pump"]:
		Character.box(g, Vector3(0.06, 0.20, 0.085), Vector3(0, -0.42, -0.13), m["accent"], Vector3(deg_to_rad(-16), 0, 0))
	if attachments.get("grip", false) and id not in ["machete", "grenade", "wall", "pistol"]:
		Character.capsule(g, 0.032, 0.17, Vector3(0, -0.14, -0.42), m["dark"], Vector3(deg_to_rad(12), 0, 0))
	return g

static func add_hands(g: Node3D, skin_mat: Material, id: String) -> void:
	# Manos con dedos cerrados sobre empunadura y guardamanos: se ven
	# agarrando de verdad desde frente y tres cuartos.
	var grips := [Vector3(0, -0.13, 0.15), Vector3(0, -0.045, -0.40)]
	if id == "pistol":
		grips = [Vector3(0, -0.10, 0.035), Vector3(0.035, -0.13, 0.05)]
	elif id == "machete":
		grips = [Vector3(0, -0.02, 0.10)]
	elif id == "grenade":
		grips = [Vector3(0, -0.04, -0.08)]
	elif id == "wall":
		grips = [Vector3(-0.16, -0.18, -0.16), Vector3(0.16, -0.18, -0.16)]
	elif id in ["awm", "svd"]:
		grips[1] = Vector3(0, -0.055, -0.48)
	for gi in range(grips.size()):
		var c: Vector3 = grips[gi]
		var hand := Node3D.new()
		hand.position = c
		g.add_child(hand)
		Character.sphere(hand, 0.072, Vector3(0.018, 0.01, 0.018), skin_mat, Vector3(0.92, 1.05, 1.12))
		for f in range(4):
			var z := -0.045 + f * 0.030
			Character.capsule(hand, 0.017, 0.075, Vector3(-0.038, -0.018, z), skin_mat, Vector3(0, 0, deg_to_rad(72)))
			Character.capsule(hand, 0.015, 0.060, Vector3(-0.012, -0.058, z), skin_mat, Vector3(deg_to_rad(18), 0, deg_to_rad(18)))
			Character.sphere(hand, 0.019, Vector3(0.030, -0.045, z), skin_mat)
		Character.capsule(hand, 0.019, 0.085, Vector3(0.055, 0.035, -0.035), skin_mat, Vector3(deg_to_rad(48), 0, deg_to_rad(-38)))

static func rarity_color(rarity: String) -> Color:
	match rarity:
		"legendaria": return Color(1.0, 0.72, 0.10)
		"epica": return Color(0.72, 0.30, 1.0)
		"rara": return Color(0.10, 0.65, 1.0)
		_: return Color(0.35, 0.95, 0.55)

static func build_loot(id: String, skin: String = "normal") -> Node3D:
	var root := Node3D.new()
	var d := def(id)
	var rc := rarity_color(d["rarity"])
	Character.cylinder(root, 0.62, 0.72, 0.07, Vector3(0, 0.04, 0), Character.mat(Color(0.08, 0.12, 0.18), 0.6))
	Character.torus(root, 0.58, 0.66, Vector3(0, 0.09, 0), Character.mat(rc, 0.3, 0.2, 1.1))
	# Haz de luz del color de rareza: el loot se lee desde lejos, como en
	# todo battle royale movil. Transparente y sin sombra.
	var beam_mat := Character.mat(Color(rc.r, rc.g, rc.b, 0.15), 0.2, 0.0, 0.9)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam := Character.cylinder(root, 0.24, 0.38, 2.3, Vector3(0, 1.25, 0), beam_mat)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(3):
		var gem := Character.box(root, Vector3(0.09, 0.09, 0.09), Vector3(sin(i * TAU / 3.0) * 0.52, 0.30 + i * 0.16, cos(i * TAU / 3.0) * 0.52), Character.mat(rc, 0.25, 0.2, 1.2), Vector3(deg_to_rad(45), deg_to_rad(45), 0))
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w := build(id, skin)
	w.position = Vector3(0, 0.62, 0)
	w.rotation.y = deg_to_rad(24)
	w.scale = Vector3.ONE * 0.92
	root.add_child(w)
	var label := Label3D.new()
	label.text = d["name"] + ("\n" + SKIN_NAMES[skin] if skin != "normal" else "")
	label.font_size = 72
	label.pixel_size = 0.0038
	label.modulate = Color.WHITE
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.28
	root.add_child(label)
	return root
