extends PanelContainer
## Salas online con codigo: cliente del servidor Cloudflare preparado
## (cloudflare-server/src/index.js). Sin servidor desplegado todavia: la URL
## sale de --servidor=... (pruebas) o de user://cuban_royale.cfg
## [online] servidor; si esta vacia el panel lo dice y no inventa conexion.

var servidor := ""
var modo_actual := "squad"
var mapa_actual := "malecon"
var codigo := ""
var token := ""
var player_id := ""
var soy_host := false
var jugadores: Array = []
var listo := false

var estado: Label
var lista: Label
var codigo_label: Label
var codigo_input: LineEdit
var nombre_input: LineEdit
var btn_crear: Button
var btn_unirse: Button
var btn_listo: Button
var btn_empezar: Button
var http: HTTPRequest
var ws := WebSocketPeer.new()
var ws_abierto := false
var ping_t := 0.0

func _style(bg: Color, radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 0.8, 0.2, 0.9)
	s.set_border_width_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(text: String, bg: Color, font: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(bg))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.15)))
	b.add_theme_stylebox_override("disabled", _style(Color(0.15, 0.18, 0.22, 0.9)))
	return b

func _label(text: String, font: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--servidor="):
			servidor = arg.trim_prefix("--servidor=").rstrip("/")
	if servidor == "":
		var c := ConfigFile.new()
		c.load("user://cuban_royale.cfg")
		servidor = str(c.get_value("online", "servidor", "")).rstrip("/")
	add_theme_stylebox_override("panel", _style(Color(0.03, 0.10, 0.20, 0.97), 20))
	http = HTTPRequest.new()
	http.timeout = 15.0
	http.request_completed.connect(_on_http)
	add_child(http)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var titulo := _label("SALAS ONLINE", 36, Color(1, 0.85, 0.25))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)
	v.add_child(_label("Crea una sala y pasa el código a tu escuadra, o entra con el código de un amigo.", 18, Color(0.85, 0.95, 1)))

	nombre_input = LineEdit.new()
	nombre_input.text = "REPARTERO"
	nombre_input.max_length = 20
	nombre_input.placeholder_text = "Tu nombre"
	nombre_input.add_theme_font_size_override("font_size", 22)
	v.add_child(nombre_input)

	btn_crear = _btn("CREAR SALA", Color(0.0, 0.45, 0.50, 0.95), 26)
	btn_crear.custom_minimum_size = Vector2(0, 60)
	btn_crear.pressed.connect(crear_sala)
	v.add_child(btn_crear)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	codigo_input = LineEdit.new()
	codigo_input.placeholder_text = "CÓDIGO (6 letras)"
	codigo_input.max_length = 6
	codigo_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codigo_input.add_theme_font_size_override("font_size", 24)
	fila.add_child(codigo_input)
	btn_unirse = _btn("UNIRSE", Color(0.05, 0.20, 0.35, 0.95), 24)
	btn_unirse.pressed.connect(unirse_sala)
	fila.add_child(btn_unirse)

	codigo_label = _label("", 30, Color(0.6, 0.95, 1))
	codigo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(codigo_label)
	lista = _label("", 20)
	v.add_child(lista)
	estado = _label("", 18, Color(1, 0.9, 0.6))
	v.add_child(estado)

	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 10)
	v.add_child(fila2)
	btn_listo = _btn("LISTO", Color(0.10, 0.45, 0.20, 0.95), 24)
	btn_listo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_listo.disabled = true
	btn_listo.pressed.connect(_toggle_listo)
	fila2.add_child(btn_listo)
	btn_empezar = _btn("EMPEZAR PARTIDA", Color(0.98, 0.62, 0.05, 0.98), 24)
	btn_empezar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_empezar.disabled = true
	btn_empezar.pressed.connect(func() -> void: _enviar({"type": "start_match"}))
	fila2.add_child(btn_empezar)

	var cerrar := _btn("CERRAR", Color(0.75, 0.15, 0.25, 0.95), 20)
	cerrar.pressed.connect(func() -> void: visible = false)
	v.add_child(cerrar)
	_refrescar_estado_servidor()

func abrir(modo: String, mapa: String) -> void:
	modo_actual = modo
	mapa_actual = mapa
	visible = true
	_refrescar_estado_servidor()

func _refrescar_estado_servidor() -> void:
	if servidor == "":
		estado.text = "Servidor online aún no desplegado. Cuando se despliegue en Cloudflare gratis, aquí crearás salas con código."
	else:
		estado.text = "Servidor: " + servidor

func _nombre() -> String:
	var n := nombre_input.text.strip_edges()
	return n if n != "" else "REPARTERO"

