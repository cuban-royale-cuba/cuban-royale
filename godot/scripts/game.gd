extends Node3D
## CUBAN ROYALE - partida 3D en el Malecon (Godot 4.3, Mobile renderer).
## Mundo, personaje y bots generados por codigo con materiales e iluminacion real.

const Character := preload("res://scripts/character.gd")
const PersonajeReal := preload("res://scripts/personaje_real.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Maps := preload("res://scripts/maps.gd")
const Settings := preload("res://scripts/settings.gd")
const Sonidos := preload("res://scripts/sonidos.gd")

var player: CharacterBody3D
var parts: Dictionary
var cam_pivot: Node3D
var camera: Camera3D
var cam_arm: SpringArm3D
var cam_yaw := 0.0
var cam_pitch := -0.32
var vel_y := 0.0
var hp := 100.0
var inventory: Array = []
var current_slot := 0
var loot_items: Array = []
var projectiles: Array = []
var crouching := false
var crouch_amt := 0.0
var swing_t := 0.0
var trigger_latched := false
var kills := 0
var alive := 10
var fire_cooldown := 0.0
var recoil := 0.0
var reload_t := 0.0
var run_t := 0.0
var firing := false
var joy_vec := Vector2.ZERO
var joy_touch := -1
var look_touch := -1
var shot_mode := ""
var bots: Array = []
var caida_jugador := false
var paracaidas_jugador: Node3D
var avion: Node3D # avion de salto que cruza el mapa al empezar
var avion_helices: Array = []
var avion_estela_t := 0.0
# Caja de suministros: cae en paracaidas a mitad de partida con humo rojo.
var caja: Node3D
var caja_tapa: Node3D
var caja_paracaidas: Node3D
var caja_estado := "espera" # espera | cayendo | suelo | abierta
var caja_t := 40.0
var caja_humo_t := 0.0
var caja_num := 0
var tracers: Array = []
# Efectos de combate: fogonazo, chispas/polvo, casquillos y numeros de dano.
var vfx: Array = [] # {node,t,vel,grav,spin,crece}
var vfx_mats: Dictionary = {}
var hitmarker: Label
var hitmarker_t := 0.0
var muzzle: OmniLight3D
var sea_mat: ShaderMaterial
var time := 0.0
var nubes_mm: MultiMesh
var nubes_datos: Array = [] # {pos, escala}
var gaviotas: Array = [] # {nodo, ala_i, ala_d, radio, altura, fase, vel, centro}

var hp_bar: ProgressBar
var ammo_label: Label
var alive_label: Label
var msg_label: Label
var minimap: Control
var joy_base: Control
var joy_knob: Control
var weapon_label: Label
var slot_label: Label
var pickup_btn: Button
var settings: Dictionary = {}
var hud_layout: Dictionary = {}
var hud_controls: Dictionary = {}
var map_id := "malecon"
var map_info: Dictionary = {}
var aiming := false
var fps_label: Label
var sun: DirectionalLight3D
var low_fps_t := 0.0
var high_fps_t := 0.0
var emote_t := 0.0
var emote_clip := ""
var emote_panel: PanelContainer
var sfx: Node
# Online por salas: reconexion en partida y jugadores remotos en vivo.
var online_ws := WebSocketPeer.new()
var online_activo := false
var online_id := ""
var online_nombres: Dictionary = {}
var remotos: Dictionary = {}
var online_send_t := 0.0
var online_ping_t := 0.0
var online_ping_ms := -1
var online_ping_sent := 0
var online16_tiros := 0 # solo prueba de captura
# Zona segura real: fases de espera/cierre, dano fuera, bots huyen hacia dentro.
var zona_label: Label
var zona_pared: MeshInstance3D
var zona_anillo: MeshInstance3D
var zona_centro := Vector2.ZERO
var zona_radio := 102.0
var zona_centro_ini := Vector2.ZERO
var zona_radio_ini := 102.0
var zona_centro_dest := Vector2.ZERO
var zona_radio_dest := 102.0
var zona_fase := 0
var zona_estado := "espera" # espera | cerrando | final
var zona_t := 45.0
var zona_dano_t := 0.0
var zona_rng := RandomNumberGenerator.new()
const ZONA_FASES := [
	[45.0, 30.0, 62.0, 1.0], [35.0, 25.0, 40.0, 2.0], [30.0, 20.0, 24.0, 3.0],
	[25.0, 15.0, 13.0, 5.0], [20.0, 12.0, 7.0, 8.0]]

const SKINS := [
	{"skin": Color(0.72, 0.48, 0.32), "shirt": Color(0.96, 0.94, 0.90), "shorts": Color(0.16, 0.28, 0.52), "cap": Color(0.95, 0.95, 0.95), "accent": Color(0.0, 0.75, 0.80), "crown": true, "style": "repartero"},
	{"skin": Color(0.78, 0.55, 0.38), "shirt": Color(1.0, 0.55, 0.65), "shorts": Color(0.20, 0.32, 0.55), "accent": Color(1.0, 0.45, 0.55), "female": true, "hat": true, "style": "guajira"},
	{"skin": Color(0.65, 0.42, 0.28), "shirt": Color(0.92, 0.94, 0.97), "shorts": Color(0.85, 0.82, 0.72), "cap": Color(0.85, 0.15, 0.20), "accent": Color(0.10, 0.30, 0.70), "style": "marinero"},
	{"skin": Color(0.70, 0.50, 0.35), "shirt": Color(0.95, 0.75, 0.10), "shorts": Color(0.30, 0.34, 0.22), "accent": Color(0.95, 0.75, 0.10), "helmet": true, "style": "juragua"},
	{"skin": Color(0.55, 0.35, 0.22), "shirt": Color(0.10, 0.12, 0.18), "shorts": Color(0.08, 0.08, 0.12), "cap": Color(0.08, 0.08, 0.10), "accent": Color(0.0, 0.90, 0.95), "style": "neon"},
	{"skin": Color(0.80, 0.58, 0.40), "shirt": Color(0.0, 0.70, 0.65), "shorts": Color(0.95, 0.55, 0.10), "cap": Color(1.0, 0.60, 0.05), "accent": Color(1.0, 0.60, 0.05), "style": "playero"},
]
# Orden segun la skin de cada bot: guajira, marinero, juragua, neon,
# playero, repartero y se repite el ciclo.
const BOT_NAMES := ["La Guajira", "El Marinero", "Juraguá", "Neón", "Varadero", "El Asere", "La Reina", "Capitán", "Yosvani"]

func _ready() -> void:
	# Efectivos (preset/auto resueltos): sol, camara y niebla los leen aqui.
	settings = Settings.effective_graphics(Settings.load_all())
	hud_layout = Settings.load_hud(int(settings["hud_profile"]))
	var cfg := ConfigFile.new()
	cfg.load("user://cuban_royale.cfg")
	map_id = str(cfg.get_value("partida", "mapa", "malecon"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_mode = arg.trim_prefix("--shot=")
			if shot_mode.begins_with("map-"):
				map_id = shot_mode.trim_prefix("map-")
			elif shot_mode in ["varadero", "sierra", "vinales", "juragua", "playa23", "sierra24", "vinales25", "juragua26", "ff36", "ff37", "ff38", "ff39"]:
				map_id = "varadero" if shot_mode == "playa23" else ("sierra" if shot_mode in ["sierra24", "ff36", "ff37", "ff38", "ff39"] else ("vinales" if shot_mode == "vinales25" else ("juragua" if shot_mode == "juragua26" else shot_mode)))
	if map_id not in Maps.INFO:
		map_id = "malecon"
	map_info = Maps.INFO[map_id]
	sfx = Sonidos.new()
	add_child(sfx)
	_build_environment()
	Settings.apply(settings, get_viewport())
	if shot_mode != "":
		# Captura en nube sin GPU: escala menor, resto segun ajustes.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale = 0.65
	if map_id == "malecon":
		_build_world()
	else:
		Maps.build(self, map_id)
	_build_zona(cfg)
	_build_player()
	_build_bots()
	if shot_mode == "" or shot_mode in ["paracaidas27", "paracaidas28", "avion29"]:
		_iniciar_caida()
	_build_loot()
	_build_hud()
	_update_hud()
	_online_iniciar(cfg)
	if shot_mode in ["game", "game4", "play", "front3", "back3", "squad3", "escuadra5", "escuadra6", "espalda11", "emotes12", "online15", "online16", "arsenal3", "arsenal10", "balcones", "letreros", "toldos", "vitrinas", "morro", "color", "cielo", "zona20", "calle21", "combate22", "playa23", "sierra24", "vinales25", "juragua26", "paracaidas27", "paracaidas28", "avion29", "caja30", "ff31", "ff32", "ff33", "ff34", "ff35", "ff36", "ff37", "ff38", "ff39", "varadero", "sierra", "vinales", "juragua"] or shot_mode.begins_with("map-"):
		if shot_mode in ["game", "game4", "front3"]:
			cam_yaw = deg_to_rad(228.0)
			cam_pitch = -0.06
			player.rotation.y = deg_to_rad(102.0)
			cam_arm.spring_length = 2.95
			bots[0]["body"].position = Vector3(-3.6, 0.1, 10.6)
			bots[0]["body"].rotation.y = deg_to_rad(88.0)
			bots[1]["body"].position = Vector3(2.7, 0.1, 10.4)
			bots[1]["body"].rotation.y = deg_to_rad(122.0)
		elif shot_mode in ["squad3", "escuadra5", "escuadra6", "espalda11", "emotes12", "ff35"]:
			# Escuadra de frente: repartero, guajira, marinero y Juragua.
			cam_yaw = 0.0
			cam_pitch = -0.08
			cam_arm.spring_length = 4.6 if shot_mode in ["escuadra6", "espalda11", "emotes12", "ff35"] else 8.2
			# escuadra5 en z=-30: en z=6 el almendron turquesa tapa la foto.
			var z_esc := -30.0 if shot_mode in ["escuadra5", "escuadra6", "espalda11", "emotes12", "ff35"] else 6.0
			player.position = Vector3(-3.3, 0.1, z_esc)
			player.rotation.y = 0.0 if shot_mode == "espalda11" else deg_to_rad(180.0)
			for i in range(3):
				bots[i]["body"].position = Vector3(-2.1 + i * 1.2, 0.1, z_esc)
				bots[i]["body"].rotation.y = 0.0 if shot_mode == "espalda11" else deg_to_rad(180.0)
			for i in range(3, bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			if shot_mode == "emotes12":
				# Cada quien con su emote y el panel abierto, como en partida.
				_hacer_emote(0)
				for i in range(3):
					bots[i]["emote"] = PersonajeReal.EMOTES[i + 1]["clip"]
				emote_panel.visible = true
		elif shot_mode.begins_with("map-"):
			var views := {"malecon":[Vector3(0,0.1,18), -18.0], "sierra":[Vector3(13,0.1,36), 22.0],
				"vinales":[Vector3(0,0.1,44), 12.0], "varadero":[Vector3(-4,0.1,32), -24.0],
				"juragua":[Vector3(16,0.1,14), 30.0]}
			player.position = views[map_id][0]
			cam_yaw = deg_to_rad(views[map_id][1])
			cam_pitch = -0.30
			cam_arm.spring_length = 8.2
			player.rotation.y = cam_yaw
			for i in range(3):
				bots[i]["body"].position = player.position + Vector3(-4 + i * 4.0, 0, -9)
				bots[i]["body"].rotation.y = cam_yaw
		elif shot_mode == "balcones":
			# Fachada de cerca: balcones con baranda, macetas, toldo y letrero.
			player.position = Vector3(-1.0, 0.1, 14)
			cam_yaw = deg_to_rad(-88.0)
			cam_pitch = 0.10
			cam_arm.spring_length = 6.5
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "letreros":
			# A lo largo de la calle: letreros verticales de frente.
			player.position = Vector3(2.0, 0.1, 30)
			cam_yaw = deg_to_rad(14.0)
			cam_pitch = 0.04
			cam_arm.spring_length = 7.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "toldos":
			# Planta baja en diagonal: toldos a rayas sobre los portales.
			player.position = Vector3(1.5, 0.1, 26)
			cam_yaw = deg_to_rad(-32.0)
			cam_pitch = 0.03
			cam_arm.spring_length = 7.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "vitrinas":
			# Planta baja de cerca: vitrinas con cristal, productos y puerta.
			player.position = Vector3(4.5, 0.1, 18)
			cam_yaw = deg_to_rad(-82.0)
			cam_pitch = 0.02
			cam_arm.spring_length = 6.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "morro":
			# Desde el muro mirando al Morro: mar, espuma, rocas y faro.
			player.position = Vector3(-7.0, 0.1, -86)
			cam_yaw = deg_to_rad(44.0)
			cam_pitch = 0.05
			cam_arm.spring_length = 7.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "cielo":
			# Cielo vivo: nubes, sol con halo y gaviotas sobre el mar.
			player.position = Vector3(-2.0, 0.1, 20)
			cam_yaw = deg_to_rad(80.0)
			cam_pitch = 0.34
			cam_arm.spring_length = 8.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "color":
			# Vista amplia de calle: grado pastel de fachadas + cielo/mar.
			player.position = Vector3(-2.0, 0.1, 36)
			cam_yaw = deg_to_rad(-40.0)
			cam_pitch = -0.10
			cam_arm.spring_length = 9.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "zona20":
			# Zona a mitad de cierre: pared cruzando la calle, jugador fuera.
			zona_estado = "cerrando"
			zona_fase = 1
			zona_t = 12.0
			zona_centro_ini = Vector2(0, -4)
			zona_radio_ini = 44.0
			zona_centro_dest = Vector2(0, -10)
			zona_radio_dest = 26.0
			zona_centro = Vector2(0, -7)
			zona_radio = 35.0
			_aplicar_zona()
			player.position = Vector3(0, 0.1, 34)
			cam_yaw = 0.0
			cam_pitch = -0.10
			cam_arm.spring_length = 6.5
			player.rotation.y = 0.0
			for i in range(3):
				bots[i]["body"].position = Vector3(-3.0 + i * 3.0, 0.1, -16)
				bots[i]["body"].rotation.y = deg_to_rad(180.0)
			for i in range(3, bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			# Prueba de dano: 1,1 s fuera de la zona debe bajar la vida.
			var hp_antes := hp
			_zona_tick(1.1)
			print("ZONA20 hp ", hp_antes, " -> ", hp, " radio=", zona_radio, " estado=", zona_estado, " msg=", msg_label.text)
			hp = hp_antes
			msg_label.text = "¡Fuera de la zona! ¡Corre al círculo!"
			_update_hud()
		elif shot_mode == "calle21":
			# Vida callejera: paso de cebra, carrito de cafe, domino,
			# bicitaxi, conos y jardineras en una sola vista.
			player.position = Vector3(0.5, 0.1, 31.5)
			cam_yaw = deg_to_rad(-40.0)
			cam_pitch = -0.08
			cam_arm.spring_length = 6.5
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode == "ff33":
			# Almendron y palma de cerca: cromo, banda blanca, cocos.
			player.position = Vector3(-0.7, 0.1, 15.4)
			cam_yaw = deg_to_rad(20.0)
			cam_pitch = -0.13
			cam_arm.spring_length = 3.4
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode in ["combate22", "ff31", "ff32", "ff34"]:
			# Combate de cerca: fogonazo, trazadora, impacto con chispas,
			# casquillos, numero de dano y marcador de impacto en el HUD.
			player.position = Vector3(0, 0.1, 18)
			cam_yaw = 0.0
			cam_pitch = -0.10
			cam_arm.spring_length = 3.8
			player.rotation.y = 0.0
			bots[0]["body"].position = Vector3(0.55, 0.1, 12.8)
			bots[0]["body"].rotation.y = PI
			for i in range(1, bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode == "playa23":
			# Vida de playa: voleibol al centro, torre a la izquierda,
			# alquiler a la derecha y moto de agua en primer plano.
			player.position = Vector3(-2.0, 0.1, 36)
			cam_yaw = deg_to_rad(-8.0)
			cam_pitch = -0.17
			cam_arm.spring_length = 7.5
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode in ["sierra24", "ff36", "ff37", "ff38", "ff39"]:
			# Campamento: tiendas, hamaca, mula, secadero y puesto de mando.
			player.position = Vector3(-3.5, 0.1, 35)
			cam_yaw = deg_to_rad(36.0)
			cam_pitch = -0.19
			cam_arm.spring_length = 6.8
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode == "vinales25":
			# Finca campesina: puesto de puros, torcido, caballo, pozo y gallinas.
			player.position = Vector3(-2.5, 0.1, 50)
			cam_yaw = deg_to_rad(48.0)
			cam_pitch = -0.18
			cam_arm.spring_length = 6.2
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode == "juragua26":
			# Vida obrera: garita con barrera y taller con polipasto.
			player.position = Vector3(-2.5, 0.1, 11)
			cam_yaw = deg_to_rad(-30.0)
			cam_pitch = -0.18
			cam_arm.spring_length = 6.2
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
		elif shot_mode in ["paracaidas27", "paracaidas28", "avion29"]:
			# Caida en paracaidas sobre el Malecon: jugador y 3 bots en el aire.
			cam_yaw = deg_to_rad(14.0)
			cam_pitch = -0.04
			cam_arm.spring_length = 10.5
			player.position = Vector3(-1.8, 10.5, 2)
			player.rotation.y = deg_to_rad(180.0)
			var alturas := [12.5, 9.5, 13.5]
			for i in range(3):
				bots[i]["body"].position = Vector3(1.6 + i * 3.4, alturas[i], -3.0 - i * 2.0)
				bots[i]["body"].rotation.y = deg_to_rad(180.0)
			for i in range(3, bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			if shot_mode == "avion29":
				# El avion ya cruzo sobre el jugador y se aleja hacia el
				# este con su estela; los paracaidas quedan debajo.
				avion.position = Vector3(11.0, 25.0, -30.0)
				# Estela ya tendida tras las puntas de ala para la foto.
				for k in range(7):
					for lado in [-1.0, 1.0]:
						var esm := SphereMesh.new()
						esm.radius = 0.55 + k * 0.16
						esm.height = esm.radius * 2.0
						esm.material = _vfx_mat("estela", Color(0.98, 0.98, 1.0, 0.38), 0.0)
						_vfx_pieza(esm, avion.position + Vector3(-2.5 - k * 2.4, 0.9, lado * 10.4), 3.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0)
				cam_yaw = deg_to_rad(-6.0)
				cam_pitch = 0.34
				print("AVION29 pos=", avion.position, " helices=", avion_helices.size())
			if shot_mode == "paracaidas28":
				# Remota online bajando: player_state con accion "caida"
				# debe ponerle el paracaidas y al aterrizar quitarselo.
				online_nombres["prueba28"] = "LA GUAJIRA ONLINE"
				_online_mensaje({"type": "player_state", "playerId": "prueba28",
					"x": 0.4, "y": 11.5, "z": -9.0, "rot": PI, "action": "caida", "hp": 100})
				var con_paracaidas: bool = remotos["prueba28"].get("paracaidas") != null
				_online_mensaje({"type": "player_state", "playerId": "prueba28",
					"x": 0.4, "y": 0.1, "z": -9.0, "rot": PI, "action": "idle", "hp": 100})
				var sin_paracaidas: bool = remotos["prueba28"].get("paracaidas") == null
				_online_mensaje({"type": "player_state", "playerId": "prueba28",
					"x": 0.4, "y": 11.5, "z": -9.0, "rot": PI, "action": "caida", "hp": 100})
				(remotos["prueba28"]["node"] as Node3D).position = Vector3(0.4, 11.5, -9.0)
				print("PARACAIDAS28 en_caida=", con_paracaidas, " aterrizada_sin=", sin_paracaidas,
					" otra_vez=", remotos["prueba28"].get("paracaidas") != null)
		elif shot_mode == "caja30":
			# Caja de suministros: prueba de caida/apertura y foto abierta
			# con su botin dorado y el humo rojo todavia saliendo.
			player.position = Vector3(-1.6, 0.1, 17.5)
			cam_yaw = deg_to_rad(-8.0)
			cam_pitch = -0.14
			cam_arm.spring_length = 6.4
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for it in loot_items:
				it["node"].position = Vector3(0, -20, -80)
			_soltar_caja(Vector3(0.9, 2.6, 11.0))
			var loot_antes := loot_items.size()
			for k in range(14):
				_actualizar_caja(0.25)
			var en_suelo: bool = caja_estado == "suelo"
			player.position = Vector3(-0.9, 0.1, 12.6)
			_actualizar_caja(0.1)
			print("CAJA30 en_suelo=", en_suelo, " estado=", caja_estado,
				" botin=", loot_items.size() - loot_antes, " msg=", msg_label.text)
			player.position = Vector3(-1.6, 0.1, 17.5)
			player.rotation.y = cam_yaw
			for k in range(9): # columna de humo rojo ya tendida para la foto
				var esm := SphereMesh.new()
				esm.radius = 0.20 + k * 0.055
				esm.height = esm.radius * 2.0
				esm.material = _vfx_mat("humo_rojo", Color(0.92, 0.16, 0.12, 0.30), 0.0)
				_vfx_pieza(esm, Vector3(1.55 + sin(k * 1.3) * 0.20, 1.4 + k * 0.58, 10.6), 3.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0)
		elif shot_mode == "varadero":
			# Playa de Varadero: arena, palmas CC0, hoteles y avenida.
			player.position = Vector3(2, 0.1, 34)
			cam_yaw = deg_to_rad(6.0)
			cam_pitch = -0.16
			cam_arm.spring_length = 9.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "sierra":
			# Rio, puente, campamento y montanas de la Sierra Maestra.
			player.position = Vector3(-5, 0.1, 34)
			cam_yaw = deg_to_rad(-6.0)
			cam_pitch = -0.15
			cam_arm.spring_length = 9.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "vinales":
			# Camino de tierra, tabaco, mogotes y letrero de Vinales.
			player.position = Vector3(1.5, 0.1, 37)
			cam_yaw = deg_to_rad(-26.0)
			cam_pitch = -0.14
			cam_arm.spring_length = 9.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode == "juragua":
			# Carretera, letrero de entrada, cupula del reactor y torres.
			player.position = Vector3(-3.0, 0.1, -2)
			cam_yaw = deg_to_rad(15.0)
			cam_pitch = -0.06
			cam_arm.spring_length = 9.0
			player.rotation.y = cam_yaw
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode in ["online15", "online16"]:
			# Como en partida: camara tras el jugador y el remoto de frente.
			cam_yaw = 0.0
			cam_pitch = -0.10
			cam_arm.spring_length = 5.2
			player.position = Vector3(0, 0.1, 6)
			player.rotation.y = 0.0
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
		elif shot_mode in ["arsenal3", "arsenal10"]:
			# Arsenal/loot en fila sobre la calle, camara alta de frente.
			# arsenal10: solo las 11 armas, de cerca, para ver el detalle.
			cam_yaw = 0.0
			cam_pitch = -0.50 if shot_mode == "arsenal10" else -0.42
			cam_arm.spring_length = 4.6 if shot_mode == "arsenal10" else 10.5
			player.position = Vector3(0, 0.1, 11.2 if shot_mode == "arsenal10" else 15)
			player.rotation.y = deg_to_rad(180.0)
			for i in range(bots.size()):
				bots[i]["body"].position = Vector3(0, -20, -80)
			for i in range(loot_items.size()):
				var node: Node3D = loot_items[i]["node"]
				if shot_mode == "arsenal10" and i >= 11:
					node.position = Vector3(0, -20, -80)
				elif shot_mode == "arsenal10":
					node.position = Vector3(-4.8 + (i % 4) * 3.2, 0.05, 7.5 - int(i / 4) * 3.4)
					node.rotation.y = deg_to_rad(38.0)
					node.scale = Vector3.ONE * 1.35
				else:
					node.position = Vector3(-7.5 + (i % 6) * 3.0, 0.05, 6.0 - int(i / 6) * 4.2)
					node.rotation.y = deg_to_rad(24.0)
		await get_tree().create_timer(3.2 if shot_mode in ["online15", "online16"] else 0.7).timeout
		if shot_mode == "online16":
			# Prueba: 3 disparos al remoto de frente; el servidor manda el
			# dano y la captura debe mostrar su vida bajando en la etiqueta.
			online16_tiros = 3
			await get_tree().create_timer(1.8).timeout
			print("ONLINE16 remotos=", remotos.size(), " msg=", msg_label.text)
		if shot_mode in ["combate22", "ff31", "ff32", "ff34"]:
			# Disparo real por _shoot (apunta al bot de frente) y efectos
			# extra con vida larga para que se lean en la foto.
			await get_tree().physics_frame
			_shoot()
			var frente := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
			var boca := player.global_position + Vector3(0, 1.47, 0) + frente * 1.45
			_vfx_fogonazo(boca, frente, 1.0, 1.2)
			var derecha := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
			for i in range(4):
				_vfx_casquillo(player.global_position + Vector3(0, 1.45 + i * 0.14, 0) + derecha * (0.55 + i * 0.28) + frente * 0.55, cam_yaw)
			_vfx_impacto(bots[0]["body"].global_position + Vector3(0, 1.25, 0) - frente * 0.3, -frente + Vector3(0, 0.3, 0), true, 1.2)
			print("COMBATE22 vfx=", vfx.size(), " hp_bot=", bots[0]["hp"], " msg=", msg_label.text)
		if shot_mode == "emotes12":
			# Congelar cada emote en su pose mas legible para la foto.
			(parts["anim"] as AnimationPlayer).seek(0.85, true)
			var poses := [0.40, 0.45, 0.65]
			for i in range(3):
				(bots[i]["parts"]["anim"] as AnimationPlayer).seek(poses[i], true)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var fname: String = {"game4":"partida-v5.png", "game":"frente-v3.png", "front3":"frente-v3.png", "play":"espaldas-v5.png",
			"back3":"espaldas-v3.png", "squad3":"escuadra-v3.png", "escuadra5":"escuadra-v5.png", "escuadra6":"escuadra-v6.png", "espalda11":"escuadra-v11.png", "emotes12":"emotes-v12.png", "online15":"online-v15.png", "online16":"online-v16.png", "arsenal3":"arsenal-v3.png", "arsenal10":"arsenal-v10.png", "balcones":"balcones-v6.png", "letreros":"letreros-v6.png", "toldos":"toldos-v6.png", "vitrinas":"vitrinas-v7.png", "morro":"morro-v7.png", "color":"malecon-color-v8.png", "cielo":"cielo-v18.png", "zona20":"zona-v20.png", "calle21":"calle-v21.png", "combate22":"combate-v22.png", "playa23":"playa-v23.png", "sierra24":"sierra-v24.png", "vinales25":"vinales-v25.png", "juragua26":"juragua-v26.png", "paracaidas27":"paracaidas-v27.png", "paracaidas28":"paracaidas-online-v28.png", "avion29":"avion-v29.png", "caja30":"caja-v30.png", "ff31":"ff-style-v31.png", "ff32":"fachadas-v32.png", "ff33":"almendron-v33.png", "ff34":"luz-v34.png", "ff35":"personaje-v35.png", "ff36":"follaje-v36.png", "ff37":"montanas-v37.png", "ff38":"copas-v38.png", "ff39":"pinos-v39.png", "varadero":"varadero-v8.png", "sierra":"sierra-v9.png", "vinales":"vinales-v9.png", "juragua":"juragua-v9.png"}.get(shot_mode, "mapa-" + map_id + "-v3.png")
		img.save_png("res://capturas/" + fname)
		print("CAPTURA ", fname, " guardada ", img.get_size())
		get_tree().quit()

# ---------------------------------------------------------------- entorno
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.52, 0.80)
	sky_mat.sky_horizon_color = Color(0.96, 0.66, 0.45) if map_id == "malecon" else Color(0.85, 0.75, 0.60)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.05, 0.30, 0.40)
	sky_mat.ground_horizon_color = Color(0.95, 0.70, 0.50)
	sky_mat.sun_angle_max = 25.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.52
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES  # v34: rolloff de luces tipo BR movil (Gemini/z.ia)
	env.tonemap_exposure = 1.08
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.03
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.85, 0.92) if map_id != "malecon" else Color(0.92, 0.72, 0.55)
	# Niebla segun distancia de vision del preset: en Suave tapa el corte.
	env.fog_density = 0.31 / maxf(60.0, float(settings.get("view_distance", 140.0)))
	# Compatibility (OpenGL ES 3.0, Android 6): sin glow; se compensa
	# con un poco mas de saturacion/exposicion para acercarse a la v3.
	env.glow_enabled = false
	# Grado pastel (2026-12-20): fachadas habaneras suaves, acentos vivos;
	# antes 1.24/1.12 lavaba y saturaba todo como plastico.
	env.adjustment_saturation = 1.24
	env.tonemap_exposure = 1.00
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	if map_id == "malecon":
		# Atardecer sobre el mar (oeste, -X): luz calida rasante y sombras largas.
		sun.rotation_degrees = Vector3(-34, -122, 0)
		sun.light_color = Color(1.0, 0.72, 0.48)
		sun.light_energy = 1.45
	else:
		sun.rotation_degrees = Vector3(-48, -35, 0)
		sun.light_color = Color(1.0, 0.90, 0.78)
		sun.light_energy = 1.32
	sun.shadow_enabled = bool(settings.get("shadows", true))
	sun.shadow_opacity = 0.82
	sun.shadow_blur = 1.3
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS  # mas barato en telefonos viejos (Compatibility)
	sun.directional_shadow_max_distance = float(settings.get("shadow_distance", 100.0))
	add_child(sun)
	if map_id == "malecon":
		var relleno := DirectionalLight3D.new()
		relleno.rotation_degrees = Vector3(-42, 145, 0)
		relleno.light_color = Color(0.55, 0.75, 1.0)
		relleno.light_energy = 0.40
		add_child(relleno)
	_build_cielo()

# Cielo vivo: nubes a la deriva (1 MultiMesh), sol visible con halo en la
# direccion de la luz y gaviotas aleteando en circulo. Sin descargar nada.
func _build_cielo() -> void:
	var atardecer := map_id == "malecon"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	# --- Nubes: grupos de esferas aplastadas, rosadas al atardecer ---
	var nube_mat := StandardMaterial3D.new()
	# Color plano estilo caricatura: con sombra se leian como tortas grises.
	nube_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nube_mat.albedo_color = Color(1.0, 0.86, 0.80) if atardecer else Color(0.97, 0.98, 1.0)
	nube_mat.disable_fog = true
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 12
	puff.rings = 8
	puff.material = nube_mat
	nubes_mm = MultiMesh.new()
	nubes_mm.transform_format = MultiMesh.TRANSFORM_3D
	nubes_mm.mesh = puff
	var total := 0
	for c in range(16):
		var cx := rng.randf_range(-160.0, -60.0) if (atardecer and c < 9) else rng.randf_range(-150.0, 150.0)
		var centro := Vector3(cx, rng.randf_range(40.0, 66.0), rng.randf_range(-150.0, 150.0))
		var ancho := rng.randf_range(16.0, 30.0)
		for i in range(5):
			var t := float(i) / 4.0 - 0.5
			var pos := centro + Vector3(t * ancho, rng.randf_range(-1.2, 1.6) - absf(t) * 2.2, rng.randf_range(-3.5, 3.5))
			var esc := Vector3(ancho * rng.randf_range(0.30, 0.42), rng.randf_range(3.2, 5.2), rng.randf_range(7.0, 12.0))
			nubes_datos.append({"pos": pos, "escala": esc})
			total += 1
	nubes_mm.instance_count = total
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = nubes_mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_pintar_nubes()
	# --- Sol visible + halo, en la direccion contraria a la luz ---
	var hacia_sol: Vector3 = sun.transform.basis.z.normalized()
	var sol_pos := hacia_sol * 165.0
	var sol_mat := StandardMaterial3D.new()
	sol_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sol_mat.albedo_color = Color(1.0, 0.72, 0.42) if atardecer else Color(1.0, 0.95, 0.82)
	sol_mat.disable_fog = true
	var disco := Character.sphere(self, 7.5 if atardecer else 6.0, sol_pos, sol_mat)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# --- Gaviotas: cuerpo + alas que aletean, en circulo sobre el mapa ---
	var cuerpo_mat := Character.mat(Color(0.96, 0.97, 0.98), 0.9)
	var punta_mat := Character.mat(Color(0.25, 0.28, 0.34), 0.9)
	var centro_vuelo := Vector3(-34, 0, -18) if atardecer else Vector3.ZERO
	for i in range(7):
		var ave := Node3D.new()
		ave.scale = Vector3.ONE * 1.7
		add_child(ave)
		Character.sphere(ave, 0.32, Vector3.ZERO, cuerpo_mat, Vector3(0.8, 0.75, 1.9))
		Character.sphere(ave, 0.20, Vector3(0, 0.10, -0.62), cuerpo_mat)
		Character.cylinder(ave, 0.01, 0.06, 0.42, Vector3(0, 0.06, -0.92), Character.mat(Color(1.0, 0.62, 0.10), 0.7), Vector3(deg_to_rad(90.0), 0, 0))
		var ala_i := Node3D.new()
		ala_i.position = Vector3(-0.18, 0.14, 0)
		ave.add_child(ala_i)
		Character.box(ala_i, Vector3(1.55, 0.05, 0.52), Vector3(-0.80, 0, 0.05), cuerpo_mat)
		Character.box(ala_i, Vector3(0.45, 0.05, 0.40), Vector3(-1.72, 0, 0.12), punta_mat)
		var ala_d := Node3D.new()
		ala_d.position = Vector3(0.18, 0.14, 0)
		ave.add_child(ala_d)
		Character.box(ala_d, Vector3(1.55, 0.05, 0.52), Vector3(0.80, 0, 0.05), cuerpo_mat)
		Character.box(ala_d, Vector3(0.45, 0.05, 0.40), Vector3(1.72, 0, 0.12), punta_mat)
		for hijo in ave.get_children():
			if hijo is MeshInstance3D:
				(hijo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gaviotas.append({"nodo": ave, "ala_i": ala_i, "ala_d": ala_d,
			"radio": rng.randf_range(26.0, 58.0), "altura": rng.randf_range(24.0, 40.0),
			"fase": rng.randf_range(0.0, TAU), "vel": rng.randf_range(0.05, 0.09),
			"centro": centro_vuelo})
	_actualizar_cielo(0.0)

func _pintar_nubes() -> void:
	for i in range(nubes_datos.size()):
		var d: Dictionary = nubes_datos[i]
		nubes_mm.set_instance_transform(i, Transform3D(Basis.from_scale(d["escala"]), d["pos"]))

func _actualizar_cielo(delta: float) -> void:
	if nubes_mm:
		for d in nubes_datos:
			d["pos"].x += delta * 0.9
			if d["pos"].x > 175.0:
				d["pos"].x -= 350.0
		_pintar_nubes()
	for g in gaviotas:
		var ang: float = g["fase"] + time * g["vel"]
		var centro: Vector3 = g["centro"]
		var pos := centro + Vector3(cos(ang) * g["radio"], g["altura"] + sin(time * 0.7 + g["fase"]) * 1.6, sin(ang) * g["radio"])
		var ave: Node3D = g["nodo"]
		ave.position = pos
		ave.rotation.y = -ang # tangente al circulo, pico al frente (-Z)
		var aleteo := sin(time * 9.0 + g["fase"] * 3.0) * 0.65
		(g["ala_i"] as Node3D).rotation.z = aleteo
		(g["ala_d"] as Node3D).rotation.z = -aleteo

func _static_box(size: Vector3, pos: Vector3, material: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	add_child(body)
	var mi := Character.box(body, size, Vector3.ZERO, material)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return mi

# ------------------------------------------------- PBR y modelos CC0
# Assets CC0 (Quaternius/Poly Haven, ver assets/prueba_visual/LICENCIAS.md)
# ya probados en la esquina de prueba; ahora en el Malecon jugable.
const DIR_CC0 := "res://assets/prueba_visual/"

func _pbr(nombre: String, tinte: Color, uv: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tinte
	mat.albedo_texture = load(DIR_CC0 + "tex/" + nombre + "_dif.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(DIR_CC0 + "tex/" + nombre + "_nor.jpg")
	mat.roughness_texture = load(DIR_CC0 + "tex/" + nombre + "_rough.jpg")
	mat.set("texture_repeat", 1) # TEXTURE_REPEAT_ENABLED
	mat.uv1_scale = uv
	return mat

# Fachada habanera: estuco PBR 2K en triplanar mundial (densidad constante
# por metro, sin estirar segun el tamano del edificio) y tinte de paleta
# compensado por el tono beige medio de la textura para no lavar el color.
func _pbr_fachada(col: Color) -> StandardMaterial3D:
	var mat := _pbr("pared2", Color(minf(col.r * 1.18, 1.05), minf(col.g * 1.16, 1.05), minf(col.b * 1.22, 1.05)), Vector3(0.45, 0.45, 0.45))
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.normal_scale = 1.6
	mat.roughness = 1.0
	return mat

func _recolor_cc0(raiz: Node, mapa: Dictionary) -> void:
	for hijo in raiz.get_children():
		_recolor_cc0(hijo, mapa)
	if raiz is MeshInstance3D:
		var mi := raiz as MeshInstance3D
		mi.visibility_range_end = 95.0
		for si in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(si)
			if mat and mapa.has(mat.resource_name):
				var nuevo := StandardMaterial3D.new()
				nuevo.albedo_color = mapa[mat.resource_name]
				nuevo.roughness = 0.32
				nuevo.metallic = 0.25
				mi.set_surface_override_material(si, nuevo)

func _modelo_cc0(nombre: String, pos: Vector3, rot_y: float, escala := 1.0) -> Node3D:
	var escena: PackedScene = load(DIR_CC0 + nombre + ".glb")
	var n: Node3D = escena.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * escala
	add_child(n)
	return n

func _carro_cc0(pos: Vector3, rot_y: float, modelo: String, color: Color) -> void:
	var carro := _modelo_cc0(modelo, pos, rot_y)
	Maps.detallar_carro(carro, modelo, color)
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.5, 4.6)
	col.shape = shape
	col.position.y = 0.75
	body.add_child(col)


# Piezas repetidas (barrotes, pasamanos, macetas) en 1 draw call por tipo.
func _multimesh(transforms: Array, mesh: Mesh, mat: Material, colores: Array = []) -> void:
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
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _tf(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(size), pos)

func _build_world() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	# Suelo base (arena/asfalto claro)
	_static_box(Vector3(92, 1, 220), Vector3(30, -0.5, 0), Character.mat(Color(0.76, 0.70, 0.60), 0.95))
	# Calle del Malecon (eje Z)
	_static_box(Vector3(13, 0.06, 210), Vector3(0, 0.03, 0), _pbr("asfalto", Color(0.40, 0.42, 0.48), Vector3(4, 60, 4)))
	for i in range(-24, 25):
		_noshadow(Character.box(self, Vector3(0.28, 0.02, 2.2), Vector3(0, 0.075, i * 4.2), Character.mat(Color(0.95, 0.90, 0.70), 0.8)))
	# Aceras
	_static_box(Vector3(4.5, 0.22, 210), Vector3(-8.7, 0.11, 0), _pbr("acera", Color(0.96, 0.93, 0.88), Vector3(1.5, 60, 1.5)))
	_static_box(Vector3(5.5, 0.22, 210), Vector3(9.2, 0.11, 0), _pbr("acera", Color(0.96, 0.93, 0.88), Vector3(1.5, 60, 1.5)))
	# Muro del Malecon
	_static_box(Vector3(1.1, 1.15, 210), Vector3(-11.4, 0.57, 0), _pbr("acera", Color(0.95, 0.90, 0.82), Vector3(1, 70, 1)))
	Character.box(self, Vector3(1.35, 0.14, 210), Vector3(-11.4, 1.2, 0), Character.mat(Color(0.95, 0.92, 0.85), 0.85))
	# Mar turquesa con shader de olas
	var sea := MeshInstance3D.new()
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(150, 240)
	sea_mesh.subdivide_width = 48
	sea_mesh.subdivide_depth = 48
	sea.mesh = sea_mesh
	sea.position = Vector3(-87, -0.35, 0)
	sea_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform float t = 0.0;
varying float crest;
void vertex() {
	float w1 = sin(VERTEX.x * 0.35 + t * 1.6) * 0.16;
	float w2 = cos(VERTEX.z * 0.28 + t * 1.2) * 0.13;
	float w3 = sin((VERTEX.x + VERTEX.z) * 0.55 - t * 2.2) * 0.07;
	VERTEX.y += w1 + w2 + w3;
	crest = (w1 + w2 + w3) / 0.36;
}
void fragment() {
	// Degradado turquesa cerca del muro -> azul profundo mar adentro.
	vec3 col = mix(vec3(0.02, 0.30, 0.52), vec3(0.06, 0.74, 0.78), pow(UV.x, 1.6));
	// Bandas de espuma que viajan hacia el muro.
	float band = sin(UV.x * 110.0 + t * 2.4 + sin(UV.y * 60.0) * 1.5) * 0.5 + 0.5;
	float foam = smoothstep(0.88, 0.995, band) * smoothstep(0.62, 0.98, UV.x);
	// Espuma en las crestas de las olas (borreguitos).
	float caps = smoothstep(0.80, 0.99, crest) * 0.28;
	// Destello del atardecer sobre el agua.
	float sparkle = pow(max(0.0, sin(UV.x * 420.0 + t * 3.0) * sin(UV.y * 380.0 - t * 2.3)), 6.0);
	col = mix(col, vec3(1.0), clamp(foam * 0.35 + caps, 0.0, 0.50));
	col += vec3(1.0, 0.62, 0.30) * sparkle * 0.55;
	ALBEDO = col;
	ROUGHNESS = 0.32;
	METALLIC = 0.08;
	SPECULAR = 0.35;
}
"""
	sea_mat.shader = sh
	sea.material_override = sea_mat
	add_child(sea)
	# Dientes de perro y espuma contra el muro del Malecon.
	var roca_mesh := SphereMesh.new()
	roca_mesh.radius = 0.5
	roca_mesh.height = 1.0
	roca_mesh.radial_segments = 9
	roca_mesh.rings = 6
	var rocas: Array = []
	var rocas_col: Array = []
	var espuma: Array = []
	var espuma_col: Array = []
	var rng_mar := RandomNumberGenerator.new()
	rng_mar.seed = 777
	for i in range(150):
		var rz := -108.0 + i * 1.45 + rng_mar.randf_range(-0.5, 0.5)
		var rx := -13.0 - rng_mar.randf_range(0.0, 2.6)
		var rs := rng_mar.randf_range(0.9, 2.4)
		rocas.append(_tf(Vector3(rx, -0.55 + rs * 0.18, rz),
			Vector3(rs, rs * rng_mar.randf_range(0.45, 0.7), rs * 0.85),
			Vector3(0, rng_mar.randf() * TAU, 0)))
		var tono := rng_mar.randf_range(0.32, 0.55)
		rocas_col.append(Color(tono, tono * 0.92, tono * 0.80))
		var ez := -108.0 + i * 1.45 + rng_mar.randf_range(-0.7, 0.7)
		var es := rng_mar.randf_range(0.6, 1.3)
		espuma.append(_tf(Vector3(-12.8 - rng_mar.randf_range(0.0, 2.4), -0.40, ez),
			Vector3(es * 0.8, 0.16, es), Vector3(0, rng_mar.randf() * TAU, 0)))
		espuma_col.append(Color(1, 1, 1, 0.9))
	_multimesh(rocas, roca_mesh, Character.mat(Color.WHITE, 0.95), rocas_col)
	var mat_espuma := Character.mat(Color(0.72, 0.88, 0.90), 0.6)
	_multimesh(espuma, roca_mesh, mat_espuma, espuma_col)
	print("MAR rocas=", rocas.size(), " espuma=", espuma.size())
	# Edificios de colores (La Habana Vieja)
	# Pastel habanero: color de cal, no neon (los acentos vivos van en
	# toldos/letreros/carros, que contrastan sobre la fachada suave).
	var palette := [Color(0.94, 0.68, 0.60), Color(0.95, 0.80, 0.55), Color(0.62, 0.84, 0.82),
		Color(0.94, 0.74, 0.80), Color(0.72, 0.88, 0.66), Color(0.95, 0.87, 0.72), Color(0.68, 0.78, 0.94)]
	var z := -95.0
	var idx := 0
	var barrotes: Array = []
	var pasamanos: Array = []
	var mensulas: Array = []
	var macetas: Array = []
	var follaje: Array = []
	var follaje_col: Array = []
	var toldo_rayas: Array = []
	var toldo_col: Array = []
	var toldo_ondas: Array = []
	var toldo_ondas_col: Array = []
	var toldo_varillas: Array = []
	var vit_marcos: Array = []
	var vit_marcos_col: Array = []
	var vit_cristal: Array = []
	var vit_cristal_col: Array = []
	var vit_fondo: Array = []
	var vit_productos: Array = []
	var vit_productos_col: Array = []
	var vit_lamparas: Array = []
	var vit_oro: Array = []
	var letreros := ["HOTEL MALECON", "CAFE LA HABANA", "PALADAR", "BAR FLORIDITA",
		"BODEGA", "HELADERIA", "HOTEL RIVIERA", "CAFETERIA", "RESTAURANTE", "HOSTAL"]
	while z < 95.0:
		var w := rng.randf_range(11.0, 17.0)
		var h := rng.randf_range(10.0, 24.0)
		var d := rng.randf_range(10.0, 14.0)
		var col: Color = palette[idx % palette.size()]
		var bx := 12.0 + d * 0.5
		_static_box(Vector3(d, h, w), Vector3(bx, h * 0.5, z + w * 0.5), _pbr_fachada(col))
		# Zocalo oscuro texturizado: suciedad y sombra a ras de acera.
		_noshadow(Character.box(self, Vector3(0.14, 1.15, w), Vector3(11.93, 0.57, z + w * 0.5), _pbr_fachada(col.darkened(0.55))))
		# Cornisa y techo
		Character.box(self, Vector3(d + 0.5, 0.5, w + 0.5), Vector3(bx, h + 0.2, z + w * 0.5), _pbr_fachada(col.lightened(0.30)))
		Character.box(self, Vector3(d - 1.5, 0.8, w - 1.5), Vector3(bx, h + 0.7, z + w * 0.5), Character.mat(Color(0.55, 0.35, 0.28), 0.95))
		# Ventanas con balcones hacia la calle
		var floors := int(h / 3.0)
		var cols := int(w / 2.6)
		for f in range(floors):
			for c in range(cols):
				var wy := 2.2 + f * 3.0
				var wz := z + 1.6 + c * 2.6
				_noshadow(Character.box(self, Vector3(0.10, 1.9, 1.22), Vector3(11.97, wy, wz),
					Character.mat(Color(0.96, 0.94, 0.90), 0.7)))
				var encendida := (idx + f + c) % 4 == 0
				_noshadow(Character.box(self, Vector3(0.12, 1.7, 1.05), Vector3(11.93, wy, wz),
					Character.mat(Color(0.98, 0.62, 0.28) if encendida else Color(0.08, 0.16, 0.24),
						0.25 if encendida else 0.12, 0.2 if encendida else 0.65, 0.7 if encendida else 0.0)))
				_noshadow(Character.box(self, Vector3(0.04, 1.7, 0.05), Vector3(11.86, wy, wz),
					Character.mat(Color(0.96, 0.94, 0.90), 0.7)))
				_noshadow(Character.box(self, Vector3(0.55, 0.10, 1.35), Vector3(11.7, wy - 0.95, wz),
					Character.mat(Color(0.92, 0.90, 0.85), 0.9)))
				# Baranda real: barrotes + pasamanos frontal y laterales (MultiMesh)
				for b in range(7):
					barrotes.append(_tf(Vector3(11.45, wy - 0.62, wz - 0.60 + b * 0.20),
						Vector3(0.035, 0.56, 0.035)))
				for lado in [-0.65, 0.65]:
					for bx2 in [11.62, 11.85]:
						barrotes.append(_tf(Vector3(bx2, wy - 0.62, wz + lado),
							Vector3(0.035, 0.56, 0.035)))
					pasamanos.append(_tf(Vector3(11.70, wy - 0.33, wz + lado),
						Vector3(0.56, 0.05, 0.06)))
				pasamanos.append(_tf(Vector3(11.45, wy - 0.33, wz), Vector3(0.07, 0.06, 1.38)))
				pasamanos.append(_tf(Vector3(11.45, wy - 0.62, wz), Vector3(0.04, 0.04, 1.38)))
				for mz in [-0.45, 0.45]:
					mensulas.append(_tf(Vector3(11.74, wy - 1.14, wz + mz),
						Vector3(0.52, 0.06, 0.09), Vector3(0, 0, 0.72)))
				# Maceta con flores en 1 de cada 3 balcones
				if (idx + f * 2 + c) % 3 == 0:
					macetas.append(_tf(Vector3(11.36, wy - 0.50, wz), Vector3(0.20, 0.17, 0.95)))
					follaje.append(_tf(Vector3(11.36, wy - 0.36, wz), Vector3(0.34, 0.26, 1.0)))
					follaje_col.append([Color(0.16, 0.55, 0.25), Color(0.85, 0.30, 0.45),
						Color(0.95, 0.55, 0.15), Color(0.25, 0.65, 0.35)][(idx + c) % 4])
		# Portal con columnas
		for c in range(cols + 1):
			_noshadow(Character.cylinder(self, 0.22, 0.25, 3.4, Vector3(11.3, 1.7, z + 0.6 + c * 2.6),
				Character.mat(Color(0.94, 0.92, 0.86), 0.9)))
		# Puerta principal oscura con marco y toldo de color sobre el portal
		var cz := z + w * 0.5
		_noshadow(Character.box(self, Vector3(0.10, 2.75, 1.65), Vector3(11.96, 1.38, cz),
			Character.mat(Color(0.96, 0.94, 0.90), 0.7)))
		_noshadow(Character.box(self, Vector3(0.12, 2.55, 1.40), Vector3(11.93, 1.28, cz),
			Character.mat(Color(0.16, 0.10, 0.07), 0.55, 0.15)))
		# Vitrinas de planta baja entre columnas (menos la bahia de la puerta):
		# fondo calido, estantes con productos de colores, cristal con brillo,
		# marcos de acento y lampara colgante. Todo MultiMesh.
		var acentos_v := [Color(0.02, 0.45, 0.48), Color(0.80, 0.16, 0.20),
			Color(0.08, 0.22, 0.55), Color(0.10, 0.50, 0.28),
			Color(0.72, 0.20, 0.52), Color(0.88, 0.48, 0.06), Color(0.35, 0.20, 0.65)]
		var acento_v: Color = acentos_v[idx % acentos_v.size()]
		var prod_cols := [Color(0.90, 0.25, 0.20), Color(0.95, 0.70, 0.15),
			Color(0.15, 0.70, 0.65), Color(0.30, 0.60, 0.95), Color(0.55, 0.85, 0.35),
			Color(0.95, 0.50, 0.75), Color(0.98, 0.92, 0.80)]
		for b in range(cols):
			var bz := z + 0.6 + b * 2.6 + 1.3
			if absf(bz - cz) < 1.45:
				continue
			# Fondo interior y zocalo
			vit_fondo.append(_tf(Vector3(11.98, 1.45, bz), Vector3(0.07, 2.55, 2.18)))
			vit_marcos.append(_tf(Vector3(11.90, 0.24, bz), Vector3(0.14, 0.48, 2.20)))
			vit_marcos_col.append(acento_v.darkened(0.25))
			# Marco perimetral + travesanos
			for fy in [0.52, 2.42]:
				vit_marcos.append(_tf(Vector3(11.88, fy, bz), Vector3(0.13, 0.11, 2.20)))
				vit_marcos_col.append(acento_v)
			for fz in [-1.05, 1.05, -0.35, 0.35]:
				vit_marcos.append(_tf(Vector3(11.88, 1.47, bz + fz), Vector3(0.13, 1.95, 0.09)))
				vit_marcos_col.append(acento_v)
			vit_marcos.append(_tf(Vector3(11.88, 1.47, bz), Vector3(0.13, 0.07, 2.20)))
			vit_marcos_col.append(acento_v)
			# Estantes y productos detras del cristal
			for sy2 in [0.95, 1.55]:
				vit_marcos.append(_tf(Vector3(11.93, sy2, bz), Vector3(0.10, 0.05, 1.95)))
				vit_marcos_col.append(Color(0.42, 0.28, 0.16))
				for pr in range(6):
					var ph := 0.26 + 0.10 * float((idx + b + pr) % 3)
					vit_productos.append(_tf(Vector3(11.93, sy2 + 0.03 + ph * 0.5,
						bz - 0.80 + pr * 0.32), Vector3(0.09, ph, 0.20)))
					vit_productos_col.append(prod_cols[(idx * 2 + b + pr) % prod_cols.size()])
			vit_lamparas.append(_tf(Vector3(11.90, 2.22, bz), Vector3(0.20, 0.20, 0.20)))
			# Cristal: calido encendido en bahias alternas, turquesa oscuro en otras,
			# con franja diagonal de brillo
			var enc_v := (idx + b) % 2 == 0
			vit_cristal.append(_tf(Vector3(11.86, 1.47, bz), Vector3(0.04, 1.82, 2.02)))
			vit_cristal_col.append(Color(1.0, 0.72, 0.38, 0.16) if enc_v else Color(0.35, 0.75, 0.80, 0.15))
			vit_cristal.append(_tf(Vector3(11.84, 1.55, bz - 0.35), Vector3(0.03, 1.55, 0.20), Vector3(0.55, 0, 0)))
			vit_cristal_col.append(Color(1, 1, 1, 0.28))
		# Puerta doble de cristal con tiradores dorados y escalon
		for dz in [-0.36, 0.36]:
			vit_cristal.append(_tf(Vector3(11.88, 1.62, cz + dz), Vector3(0.05, 1.55, 0.58)))
			vit_cristal_col.append(Color(0.45, 0.80, 0.85, 0.38))
			vit_oro.append(_tf(Vector3(11.83, 1.25, cz + dz * 0.28), Vector3(0.05, 0.62, 0.05)))
		vit_marcos.append(_tf(Vector3(11.55, 0.09, cz), Vector3(0.85, 0.18, 1.95)))
		vit_marcos_col.append(Color(0.88, 0.84, 0.76))
		# Toldo a rayas de planta baja a todo lo ancho del portal: franjas
		# alternas blanco/acento saturado que contrasta con la fachada,
		# faldon frontal con onda y varillas diagonales (MultiMesh).
		var acentos := [Color(0.02, 0.45, 0.48), Color(0.80, 0.16, 0.20),
			Color(0.08, 0.22, 0.55), Color(0.10, 0.50, 0.28),
			Color(0.72, 0.20, 0.52), Color(0.88, 0.48, 0.06), Color(0.35, 0.20, 0.65)]
		var acento: Color = acentos[idx % acentos.size()]
		var blanco := Color(0.97, 0.95, 0.90)
		var ancho_toldo := w - 1.1
		var n_rayas := maxi(int(ancho_toldo / 0.55), 6)
		var raya_w := ancho_toldo / float(n_rayas)
		for r in range(n_rayas):
			var rz := cz - ancho_toldo * 0.5 + raya_w * (r + 0.5)
			var rc: Color = acento if r % 2 == 0 else blanco
			toldo_rayas.append(_tf(Vector3(11.25, 3.10, rz),
				Vector3(1.72, 0.06, raya_w - 0.015), Vector3(0, 0, 0.32)))
			toldo_col.append(rc)
			toldo_rayas.append(_tf(Vector3(10.43, 2.66, rz),
				Vector3(0.05, 0.34, raya_w - 0.015)))
			toldo_col.append(rc)
			toldo_ondas.append(_tf(Vector3(10.43, 2.49, rz),
				Vector3(0.07, 0.17, raya_w - 0.015)))
			toldo_ondas_col.append(rc)
		for v in range(cols + 1):
			toldo_varillas.append(_tf(Vector3(11.20, 2.50, z + 0.6 + v * 2.6),
				Vector3(1.62, 0.045, 0.045), Vector3(0, 0, -0.386)))
		# Letrero luminoso en la azotea, mirando al Malecon
		if idx % 2 == 0:
			var texto: String = letreros[(idx / 2) % letreros.size()]
			var ancho := clampf(1.1 + texto.length() * 0.52, 4.0, w - 1.0)
			for sz in [-ancho * 0.36, ancho * 0.36]:
				_noshadow(Character.box(self, Vector3(0.09, 1.15, 0.09),
					Vector3(12.55, h + 1.05, cz + sz), Character.mat(Color(0.18, 0.18, 0.20), 0.5, 0.6)))
			_noshadow(Character.box(self, Vector3(0.16, 1.05, ancho), Vector3(12.55, h + 1.95, cz),
				Character.mat(Color(0.05, 0.20, 0.32), 0.45, 0.2, 0.25)))
			var lab := Label3D.new()
			lab.text = texto
			lab.font_size = 160
			lab.pixel_size = 0.0038
			lab.modulate = Color(1.0, 0.82, 0.35)
			lab.outline_size = 10
			lab.outline_modulate = Color(0.35, 0.12, 0.02)
			lab.position = Vector3(12.44, h + 1.95, cz)
			lab.rotation.y = -PI / 2.0
			add_child(lab)
		# Letrero vertical de neon perpendicular a la fachada, a media altura:
		# se lee recorriendo la calle (el de azotea queda fuera de encuadre).
		var palabras := ["HOTEL", "CAFE", "BAR", "PALADAR", "BODEGA", "HOSTAL", "HELADOS"]
		var neones := [Color(1.0, 0.35, 0.55), Color(0.20, 0.90, 0.90), Color(1.0, 0.75, 0.20),
			Color(0.55, 0.95, 0.40), Color(1.0, 0.50, 0.20), Color(0.70, 0.55, 1.0), Color(0.35, 0.75, 1.0)]
		var palabra: String = palabras[idx % palabras.size()]
		var neon: Color = neones[idx % neones.size()]
		var alto := palabra.length() * 0.62 + 0.55
		var sy := 3.35 + alto * 0.5
		var sz2 := cz + w * 0.34
		var mat_neon := Character.mat(neon, 0.35, 0.0, 1.6)
		# Brazos de soporte a la fachada
		for ay in [sy - alto * 0.5 + 0.25, sy + alto * 0.5 - 0.25]:
			_noshadow(Character.box(self, Vector3(1.15, 0.07, 0.07), Vector3(11.45, ay, sz2),
				Character.mat(Color(0.15, 0.15, 0.18), 0.5, 0.6)))
		# Tablero oscuro saliente + marco de neon
		_noshadow(Character.box(self, Vector3(1.05, alto, 0.13), Vector3(11.35, sy, sz2),
			Character.mat(Color(0.06, 0.10, 0.20), 0.45, 0.2, 0.18)))
		for fx in [10.85, 11.85]:
			_noshadow(Character.box(self, Vector3(0.07, alto, 0.17), Vector3(fx, sy, sz2), mat_neon))
		for fy in [sy - alto * 0.5, sy + alto * 0.5]:
			_noshadow(Character.box(self, Vector3(1.07, 0.07, 0.17), Vector3(11.35, fy, sz2), mat_neon))
		# Bombillos en el borde exterior
		var nb := int(alto / 0.62)
		for bi in range(nb + 1):
			_noshadow(Character.sphere(self, 0.055,
				Vector3(10.80, sy - alto * 0.5 + 0.3 + bi * 0.62, sz2), mat_neon))
		# Letras en vertical, legibles desde ambos sentidos de la calle
		var vertical := ""
		for li in range(palabra.length()):
			vertical += palabra[li] + ("\n" if li < palabra.length() - 1 else "")
		for lado in [1.0, -1.0]:
			var vl := Label3D.new()
			vl.text = vertical
			vl.font_size = 160
			vl.pixel_size = 0.0035
			vl.shaded = false
			vl.modulate = neon.lightened(0.55)
			vl.outline_size = 12
			vl.outline_modulate = neon.darkened(0.55)
			vl.position = Vector3(11.35, sy, sz2 + lado * 0.085)
			vl.rotation.y = 0.0 if lado > 0.0 else PI
			add_child(vl)
		z += w + rng.randf_range(0.5, 2.0)
		idx += 1
	# Barandas/macetas de todos los balcones: 5 draw calls en total
	var caja_unidad := BoxMesh.new()
	caja_unidad.size = Vector3.ONE
	var hierro := Character.mat(Color(0.13, 0.14, 0.16), 0.45, 0.65)
	_multimesh(barrotes, caja_unidad, hierro)
	_multimesh(pasamanos, caja_unidad, Character.mat(Color(0.20, 0.16, 0.12), 0.5, 0.4))
	_multimesh(mensulas, caja_unidad, Character.mat(Color(0.88, 0.85, 0.78), 0.9))
	_multimesh(macetas, caja_unidad, Character.mat(Color(0.72, 0.32, 0.18), 0.9))
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 10
	esfera.rings = 6
	var mat_follaje := StandardMaterial3D.new()
	mat_follaje.vertex_color_use_as_albedo = true
	mat_follaje.roughness = 0.95
	_multimesh(follaje, esfera, mat_follaje, follaje_col)
	print("BALCONES barrotes=", barrotes.size(), " macetas=", macetas.size())
	# Toldos a rayas: 3 draw calls (rayas+faldon, ondas, varillas)
	var mat_toldo := StandardMaterial3D.new()
	mat_toldo.vertex_color_use_as_albedo = true
	mat_toldo.roughness = 0.85
	_multimesh(toldo_rayas, caja_unidad, mat_toldo, toldo_col)
	_multimesh(toldo_ondas, esfera, mat_toldo, toldo_ondas_col)
	_multimesh(toldo_varillas, caja_unidad, hierro)
	print("TOLDOS rayas=", toldo_rayas.size(), " varillas=", toldo_varillas.size())
	# Vitrinas: 6 draw calls (marcos, fondo, productos, lamparas, oro, cristal)
	var mat_vit := StandardMaterial3D.new()
	mat_vit.vertex_color_use_as_albedo = true
	mat_vit.roughness = 0.55
	_multimesh(vit_marcos, caja_unidad, mat_vit, vit_marcos_col)
	_multimesh(vit_fondo, caja_unidad, Character.mat(Color(0.55, 0.38, 0.22), 0.9))
	_multimesh(vit_productos, caja_unidad, mat_vit, vit_productos_col)
	var mat_lamp := Character.mat(Color(1.0, 0.80, 0.45), 0.3, 0.0, 1.1)
	_multimesh(vit_lamparas, esfera, mat_lamp)
	_multimesh(vit_oro, caja_unidad, Character.mat(Color(0.90, 0.68, 0.20), 0.35, 0.75, 0.15))
	var mat_cristal := StandardMaterial3D.new()
	mat_cristal.vertex_color_use_as_albedo = true
	mat_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_cristal.roughness = 0.12
	mat_cristal.metallic = 0.35
	mat_cristal.emission_enabled = true
	mat_cristal.emission = Color(1.0, 0.75, 0.45)
	mat_cristal.emission_energy_multiplier = 0.07
	_multimesh(vit_cristal, caja_unidad, mat_cristal, vit_cristal_col)
	print("VITRINAS marcos=", vit_marcos.size(), " productos=", vit_productos.size(), " cristal=", vit_cristal.size())
	# Palmas
	for i in range(26):
		var pz := -100.0 + i * 8.0 + rng.randf_range(-2.0, 2.0)
		var px := -9.6 if i % 2 == 0 else 10.6
		var palma := _modelo_cc0("palma", Vector3(px, 0.2, pz), rng.randf() * TAU, rng.randf_range(0.9, 1.2))
		_recolor_cc0(palma, {}) # solo aplica visibility_range a sus mallas
		Maps.detallar_palma(palma)
	# Farolas
	for i in range(12):
		var lz := -88.0 + i * 16.0
		Character.cylinder(self, 0.06, 0.09, 5.2, Vector3(-7.2, 2.6, lz), Character.mat(Color(0.12, 0.25, 0.28), 0.5, 0.6))
		Character.sphere(self, 0.20, Vector3(-7.2, 5.35, lz), Character.mat(Color(1, 0.9, 0.65), 0.3, 0, 0.8))
	# Almendrones
	_carro_cc0(Vector3(3.4, 0.02, -14), PI, "carro1", Color(0.98, 0.45, 0.62))
	_carro_cc0(Vector3(-3.6, 0.02, 10), 0.0, "carro2", Color(0.10, 0.75, 0.72))
	_carro_cc0(Vector3(3.6, 0.02, 34), PI, "carro2", Color(0.98, 0.80, 0.25))
	_carro_cc0(Vector3(-3.4, 0.02, -42), 0.0, "carro1", Color(0.55, 0.85, 0.55))
	_carro_cc0(Vector3(-3.5, 0.02, 58), 0.0, "carro1", Color(0.98, 0.55, 0.15))
	_carro_cc0(Vector3(3.5, 0.02, -64), PI, "carro2", Color(0.65, 0.45, 0.95))
	# Maquina tienda
	var shop := Node3D.new()
	shop.position = Vector3(10.4, 0.22, -6)
	shop.rotation.y = deg_to_rad(-90)
	add_child(shop)
	Character.box(shop, Vector3(1.3, 2.3, 0.9), Vector3(0, 1.15, 0), Character.mat(Color(0.95, 0.25, 0.55), 0.4, 0.2, 0.15))
	Character.box(shop, Vector3(0.95, 1.5, 0.06), Vector3(-0.1, 1.35, -0.47), Character.mat(Color(0.10, 0.30, 0.45), 0.15, 0.5, 0.3))
	Character.box(shop, Vector3(1.3, 0.4, 0.92), Vector3(0, 2.5, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.4, 0, 0.5))
	var shop_label := Label3D.new()
	shop_label.text = "TIENDA"
	shop_label.font_size = 128
	shop_label.pixel_size = 0.004
	shop_label.modulate = Color(0.1, 0.1, 0.2)
	shop_label.position = Vector3(0, 2.5, -0.48)
	shop_label.rotation.y = PI
	shop.add_child(shop_label)
	# Cajas y barriles de cobertura
	for pos in [Vector3(-5, 0, -24), Vector3(5.5, 0, 2), Vector3(-5.5, 0, 22), Vector3(6, 0, -34), Vector3(0, 0, 52)]:
		_static_box(Vector3(1.4, 1.4, 1.4), pos + Vector3(0, 0.7, 0), _pbr("pared", Color(0.72, 0.50, 0.28), Vector3(1.4, 1.4, 1.4)), rng.randf())
		Character.box(self, Vector3(1.45, 0.16, 1.45), pos + Vector3(0, 1.42, 0), Character.mat(Color(0.45, 0.32, 0.20), 0.9))
	for pos in [Vector3(6.5, 0, -18), Vector3(-6.2, 0, 14), Vector3(6.2, 0, 26)]:
		Character.cylinder(self, 0.42, 0.42, 1.15, pos + Vector3(0, 0.58, 0), Character.mat(Color(0.10, 0.55, 0.70), 0.45, 0.5))
		Character.torus(self, 0.40, 0.45, pos + Vector3(0, 0.95, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.4, 0.6), Vector3(deg_to_rad(90), 0, 0))
	# Caja cayendo con paracaidas
	var drop := Node3D.new()
	drop.position = Vector3(-16, 26, -38)
	add_child(drop)
	Character.box(drop, Vector3(1.8, 1.5, 1.8), Vector3.ZERO, Character.mat(Color(0.85, 0.60, 0.15), 0.6))
	Character.sphere(drop, 2.6, Vector3(0, 2.6, 0), Character.mat(Color(0.95, 0.30, 0.35), 0.8), Vector3(1, 0.45, 1))
	for a in range(4):
		var ang := TAU * a / 4.0 + 0.4
		Character.cylinder(drop, 0.015, 0.015, 2.6, Vector3(cos(ang) * 1.1, 1.35, sin(ang) * 1.1),
			Character.mat(Color.WHITE, 0.9), Vector3(sin(ang) * 0.45, 0, -cos(ang) * 0.45))
	# El Morro: fortaleza escalonada con murallas almenadas, garitas,
	# canones, faro blanco con linterna y bandera cubana.
	var morro := Node3D.new()
	morro.position = Vector3(-70, 0, -150)
	morro.rotation.y = deg_to_rad(18.0)
	add_child(morro)
	var piedra := _pbr("pared", Color(0.47, 0.40, 0.32), Vector3(6, 2, 6))
	var piedra2 := _pbr("pared", Color(0.55, 0.47, 0.36), Vector3(5, 2, 5))
	# Base rocosa y niveles de la fortaleza
	Character.box(morro, Vector3(54, 7, 32), Vector3(0, 1.5, 0), _pbr("pared", Color(0.55, 0.50, 0.44), Vector3(8, 2, 8)), Vector3(0, 0.06, 0))
	Character.box(morro, Vector3(46, 9, 26), Vector3(0, 7, 0), piedra)
	Character.box(morro, Vector3(36, 7, 21), Vector3(-3, 14, 0), piedra2)
	Character.box(morro, Vector3(24, 6, 16), Vector3(-6, 20, -1), piedra)
	# Parapetos de cada nivel
	Character.box(morro, Vector3(47, 1.1, 1.0), Vector3(0, 12.0, 13.0), piedra2)
	Character.box(morro, Vector3(37, 1.1, 1.0), Vector3(-3, 18.0, 10.5), piedra)
	Character.box(morro, Vector3(25, 1.1, 1.0), Vector3(-6, 23.5, 7.0), piedra2)
	# Almenas y troneras en MultiMesh (coordenadas del mundo, sin rotar:
	# la rotacion del Morro es leve y quedan sobre el parapeto frontal).
	var almenas: Array = []
	var troneras: Array = []
	for i in range(23):
		almenas.append(_tf(Vector3(-92.0 + i * 2.0, 12.9, -137.5), Vector3(1.1, 1.0, 0.9)))
	for i in range(18):
		almenas.append(_tf(Vector3(-90.0 + i * 2.0, 18.9, -140.0), Vector3(1.0, 0.9, 0.85)))
	for i in range(12):
		troneras.append(_tf(Vector3(-88.0 + i * 3.4, 8.6, -136.7), Vector3(0.9, 1.8, 0.3)))
		troneras.append(_tf(Vector3(-86.0 + i * 3.2, 15.2, -139.2), Vector3(0.8, 1.5, 0.3)))
	var caja_u := BoxMesh.new()
	caja_u.size = Vector3.ONE
	_multimesh(almenas, caja_u, Character.mat(Color(0.66, 0.57, 0.45), 0.95))
	_multimesh(troneras, caja_u, Character.mat(Color(0.10, 0.09, 0.08), 0.9))
	# Garitas de esquina con cupula
	for gp in [Vector3(22, 11.5, 12), Vector3(-22, 11.5, 12), Vector3(14, 17.5, 9.5), Vector3(-20, 17.5, 9.5)]:
		Character.cylinder(morro, 1.5, 1.1, 3.4, gp, piedra2)
		Character.sphere(morro, 1.7, gp + Vector3(0, 2.0, 0), Character.mat(Color(0.45, 0.30, 0.22), 0.9), Vector3(1, 0.62, 1))
		Character.box(morro, Vector3(0.7, 1.1, 0.25), gp + Vector3(0, 0.4, 1.35), Character.mat(Color(0.10, 0.09, 0.08), 0.9))
	# Canones apuntando al canal
	for cx in [-14.0, -4.0, 6.0]:
		Character.cylinder(morro, 0.32, 0.45, 4.6, Vector3(cx, 13.2, 13.6),
			Character.mat(Color(0.16, 0.16, 0.18), 0.45, 0.7), Vector3(deg_to_rad(82), 0, 0))
		Character.box(morro, Vector3(1.5, 0.9, 2.2), Vector3(cx, 12.4, 12.2), Character.mat(Color(0.42, 0.28, 0.16), 0.9))
	# Faro: base, torre blanca, galeria, linterna encendida y cupula
	Character.box(morro, Vector3(8, 5, 8), Vector3(13, 14, -3), piedra2)
	Character.cylinder(morro, 2.1, 3.1, 21, Vector3(13, 26.5, -3), Character.mat(Color(0.96, 0.94, 0.90), 0.75))
	Character.cylinder(morro, 2.55, 2.55, 0.7, Vector3(13, 33.5, -3), Character.mat(Color(0.80, 0.72, 0.60), 0.85))
	Character.torus(morro, 2.35, 2.5, Vector3(13, 34.6, -3), Character.mat(Color(0.20, 0.20, 0.22), 0.5, 0.6), Vector3(deg_to_rad(90), 0, 0))
	Character.cylinder(morro, 1.55, 1.55, 2.6, Vector3(13, 35.6, -3), Character.mat(Color(1, 0.88, 0.55), 0.25, 0, 1.6))
	Character.cylinder(morro, 0.15, 2.0, 2.2, Vector3(13, 38.0, -3), Character.mat(Color(0.16, 0.16, 0.20), 0.6, 0.4))
	Character.sphere(morro, 0.35, Vector3(13, 39.4, -3), Character.mat(Color(1, 0.85, 0.3), 0.3, 0.6, 0.6))
	# Bandera cubana en el nivel alto
	Character.cylinder(morro, 0.09, 0.12, 11, Vector3(-14, 28.5, -2), Character.mat(Color(0.85, 0.85, 0.88), 0.4, 0.7))
	var franjas := [Color(0.05, 0.25, 0.65), Color.WHITE, Color(0.05, 0.25, 0.65), Color.WHITE, Color(0.05, 0.25, 0.65)]
	for fi in range(5):
		Character.box(morro, Vector3(4.6, 0.62, 0.06), Vector3(-11.6, 33.2 - fi * 0.64, -2),
			Character.mat(franjas[fi], 0.85), Vector3(0, 0, deg_to_rad(-4)))
	Character.box(morro, Vector3(1.7, 3.1, 0.08), Vector3(-13.1, 31.9, -2),
		Character.mat(Color(0.85, 0.10, 0.16), 0.85), Vector3(0, 0, deg_to_rad(38)))
	# Boyas del canal y velero al fondo
	Character.sphere(self, 0.9, Vector3(-34, -0.1, -118), Character.mat(Color(0.90, 0.16, 0.14), 0.6), Vector3(1, 0.8, 1))
	Character.sphere(self, 0.9, Vector3(-26, -0.1, -96), Character.mat(Color(0.10, 0.65, 0.30), 0.6), Vector3(1, 0.8, 1))
	var velero := Node3D.new()
	velero.position = Vector3(-58, 0, -104)
	velero.rotation.y = deg_to_rad(-24)
	add_child(velero)
	Character.box(velero, Vector3(2.2, 1.1, 7.5), Vector3(0, 0.2, 0), Character.mat(Color(0.95, 0.95, 0.95), 0.6))
	Character.box(velero, Vector3(2.3, 0.35, 7.6), Vector3(0, 0.85, 0), Character.mat(Color(0.10, 0.55, 0.70), 0.6))
	Character.cylinder(velero, 0.09, 0.12, 9.5, Vector3(0, 5.4, -0.4), Character.mat(Color(0.45, 0.32, 0.20), 0.8))
	Character.box(velero, Vector3(0.06, 6.8, 3.4), Vector3(0, 5.6, 1.5), Character.mat(Color(0.98, 0.97, 0.92), 0.85), Vector3(deg_to_rad(-10), 0, 0))
	Character.box(velero, Vector3(0.06, 4.6, 2.2), Vector3(0, 4.6, -2.0), Character.mat(Color(0.98, 0.90, 0.80), 0.85), Vector3(deg_to_rad(12), 0, 0))
	print("MORRO almenas=", almenas.size(), " troneras=", troneras.size())
	_build_calle()
	# La zona segura real la construye _build_zona (pared que se cierra).

# Vida callejera del Malecon: pasos de cebra gastados, charcos que
# reflejan el atardecer, bolardos, jardineras con flores, bancos frente
# al mar, conos, coberturas nuevas y dos rincones cubanos (mesa de
# domino y carrito de cafe) + bicitaxi. Repetidos en MultiMesh; las
# coberturas y el carrito tienen colision real para jugar tras ellos.
func _colision_caja(size: Vector3, pos: Vector3, rot_y := 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

func _build_calle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var caja_u := BoxMesh.new()
	caja_u.size = Vector3.ONE
	var cil_u := CylinderMesh.new()
	cil_u.top_radius = 0.5
	cil_u.bottom_radius = 0.5
	cil_u.height = 1.0
	cil_u.radial_segments = 14
	var esf_u := SphereMesh.new()
	esf_u.radius = 0.5
	esf_u.height = 1.0
	esf_u.radial_segments = 10
	esf_u.rings = 6
	var cono_u := CylinderMesh.new()
	cono_u.top_radius = 0.07
	cono_u.bottom_radius = 0.5
	cono_u.height = 1.0
	cono_u.radial_segments = 14
	var mat_color := StandardMaterial3D.new()
	mat_color.vertex_color_use_as_albedo = true
	mat_color.roughness = 0.85
	# Pasos de cebra gastados + lineas de parada
	var cebras: Array = []
	var cebras_col: Array = []
	for cz in [-54.0, -30.0, 18.0, 42.0, 66.0]:
		for i in range(11):
			var sx := -5.5 + i * 1.1
			if (i + int(cz)) % 7 == 3:
				continue # franja borrada por el uso
			cebras.append(_tf(Vector3(sx, 0.075, cz), Vector3(0.58, 0.02, 3.1)))
			var tono := rng.randf_range(0.72, 0.96)
			cebras_col.append(Color(tono, tono * 0.97, tono * 0.88))
		cebras.append(_tf(Vector3(2.9, 0.075, cz + 2.6), Vector3(5.4, 0.02, 0.42)))
		cebras_col.append(Color(0.88, 0.85, 0.76))
		cebras.append(_tf(Vector3(-2.9, 0.075, cz - 2.6), Vector3(5.4, 0.02, 0.42)))
		cebras_col.append(Color(0.88, 0.85, 0.76))
	_multimesh(cebras, caja_u, mat_color, cebras_col)
	# Alcantarillas y charcos con reflejo naranja del atardecer
	var tapas: Array = []
	for tp in [Vector3(-2.2, 0.07, 24), Vector3(3.1, 0.07, -8), Vector3(-3.8, 0.07, 52),
			Vector3(1.8, 0.07, -44), Vector3(4.4, 0.07, 74)]:
		tapas.append(_tf(tp, Vector3(0.95, 0.035, 0.95)))
		tapas.append(_tf(tp + Vector3(0, 0.012, 0), Vector3(0.62, 0.035, 0.62)))
	_multimesh(tapas, cil_u, Character.mat(Color(0.22, 0.23, 0.25), 0.55, 0.65))
	var mat_charco := StandardMaterial3D.new()
	mat_charco.albedo_color = Color(0.98, 0.55, 0.28, 0.42)
	mat_charco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_charco.roughness = 0.05
	mat_charco.metallic = 0.85
	var charcos: Array = []
	for cp in [Vector3(-3.4, 0.072, 21.5), Vector3(2.6, 0.072, 8.0), Vector3(-1.6, 0.072, -20.0),
			Vector3(4.2, 0.072, 38.0), Vector3(-4.6, 0.072, -62.0)]:
		charcos.append(_tf(cp, Vector3(rng.randf_range(2.2, 3.6), 0.02, rng.randf_range(1.2, 2.0)),
			Vector3(0, rng.randf() * TAU, 0)))
	_multimesh(charcos, cil_u, mat_charco)
	# Bolardos de la acera del mar + jardineras con flores en la otra
	var bolardos: Array = []
	var bolardos_col: Array = []
	for i in range(26):
		var bz := -100.0 + i * 8.0
		bolardos.append(_tf(Vector3(-7.0, 0.60, bz), Vector3(0.20, 0.76, 0.20)))
		bolardos_col.append(Color(0.07, 0.32, 0.36))
		bolardos.append(_tf(Vector3(-7.0, 0.90, bz), Vector3(0.215, 0.13, 0.215)))
		bolardos_col.append(Color(0.95, 0.92, 0.85))
	_multimesh(bolardos, cil_u, mat_color, bolardos_col)
	var jardineras: Array = []
	var jardineras_col: Array = []
	var flores: Array = []
	var flores_col: Array = []
	var flor_cols := [Color(0.92, 0.30, 0.42), Color(0.98, 0.62, 0.15),
		Color(0.95, 0.85, 0.30), Color(0.75, 0.40, 0.90)]
	for i in range(17):
		var jz := -96.0 + i * 12.0
		if absf(jz - 20.0) < 4.0 or absf(jz - 26.0) < 4.0:
			continue # sitio del carrito de cafe y la mesa de domino
		jardineras.append(_tf(Vector3(7.15, 0.50, jz), Vector3(0.72, 0.56, 1.7)))
		jardineras_col.append(Color(0.74, 0.36, 0.20))
		jardineras.append(_tf(Vector3(7.15, 0.80, jz), Vector3(0.80, 0.10, 1.78)))
		jardineras_col.append(Color(0.85, 0.46, 0.28))
		flores.append(_tf(Vector3(7.15, 1.02, jz), Vector3(0.78, 0.55, 1.75)))
		flores_col.append(Color(0.16, 0.52, 0.24))
		for f in range(7):
			flores.append(_tf(Vector3(7.15 + rng.randf_range(-0.28, 0.28), 1.24,
				jz + rng.randf_range(-0.75, 0.75)), Vector3(0.17, 0.17, 0.17)))
			flores_col.append(flor_cols[(i + f) % flor_cols.size()])
	_multimesh(jardineras, caja_u, mat_color, jardineras_col)
	_multimesh(flores, esf_u, mat_color, flores_col)
	# Bancos frente al mar y papeleras
	var bancos: Array = []
	var bancos_col: Array = []
	for i in range(9):
		var bz2 := -84.0 + i * 21.0
		for s in range(3):
			bancos.append(_tf(Vector3(-9.75 + s * 0.17, 0.66, bz2), Vector3(0.14, 0.06, 2.1)))
			bancos_col.append(Color(0.48, 0.32, 0.18))
		for s in range(2):
			bancos.append(_tf(Vector3(-9.38, 0.95 + s * 0.26, bz2), Vector3(0.06, 0.15, 2.1),
				Vector3(0, 0, 0.16)))
			bancos_col.append(Color(0.52, 0.35, 0.20))
		for lz in [-0.9, 0.9]:
			bancos.append(_tf(Vector3(-9.62, 0.42, bz2 + lz), Vector3(0.55, 0.44, 0.09)))
			bancos_col.append(Color(0.12, 0.16, 0.18))
	_multimesh(bancos, caja_u, mat_color, bancos_col)
	var papeleras: Array = []
	var papeleras_col: Array = []
	for i in range(13):
		var pz := -90.0 + i * 15.0
		var px := -7.45 if i % 2 == 0 else 7.0
		papeleras.append(_tf(Vector3(px, 0.58, pz), Vector3(0.52, 0.72, 0.52)))
		papeleras_col.append(Color(0.10, 0.45, 0.42))
		papeleras.append(_tf(Vector3(px, 0.97, pz), Vector3(0.58, 0.08, 0.58)))
		papeleras_col.append(Color(0.08, 0.30, 0.30))
	_multimesh(papeleras, cil_u, mat_color, papeleras_col)
	# Conos de trafico: obra junto al paso de cebra y filas sueltas
	var conos: Array = []
	var conos_col: Array = []
	var bases: Array = []
	var puntos_cono: Array = []
	for i in range(6):
		puntos_cono.append(Vector3(5.6 - i * 0.55, 0.06, 12.5 + i * 1.15))
	for i in range(4):
		puntos_cono.append(Vector3(-5.8 + i * 0.4, 0.06, -36.0 + i * 1.3))
	for i in range(3):
		puntos_cono.append(Vector3(5.9, 0.06, 58.0 + i * 1.6))
	for cp2 in puntos_cono:
		conos.append(_tf(cp2 + Vector3(0, 0.36, 0), Vector3(0.52, 0.72, 0.52)))
		conos_col.append(Color(0.96, 0.42, 0.10))
		conos.append(_tf(cp2 + Vector3(0, 0.42, 0), Vector3(0.40, 0.16, 0.40)))
		conos_col.append(Color(0.97, 0.95, 0.90))
		bases.append(_tf(cp2 + Vector3(0, 0.035, 0), Vector3(0.58, 0.05, 0.58)))
	_multimesh(conos, cono_u, mat_color, conos_col)
	_multimesh(bases, caja_u, Character.mat(Color(0.85, 0.38, 0.10), 0.8))
	# Coberturas nuevas: pilas de cajas y trios de barriles con colision
	var madera := _pbr("pared", Color(0.70, 0.48, 0.26), Vector3(1.3, 1.3, 1.3))
	for pila in [Vector3(5.7, 0, -16), Vector3(-5.8, 0, 34), Vector3(5.8, 0, 48),
			Vector3(-5.7, 0, -56), Vector3(5.7, 0, -72)]:
		_static_box(Vector3(1.3, 1.3, 1.3), pila + Vector3(0, 0.65, 0), madera, rng.randf_range(-0.2, 0.2))
		_static_box(Vector3(1.05, 1.05, 1.05), pila + Vector3(0.15, 1.82, -0.1), madera, rng.randf_range(-0.4, 0.4))
		Character.box(self, Vector3(1.36, 0.14, 1.36), pila + Vector3(0, 1.32, 0),
			Character.mat(Color(0.42, 0.30, 0.18), 0.9))
	var barril_cols := [Color(0.10, 0.55, 0.70), Color(0.85, 0.30, 0.22), Color(0.95, 0.72, 0.18)]
	for trio in [Vector3(-5.9, 0, -2), Vector3(6.0, 0, 30), Vector3(-6.0, 0, 64), Vector3(5.9, 0, -46)]:
		for b in range(3):
			var bp: Vector3 = trio + Vector3((b % 2) * 0.85 - 0.42, 0, (b / 2) * 0.8 - 0.2)
			Character.cylinder(self, 0.40, 0.40, 1.12, bp + Vector3(0, 0.56, 0),
				Character.mat(barril_cols[b], 0.45, 0.5))
			Character.torus(self, 0.385, 0.43, bp + Vector3(0, 0.88, 0),
				Character.mat(Color(0.92, 0.90, 0.85), 0.4, 0.5), Vector3(deg_to_rad(90), 0, 0))
		_colision_caja(Vector3(1.75, 1.12, 1.25), trio + Vector3(0, 0.56, 0))
	# Mesa de domino en la acera (rincon cubano) con fichas y cafe
	var domino := Node3D.new()
	domino.position = Vector3(9.35, 0.22, 26.5)
	domino.rotation.y = deg_to_rad(12)
	add_child(domino)
	Character.box(domino, Vector3(1.15, 0.08, 1.15), Vector3(0, 0.78, 0), Character.mat(Color(0.10, 0.42, 0.30), 0.7))
	Character.box(domino, Vector3(1.25, 0.06, 1.25), Vector3(0, 0.72, 0), Character.mat(Color(0.45, 0.30, 0.16), 0.9))
	for lx in [-0.5, 0.5]:
		for lz in [-0.5, 0.5]:
			Character.cylinder(domino, 0.035, 0.035, 0.72, Vector3(lx, 0.36, lz),
				Character.mat(Color(0.25, 0.25, 0.28), 0.5, 0.6))
	for i in range(4):
		var ang := TAU * i / 4.0 + 0.4
		var sp := Vector3(cos(ang) * 0.95, 0, sin(ang) * 0.95)
		Character.cylinder(domino, 0.21, 0.21, 0.07, sp + Vector3(0, 0.50, 0),
			Character.mat(Color(0.80, 0.25, 0.20) if i % 2 == 0 else Color(0.10, 0.55, 0.65), 0.6))
		Character.cylinder(domino, 0.04, 0.04, 0.48, sp + Vector3(0, 0.24, 0),
			Character.mat(Color(0.25, 0.25, 0.28), 0.5, 0.6))
	for i in range(14):
		var fp := Vector3(rng.randf_range(-0.42, 0.42), 0.845, rng.randf_range(-0.42, 0.42))
		Character.box(domino, Vector3(0.075, 0.025, 0.15), fp, Character.mat(Color(0.97, 0.95, 0.90), 0.5),
			Vector3(0, rng.randf() * TAU, 0))
	Character.cylinder(domino, 0.055, 0.045, 0.09, Vector3(0.48, 0.87, -0.48), Character.mat(Color.WHITE, 0.4))
	Character.cylinder(domino, 0.055, 0.045, 0.09, Vector3(-0.48, 0.87, 0.42), Character.mat(Color.WHITE, 0.4))
	_colision_caja(Vector3(1.3, 0.85, 1.3), Vector3(9.35, 0.64, 26.5), deg_to_rad(12))
	# Carrito de cafe con vitrina de dulces y sombrilla a rayas
	var cafe := Node3D.new()
	cafe.position = Vector3(9.15, 0.22, 19.5)
	add_child(cafe)
	Character.box(cafe, Vector3(1.15, 1.05, 2.3), Vector3(0, 0.78, 0), Character.mat(Color(0.05, 0.55, 0.60), 0.45, 0.25))
	Character.box(cafe, Vector3(1.30, 0.08, 2.45), Vector3(0, 1.35, 0), Character.mat(Color(0.96, 0.92, 0.85), 0.5))
	Character.box(cafe, Vector3(0.06, 0.55, 2.05), Vector3(-0.55, 1.05, 0),
		Character.mat(Color(0.55, 0.85, 0.88), 0.12, 0.4))
	for i in range(8):
		Character.sphere(cafe, 0.11, Vector3(-0.42, 0.98, -0.85 + i * 0.24),
			Character.mat(flor_cols[i % flor_cols.size()], 0.6), Vector3(1, 0.75, 1))
	for wz in [-0.85, 0.85]:
		Character.torus(cafe, 0.24, 0.34, Vector3(0.1, 0.34, wz), Character.mat(Color(0.12, 0.12, 0.14), 0.7),
			Vector3(0, 0, deg_to_rad(90)))
	Character.cylinder(cafe, 0.035, 0.035, 2.9, Vector3(0.25, 1.75, 0), Character.mat(Color(0.55, 0.40, 0.25), 0.8))
	Character.cylinder(cafe, 0.06, 1.90, 0.60, Vector3(0.25, 3.35, 0), Character.mat(Color(0.88, 0.22, 0.24), 0.8))
	for i in range(8):
		var ang2 := TAU * i / 8.0
		Character.box(cafe, Vector3(1.55, 0.045, 0.42),
			Vector3(0.25 + cos(ang2) * 0.90, 3.28, sin(ang2) * 0.90),
			Character.mat(Color(0.97, 0.95, 0.90) if i % 2 == 0 else Color(0.88, 0.22, 0.24), 0.8),
			Vector3(sin(ang2) * 0.30, -ang2, -cos(ang2) * 0.30))
	var cafe_lab := Label3D.new()
	cafe_lab.text = "CAFÉ"
	cafe_lab.font_size = 160
	cafe_lab.pixel_size = 0.0042
	cafe_lab.modulate = Color(1.0, 0.85, 0.30)
	cafe_lab.outline_size = 12
	cafe_lab.outline_modulate = Color(0.25, 0.08, 0.02)
	cafe_lab.position = Vector3(-0.62, 1.62, 0)
	cafe_lab.rotation.y = -PI / 2.0
	cafe.add_child(cafe_lab)
	_colision_caja(Vector3(1.3, 1.45, 2.45), Vector3(9.15, 0.94, 19.5))
	# Bicitaxi aparcado junto a la acera: banco, toldo y 3 ruedas
	var bici := Node3D.new()
	bici.position = Vector3(5.35, 0.06, 27.5)
	bici.rotation.y = deg_to_rad(4)
	add_child(bici)
	var mat_bici := Character.mat(Color(0.08, 0.60, 0.62), 0.4, 0.35)
	Character.box(bici, Vector3(1.05, 0.16, 0.55), Vector3(0, 0.78, 0.55), Character.mat(Color(0.85, 0.25, 0.22), 0.65))
	Character.box(bici, Vector3(1.05, 0.62, 0.14), Vector3(0, 1.12, 0.88), Character.mat(Color(0.85, 0.25, 0.22), 0.65))
	Character.box(bici, Vector3(1.15, 0.10, 0.85), Vector3(0, 0.42, 0.55), mat_bici)
	for px in [-0.52, 0.52]:
		Character.cylinder(bici, 0.03, 0.03, 1.15, Vector3(px, 1.45, 0.82), Character.mat(Color(0.30, 0.30, 0.34), 0.5, 0.6))
		Character.cylinder(bici, 0.03, 0.03, 0.95, Vector3(px, 1.35, 0.18), Character.mat(Color(0.30, 0.30, 0.34), 0.5, 0.6))
	Character.box(bici, Vector3(1.25, 0.07, 1.05), Vector3(0, 2.02, 0.50), Character.mat(Color(0.98, 0.78, 0.20), 0.8),
		Vector3(deg_to_rad(-6), 0, 0))
	Character.cylinder(bici, 0.035, 0.035, 1.25, Vector3(0, 0.62, -0.55), mat_bici, Vector3(deg_to_rad(72), 0, 0))
	Character.box(bici, Vector3(0.42, 0.09, 0.30), Vector3(0, 1.02, -0.28), Character.mat(Color(0.20, 0.14, 0.10), 0.8))
	Character.cylinder(bici, 0.03, 0.03, 0.55, Vector3(0, 1.18, -1.02), Character.mat(Color(0.30, 0.30, 0.34), 0.5, 0.6),
		Vector3(0, 0, deg_to_rad(90)))
	for wp in [Vector3(-0.58, 0.36, 0.62), Vector3(0.58, 0.36, 0.62), Vector3(0, 0.36, -1.05)]:
		Character.torus(bici, 0.27, 0.37, wp, Character.mat(Color(0.12, 0.12, 0.14), 0.7),
			Vector3(0, 0, deg_to_rad(90)))
		Character.cylinder(bici, 0.025, 0.025, 0.62, wp, Character.mat(Color(0.75, 0.78, 0.82), 0.35, 0.8))
		Character.cylinder(bici, 0.025, 0.025, 0.62, wp, Character.mat(Color(0.75, 0.78, 0.82), 0.35, 0.8),
			Vector3(deg_to_rad(90), 0, 0))
	_colision_caja(Vector3(1.25, 1.15, 2.15), Vector3(5.35, 0.62, 27.5), deg_to_rad(4))
	print("CALLE cebras=", cebras.size(), " bolardos=", bolardos.size() / 2,
		" jardineras=", jardineras.size() / 2, " conos=", puntos_cono.size())

func _noshadow(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 58.0
	return mi

func _palm(pos: Vector3, scl: float, rng: RandomNumberGenerator) -> void:
	var palm := Node3D.new()
	palm.position = pos
	palm.scale = Vector3.ONE * scl
	palm.rotation.y = rng.randf() * TAU
	add_child(palm)
	var trunk_m := Character.mat(Color(0.55, 0.42, 0.30), 0.95)
	var lean := rng.randf_range(-0.12, 0.12)
	var top := Vector3.ZERO
	for i in range(5):
		top = Vector3(lean * i * i * 0.35, 1.1 + i * 1.05, 0)
		Character.cylinder(palm, 0.16 - i * 0.018, 0.19 - i * 0.018, 1.15, top, trunk_m, Vector3(0, 0, -lean * i * 0.55))
	var leaf_m := Character.mat(Color(0.12, 0.62, 0.28), 0.85)
	var leaf2_m := Character.mat(Color(0.20, 0.75, 0.35), 0.85)
	for i in range(10):
		var a := TAU * float(i) / 10.0
		var pivot := Node3D.new()
		pivot.position = top + Vector3(0, 0.65, 0)
		pivot.rotation.y = -a
		palm.add_child(pivot)
		var frond := Character.capsule(pivot, 0.10, 2.9, Vector3(1.35, 0.28, 0),
			leaf_m if i % 2 == 0 else leaf2_m, Vector3(0, 0, deg_to_rad(102)), Vector3(1, 1, 2.6))
		frond.rotation.x = deg_to_rad(8)
		frond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frond.visibility_range_end = 72.0
	for i in range(3):
		Character.sphere(palm, 0.17, top + Vector3(cos(i * 2.1) * 0.28, 0.45, sin(i * 2.1) * 0.28),
			Character.mat(Color(0.45, 0.32, 0.18), 0.9))

func _almendron(pos: Vector3, rot_y: float, color: Color) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = rot_y
	add_child(car)
	var paint := Character.mat(color, 0.25, 0.55)
	var chrome := Character.mat(Color(0.9, 0.92, 0.95), 0.15, 0.95)
	var glass := Character.mat(Color(0.10, 0.25, 0.38), 0.1, 0.6)
	# Carroceria clasica redondeada
	Character.capsule(car, 0.85, 4.6, Vector3(0, 0.78, 0), paint, Vector3(deg_to_rad(90), 0, 0), Vector3(1.05, 1.0, 0.72))
	Character.box(car, Vector3(1.72, 0.55, 4.9), Vector3(0, 0.55, 0), paint)
	# Cabina
	Character.capsule(car, 0.60, 2.2, Vector3(0, 1.34, 0.15), glass, Vector3(deg_to_rad(90), 0, 0), Vector3(1.05, 1.0, 0.72))
	Character.capsule(car, 0.62, 1.9, Vector3(0, 1.56, 0.15), paint, Vector3(deg_to_rad(90), 0, 0), Vector3(1.02, 1.0, 0.48))
	# Aletas traseras y parachoques cromados
	for side in [-1.0, 1.0]:
		Character.box(car, Vector3(0.16, 0.34, 1.0), Vector3(0.82 * side, 1.02, 2.15), paint, Vector3(deg_to_rad(-10), 0, 0))
		Character.sphere(car, 0.14, Vector3(0.62 * side, 0.92, -2.42), Character.mat(Color(1, 0.95, 0.75), 0.2, 0.3, 0.7))
		Character.sphere(car, 0.10, Vector3(0.68 * side, 0.92, 2.48), Character.mat(Color(0.9, 0.12, 0.18), 0.3, 0, 0.5))
	Character.box(car, Vector3(1.85, 0.20, 0.22), Vector3(0, 0.42, -2.55), chrome)
	Character.box(car, Vector3(1.85, 0.20, 0.22), Vector3(0, 0.42, 2.58), chrome)
	Character.box(car, Vector3(1.15, 0.38, 0.10), Vector3(0, 0.72, -2.50), chrome)
	# Ruedas con banda blanca
	for wx in [-0.82, 0.82]:
		for wz in [-1.65, 1.65]:
			Character.cylinder(car, 0.40, 0.40, 0.26, Vector3(wx, 0.40, wz), Character.mat(Color(0.06, 0.06, 0.07), 0.9), Vector3(0, 0, deg_to_rad(90)))
			Character.cylinder(car, 0.27, 0.27, 0.28, Vector3(wx, 0.40, wz), Character.mat(Color(0.95, 0.95, 0.92), 0.7), Vector3(0, 0, deg_to_rad(90)))
			Character.cylinder(car, 0.16, 0.16, 0.30, Vector3(wx, 0.40, wz), chrome, Vector3(0, 0, deg_to_rad(90)))
	# Colision
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.6, 5.2)
	col.shape = shape
	col.position.y = 0.8
	body.add_child(col)

# ---------------------------------------------------------------- jugador
func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = map_info["spawn"]
	add_child(player)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.92
	player.add_child(col)
	parts = PersonajeReal.build(SKINS[0])
	player.add_child(parts["root"])
	inventory = [Weapons.make_state("akm"), Weapons.make_state("pistol")]
	for arg in OS.get_cmdline_user_args(): # prueba: --arma=pistol|m4|machete
		if arg.begins_with("--arma="):
			inventory[0] = Weapons.make_state(arg.trim_prefix("--arma="))
	_equip_current()
	muzzle = OmniLight3D.new()
	muzzle.light_color = Color(1, 0.65, 0.25)
	muzzle.light_energy = 0.0
	muzzle.omni_range = 6.0
	muzzle.position = Vector3(0.48, 1.47, -1.42)
	player.add_child(muzzle)
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.98, 0)
	add_child(cam_pivot)
	cam_arm = SpringArm3D.new()
	var arm := cam_arm
	arm.spring_length = 4.9
	arm.margin = 0.4
	cam_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = float(settings["fov"])
	camera.far = float(settings["view_distance"]) + 80.0
	arm.add_child(camera)

func _build_bots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(9):
		var b := CharacterBody3D.new()
		var bb: Rect2 = map_info["bounds"]
		b.position = Vector3(rng.randf_range(bb.position.x + 6, bb.position.x + bb.size.x - 6), 0.1,
			rng.randf_range(bb.position.y + 10, bb.position.y + bb.size.y - 18)) if map_id != "malecon" else Vector3(rng.randf_range(-6, 6), 0.1, -12 - i * 9 + rng.randf_range(-3, 3))
		add_child(b)
		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.75
		col.shape = cap
		col.position.y = 0.92
		b.add_child(col)
		var bp: Dictionary = PersonajeReal.build(SKINS[(i + 1) % SKINS.size()])
		b.add_child(bp["root"])
		var bot_weapons := ["m4", "pump", "mp40", "awm", "double", "svd", "akm", "pistol", "machete"]
		var bot_skins := ["normal", "varadero", "neon", "dorada", "normal", "normal", "dorada", "neon", "varadero"]
		var bw: Dictionary = Weapons.make_state(bot_weapons[i], bot_skins[i])
		_equip_parts(bp, bw)
		var name_l := Label3D.new()
		name_l.text = BOT_NAMES[i]
		name_l.font_size = 64
		name_l.pixel_size = 0.0035
		name_l.modulate = Color.WHITE
		name_l.outline_size = 10
		name_l.outline_modulate = Color(0, 0, 0, 0.8)
		name_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_l.position.y = 2.92
		b.add_child(name_l)
		bots.append({"body": b, "parts": bp, "hp": 100.0, "t": rng.randf() * 10.0,
			"dir": rng.randf() * TAU, "shoot_t": rng.randf_range(1.5, 3.5), "shoot_flash": 0.0,
			"dead": false, "name": BOT_NAMES[i], "weapon": bw})


# ---------------------------------------------------------------- caida
# Al empezar la partida todos bajan en paracaidas (como todo battle royale):
# el jugador dirige con el joystick y los bots caen cerca de su zona.
func _paracaidas(acento: Color) -> Node3D:
	var raiz := Node3D.new()
	raiz.position.y = 1.45
	var cupula := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.95
	sm.height = 1.95
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	cupula.mesh = sm
	cupula.scale = Vector3(1, 0.62, 1)
	cupula.position.y = 1.55
	# Gajos alternos blanco/color de la skin, sin texturas que descargar.
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled;\nuniform vec3 color_a : source_color;\nuniform vec3 color_b : source_color;\nvoid fragment() { float gajo = step(0.5, fract(UV.x * 8.0)); ALBEDO = mix(color_a, color_b, gajo); ROUGHNESS = 0.75; }"
	var smat := ShaderMaterial.new()
	smat.shader = sh
	smat.set_shader_parameter("color_a", Color(0.97, 0.96, 0.93))
	smat.set_shader_parameter("color_b", acento)
	cupula.material_override = smat
	raiz.add_child(cupula)
	var borde := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.86
	tm.outer_radius = 1.96
	borde.mesh = tm
	borde.material_override = Character.mat(acento.darkened(0.15), 0.7)
	# TorusMesh ya viene horizontal (anillo en XZ): sin rotar.
	borde.position.y = 1.55
	raiz.add_child(borde)
	var tapa := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.30
	cm.height = 0.22
	tapa.mesh = cm
	tapa.material_override = Character.mat(acento.darkened(0.15), 0.7)
	tapa.position.y = 2.78
	raiz.add_child(tapa)
	# 8 cuerdas del borde a los hombros.
	var mat_cuerda := Character.mat(Color(0.16, 0.15, 0.14), 0.9)
	for i in range(8):
		var ang := TAU * float(i) / 8.0 + 0.39
		var arriba := Vector3(cos(ang) * 1.86, 1.52, sin(ang) * 1.86)
		var hombro := Vector3(0.34 if cos(ang) >= 0.0 else -0.34, 0.10, 0.0)
		var cuerda := MeshInstance3D.new()
		var cym := CylinderMesh.new()
		cym.top_radius = 0.012
		cym.bottom_radius = 0.012
		cym.height = arriba.distance_to(hombro)
		cuerda.mesh = cym
		cuerda.material_override = mat_cuerda
		cuerda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cuerda.position = (arriba + hombro) * 0.5
		cuerda.basis = Basis.looking_at((arriba - hombro).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
		raiz.add_child(cuerda)
	return raiz

func _iniciar_caida() -> void:
	caida_jugador = true
	_build_avion()
	vel_y = -1.2
	player.position.y += 17.0
	paracaidas_jugador = _paracaidas(SKINS[0]["accent"])
	player.add_child(paracaidas_jugador)
	for i in range(bots.size()):
		var b: Dictionary = bots[i]
		b["caida"] = true
		(b["body"] as Node3D).position.y += 15.0 + float(i % 4) * 2.0
		var nodo := _paracaidas(SKINS[(i + 1) % SKINS.size()]["accent"])
		(b["body"] as Node3D).add_child(nodo)
		b["paracaidas"] = nodo

# Avion de salto: cruza el mapa por encima de los que bajan en paracaidas
# y se pierde en el horizonte. Blanco/turquesa con letrero CUBAN ROYALE,
# 4 helices girando y estela de vapor. Sin descargas, peso cero en la APK.
func _build_avion() -> void:
	if avion:
		return
	avion = Node3D.new()
	# Arranca detras/encima del jugador y vuela hacia el este (+X).
	avion.position = player.position + Vector3(-38.0, 19.0, -24.0)
	avion.rotation.z = deg_to_rad(4.0) # leve banqueo
	add_child(avion)
	var blanco := Character.mat(Color(0.96, 0.97, 0.98), 0.35, 0.1, 0.28)
	var turq := Character.mat(Color(0.0, 0.62, 0.72), 0.4, 0.1, 0.18)
	var oscuro := Character.mat(Color(0.08, 0.14, 0.22), 0.2, 0.4)
	# Fuselaje (morro hacia +X) y panza turquesa.
	Character.capsule(avion, 1.55, 15.0, Vector3.ZERO, blanco, Vector3(0, 0, PI / 2.0))
	Character.capsule(avion, 1.50, 11.0, Vector3(-0.5, -1.02, 0), turq, Vector3(0, 0, PI / 2.0), Vector3(1, 0.5, 1))
	# Cabina con cristal y franja de ventanillas a ambos lados.
	Character.box(avion, Vector3(2.2, 0.85, 2.5), Vector3(6.2, 0.75, 0), oscuro)
	for lado in [-1.0, 1.0]:
		Character.box(avion, Vector3(11.5, 0.34, 0.06), Vector3(-0.6, 0.45, lado * 1.53), turq)
		for i in range(11):
			Character.box(avion, Vector3(0.42, 0.42, 0.06), Vector3(4.6 - i * 1.05, 0.45, lado * 1.56), oscuro)
		var lab := Label3D.new()
		lab.text = "CUBAN ROYALE"
		lab.font_size = 128
		lab.pixel_size = 0.0075
		lab.modulate = Color(0.02, 0.35, 0.48)
		lab.position = Vector3(0.4, 1.05, lado * 1.58)
		lab.rotation.y = 0.0 if lado > 0.0 else PI
		avion.add_child(lab)
	# Ala principal en dos mitades con leve flecha y puntas turquesa.
	for lado in [-1.0, 1.0]:
		var ala := Character.box(avion, Vector3(3.1, 0.24, 10.5), Vector3(0.4, 1.15, lado * 5.6), blanco)
		ala.rotation.y = lado * deg_to_rad(-7.0)
		Character.box(avion, Vector3(2.4, 0.28, 1.1), Vector3(-0.25, 1.2, lado * 10.6), turq)
	# Cola: deriva turquesa con estrella y estabilizadores.
	Character.box(avion, Vector3(3.0, 3.4, 0.28), Vector3(-6.9, 2.2, 0), turq)
	var estrella := Label3D.new()
	estrella.text = "★"
	estrella.font_size = 256
	estrella.pixel_size = 0.008
	estrella.modulate = Color(1, 1, 1)
	estrella.position = Vector3(-6.9, 2.5, 0.18)
	avion.add_child(estrella)
	for lado in [-1.0, 1.0]:
		Character.box(avion, Vector3(1.9, 0.2, 4.4), Vector3(-7.0, 0.9, lado * 2.4), blanco)
	# 4 motores con helice de 3 palas girando (se animan en _actualizar_avion).
	avion_helices.clear()
	for z in [-8.2, -4.2, 4.2, 8.2]:
		Character.cylinder(avion, 0.52, 0.62, 2.6, Vector3(1.3, 0.55, z), turq, Vector3(0, 0, PI / 2.0))
		var helice := Node3D.new()
		helice.position = Vector3(2.75, 0.55, z)
		avion.add_child(helice)
		Character.sphere(helice, 0.30, Vector3.ZERO, oscuro)
		for i in range(3):
			var pala := Character.box(helice, Vector3(0.07, 2.5, 0.34), Vector3.ZERO, oscuro)
			pala.rotation.x = TAU * float(i) / 3.0
			Character.box(pala, Vector3(0.08, 0.4, 0.36), Vector3(0, 1.12, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.5))
		avion_helices.append(helice)
	for mi in avion.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _actualizar_avion(delta: float) -> void:
	if not avion:
		return
	if shot_mode != "avion29": # en la foto queda en cuadro
		avion.position.x += delta * 21.0
		avion.position.y += delta * 0.55 # sube suave alejandose
	avion.rotation.z = deg_to_rad(4.0) + sin(time * 0.7) * 0.02
	for h in avion_helices:
		(h as Node3D).rotation.x += delta * 42.0
	# Estela de vapor tras las puntas de ala.
	avion_estela_t -= delta
	if avion_estela_t <= 0.0:
		avion_estela_t = 0.09
		for lado in [-1.0, 1.0]:
			var esm := SphereMesh.new()
			esm.radius = 0.55
			esm.height = 1.1
			esm.material = _vfx_mat("estela", Color(0.98, 0.98, 1.0, 0.38), 0.0)
			_vfx_pieza(esm, avion.global_position + Vector3(-1.6, 0.9, lado * 10.4), 1.5, Vector3(-3.0, -0.15, 0), 0.0, Vector3.ZERO, 1.5)
	if avion.position.x > 230.0:
		avion.queue_free()
		avion = null
		avion_helices.clear()


# Caja de suministros (airdrop): a los 40 s y luego cada 75 s cae una caja
# en paracaidas dentro de la zona destino, con humo rojo y luz parpadeante.
# Al acercarse el jugador se abre y suelta AWM dorado, mira y skin dorada.
func _soltar_caja(pos: Vector3) -> void:
	caja_num += 1
	caja = Node3D.new()
	caja.position = pos
	add_child(caja)
	var oliva := Character.mat(Color(0.32, 0.40, 0.22), 0.7)
	var oliva_osc := Character.mat(Color(0.22, 0.28, 0.15), 0.75)
	var turq := Character.mat(Color(0.0, 0.62, 0.68), 0.5)
	Character.box(caja, Vector3(1.35, 1.0, 1.35), Vector3(0, 0.5, 0), oliva)
	for lado in [-1.0, 1.0]: # nervios y correas turquesa
		Character.box(caja, Vector3(1.42, 0.16, 0.10), Vector3(0, 0.30, lado * 0.68), oliva_osc)
		Character.box(caja, Vector3(1.42, 0.16, 0.10), Vector3(0, 0.72, lado * 0.68), oliva_osc)
		Character.box(caja, Vector3(0.14, 1.04, 0.06), Vector3(lado * 0.42, 0.52, 0.70), turq)
		Character.box(caja, Vector3(0.06, 1.04, 0.14), Vector3(lado * 0.70, 0.52, 0), turq)
	caja_tapa = Node3D.new()
	caja_tapa.position = Vector3(0, 1.0, -0.68) # bisagra trasera
	caja.add_child(caja_tapa)
	Character.box(caja_tapa, Vector3(1.45, 0.16, 1.45), Vector3(0, 0.08, 0.68), oliva_osc)
	Character.box(caja_tapa, Vector3(1.45, 0.10, 0.22), Vector3(0, 0.20, 0.68), turq)
	var lab := Label3D.new()
	lab.text = "SUMINISTROS"
	lab.font_size = 96
	lab.pixel_size = 0.0042
	lab.modulate = Color(1.0, 0.85, 0.25)
	lab.outline_size = 14
	lab.outline_modulate = Color(0, 0, 0, 0.85)
	lab.position = Vector3(0, 0.52, 0.72)
	caja.add_child(lab)
	Character.sphere(caja, 0.09, Vector3(0.55, 1.08, 0.55), Character.mat(Color(1.0, 0.2, 0.15), 0.3, 0.0, 2.2))
	caja_paracaidas = _paracaidas(Color(0.88, 0.18, 0.14))
	caja_paracaidas.scale = Vector3.ONE * 1.35
	caja_paracaidas.position.y = 0.55
	caja.add_child(caja_paracaidas)
	caja_estado = "cayendo"
	caja_humo_t = 0.0
	if msg_label:
		msg_label.text = "¡Caja de suministros cayendo! Busca el humo rojo"

func _actualizar_caja(delta: float) -> void:
	if caja_estado == "espera":
		caja_t -= delta
		if caja_t <= 0.0 and alive > 1:
			var ang := randf() * TAU
			var r := zona_radio_dest * randf_range(0.1, 0.45)
			_soltar_caja(Vector3(zona_centro_dest.x + cos(ang) * r, 42.0, zona_centro_dest.y + sin(ang) * r))
		return
	if not caja:
		return
	if caja_estado in ["cayendo", "suelo"]:
		caja_humo_t -= delta
		if caja_humo_t <= 0.0: # humo rojo que marca la caja desde lejos
			caja_humo_t = 0.16
			var esm := SphereMesh.new()
			esm.radius = 0.20
			esm.height = 0.52
			esm.material = _vfx_mat("humo_rojo", Color(0.92, 0.16, 0.12, 0.30), 0.0)
			_vfx_pieza(esm, caja.global_position + Vector3(randf_range(-0.2, 0.2), 1.25, randf_range(-0.2, 0.2)), 2.6, Vector3(0.25, 1.5, 0.1), -0.25, Vector3.ZERO, 1.6)
	if caja_estado == "cayendo":
		caja.position.y -= delta * 3.1
		caja.rotation.z = sin(time * 1.4) * 0.06
		caja.rotation.x = cos(time * 1.1) * 0.05
		if caja.position.y <= 0.02:
			caja.position.y = 0.02
			caja.rotation = Vector3.ZERO
			caja_estado = "suelo"
			if caja_paracaidas: # la cupula queda tendida junto a la caja
				caja_paracaidas.position = Vector3(2.9, -1.30, -1.5)
				caja_paracaidas.scale = Vector3(1.15, 0.45, 1.15)
				caja_paracaidas.rotation.z = deg_to_rad(78.0)
			_aterrizar(caja.global_position, false)
			if msg_label:
				msg_label.text = "¡La caja tocó suelo! Corre por el AWM dorado"
	elif caja_estado == "suelo":
		if player.global_position.distance_to(caja.global_position) < 3.0:
			caja_estado = "abierta"
			caja_tapa.rotation.x = deg_to_rad(-105.0)
			var base := caja.global_position
			_spawn_loot("weapon", "awm", base + Vector3(-2.1, 0.05, 1.4), "dorada")
			_spawn_loot("attachment", "scope", base + Vector3(2.2, 0.05, 1.3))
			_spawn_loot("skin", "dorada", base + Vector3(-1.5, 0.05, 3.2))
			hp = minf(100.0, hp + 35.0) # botiquin de la caja
			sfx.play("recoger", 1.0, -2.0)
			msg_label.text = "¡Caja abierta! AWM dorado, mira, skin y +35 de vida"
			_update_hud()
			caja_t = 75.0 # la proxima caja, si la partida sigue
	elif caja_estado == "abierta":
		caja_t -= delta
		if caja_t <= 0.0 and alive > 1:
			caja.queue_free()
			caja = null
			caja_estado = "espera"
			caja_t = 0.1

func _aterrizar(pos: Vector3, es_jugador: bool) -> void:
	# Polvo al tocar suelo, con el sistema de efectos que ya existe.
	for i in range(10):
		var ang := TAU * float(i) / 10.0
		var dir := Vector3(cos(ang), 0.25, sin(ang))
		var esm := SphereMesh.new()
		esm.radius = 0.16
		esm.height = 0.32
		esm.material = _vfx_mat("polvo", Color(0.82, 0.74, 0.62, 0.55), 0.0)
		_vfx_pieza(esm, pos + Vector3(0, 0.12, 0), 0.55, dir * 1.7, -0.6, Vector3.ZERO, 2.2)
	if es_jugador:
		sfx.play("salto", 0.8, -6.0)
		if msg_label:
			msg_label.text = "¡Aterrizaste! Busca armas y cubre tu zona"

# ---------------------------------------------------------------- armas/loot
func _equip_parts(char_parts: Dictionary, state: Dictionary) -> void:
	var holder: Node3D = char_parts["gun"]
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()
	if char_parts.get("real", false) and state["id"] == "akm" and state["skin"] == "normal" \
			and not state["attachments"].values().has(true):
		holder.add_child(PersonajeReal.ak_real())
		return
	var w := Weapons.build(state["id"], state["skin"], state["attachments"])
	if char_parts.get("real", false):
		PersonajeReal.orientar_arma(w)
		holder.add_child(w)
	else:
		w.scale = Vector3.ONE * 1.28
		holder.add_child(w)
		Weapons.add_hands(w, char_parts["skin_mat"], state["id"])

func _current() -> Dictionary:
	return inventory[current_slot]

func _equip_current() -> void:
	_equip_parts(parts, _current())
	if weapon_label:
		_update_hud()

func _swap_weapon() -> void:
	if inventory.size() < 2 or reload_t > 0.0:
		return
	current_slot = 1 - current_slot
	_equip_current()
	msg_label.text = Weapons.def(_current()["id"])["name"]

func _spawn_loot(kind: String, id: String, pos: Vector3, skin: String = "normal") -> void:
	var node: Node3D
	if kind == "weapon":
		node = Weapons.build_loot(id, skin)
	else:
		node = Node3D.new()
		var col := Color(1.0, 0.80, 0.15) if kind == "attachment" else Color(0.0, 0.90, 0.95)
		Character.cylinder(node, 0.42, 0.50, 0.07, Vector3(0, 0.04, 0), Character.mat(Color(0.08, 0.12, 0.18), 0.6))
		Character.torus(node, 0.38, 0.45, Vector3(0, 0.09, 0), Character.mat(col, 0.3, 0.2, 1.1))
		Character.rounded_panel(node, Vector3(0.52, 0.36, 0.16), Vector3(0, 0.55, 0), Character.mat(col, 0.4, 0.4, 0.35))
		var label := Label3D.new()
		label.text = Weapons.ATTACH_NAMES[id] if kind == "attachment" else "Skin " + Weapons.SKIN_NAMES[id]
		label.font_size = 72
		label.pixel_size = 0.0038
		label.modulate = Color.WHITE
		label.outline_size = 12
		label.outline_modulate = Color(0, 0, 0, 0.85)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 1.12
		node.add_child(label)
	node.position = pos
	add_child(node)
	loot_items.append({"kind": kind, "id": id, "skin": skin, "node": node, "base_y": pos.y, "t": randf() * TAU})

func _build_loot() -> void:
	# Loot repartido por el Malecon y junto a cajas/tienda; la caja con
	# paracaidas del fondo trae el AWM legendario.
	var spots := [
		["m4", Vector3(-5.5, 0.05, -8), "normal"], ["mp40", Vector3(5.5, 0.05, 14), "neon"],
		["pump", Vector3(-6, 0.05, 26), "normal"], ["double", Vector3(6, 0.05, -26), "varadero"],
		["svd", Vector3(-5, 0.05, -48), "normal"], ["awm", Vector3(-8, 0.05, -38), "dorada"],
		["machete", Vector3(7.5, 0.05, 4), "normal"], ["grenade", Vector3(-7, 0.05, 40), "normal"],
		["wall", Vector3(7, 0.05, 46), "normal"], ["akm", Vector3(8.5, 0.25, -6), "dorada"],
		["pistol", Vector3(-8.5, 0.25, 18), "varadero"],
	]
	for spot in spots:
		var pos: Vector3 = spot[1]
		if map_id != "malecon":
			pos = Vector3(pos.x * 3.2, pos.y, pos.z * 1.15)
		_spawn_loot("weapon", spot[0], pos, spot[2])
	_spawn_loot("attachment", "scope", Vector3(4.5, 0.05, -16))
	_spawn_loot("attachment", "silencer", Vector3(-4.5, 0.05, 32))
	_spawn_loot("attachment", "mag", Vector3(6.5, 0.05, 58))
	_spawn_loot("attachment", "grip", Vector3(-6.5, 0.05, -58))
	_spawn_loot("skin", "dorada", Vector3(3.5, 0.05, 68))
	_spawn_loot("skin", "neon", Vector3(-3.5, 0.05, -68))
	_spawn_loot("skin", "varadero", Vector3(8, 0.05, -64))

func _nearest_loot() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 2.6
	for item in loot_items:
		var d: float = player.global_position.distance_to((item["node"] as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = item
	return best

func _pickup() -> void:
	var item := _nearest_loot()
	if item.is_empty():
		return
	sfx.play("recoger")
	loot_items.erase(item)
	(item["node"] as Node).queue_free()
	if item["kind"] == "weapon":
		var old: Dictionary = _current()
		inventory[current_slot] = Weapons.make_state(item["id"], item["skin"])
		_spawn_loot("weapon", old["id"], player.global_position + Vector3(1.2, 0.05, 0), old["skin"])
		_equip_current()
		msg_label.text = "Recogiste " + Weapons.def(item["id"])["name"]
	elif item["kind"] == "attachment":
		_current()["attachments"][item["id"]] = true
		_equip_current()
		msg_label.text = "Accesorio: " + Weapons.ATTACH_NAMES[item["id"]]
	else:
		_current()["skin"] = item["id"]
		_equip_current()
		msg_label.text = "Skin de arma: " + Weapons.SKIN_NAMES[item["id"]]
	_update_hud()

# ---------------------------------------------------------------- HUD
func _hud_label(text: String, font: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _round_btn(text: String, bg: Color, font: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", Color.WHITE)
	for state in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = bg if state == "normal" else bg.lightened(0.15)
		s.set_corner_radius_all(int(min_size.x * 0.5))
		s.border_color = Color(1, 1, 1, 0.45)
		s.set_border_width_all(1)
		b.add_theme_stylebox_override(state, s)
	return b

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# Minimapa
	minimap = Control.new()
	minimap.position = Vector2(12, 10)
	minimap.size = Vector2(128, 128)
	minimap.set_script(preload("res://scripts/minimap.gd"))
	layer.add_child(minimap)
	hud_controls["minimap"] = minimap
	alive_label = _hud_label("VIVOS 10   BAJAS 0", 19, Color(1, 0.92, 0.6))
	alive_label.position = Vector2(150, 12)
	layer.add_child(alive_label)
	zona_label = _hud_label("", 16, Color(0.55, 0.85, 1.0))
	zona_label.position = Vector2(12, 146)
	layer.add_child(zona_label)
	var coronas_l := _hud_label("CORONAS 150    MONEDAS 1,250", 17, Color(1, 0.85, 0.3))
	coronas_l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coronas_l.position = Vector2(-300, 12)
	layer.add_child(coronas_l)
	# Mira central
	var cross := _hud_label("+", 26, Color(1, 1, 1, 0.9))
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-10, -24)
	layer.add_child(cross)
	# Marcador de impacto: X sobre la mira al dar, roja en la baja.
	hitmarker = _hud_label("✕", 30, Color(1, 0.85, 0.25))
	hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	hitmarker.position = Vector2(-14, -28)
	hitmarker.modulate.a = 0.0
	layer.add_child(hitmarker)
	msg_label = _hud_label("", 22, Color(1, 0.85, 0.3))
	msg_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	msg_label.position = Vector2(-300, 90)
	msg_label.size = Vector2(600, 44)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(msg_label)
	# Vida y municion
	hp_bar = ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hp_bar.position = Vector2(-190, -42)
	hp_bar.size = Vector2(300, 10)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0, 0, 0, 0.45)
	hp_bg.set_corner_radius_all(5)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.92, 0.97, 0.95)
	hp_fill.set_corner_radius_all(5)
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	layer.add_child(hp_bar)
	ammo_label = _hud_label("30 / 120", 22)
	ammo_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ammo_label.position = Vector2(125, -52)
	layer.add_child(ammo_label)
	# Joystick
	joy_base = Control.new()
	joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_base.position = Vector2(36, -196)
	joy_base.size = Vector2(150, 150)
	joy_base.set_script(preload("res://scripts/joystick_draw.gd"))
	layer.add_child(joy_base)
	hud_controls["joystick"] = joy_base
	joy_knob = Control.new()
	joy_knob.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_knob.position = Vector2(83, -149)
	joy_knob.size = Vector2(56, 56)
	joy_knob.set_script(preload("res://scripts/knob_draw.gd"))
	layer.add_child(joy_knob)
	# Botones disparo / salto / recarga
	var fire := _round_btn("◉", Color(0.12, 0.06, 0.05, 0.45), 40, Vector2(96, 96))
	fire.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.position = Vector2(-140, -190)
	fire.button_down.connect(func() -> void: firing = true)
	fire.button_up.connect(func() -> void: firing = false)
	layer.add_child(fire)
	hud_controls["fire"] = fire
	var jump := _round_btn("⬆", Color(0.05, 0.07, 0.10, 0.42), 26, Vector2(64, 64))
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.position = Vector2(-228, -150)
	jump.pressed.connect(_jump)
	layer.add_child(jump)
	hud_controls["jump"] = jump
	var reload_b := _round_btn("↻", Color(0.05, 0.07, 0.10, 0.42), 24, Vector2(56, 56))
	reload_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	reload_b.position = Vector2(-116, -262)
	reload_b.pressed.connect(_reload)
	layer.add_child(reload_b)
	hud_controls["reload"] = reload_b
	weapon_label = _hud_label("", 19, Color(1, 0.88, 0.35))
	weapon_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon_label.position = Vector2(-360, -78)
	weapon_label.size = Vector2(230, 30)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(weapon_label)
	slot_label = _hud_label("", 15, Color(0.85, 0.95, 1.0))
	slot_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	slot_label.position = Vector2(-360, -52)
	slot_label.size = Vector2(230, 24)
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(slot_label)
	var swap_b := _round_btn("⇄", Color(0.05, 0.07, 0.10, 0.42), 22, Vector2(56, 56))
	swap_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	swap_b.position = Vector2(-188, -262)
	swap_b.pressed.connect(_swap_weapon)
	layer.add_child(swap_b)
	hud_controls["swap"] = swap_b
	var crouch_b := _round_btn("▼", Color(0.05, 0.07, 0.10, 0.42), 20, Vector2(56, 56))
	crouch_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	crouch_b.position = Vector2(-228, -230)
	crouch_b.pressed.connect(func() -> void: crouching = not crouching)
	layer.add_child(crouch_b)
	hud_controls["crouch"] = crouch_b
	pickup_btn = _round_btn("RECOGER", Color(0.05, 0.07, 0.10, 0.42), 18, Vector2(140, 48))
	pickup_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pickup_btn.position = Vector2(-70, -130)
	pickup_btn.visible = false
	pickup_btn.pressed.connect(_pickup)
	layer.add_child(pickup_btn)
	var aim_b := _round_btn("◎", Color(0.05, 0.07, 0.10, 0.42), 28, Vector2(64, 64))
	aim_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	aim_b.position = Vector2(-268, -262)
	aim_b.pressed.connect(func() -> void:
		aiming = not aiming
		msg_label.text = "Apuntando" if aiming else "")
	layer.add_child(aim_b)
	fps_label = _hud_label("", 15, Color(0.65, 1.0, 0.75))
	fps_label.position = Vector2(150, 38)
	layer.add_child(fps_label)
	var map_l := _hud_label(Maps.INFO[map_id]["name"], 15, Color(0.85, 0.95, 1))
	map_l.position = Vector2(150, 58)
	layer.add_child(map_l)
	var emote_b := _round_btn("☺", Color(0.05, 0.07, 0.10, 0.42), 26, Vector2(56, 56))
	emote_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	emote_b.position = Vector2(-348, -262)
	emote_b.pressed.connect(func() -> void: emote_panel.visible = not emote_panel.visible)
	layer.add_child(emote_b)
	hud_controls["emote"] = emote_b
	# Panel de emotes: 4 botones con nombre cubano, se cierra al elegir.
	emote_panel = PanelContainer.new()
	# Arriba, bajo el mensaje: no tapa al personaje en tercera persona.
	emote_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	emote_panel.position = Vector2(-330, 150)
	emote_panel.visible = false
	sfx.play("emote")
	var panel_bg := StyleBoxFlat.new()
	panel_bg.bg_color = Color(0.03, 0.10, 0.20, 0.88)
	panel_bg.set_corner_radius_all(18)
	panel_bg.border_color = Color(0.0, 0.80, 0.85, 0.9)
	panel_bg.set_border_width_all(2)
	panel_bg.set_content_margin_all(12)
	emote_panel.add_theme_stylebox_override("panel", panel_bg)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	emote_panel.add_child(fila)
	for i in range(PersonajeReal.EMOTES.size()):
		var eb := _round_btn(PersonajeReal.EMOTES[i]["nombre"],
			Color(0.05, 0.07, 0.10, 0.42), 18, Vector2(130, 54))
		var idx := i
		eb.pressed.connect(func() -> void: _hacer_emote(idx))
		fila.add_child(eb)
	layer.add_child(emote_panel)
	_apply_hud_layout()
	var lobby_b := _round_btn("⌂", Color(0.05, 0.07, 0.10, 0.42), 20, Vector2(44, 44))
	lobby_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lobby_b.position = Vector2(-56, 44)
	lobby_b.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	layer.add_child(lobby_b)

func _apply_hud_layout() -> void:
	for key in hud_controls:
		var c: Control = hud_controls[key]
		var lay: Dictionary = hud_layout.get(key, {"x":0,"y":0,"scale":1,"opacity":0.95})
		c.position += Vector2(float(lay["x"]), float(lay["y"]))
		var sc: float = float(lay["scale"]) * (float(settings["fire_size"]) if key == "fire" else 1.0)
		c.scale = Vector2.ONE * sc
		c.modulate.a = float(lay["opacity"])
	if minimap:
		minimap.set("map_info", map_info)
		minimap.set("loot_list", loot_items)

func _jump() -> void:
	if player.is_on_floor():
		vel_y = 7.2
		sfx.play("salto")

func _hacer_emote(idx: int) -> void:
	var e: Dictionary = PersonajeReal.EMOTES[idx]
	emote_clip = e["clip"]
	emote_t = float(e["dur"])
	emote_panel.visible = false
	msg_label.text = "Emote: " + e["nombre"]

func _reload() -> void:
	var st := _current()
	var d := Weapons.effective(st)
	if int(st["ammo"]) < int(d["mag"]) and int(st["reserve"]) > 0 and reload_t <= 0.0:
		reload_t = float(d["reload"])
		sfx.play("recarga")
		msg_label.text = "Recargando " + d["name"] + "…"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_Q: _swap_weapon()
			KEY_E: _pickup()
			KEY_R: _reload()
			KEY_C: crouching = not crouching
			KEY_T: emote_panel.visible = not emote_panel.visible
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.x < vp.x * 0.42 and t.position.y > vp.y * 0.45 and joy_touch == -1:
				joy_touch = t.index
				_update_joy(t.position)
			elif look_touch == -1:
				look_touch = t.index
		else:
			if t.index == joy_touch:
				joy_touch = -1
				joy_vec = Vector2.ZERO
				_reset_knob()
			if t.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == joy_touch:
			_update_joy(d.position)
		elif d.index == look_touch:
			var sens := _look_sens()
			cam_yaw -= d.relative.x * 0.005 * sens
			cam_pitch = clamp(cam_pitch - d.relative.y * 0.004 * sens, -0.9, 0.45)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var m := event as InputEventMouseMotion
		var sens := _look_sens()
		cam_yaw -= m.relative.x * 0.005 * sens
		cam_pitch = clamp(cam_pitch - m.relative.y * 0.004 * sens, -0.9, 0.45)

func _look_sens() -> float:
	var sens: float = float(settings["sens_general"]) * float(settings["sens_camera"])
	if aiming:
		var st := _current()
		if st["id"] == "awm":
			sens *= float(settings["sens_scope8"])
		elif st["id"] == "svd":
			sens *= float(settings["sens_scope4"])
		elif st["attachments"].get("scope", false):
			sens *= float(settings["sens_scope2"])
		else:
			sens *= float(settings["sens_ads"])
	return sens

func _joy_center() -> Vector2:
	return joy_base.global_position + joy_base.size * 0.5

func _update_joy(pos: Vector2) -> void:
	var offset := pos - _joy_center()
	if offset.length() > 72.0:
		offset = offset.normalized() * 72.0
	joy_vec = offset / 72.0
	joy_knob.global_position = _joy_center() + offset - joy_knob.size * 0.5

func _reset_knob() -> void:
	joy_knob.global_position = _joy_center() - joy_knob.size * 0.5

func _damage_bot(b: Dictionary, dmg: float, weapon_name: String, contar_baja := true) -> void:
	if b["dead"]:
		return
	b["hp"] -= dmg
	if contar_baja:
		_hitmarker(b["hp"] <= 0.0)
		_vfx_numero((b["body"] as Node3D).global_position, dmg, b["hp"] <= 0.0)
	if b["hp"] <= 0.0:
		b["dead"] = true
		if contar_baja:
			kills += 1
		alive -= 1
		sfx.play("baja")
		if alive <= 1:
			sfx.play("victoria")
		msg_label.text = ("Eliminaste a " + b["name"] + " con " + weapon_name) if contar_baja else ("La zona eliminó a " + b["name"])
		var tween := create_tween()
		tween.tween_property(b["body"], "rotation:x", deg_to_rad(-88), 0.45)
		tween.parallel().tween_property(b["body"], "position:y", 0.35, 0.45)
	else:
		sfx.play("impacto", 1.0, -6.0)
		msg_label.text = "Impacto a " + b["name"] + " (-%d)" % int(round(dmg))

func _vfx_mat(clave: String, color: Color, emision: float) -> StandardMaterial3D:
	if not vfx_mats.has(clave):
		var m := Character.mat(color, 0.35, 0.0, emision)
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emision > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		vfx_mats[clave] = m
	return vfx_mats[clave]

func _vfx_pieza(mesh: Mesh, pos: Vector3, t: float, vel: Vector3, grav: float, spin: Vector3, crece: float = 0.0) -> void:
	if vfx.size() > 240:
		return # techo de piezas: cuidar el rendimiento en Android
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	vfx.append({"node": mi, "t": t, "vel": vel, "grav": grav, "spin": spin, "crece": crece})

func _vfx_fogonazo(pos: Vector3, dir: Vector3, escala: float = 1.0, dur: float = 0.055) -> void:
	# Estrella de fogonazo: nucleo + 3 lenguas cruzadas, giro al azar.
	var base := Node3D.new()
	add_child(base)
	base.global_position = pos
	if dir.length() > 0.1:
		base.look_at(pos + dir, Vector3.UP)
	base.rotate_object_local(Vector3(0, 0, 1), randf() * TAU)
	var nucleo := SphereMesh.new()
	nucleo.radius = 0.09 * escala
	nucleo.height = 0.18 * escala
	nucleo.material = _vfx_mat("fogonazo", Color(1, 0.85, 0.35), 3.0)
	var nm := MeshInstance3D.new()
	nm.mesh = nucleo
	nm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(nm)
	for i in range(3):
		var lengua := BoxMesh.new()
		lengua.size = Vector3(0.045, 0.34 * escala, 0.42 * escala) if i == 0 else Vector3(0.34 * escala, 0.045, 0.32 * escala)
		lengua.material = _vfx_mat("fogonazo_naranja" if i > 0 else "fogonazo", Color(1, 0.55, 0.12) if i > 0 else Color(1, 0.85, 0.35), 2.6)
		var lm := MeshInstance3D.new()
		lm.mesh = lengua
		lm.position = Vector3(0, 0, -0.22 * escala)
		lm.rotation.z = float(i) * PI / 3.0
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		base.add_child(lm)
	vfx.append({"node": base, "t": dur, "vel": Vector3.ZERO, "grav": 0.0, "spin": Vector3.ZERO, "crece": 2.2})

func _vfx_impacto(pos: Vector3, normal: Vector3, en_personaje: bool, dur: float = 0.45) -> void:
	# Chispas naranjas en personaje; polvo gris + chispas en pared/suelo.
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	for i in range(12 if en_personaje else 9):
		var chispa := BoxMesh.new()
		var s := randf_range(0.02, 0.045)
		chispa.size = Vector3(s, s, s * 2.4)
		chispa.material = _vfx_mat("chispa", Color(1, 0.62, 0.15), 2.4)
		var vel := (n * randf_range(0.8, 2.4) + Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)) * 1.6)
		_vfx_pieza(chispa, pos, dur * randf_range(0.6, 1.0), vel, 5.5, Vector3(randf_range(-9, 9), randf_range(-9, 9), 0))
	if not en_personaje:
		for i in range(6):
			var polvo := SphereMesh.new()
			polvo.radius = randf_range(0.05, 0.10)
			polvo.height = polvo.radius * 2.0
			polvo.material = _vfx_mat("polvo", Color(0.78, 0.72, 0.62, 0.55), 0.0)
			var vel2 := n * randf_range(0.3, 0.9) + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.8), randf_range(-0.4, 0.4))
			_vfx_pieza(polvo, pos, dur * 1.4, vel2, -0.4, Vector3.ZERO, 1.6)

func _vfx_casquillo(pos: Vector3, yaw: float) -> void:
	# Casquillo de laton expulsado a la derecha, con gravedad y giro.
	var casq := CylinderMesh.new()
	casq.top_radius = 0.022
	casq.bottom_radius = 0.024
	casq.height = 0.075
	casq.material = _vfx_mat("laton", Color(0.95, 0.72, 0.25), 0.35)
	var derecha := Vector3(cos(yaw), 0, -sin(yaw))
	_vfx_pieza(casq, pos, 0.9, derecha * randf_range(1.1, 1.7) + Vector3(0, randf_range(1.6, 2.3), 0), 9.0,
		Vector3(randf_range(-14, 14), randf_range(-10, 10), randf_range(-14, 14)))

func _vfx_numero(pos: Vector3, dmg: float, baja: bool) -> void:
	var l := Label3D.new()
	l.text = "-%d" % int(round(dmg))
	l.font_size = 96 if baja else 72
	l.pixel_size = 0.0035
	l.modulate = Color(1, 0.30, 0.18) if baja else Color(1, 0.85, 0.25)
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.25, 0.25), 2.15, 0)
	vfx.append({"node": l, "t": 0.85, "vel": Vector3(0, 0.9, 0), "grav": 0.0, "spin": Vector3.ZERO, "crece": 0.0})

func _hitmarker(baja: bool) -> void:
	if hitmarker:
		hitmarker.add_theme_color_override("font_color", Color(1, 0.25, 0.15) if baja else Color(1, 0.85, 0.25))
		hitmarker.modulate.a = 1.0
		hitmarker_t = 0.28

func _tracer(start: Vector3, end: Vector3, color: Color) -> void:
	var tracer := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.032, 0.032, maxf(start.distance_to(end), 0.1))
	tm.material = Character.mat(color, 0.3, 0, 2.0)
	tracer.mesh = tm
	add_child(tracer)
	tracer.global_position = (start + end) * 0.5
	if start.distance_to(end) > 0.2:
		tracer.look_at(end, Vector3.UP)
	tracers.append({"node": tracer, "t": 0.07})

func _shoot() -> void:
	var st := _current()
	var d := Weapons.effective(st)
	var kind: String = d["kind"]
	if kind == "melee":
		swing_t = 1.0
		sfx.play("machete")
		recoil = 0.45
		var fwd := -player.global_transform.basis.z
		for b in bots:
			if b["dead"]:
				continue
			var to_b: Vector3 = (b["body"] as Node3D).global_position - player.global_position
			if to_b.length() <= float(d["range"]) and fwd.dot(to_b.normalized()) > 0.35:
				_damage_bot(b, float(d["damage"]), d["name"])
		for id in remotos:
			var r: Dictionary = remotos[id]
			if int(r.get("hp", 100)) <= 0:
				continue
			var to_r: Vector3 = (r["node"] as Node3D).global_position - player.global_position
			if to_r.length() <= float(d["range"]) + 0.4 and fwd.dot(to_r.normalized()) > 0.35:
				_online_disparar(id, str(st["id"]))
		_update_hud()
		return
	if int(st["ammo"]) <= 0:
		_reload()
		return
	st["ammo"] = int(st["ammo"]) - 1
	recoil = clampf(float(d["recoil"]), 0.25, 1.6)
	if kind == "throw":
		var ball := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.11
		bm.height = 0.22
		bm.material = Character.mat(Color(0.22, 0.34, 0.16), 0.55, 0.35)
		ball.mesh = bm
		ball.global_position = player.global_position + Vector3(0, 1.55, 0)
		add_child(ball)
		var dir := -camera.global_transform.basis.z
		projectiles.append({"node": ball, "vel": dir * 19.0 + Vector3.UP * 5.5, "t": 2.4, "damage": float(d["damage"])})
		sfx.play("click")
		msg_label.text = "¡Granada fuera!"
		_update_hud()
		return
	if kind == "deploy":
		var fwd := -player.global_transform.basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		var wall_pos := player.global_position + fwd * 2.1 + Vector3(0, 1.05, 0)
		var body := StaticBody3D.new()
		body.position = wall_pos
		body.rotation.y = player.rotation.y
		add_child(body)
		Character.rounded_panel(body, Vector3(2.5, 2.1, 0.16), Vector3.ZERO,
			Character.mat(Color(0.10, 0.55, 0.72, 0.88), 0.35, 0.2, 0.30))
		Character.box(body, Vector3(2.55, 0.12, 0.20), Vector3(0, 1.08, 0), Character.mat(Color(1.0, 0.80, 0.15), 0.4, 0.3, 0.5))
		Character.sphere(body, 0.30, Vector3(0, 0, -0.12), Character.mat(Color(1.0, 0.80, 0.15), 0.35, 0.4, 0.6), Vector3(1, 1, 0.35))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.5, 2.1, 0.18)
		col.shape = shape
		body.add_child(col)
		sfx.play("pared")
		msg_label.text = "Pared de cobertura puesta"
		_update_hud()
		return
	if st["attachments"].get("silencer", false):
		sfx.play("silenciado")
	elif int(d["pellets"]) > 1 or float(d["damage"]) >= 55.0:
		sfx.play("disparo_grave")
	else:
		sfx.play("disparo", clampf(600.0 / float(d["rpm"]), 0.8, 1.25))
	muzzle.light_energy = 2.6 if not st["attachments"].get("silencer", false) else 0.7
	var boca := player.global_position + Vector3(0.42, 1.47, -1.45).rotated(Vector3.UP, player.rotation.y)
	if not st["attachments"].get("silencer", false):
		_vfx_fogonazo(boca, -camera.global_transform.basis.z, 1.5 if int(d["pellets"]) > 1 or float(d["damage"]) >= 55.0 else 1.0)
	_vfx_casquillo(player.global_position + Vector3(0.45, 1.45, -0.55).rotated(Vector3.UP, player.rotation.y), player.rotation.y)
	var from := camera.global_position
	var base_dir := -camera.global_transform.basis.z
	var start := player.global_position + Vector3(0.42, 1.47, -1.25).rotated(Vector3.UP, player.rotation.y)
	var avisados := {}
	for pellet in range(int(d["pellets"])):
		var dir := (base_dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * float(d["spread"])).normalized()
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * float(d["range"]))
		query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var end := from + dir * float(d["range"])
		var dio_bot := false
		if not hit.is_empty():
			end = hit["position"]
			for b in bots:
				if b["body"] == hit["collider"] and not b["dead"]:
					dio_bot = true
					var dist: float = from.distance_to(end)
					var falloff := clampf(1.15 - dist / maxf(float(d["range"]), 1.0), 0.35, 1.0)
					_damage_bot(b, float(d["damage"]) * falloff, d["name"])
		# Remotos online: el nodo no tiene colision, impacto geometrico
		# contra un cilindro (radio 0,5, alto 2,0); una pared mas cercana
		# que el remoto bloquea el tiro. El dano lo decide el servidor.
		var dist_pared := from.distance_to(end) if not hit.is_empty() else float(d["range"])
		var mejor_id := ""
		var mejor_t := dist_pared
		for id in remotos:
			var r: Dictionary = remotos[id]
			if int(r.get("hp", 100)) <= 0 or avisados.has(id):
				continue
			var centro: Vector3 = (r["node"] as Node3D).global_position + Vector3(0, 1.0, 0)
			var t: float = (centro - from).dot(dir)
			if t <= 0.5 or t >= mejor_t:
				continue
			var punto := from + dir * t
			var dy: float = punto.y - (r["node"] as Node3D).global_position.y
			if dy < -0.1 or dy > 2.05:
				continue
			var horiz := Vector2(punto.x - centro.x, punto.z - centro.z).length()
			if horiz <= 0.5:
				mejor_id = id
				mejor_t = t
		if mejor_id != "":
			end = from + dir * mejor_t
			avisados[mejor_id] = true
			_online_disparar(mejor_id, str(st["id"]))
			_hitmarker(false)
		if not hit.is_empty() or mejor_id != "":
			_vfx_impacto(end, hit.get("normal", -dir) if not hit.is_empty() else -dir, dio_bot or mejor_id != "")
		_tracer(start, end, Color(1, 0.8, 0.3))
	cam_pitch = clamp(cam_pitch + 0.006 * float(d["recoil"]), -0.9, 0.45)
	_update_hud()

func _update_hud() -> void:
	if not hp_bar:
		return
	hp_bar.value = hp
	var st := _current()
	var d := Weapons.effective(st)
	ammo_label.text = "%d / %d" % [int(st["ammo"]), int(st["reserve"])]
	if weapon_label:
		var att: Array = []
		for key in Weapons.ATTACH_NAMES:
			if st["attachments"].get(key, false):
				att.append(Weapons.ATTACH_NAMES[key])
		weapon_label.text = "[%s] %s · %s" % [d["icon"], d["name"], Weapons.SKIN_NAMES[st["skin"]]]
		var other: Dictionary = inventory[1 - current_slot]
		slot_label.text = ("Accesorios: " + ", ".join(att) + "  ·  " if not att.is_empty() else "") + "⇄ " + Weapons.def(other["id"])["name"]
	alive_label.text = "VIVOS %d   BAJAS %d" % [alive, kills]
	if minimap.has_method("refresh"):
		minimap.set("zona_centro", zona_centro)
		minimap.set("zona_radio", zona_radio)
		minimap.set("zona_dest_centro", zona_centro_dest)
		minimap.set("zona_dest_radio", zona_radio_dest if zona_estado != "final" else 0.0)
		minimap.call("refresh", player.global_position, bots)

func _physics_process(delta: float) -> void:
	time += delta
	_actualizar_cielo(delta)
	_actualizar_avion(delta)
	if shot_mode == "":
		_actualizar_caja(delta)
	if shot_mode == "":
		_zona_tick(delta)
	if sea_mat:
		sea_mat.set_shader_parameter("t", time)
	muzzle.light_energy = max(0.0, muzzle.light_energy - delta * 30.0)
	for i in range(tracers.size() - 1, -1, -1):
		tracers[i]["t"] -= delta
		if tracers[i]["t"] <= 0.0:
			(tracers[i]["node"] as Node).queue_free()
			tracers.remove_at(i)
	if hitmarker_t > 0.0:
		hitmarker_t -= delta
		if hitmarker:
			hitmarker.modulate.a = clampf(hitmarker_t / 0.28, 0.0, 1.0)
	for i in range(vfx.size() - 1, -1, -1):
		var e: Dictionary = vfx[i]
		e["t"] = float(e["t"]) - delta
		var nodo := e["node"] as Node3D
		if float(e["t"]) <= 0.0 or not is_instance_valid(nodo):
			if is_instance_valid(nodo):
				nodo.queue_free()
			vfx.remove_at(i)
			continue
		var vel: Vector3 = e["vel"]
		vel.y -= float(e["grav"]) * delta
		e["vel"] = vel
		nodo.global_position += vel * delta
		var spin: Vector3 = e["spin"]
		if spin != Vector3.ZERO:
			nodo.rotation += spin * delta
		if float(e["crece"]) > 0.0:
			nodo.scale *= 1.0 + float(e["crece"]) * delta
	# Entrada teclado (pruebas en PC)
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_A): kb.x -= 1
	if Input.is_key_pressed(KEY_D): kb.x += 1
	if Input.is_key_pressed(KEY_W): kb.y -= 1
	if Input.is_key_pressed(KEY_S): kb.y += 1
	if Input.is_key_pressed(KEY_SPACE): _jump()
	if Input.is_key_pressed(KEY_F): firing = true
	elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): firing = firing and joy_touch != -2
	var input_vec := joy_vec if joy_vec.length() > 0.12 else kb
	var move := Vector3.ZERO
	if input_vec.length() > 0.05:
		var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		move = (right * input_vec.x - forward * input_vec.y)
		if move.length() > 1.0:
			move = move.normalized()
	var speed := 3.4 if crouching else 6.4
	if caida_jugador:
		# En paracaidas: baja suave, se dirige despacio y no se dispara.
		speed = 2.4
		vel_y = move_toward(vel_y, -3.8, delta * 5.0)
		firing = false
		if paracaidas_jugador:
			paracaidas_jugador.rotation.z = sin(time * 1.6) * 0.07
			paracaidas_jugador.rotation.x = cos(time * 1.3) * 0.05
		if player.is_on_floor() and time > 0.6:
			caida_jugador = false
			if paracaidas_jugador:
				paracaidas_jugador.queue_free()
				paracaidas_jugador = null
			_aterrizar(player.global_position, true)
	elif player.is_on_floor():
		vel_y = -0.5
	else:
		vel_y -= 19.0 * delta
	player.velocity = Vector3(move.x * speed, vel_y, move.z * speed)
	player.move_and_slide()
	var pb: Rect2 = map_info["bounds"]
	player.position.x = clamp(player.position.x, pb.position.x, pb.position.x + pb.size.x)
	player.position.z = clamp(player.position.z, pb.position.y, pb.position.y + pb.size.y)
	var moviendo := move.length() > 0.1
	if moviendo and shot_mode != "play":
		var target_yaw := atan2(-move.x, -move.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, delta * 10.0)
	recoil = max(0.0, recoil - delta * 7.0)
	crouch_amt = move_toward(crouch_amt, 1.0 if crouching else 0.0, delta * 7.0)
	if swing_t > 0.0:
		swing_t = maxf(0.0, swing_t - delta * 4.5)
	if emote_t > 0.0:
		emote_t -= delta
		# vel_y>2 = salto de verdad (al aparecer cae un poco y no debe cancelar).
		if moviendo or firing or vel_y > 2.0:
			emote_t = 0.0
		if emote_t <= 0.0:
			emote_clip = ""
	PersonajeReal.actualizar(parts, moviendo or shot_mode == "play",
		firing or recoil > 0.12 or swing_t > 0.0, not player.is_on_floor(),
		crouching, clampf(move.length(), 0.3, 1.0),
		emote_clip if emote_t > 0.0 else "")
	# Loot flotando/girando y boton de recoger contextual.
	for item in loot_items:
		item["t"] += delta
		var node: Node3D = item["node"]
		node.position.y = item["base_y"] + sin(item["t"] * 2.4) * 0.07
		node.rotation.y += delta * 0.7
	if pickup_btn:
		var near := _nearest_loot()
		pickup_btn.visible = not near.is_empty()
		if not near.is_empty():
			pickup_btn.text = "RECOGER " + (Weapons.def(near["id"])["name"] if near["kind"] == "weapon" else (Weapons.ATTACH_NAMES[near["id"]] if near["kind"] == "attachment" else "Skin " + Weapons.SKIN_NAMES[near["id"]]))
	# Granadas en vuelo con explosion de area.
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["t"] -= delta
		pr["vel"] -= Vector3.UP * 17.0 * delta
		(pr["node"] as Node3D).global_position += pr["vel"] * delta
		if pr["t"] <= 0.0 or (pr["node"] as Node3D).global_position.y <= 0.12:
			var center: Vector3 = (pr["node"] as Node3D).global_position
			(pr["node"] as Node).queue_free()
			projectiles.remove_at(i)
			var boom := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 2.6
			bm.height = 5.2
			bm.material = Character.mat(Color(1.0, 0.45, 0.08, 0.55), 0.4, 0, 1.6)
			boom.mesh = bm
			boom.global_position = center + Vector3(0, 0.7, 0)
			add_child(boom)
			tracers.append({"node": boom, "t": 0.28})
			muzzle.global_position = center + Vector3(0, 0.8, 0)
			sfx.play("explosion")
			muzzle.light_energy = 4.0
			for b in bots:
				if not b["dead"]:
					var dist: float = center.distance_to((b["body"] as Node3D).global_position)
					if dist < 5.5:
						_damage_bot(b, float(pr["damage"]) * clampf(1.1 - dist / 5.5, 0.25, 1.0), "Granada")
			for id in remotos:
				var r: Dictionary = remotos[id]
				if int(r.get("hp", 100)) > 0 and center.distance_to((r["node"] as Node3D).global_position) < 5.5:
					_online_disparar(id, "grenade")
	# Camara
	cam_pivot.global_position = player.global_position + Vector3(0.55, 1.98, 0).rotated(Vector3.UP, cam_yaw)
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
	if bool(settings["gyro"]):
		var gyro := Input.get_gyroscope()
		cam_yaw -= gyro.y * delta * 0.55 * float(settings["gyro_sens"]) * float(settings["sens_general"])
		cam_pitch = clamp(cam_pitch - gyro.x * delta * 0.45 * float(settings["gyro_sens"]), -0.9, 0.45)
	cam_arm.spring_length = move_toward(cam_arm.spring_length, 2.6 if aiming else 4.9, delta * 14.0)
	camera.fov = move_toward(camera.fov, float(settings["fov"]) * (0.62 if aiming else 1.0), delta * 160.0)
	if fps_label:
		var txt := ""
		if bool(settings["show_fps"]):
			txt += "FPS %d" % Engine.get_frames_per_second()
		if bool(settings["show_ping"]):
			txt += ("  ·  " if txt != "" else "") + ("Ping %d ms" % online_ping_ms if online_ping_ms >= 0 else "Ping -- (sin servidor)")
		fps_label.text = txt
	if bool(settings["auto_graphics"]) and shot_mode == "":
		# Resolucion dinamica: baja si el FPS cae y se recupera si sobra,
		# sin pasar nunca de la escala del preset efectivo.
		var fps_now := Engine.get_frames_per_second()
		if fps_now < 25 and time > 4.0:
			low_fps_t += delta
			high_fps_t = 0.0
			if low_fps_t > 2.5 and get_viewport().scaling_3d_scale > 0.62:
				get_viewport().scaling_3d_scale = maxf(0.6, get_viewport().scaling_3d_scale - 0.12)
				get_viewport().msaa_3d = Viewport.MSAA_DISABLED
				low_fps_t = 0.0
		elif fps_now >= 55 and time > 4.0:
			high_fps_t += delta
			low_fps_t = 0.0
			var target := float(settings.get("resolution_scale", 0.9))
			if high_fps_t > 4.0 and get_viewport().scaling_3d_scale < target - 0.01:
				get_viewport().scaling_3d_scale = minf(target, get_viewport().scaling_3d_scale + 0.06)
				high_fps_t = 0.0
		else:
			low_fps_t = 0.0
			high_fps_t = 0.0
	# Disparo
	fire_cooldown -= delta
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			var st := _current()
			var need: int = int(Weapons.effective(st)["mag"]) - int(st["ammo"])
			var take: int = mini(need, int(st["reserve"]))
			st["ammo"] = int(st["ammo"]) + take
			st["reserve"] = int(st["reserve"]) - take
			msg_label.text = ""
			_update_hud()
	if not firing:
		trigger_latched = false
	if online16_tiros > 0 and fire_cooldown <= 0.0:
		fire_cooldown = 0.45
		online16_tiros -= 1
		_shoot()
	if firing and fire_cooldown <= 0.0 and reload_t <= 0.0:
		var d := Weapons.effective(_current())
		if bool(d["auto"]) or not trigger_latched:
			fire_cooldown = 60.0 / float(d["rpm"])
			trigger_latched = true
			_shoot()
	# Bots
	for b in bots:
		if b["dead"]:
			continue
		if shot_mode != "":
			# Escuadra quieta apuntando; en partida corren como en el juego.
			PersonajeReal.actualizar(b["parts"], shot_mode not in ["squad3", "escuadra5", "escuadra6", "espalda11", "emotes12", "ff35"],
				false, false, false, 0.85, str(b.get("emote", "")))
			continue
		var body: CharacterBody3D = b["body"]
		if bool(b.get("caida", false)):
			var nodo_p: Node3D = b.get("paracaidas")
			if nodo_p:
				nodo_p.rotation.z = sin(time * 1.5 + float(b["t"])) * 0.07
			body.velocity = Vector3(sin(b["dir"]) * 0.8, -3.4, cos(b["dir"]) * 0.8)
			body.move_and_slide()
			PersonajeReal.actualizar(b["parts"], false, false, true, false, 0.6)
			if body.is_on_floor() and time > 0.6:
				b["caida"] = false
				if nodo_p:
					nodo_p.queue_free()
					b["paracaidas"] = null
				_aterrizar(body.global_position, false)
			continue
		b["t"] += delta
		var to_player := player.global_position - body.global_position
		var dist := to_player.length()
		var dir_vec := Vector3(sin(b["dir"]), 0, cos(b["dir"]))
		if dist < 34.0:
			dir_vec = to_player.normalized()
			dir_vec.y = 0
			if dist < 11.0:
				dir_vec = -dir_vec * 0.4
			b["shoot_t"] -= delta
			var bd := Weapons.effective(b["weapon"])
			if b["shoot_t"] <= 0.0 and dist < minf(float(bd["range"]), 42.0):
				b["shoot_t"] = randf_range(1.2, 2.4) * (600.0 / float(bd["rpm"]))
				b["shoot_flash"] = 0.4
				var boca_bot: Vector3 = body.global_position + Vector3(0, 1.45, 0) + to_player.normalized() * 0.9
				var destino: Vector3 = player.global_position + Vector3(randf_range(-0.5, 0.5), randf_range(0.4, 1.5), randf_range(-0.5, 0.5))
				_vfx_fogonazo(boca_bot, to_player.normalized(), 0.9)
				_tracer(boca_bot, destino, Color(1, 0.45, 0.25))
				_vfx_impacto(destino, -to_player.normalized(), false, 0.35)
				if randf() < 0.42:
					hp = max(0.0, hp - float(bd["damage"]) * float(bd["pellets"]) * randf_range(0.10, 0.22))
					sfx.play("disparo", 0.9, -14.0)
					sfx.play("dano", 1.0, -4.0)
					msg_label.text = "¡Te están disparando!"
					_update_hud()
					if hp <= 0.0:
						msg_label.text = "Derribado… volviendo al lobby"
						hp = 100.0
						await get_tree().create_timer(2.0).timeout
						get_tree().change_scene_to_file("res://scenes/lobby.tscn")
						return
		else:
			if randf() < delta * 0.25:
				b["dir"] = randf() * TAU
		# Fuera de la zona el bot corre hacia el centro seguro.
		var bpos2 := Vector2(body.global_position.x, body.global_position.z)
		if bpos2.distance_to(zona_centro) > zona_radio - 2.0:
			var hacia := (zona_centro - bpos2).normalized()
			dir_vec = Vector3(hacia.x, 0, hacia.y)
		body.velocity = Vector3(dir_vec.x * 3.1, -2.0, dir_vec.z * 3.1)
		body.move_and_slide()
		var bb2: Rect2 = map_info["bounds"]
		body.position.x = clamp(body.position.x, bb2.position.x + 1, bb2.position.x + bb2.size.x - 1)
		body.position.z = clamp(body.position.z, bb2.position.y + 1, bb2.position.y + bb2.size.y - 1)
		if dir_vec.length() > 0.1:
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir_vec.x, -dir_vec.z), delta * 6.0)
		b["shoot_flash"] = maxf(0.0, float(b["shoot_flash"]) - delta)
		PersonajeReal.actualizar(b["parts"], true, float(b["shoot_flash"]) > 0.0,
			false, false, 0.62)
	_online_tick(delta)
	if int(time * 10.0) % 3 == 0:
		_update_hud()

# ---------------------------------------------------------------- zona segura
func _build_zona(cfg: ConfigFile) -> void:
	# Misma semilla en sala online = mismo centro en todos los clientes.
	var semilla := int(cfg.get_value("online", "semilla", 0))
	zona_rng.seed = semilla if semilla != 0 else int(Time.get_unix_time_from_system()) % 100000000 + hash(map_id)
	zona_radio = 102.0 if map_id == "malecon" else 101.0
	zona_centro = Vector2.ZERO
	zona_centro_ini = zona_centro
	zona_radio_ini = zona_radio
	zona_fase = 0
	zona_estado = "espera"
	zona_t = float(ZONA_FASES[0][0])
	_zona_elegir_destino()
	# Pared cilindrica con shader: bandas que suben + borde brillante.
	zona_pared = MeshInstance3D.new()
	var zm := CylinderMesh.new()
	zm.top_radius = 1.0
	zm.bottom_radius = 1.0
	zm.height = 46.0
	zm.radial_segments = 72
	zona_pared.mesh = zm
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_opaque;\nvoid fragment() { float banda = smoothstep(0.75, 1.0, fract(UV.y * 6.0 - TIME * 0.25)); float borde = smoothstep(0.85, 1.0, UV.y) + smoothstep(0.06, 0.0, UV.y); ALBEDO = vec3(0.15, 0.55, 1.0); ALPHA = 0.23 + banda * 0.25 + borde * 0.50; }"
	var smat := ShaderMaterial.new()
	smat.shader = sh
	zona_pared.material_override = smat
	zona_pared.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zona_pared)
	# Anillo blanco en el suelo: ahi va a quedar la proxima zona.
	zona_anillo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.985
	tm.outer_radius = 1.0
	tm.rings = 72
	tm.ring_segments = 6
	zona_anillo.mesh = tm
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(1, 1, 1, 0.85)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zona_anillo.material_override = amat
	zona_anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zona_anillo)
	_aplicar_zona()

func _zona_elegir_destino() -> void:
	zona_radio_dest = float(ZONA_FASES[zona_fase][2])
	var margen := maxf(zona_radio - zona_radio_dest, 0.0) * 0.7
	var ang := zona_rng.randf() * TAU
	var dist := zona_rng.randf() * margen
	zona_centro_dest = zona_centro + Vector2(cos(ang), sin(ang)) * dist
	var bb: Rect2 = map_info["bounds"]
	zona_centro_dest.x = clamp(zona_centro_dest.x, bb.position.x + 3.0, bb.position.x + bb.size.x - 3.0)
	zona_centro_dest.y = clamp(zona_centro_dest.y, bb.position.y + 3.0, bb.position.y + bb.size.y - 3.0)

func _aplicar_zona() -> void:
	if zona_pared:
		zona_pared.position = Vector3(zona_centro.x, 21.0, zona_centro.y)
		zona_pared.scale = Vector3(zona_radio, 1.0, zona_radio)
	if zona_anillo:
		zona_anillo.visible = zona_estado != "final"
		zona_anillo.position = Vector3(zona_centro_dest.x, 0.25, zona_centro_dest.y)
		zona_anillo.scale = Vector3(zona_radio_dest, 1.0, zona_radio_dest)

func _zona_tick(delta: float) -> void:
	if zona_estado == "final":
		_zona_dano(delta)
		_zona_hud()
		return
	zona_t -= delta
	if zona_estado == "espera" and zona_t <= 0.0:
		zona_estado = "cerrando"
		zona_t = float(ZONA_FASES[zona_fase][1])
		zona_centro_ini = zona_centro
		zona_radio_ini = zona_radio
		msg_label.text = "¡La zona se está cerrando!"
		sfx.play("dano", 0.8, -8.0)
	elif zona_estado == "cerrando":
		var total := float(ZONA_FASES[zona_fase][1])
		var k := clampf(1.0 - zona_t / total, 0.0, 1.0)
		zona_centro = zona_centro_ini.lerp(zona_centro_dest, k)
		zona_radio = lerpf(zona_radio_ini, zona_radio_dest, k)
		if zona_t <= 0.0:
			zona_centro = zona_centro_dest
			zona_radio = zona_radio_dest
			zona_fase += 1
			if zona_fase >= ZONA_FASES.size():
				zona_estado = "final"
				msg_label.text = "¡Zona final! ¡A pelear!"
			else:
				zona_estado = "espera"
				zona_t = float(ZONA_FASES[zona_fase][0])
				_zona_elegir_destino()
				msg_label.text = "La zona se cerró. Próxima en %d s" % int(zona_t)
	_aplicar_zona()
	_zona_dano(delta)
	_zona_hud()

func _zona_dano(delta: float) -> void:
	zona_dano_t += delta
	if zona_dano_t < 1.0:
		return
	zona_dano_t = 0.0
	var dano := float(ZONA_FASES[mini(zona_fase, ZONA_FASES.size() - 1)][3])
	var ppos := Vector2(player.global_position.x, player.global_position.z)
	if ppos.distance_to(zona_centro) > zona_radio and hp > 0.0:
		hp = maxf(0.0, hp - dano)
		msg_label.text = "¡Fuera de la zona! -%d ¡Corre al círculo!" % int(dano)
		sfx.play("dano", 1.0, -6.0)
		_update_hud()
		if hp <= 0.0:
			msg_label.text = "La zona te eliminó… volviendo al lobby"
			hp = 100.0
			await get_tree().create_timer(2.0).timeout
			get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	for b in bots:
		if b["dead"]:
			continue
		var bp: Vector3 = (b["body"] as Node3D).global_position
		if Vector2(bp.x, bp.z).distance_to(zona_centro) > zona_radio:
			_damage_bot(b, dano, "la zona", false)

func _zona_hud() -> void:
	if not zona_label:
		return
	var ppos := Vector2(player.global_position.x, player.global_position.z)
	var fuera := ppos.distance_to(zona_centro) > zona_radio
	if fuera:
		zona_label.text = "¡FUERA DE LA ZONA! ¡CORRE AL CÍRCULO!"
		zona_label.add_theme_color_override("font_color", Color(1, 0.30, 0.25))
	elif zona_estado == "final":
		zona_label.text = "ZONA FINAL"
		zona_label.add_theme_color_override("font_color", Color(1, 0.45, 0.35))
	elif zona_estado == "cerrando":
		zona_label.text = "¡LA ZONA SE ESTÁ CERRANDO! %d s" % int(ceil(zona_t))
		zona_label.add_theme_color_override("font_color", Color(1, 0.75, 0.30))
	else:
		zona_label.text = "ZONA se cierra en %d:%02d" % [int(zona_t) / 60, int(zona_t) % 60]
		zona_label.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))

# ---------------------------------------------------------------- online
## Reconecta a la sala al entrar a la partida (el panel del lobby muere con
## el cambio de escena; el servidor da 60 s de gracia con el mismo token),
## manda la posicion 10 veces/s y pinta a los demas jugadores en vivo.
func _online_iniciar(cfg: ConfigFile) -> void:
	var servidor := str(cfg.get_value("online", "servidor", ""))
	var sala := str(cfg.get_value("online", "sala", ""))
	var token := str(cfg.get_value("online", "token", ""))
	online_id = str(cfg.get_value("online", "player_id", ""))
	var nombres: Variant = JSON.parse_string(str(cfg.get_value("online", "nombres", "{}")))
	if typeof(nombres) == TYPE_DICTIONARY:
		online_nombres = nombres
	for arg in OS.get_cmdline_user_args(): # pruebas locales contra wrangler dev
		if arg.begins_with("--servidor="):
			servidor = arg.trim_prefix("--servidor=")
		elif arg.begins_with("--sala="):
			sala = arg.trim_prefix("--sala=")
		elif arg.begins_with("--token="):
			token = arg.trim_prefix("--token=")
		elif arg.begins_with("--pid="):
			online_id = arg.trim_prefix("--pid=")
	if servidor == "" or sala == "" or token == "":
		return
	if shot_mode != "" and shot_mode not in ["online15", "online16"]:
		return
	var base := servidor.rstrip("/")
	if base.begins_with("https://"):
		base = "wss://" + base.trim_prefix("https://")
	elif base.begins_with("http://"):
		base = "ws://" + base.trim_prefix("http://")
	var err := online_ws.connect_to_url(base + "/api/rooms/" + sala + "/ws?token=" + token)
	online_activo = err == OK
	if online_activo and online_nombres.size() > 0:
		_online_ajustar_bots(online_nombres.size())
	if online_activo:
		print("ONLINE reconectando a sala ", sala)
	else:
		print("ONLINE no se pudo reconectar: ", err)

func _online_enviar(msg: Dictionary) -> void:
	if online_activo and online_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		online_ws.send_text(JSON.stringify(msg))

func _online_tick(delta: float) -> void:
	# Remotos: interpolar hacia la ultima posicion recibida y animar.
	for id in remotos:
		var r: Dictionary = remotos[id]
		var nodo: Node3D = r["node"]
		var destino: Vector3 = r["target"]
		var antes := nodo.position
		nodo.position = nodo.position.lerp(destino, clampf(delta * 10.0, 0.0, 1.0))
		nodo.rotation.y = lerp_angle(nodo.rotation.y, float(r["rot"]), clampf(delta * 10.0, 0.0, 1.0))
		var en_caida := str(r.get("action", "")) == "caida"
		var mov := Vector2(nodo.position.x - antes.x, nodo.position.z - antes.z).length() > 0.004
		PersonajeReal.actualizar(r["parts"], mov and not en_caida,
			str(r.get("action", "")) == "shoot", false, false, 0.85)
		var paracaidas_r: Node3D = r.get("paracaidas")
		if paracaidas_r:
			paracaidas_r.rotation.z = sin(time * 1.6 + float(abs(hash(id)) % 10)) * 0.07
			paracaidas_r.rotation.x = cos(time * 1.3) * 0.05
	if not online_activo:
		return
	online_ws.poll()
	if online_ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	online_send_t += delta
	if online_send_t >= 0.1:
		online_send_t = 0.0
		var accion := "idle"
		if caida_jugador:
			accion = "caida"
		elif emote_t > 0.0:
			accion = "emote"
		elif firing:
			accion = "shoot"
		elif player.velocity.length() > 0.5:
			accion = "run"
		_online_enviar({"type": "player_state", "x": player.position.x,
			"y": player.position.y, "z": player.position.z,
			"rot": player.rotation.y, "weapon": str(_current().get("id", "akm")),
			"action": accion})
	online_ping_t += delta
	if online_ping_t >= 5.0:
		online_ping_t = 0.0
		online_ping_sent = Time.get_ticks_msec()
		_online_enviar({"type": "ping", "t": online_ping_sent})
	while online_ws.get_available_packet_count() > 0:
		var msg: Variant = JSON.parse_string(online_ws.get_packet().get_string_from_utf8())
		if typeof(msg) == TYPE_DICTIONARY:
			_online_mensaje(msg)

func _online_mensaje(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"pong":
			if online_ping_sent > 0:
				online_ping_ms = Time.get_ticks_msec() - online_ping_sent
		"room_state", "player_joined":
			var lista: Array = msg.get("players", [])
			if str(msg.get("type", "")) == "player_joined":
				lista = [msg.get("player", {})]
			for j in lista:
				if typeof(j) == TYPE_DICTIONARY:
					online_nombres[str(j.get("id", ""))] = str(j.get("name", "Jugador"))
			if str(msg.get("type", "")) == "room_state" and lista.size() > 0:
				_online_ajustar_bots(lista.size())
		"player_state":
			var id := str(msg.get("playerId", ""))
			if id == "" or id == online_id:
				return
			var pos := Vector3(float(msg.get("x", 0)), float(msg.get("y", 0.1)), float(msg.get("z", 0)))
			if not remotos.has(id):
				_crear_remoto(id, pos)
			var r: Dictionary = remotos[id]
			r["target"] = pos
			r["rot"] = float(msg.get("rot", 0))
			r["action"] = str(msg.get("action", ""))
			r["hp"] = int(msg.get("hp", 100))
			if r["action"] == "caida" and r.get("paracaidas") == null:
				var nodo_p := _paracaidas(r["acento"])
				(r["node"] as Node3D).add_child(nodo_p)
				r["paracaidas"] = nodo_p
			elif r["action"] != "caida" and r.get("paracaidas") != null:
				(r["paracaidas"] as Node).queue_free()
				r["paracaidas"] = null
				_aterrizar((r["node"] as Node3D).global_position, false)
			(r["label"] as Label3D).text = str(online_nombres.get(id, "Jugador")) + "  ♥" + str(r["hp"])
			(r["node"] as Node3D).visible = int(r["hp"]) > 0
		"player_left", "player_disconnected":
			var id2 := str(msg.get("playerId", ""))
			if remotos.has(id2):
				(remotos[id2]["node"] as Node).queue_free()
				remotos.erase(id2)
		"hit":
			var objetivo := str(msg.get("targetId", ""))
			var nombre_obj := str(online_nombres.get(objetivo, "Jugador"))
			if objetivo == online_id:
				hp = float(msg.get("hp", hp))
				sfx.play("dano", 1.0, -4.0)
				msg_label.text = ("¡Derribado por " + str(online_nombres.get(str(msg.get("shooterId", "")), "un rival")) + "!") if bool(msg.get("dead", false)) else ("¡Te dieron! Vida " + str(int(hp)))
				_update_hud()
			elif remotos.has(objetivo):
				var r2: Dictionary = remotos[objetivo]
				r2["hp"] = int(msg.get("hp", 0))
				(r2["label"] as Label3D).text = nombre_obj + "  ♥" + str(r2["hp"])
				if bool(msg.get("dead", false)) and not bool(r2.get("dead", false)):
					r2["dead"] = true
					(r2["node"] as Node3D).visible = false
					alive = maxi(1, alive - 1)
					if str(msg.get("shooterId", "")) == online_id:
						kills += 1
						sfx.play("baja")
						msg_label.text = "Eliminaste a " + nombre_obj
				elif str(msg.get("shooterId", "")) == online_id:
					_hitmarker(false)
					_vfx_numero((r2["node"] as Node3D).global_position, float(msg.get("damage", 0)), false)
					sfx.play("impacto", 1.0, -6.0)
					msg_label.text = "Impacto a " + nombre_obj + " (-%d) · vida %d" % [int(msg.get("damage", 0)), int(r2["hp"])]
				_update_hud()

func _crear_remoto(id: String, pos: Vector3) -> void:
	var nodo := Node3D.new()
	nodo.position = pos
	add_child(nodo)
	var skin_r: Dictionary = SKINS[abs(hash(id)) % SKINS.size()]
	var rp: Dictionary = PersonajeReal.build(skin_r)
	nodo.add_child(rp["root"])
	_equip_parts(rp, Weapons.make_state("akm"))
	var etiqueta := Label3D.new()
	etiqueta.text = str(online_nombres.get(id, "Jugador"))
	etiqueta.font_size = 64
	etiqueta.pixel_size = 0.0035
	etiqueta.modulate = Color(0.6, 0.95, 1)
	etiqueta.outline_size = 10
	etiqueta.outline_modulate = Color(0, 0, 0, 0.8)
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.position.y = 2.92
	nodo.add_child(etiqueta)
	remotos[id] = {"node": nodo, "parts": rp, "label": etiqueta,
		"target": pos, "rot": 0.0, "action": "", "hp": 100,
		"acento": skin_r["accent"], "paracaidas": null}
	print("ONLINE remoto visible: ", etiqueta.text)

func _online_disparar(target_id: String, weapon_id: String) -> void:
	# El cliente solo avisa el impacto; el servidor calcula el dano.
	_online_enviar({"type": "shoot", "targetId": target_id, "weapon": weapon_id})

func _online_ajustar_bots(total_jugadores: int) -> void:
	# En partida online los bots solo rellenan huecos hasta 10 en total.
	var bots_necesarios := clampi(10 - total_jugadores, 0, bots.size())
	var retirados := 0
	for i in range(bots.size()):
		var b: Dictionary = bots[i]
		if i >= bots_necesarios and not bool(b.get("retirado", false)):
			b["retirado"] = true
			b["dead"] = true
			(b["body"] as Node3D).position = Vector3(0, -20, -80)
			(b["body"] as Node3D).visible = false
			retirados += 1
	if retirados > 0:
		alive = maxi(total_jugadores + bots_necesarios, 1)
		print("ONLINE bots de relleno: ", bots_necesarios, " con ", total_jugadores, " jugadores")
		_update_hud()
