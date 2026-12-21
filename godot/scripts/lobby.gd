extends Control
## Lobby CUBAN ROYALE con el arte de referencia aprobado.

var coronas := 150
var monedas := 1250
var coronas_btn: Button
var monedas_btn: Button
var ruletas_panel: PanelContainer
var ajustes_panel: PanelContainer
var salas_panel: PanelContainer
var sfx: Node
var musica_btn: Button
var musica_on := true

func _load_balance() -> void:
	var c := ConfigFile.new()
	c.load("user://cuban_royale.cfg")
	coronas = int(c.get_value("saldo", "coronas", 150))
	monedas = int(c.get_value("saldo", "monedas", 1250))
	musica_on = bool(c.get_value("audio", "musica", true))
	if coronas_btn:
		coronas_btn.text = "CORONAS %d  +" % coronas
		monedas_btn.text = "MONEDAS %d  +" % monedas
var modo := "ESCUADRA"
var mapa := "MALECÓN"
var panel: PanelContainer
var panel_img: TextureRect
var modo_label: Label
var mapa_label: Label
var shot_mode := ""

func style_btn(bg: Color, radius: int = 14, border: Color = Color(1, 0.8, 0.2, 0.9)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_color = border
	s.set_border_width_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func make_btn(text: String, bg: Color, font: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.7))
	b.add_theme_stylebox_override("normal", style_btn(bg))
	b.add_theme_stylebox_override("hover", style_btn(bg.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", style_btn(bg.darkened(0.15)))
	return b

func make_label(text: String, font: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_mode = arg.trim_prefix("--shot=")
	_load_balance()
	sfx = preload("res://scripts/sonidos.gd").new()
	add_child(sfx)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Fondo: arte aprobado del lobby
	var bg := TextureRect.new()
	bg.texture = load("res://assets/lobby.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Velo inferior para legibilidad
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.08, 0.16, 0.35)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	# Barra superior
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 12
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	var perfil := make_btn("REPARTERO  Nv. 12", Color(0.05, 0.12, 0.25, 0.88), 20)
	top.add_child(perfil)
	musica_btn = make_btn("♪ MÚSICA: SÍ" if musica_on else "♪ MÚSICA: NO", Color(0.30, 0.10, 0.35, 0.92), 20)
	musica_btn.pressed.connect(_alternar_musica)
	top.add_child(musica_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	coronas_btn = make_btn("CORONAS %d  +" % coronas, Color(0.35, 0.22, 0.02, 0.92), 22)
	top.add_child(coronas_btn)
	monedas_btn = make_btn("MONEDAS %d  +" % monedas, Color(0.05, 0.25, 0.30, 0.92), 22)
	top.add_child(monedas_btn)

	# Titulo
	var titulo := make_label("CUBAN ROYALE", 54, Color(1, 0.85, 0.25))
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-260, 64)
	titulo.size = Vector2(520, 70)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	var sub := make_label("BATTLE ROYALE · CUBA", 20, Color(0.6, 0.95, 1))
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-260, 128)
	sub.size = Vector2(520, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	# Menu izquierdo
	var menu := VBoxContainer.new()
	menu.position = Vector2(18, 170)
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)
	var items := [["TIENDA", "tienda"], ["RULETAS", "ruletas"], ["PASE REPARTO", "escuadra"],
		["MISIONES", "escuadra"], ["SALAS", "salas"], ["AJUSTES Y DESCARGAS", "ajustes"]]
	for it in items:
		var b := make_btn(it[0], Color(0.04, 0.16, 0.28, 0.88), 21)
		b.custom_minimum_size = Vector2(225, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var img_name: String = it[1]
		b.pressed.connect(func() -> void:
			if img_name == "ruletas":
				ruletas_panel.visible = true
			elif img_name == "ajustes":
				ajustes_panel.visible = true
			elif img_name == "salas":
				salas_panel.abrir({"SOLO":"solo","DÚO":"duo","ESCUADRA":"squad"}[modo],
					{"MALECÓN":"malecon","SIERRA MAESTRA":"sierra","VIÑALES":"vinales","VARADERO":"varadero","JURAGUÁ":"juragua"}[mapa])
			else:
				show_panel(img_name))
		menu.add_child(b)

	# Mapas derecha
	var mapas := VBoxContainer.new()
	mapas.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mapas.position = Vector2(-268, 170)
	mapas.add_theme_constant_override("separation", 10)
	add_child(mapas)
	mapas.add_child(make_label("MAPAS", 20, Color(1, 0.85, 0.25)))
	var pack_mb := {"MALECÓN":0, "SIERRA MAESTRA":18, "VIÑALES":14, "VARADERO":16, "JURAGUÁ":15}
	for m in ["MALECÓN", "SIERRA MAESTRA", "VIÑALES", "VARADERO", "JURAGUÁ"]:
		var suffix: String = "" if pack_mb[m] == 0 else "  · ~%d MB" % pack_mb[m]
		var b := make_btn("▶ " + m + suffix, Color(0.0, 0.45, 0.50, 0.92), 17)
		b.custom_minimum_size = Vector2(250, 46)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			mapa = m
			mapa_label.text = "Mapa: " + mapa + suffix
			var c := ConfigFile.new()
			c.load("user://cuban_royale.cfg")
			c.set_value("partida", "mapa", {"MALECÓN":"malecon", "SIERRA MAESTRA":"sierra", "VIÑALES":"vinales", "VARADERO":"varadero", "JURAGUÁ":"juragua"}[m])
			c.save("user://cuban_royale.cfg"))
		mapas.add_child(b)

	# Panel emergente (tienda / escuadra)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330, -250)
	panel.size = Vector2(660, 500)
	panel.add_theme_stylebox_override("panel", style_btn(Color(0.03, 0.10, 0.20, 0.96), 20))
	panel.visible = false
	add_child(panel)
	var pv := VBoxContainer.new()
	panel.add_child(pv)
	panel_img = TextureRect.new()
	panel_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	panel_img.custom_minimum_size = Vector2(620, 400)
	pv.add_child(panel_img)
	var cerrar := make_btn("CERRAR", Color(0.75, 0.15, 0.25, 0.95), 20)
	cerrar.pressed.connect(func() -> void: panel.visible = false)
	pv.add_child(cerrar)

	# Zona inferior: modos + jugar
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-330, -168)
	bottom.size = Vector2(660, 156)
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	var modos := HBoxContainer.new()
	modos.alignment = BoxContainer.ALIGNMENT_CENTER
	modos.add_theme_constant_override("separation", 10)
	bottom.add_child(modos)
	for m in ["SOLO", "DÚO", "ESCUADRA"]:
		var b := make_btn(m, Color(0.05, 0.20, 0.35, 0.92), 22)
		b.custom_minimum_size = Vector2(170, 52)
		b.pressed.connect(func() -> void:
			modo = m
			modo_label.text = "Modo: " + modo)
		modos.add_child(b)
	var jugar := make_btn("▶  JUGAR", Color(0.98, 0.62, 0.05, 0.98), 40)
	jugar.custom_minimum_size = Vector2(420, 78)
	jugar.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/game.tscn"))
	var jugar_box := HBoxContainer.new()
	jugar_box.alignment = BoxContainer.ALIGNMENT_CENTER
	jugar_box.add_child(jugar)
	bottom.add_child(jugar_box)
	modo_label = make_label("Modo: ESCUADRA", 18, Color(0.85, 0.95, 1))
	modo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(modo_label)
	mapa_label = make_label("Mapa: MALECÓN", 18, Color(0.85, 0.95, 1))
	mapa_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(mapa_label)

	# Centro de ruletas y ajustes (paneles funcionales)
	ruletas_panel = preload("res://scripts/ruletas.gd").new()
	ruletas_panel.set_anchors_preset(Control.PRESET_CENTER)
	ruletas_panel.position = Vector2(-360, -348)
	ruletas_panel.size = Vector2(720, 696)
	ruletas_panel.visible = false
	ruletas_panel.balance_changed.connect(_load_balance)
	add_child(ruletas_panel)
	ajustes_panel = preload("res://scripts/ajustes.gd").new()
	ajustes_panel.set_anchors_preset(Control.PRESET_CENTER)
	ajustes_panel.position = Vector2(-410, -330)
	ajustes_panel.size = Vector2(820, 660)
	ajustes_panel.visible = false
	add_child(ajustes_panel)
	salas_panel = preload("res://scripts/salas.gd").new()
	salas_panel.set_anchors_preset(Control.PRESET_CENTER)
	salas_panel.position = Vector2(-330, -330)
	salas_panel.size = Vector2(660, 660)
	salas_panel.visible = false
	add_child(salas_panel)

	if musica_on and shot_mode in ["", "lobby", "lobby4", "lobby17", "salas14", "ajustes", "ruletas"]:
		sfx.iniciar_musica()
	if shot_mode == "lobby17":
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var imgm := get_viewport().get_texture().get_image()
		imgm.save_png("res://capturas/lobby-v17.png")
		var ms: AudioStreamWAV = sfx.generar_musica()
		var pico := 0
		for i in range(0, ms.data.size(), 2):
			pico = maxi(pico, absi(ms.data.decode_s16(i)))
		print("CAPTURA lobby-v17 guardada ", imgm.get_size(), " musica_sonando=", sfx.musica_sonando(), " pico=", pico / 32767.0,
			" dur_s=", ms.data.size() / 2.0 / ms.mix_rate, " loop=", ms.loop_mode, " loop_end=", ms.loop_end)
		get_tree().quit()
	elif shot_mode == "salas14":
		salas_panel.abrir("squad", "malecon")
		if salas_panel.servidor != "":
			salas_panel.crear_sala()
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		var imgs := get_viewport().get_texture().get_image()
		imgs.save_png("res://capturas/salas-v14.png")
		print("CAPTURA salas-v14 guardada ", imgs.get_size(), " codigo=", salas_panel.codigo)
		get_tree().quit()
	elif shot_mode == "ajustes":
		ajustes_panel.visible = true
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var imga := get_viewport().get_texture().get_image()
		imga.save_png("res://capturas/ajustes-v3.png")
		print("CAPTURA ajustes-v3 guardada ", imga.get_size())
		get_tree().quit()
	elif shot_mode == "presets19":
		# Prueba de presets: valores efectivos por calidad y personalizado.
		var S = preload("res://scripts/settings.gd")
		for q in ["Suave", "Estándar", "Alta"]:
			var base: Dictionary = S.DEFAULTS.duplicate(true)
			base["auto_graphics"] = false
			base["graphics_quality"] = q
			var ef: Dictionary = S.effective_graphics(base)
			print("PRESET ", q, " escala=", ef["resolution_scale"], " aa=", ef["antialias"],
				" sombras=", ef["shadows"], " dist_sombra=", ef["shadow_distance"],
				" vision=", ef["view_distance"], " texturas=", ef["texture_quality"])
		var cust: Dictionary = S.DEFAULTS.duplicate(true)
		cust["auto_graphics"] = false
		cust["graphics_quality"] = "Alta"
		cust["graphics_custom"] = true
		cust["resolution_scale"] = 0.65
		cust["shadows"] = false
		var efc: Dictionary = S.effective_graphics(cust)
		print("PRESET personalizado escala=", efc["resolution_scale"], " sombras=", efc["shadows"],
			" dist_sombra=", efc["shadow_distance"], " vision=", efc["view_distance"])
		ajustes_panel.mostrar_graficos()
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var imgp := get_viewport().get_texture().get_image()
		imgp.save_png("res://capturas/presets-v19.png")
		print("CAPTURA presets-v19 guardada ", imgp.get_size())
		get_tree().quit()
	elif shot_mode == "ruletas":
		ruletas_panel.visible = true
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png("res://capturas/ruletas.png")
		print("CAPTURA ruletas guardada ", img2.get_size())
		get_tree().quit()
	elif shot_mode in ["lobby", "lobby4"]:
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://capturas/lobby-v4.png" if shot_mode == "lobby4" else "res://capturas/lobby.png")
		print("CAPTURA lobby guardada ", img.get_size())
		get_tree().quit()
	elif shot_mode in ["game", "game4", "play", "front3", "back3", "squad3", "escuadra5", "escuadra6", "espalda11", "emotes12", "online15", "online16", "arsenal3", "arsenal10", "balcones", "letreros", "toldos", "vitrinas", "morro", "color", "cielo", "zona20", "calle21", "combate22", "playa23", "sierra24", "vinales25", "juragua26", "paracaidas27", "paracaidas28", "avion29", "caja30", "ff31", "ff32", "ff33", "ff34", "ff35", "ff36", "ff37", "ff38", "ff39", "varadero", "sierra", "vinales", "juragua"] or shot_mode.begins_with("map-"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/game.tscn")

func show_panel(img_name: String) -> void:
	panel_img.texture = load("res://assets/" + img_name + ".jpg")
	panel.visible = true

func _alternar_musica() -> void:
	musica_on = not musica_on
	musica_btn.text = "♪ MÚSICA: SÍ" if musica_on else "♪ MÚSICA: NO"
	if musica_on:
		sfx.iniciar_musica()
	else:
		sfx.detener_musica()
	sfx.play("click")
	var c := ConfigFile.new()
	c.load("user://cuban_royale.cfg")
	c.set_value("audio", "musica", musica_on)
	c.save("user://cuban_royale.cfg")