func crear_sala() -> void:
	if servidor == "":
		_refrescar_estado_servidor()
		return
	estado.text = "Creando sala..."
	btn_crear.disabled = true
	var body := JSON.stringify({"name": _nombre(), "mode": modo_actual, "map": mapa_actual})
	var err := http.request(servidor + "/api/rooms", ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		estado.text = "No se pudo conectar con el servidor."
		btn_crear.disabled = false

func unirse_sala() -> void:
	if servidor == "":
		_refrescar_estado_servidor()
		return
	var code := codigo_input.text.strip_edges().to_upper()
	if code.length() != 6:
		estado.text = "El código tiene 6 letras/números."
		return
	estado.text = "Entrando a la sala " + code + "..."
	btn_unirse.disabled = true
	var body := JSON.stringify({"name": _nombre()})
	var err := http.request(servidor + "/api/rooms/" + code + "/join",
		["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		estado.text = "No se pudo conectar con el servidor."
		btn_unirse.disabled = false

func _on_http(result: int, code_http: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	btn_crear.disabled = false
	btn_unirse.disabled = false
	if result != HTTPRequest.RESULT_SUCCESS:
		estado.text = "Sin conexión con el servidor (revisa tus datos)."
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		estado.text = "Respuesta rara del servidor."
		return
	if code_http >= 400:
		estado.text = str(data.get("message", "Error del servidor."))
		return
	codigo = str(data.get("code", ""))
	token = str(data.get("token", ""))
	player_id = str(data.get("playerId", ""))
	soy_host = bool(data.get("host", false))
	jugadores = data.get("players", [])
	_conectar_ws(str(data.get("wsPath", "/api/rooms/" + codigo + "/ws")))
	_pintar_sala()
	estado.text = "Sala creada. Pasa el código a tu escuadra." if soy_host else "Dentro de la sala. Espera al anfitrión."

func _conectar_ws(ws_path: String) -> void:
	var base := servidor
	if base.begins_with("https://"):
		base = "wss://" + base.trim_prefix("https://")
	elif base.begins_with("http://"):
		base = "ws://" + base.trim_prefix("http://")
	ws = WebSocketPeer.new()
	var err := ws.connect_to_url(base + ws_path + "?token=" + token)
	ws_abierto = err == OK
	if not ws_abierto:
		estado.text = "No se pudo abrir la conexión de la sala."

func _enviar(msg: Dictionary) -> void:
	if ws_abierto and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))

func _toggle_listo() -> void:
	listo = not listo
	btn_listo.text = "LISTO ✓" if listo else "LISTO"
	_enviar({"type": "set_ready", "ready": listo})

func _pintar_sala() -> void:
	codigo_label.text = "CÓDIGO: " + codigo if codigo != "" else ""
	var lineas: Array[String] = []
	for p in jugadores:
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var marca := "★ " if bool(p.get("host", false)) else "· "
		var yo := " (tú)" if str(p.get("id", "")) == player_id else ""
		var ok := "  ✓ listo" if bool(p.get("ready", false)) else ""
		lineas.append(marca + str(p.get("name", "?")) + yo + ok)
	lista.text = "\n".join(lineas)
	btn_listo.disabled = codigo == ""
	btn_empezar.disabled = not soy_host

func _process(delta: float) -> void:
	if not ws_abierto:
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		ping_t += delta
		if ping_t > 20.0:
			ping_t = 0.0
			_enviar({"type": "ping", "t": Time.get_ticks_msec()})
		while ws.get_available_packet_count() > 0:
			var texto := ws.get_packet().get_string_from_utf8()
			var msg: Variant = JSON.parse_string(texto)
			if typeof(msg) == TYPE_DICTIONARY:
				_on_mensaje(msg)
	elif st == WebSocketPeer.STATE_CLOSED:
		ws_abierto = false
		if codigo != "" and visible:
			estado.text = "Conexión de la sala cerrada."

func _on_mensaje(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"room_state":
			jugadores = msg.get("players", jugadores)
			soy_host = str(msg.get("hostId", "")) == player_id
			_pintar_sala()
		"player_joined":
			var p: Variant = msg.get("player", {})
			if typeof(p) == TYPE_DICTIONARY:
				var existe := false
				for j in jugadores:
					if typeof(j) == TYPE_DICTIONARY and str(j.get("id", "")) == str(p.get("id", "")):
						existe = true
				if not existe:
					jugadores.append(p)
				estado.text = str(p.get("name", "Alguien")) + " entró a la sala."
				_pintar_sala()
		"player_ready":
			for j in jugadores:
				if typeof(j) == TYPE_DICTIONARY and str(j.get("id", "")) == str(msg.get("playerId", "")):
					j["ready"] = bool(msg.get("ready", false))
			_pintar_sala()
		"player_left":
			jugadores = jugadores.filter(func(j: Variant) -> bool:
				return typeof(j) != TYPE_DICTIONARY or str(j.get("id", "")) != str(msg.get("playerId", "")))
			soy_host = str(msg.get("hostId", "")) == player_id
			_pintar_sala()
		"match_started":
			estado.text = "¡La partida empezó!"
			var c := ConfigFile.new()
			c.load("user://cuban_royale.cfg")
			c.set_value("partida", "mapa", str(msg.get("map", mapa_actual)))
			c.set_value("online", "sala", codigo)
			c.set_value("online", "semilla", int(msg.get("seed", 0)))
			# La escena de partida reconecta con el mismo token (gracia de
			# 60 s del servidor) para ver a los demas jugadores en vivo.
			c.set_value("online", "servidor", servidor)
			c.set_value("online", "token", token)
			c.set_value("online", "player_id", player_id)
			var nombres := {}
			for j in msg.get("players", jugadores):
				if typeof(j) == TYPE_DICTIONARY:
					nombres[str(j.get("id", ""))] = str(j.get("name", "Jugador"))
			c.set_value("online", "nombres", JSON.stringify(nombres))
			c.save("user://cuban_royale.cfg")
			get_tree().change_scene_to_file("res://scenes/game.tscn")
		"error":
			estado.text = str(msg.get("message", "Error de la sala."))
