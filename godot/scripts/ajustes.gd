extends PanelContainer
## Ajustes completos CUBAN ROYALE: sensibilidad, HUD, graficos y paquetes.
## Todo se guarda en user://cuban_royale.cfg y se aplica en partida.

const Settings := preload("res://scripts/settings.gd")
const PACKS := [
	{"id": "base", "name": "APK base (lobby + Malecón esencial)", "mb": 0},
	{"id": "mapa-sierra", "name": "Mapa Sierra Maestra", "mb": 18},
	{"id": "mapa-vinales", "name": "Mapa Viñales", "mb": 14},
	{"id": "mapa-varadero", "name": "Mapa Varadero", "mb": 16},
	{"id": "mapa-juragua", "name": "Mapa Juraguá Zona Nuclear", "mb": 15},
	{"id": "skins", "name": "Paquete de skins y emotes", "mb": 25},
	{"id": "eventos", "name": "Temas y eventos de temporada", "mb": 10},
	{"id": "sonidos", "name": "Sonidos y música", "mb": 8},
]

var values: Dictionary
var hud_layout: Dictionary
var hud_profile := 1
var hud_selected := "fire"
var status_l: Label
var tabs: TabContainer
var graphic_controls := {}
var confirm_dlg: ConfirmationDialog
var pending_pack: Dictionary = {}

func _ready() -> void:
	values = Settings.load_all()
	hud_profile = int(values["hud_profile"])
	hud_layout = Settings.load_hud(hud_profile)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.09, 0.20, 0.98)
	sb.set_corner_radius_all(20)
	sb.border_color = Color(1, 0.8, 0.2)
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	var title := _label("AJUSTES", 34, Color(1, 0.85, 0.25))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(790, 540)
	root.add_child(tabs)
	tabs.add_child(_tab_sensibilidad())
	tabs.add_child(_tab_hud())
	tabs.add_child(_tab_graficos())
	tabs.add_child(_tab_descargas())
	status_l = _label("Guardado automático en el teléfono.", 17, Color(0.7, 0.95, 1))
	root.add_child(status_l)
	var close_b := _button("CERRAR", 22)
	close_b.pressed.connect(func() -> void: visible = false)
	root.add_child(close_b)
	confirm_dlg = ConfirmationDialog.new()
	confirm_dlg.ok_button_text = "Sí, descargar"
	confirm_dlg.cancel_button_text = "Ahora no"
	confirm_dlg.confirmed.connect(_do_download)
	add_child(confirm_dlg)

func _label(text: String, font: int = 19, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, font: int = 19) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 46)
	b.add_theme_font_size_override("font_size", font)
	return b

func _scroll_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 9)
	scroll.add_child(v)
	return v

func _save() -> void:
	values["hud_profile"] = hud_profile
	Settings.save_all(values)
	Settings.save_hud(hud_profile, hud_layout)
	Settings.apply(values, get_viewport())
	if status_l:
		status_l.text = "Ajustes guardados y aplicados."

func mostrar_graficos() -> void:
	visible = true
	if tabs:
		tabs.current_tab = 2

func _refresh_graphics_ui() -> void:
	for key in graphic_controls:
		var info: Dictionary = graphic_controls[key]
		match str(info["type"]):
			"options":
				var choices: Array = info["choices"]
				for i in range(choices.size()):
					if str(values[key]) == str(choices[i]):
						(info["control"] as OptionButton).selected = i
			"toggle":
				(info["control"] as CheckBox).set_pressed_no_signal(bool(values[key]))
			"slider":
				(info["control"] as HSlider).set_value_no_signal(float(values[key]))
				(info["refresh"] as Callable).call()

func _slider(parent: VBoxContainer, text: String, key: String, min_v: float, max_v: float, step: float, suffix: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := _label(text, 19)
	l.custom_minimum_size = Vector2(330, 34)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = float(values[key])
	s.custom_minimum_size = Vector2(210, 34)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)
	var val := _label("", 18, Color(1, 0.88, 0.4))
	val.custom_minimum_size = Vector2(90, 34)
	row.add_child(val)
	var refresh := func() -> void:
		val.text = ("%.2f" % s.value if step < 1.0 else "%d" % int(s.value)) + suffix
	refresh.call()
	if key in Settings.GRAPHIC_KEYS:
		graphic_controls[key] = {"type": "slider", "control": s, "refresh": refresh}
	s.value_changed.connect(func(v: float) -> void:
		values[key] = v
		if key in Settings.GRAPHIC_KEYS:
			values["graphics_custom"] = true
		refresh.call()
		_save())

func _toggle(parent: VBoxContainer, text: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(values[key])
	c.add_theme_font_size_override("font_size", 20)
	if key in Settings.GRAPHIC_KEYS:
		graphic_controls[key] = {"type": "toggle", "control": c}
	c.toggled.connect(func(on: bool) -> void:
		values[key] = on
		if key in Settings.GRAPHIC_KEYS:
			values["graphics_custom"] = true
		_save())
	parent.add_child(c)

func _options(parent: VBoxContainer, text: String, key: String, choices: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := _label(text, 19)
	l.custom_minimum_size = Vector2(330, 40)
	row.add_child(l)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(250, 42)
	ob.add_theme_font_size_override("font_size", 19)
	for i in range(choices.size()):
		ob.add_item(str(choices[i]), i)
		if str(values[key]) == str(choices[i]):
			ob.selected = i
	if key in Settings.GRAPHIC_KEYS or key == "graphics_quality":
		graphic_controls[key] = {"type": "options", "control": ob, "choices": choices}
	ob.item_selected.connect(func(i: int) -> void:
		var chosen = choices[i]
		if key == "graphics_quality":
			values = Settings.apply_preset(values, str(chosen))
			_refresh_graphics_ui()
			_save()
			status_l.text = "Preset %s aplicado: resolución %d%%, antialias %s, sombras %s, visión %d m." % [
				str(chosen), int(float(values["resolution_scale"]) * 100.0),
				str(values["antialias"]), "sí" if bool(values["shadows"]) else "no",
				int(float(values["view_distance"]))]
			return
		values[key] = int(chosen) if chosen is int else str(chosen)
		if key in Settings.GRAPHIC_KEYS:
			values["graphics_custom"] = true
		_save())
	row.add_child(ob)

func _tab_sensibilidad() -> Control:
	var v := _scroll_tab("Sensibilidad")
	v.add_child(_label("Sensibilidad de controles", 24, Color(1, 0.85, 0.25)))
	_slider(v, "General", "sens_general", 0.2, 3.0, 0.05)
	_slider(v, "Cámara (mirar)", "sens_camera", 0.2, 3.0, 0.05)
	_slider(v, "Al apuntar con mira", "sens_ads", 0.1, 2.5, 0.05)
	_slider(v, "Mira 2x", "sens_scope2", 0.1, 2.5, 0.05)
	_slider(v, "Mira 4x", "sens_scope4", 0.1, 2.5, 0.05)
	_slider(v, "Mira 8x (francotirador)", "sens_scope8", 0.1, 2.5, 0.05)
	_slider(v, "Tamaño botón de disparo", "fire_size", 0.6, 1.8, 0.05)
	_toggle(v, "Giroscopio (mover el teléfono para apuntar)", "gyro")
	_slider(v, "Sensibilidad del giroscopio", "gyro_sens", 0.2, 3.0, 0.05)
	v.add_child(_label("En partida: botón MIRA para apuntar; con mira/accesorio cambia la sensibilidad según el tipo.", 17, Color(0.75, 0.9, 1)))
	return v.get_parent()

func _tab_hud() -> Control:
	var v := _scroll_tab("HUD")
	v.add_child(_label("HUD personalizable", 24, Color(1, 0.85, 0.25)))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	v.add_child(prow)
	prow.add_child(_label("Perfil:", 19))
	for i in range(1, 4):
		var b := _button("Perfil %d" % i)
		b.pressed.connect(func() -> void:
			hud_profile = i
			hud_layout = Settings.load_hud(i)
			_save()
			status_l.text = "Perfil HUD %d cargado." % i)
		prow.add_child(b)
	var reset := _button("Restablecer")
	reset.pressed.connect(func() -> void:
		Settings.reset_hud(hud_profile)
		hud_layout = Settings.load_hud(hud_profile)
		_save()
		status_l.text = "HUD restablecido en el perfil %d." % hud_profile)
	prow.add_child(reset)
	v.add_child(_label("Elige un botón y muévelo; tamaño y opacidad se aplican en partida:", 18))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	v.add_child(brow)
	for key in Settings.HUD_NAMES:
		var b := _button(Settings.HUD_NAMES[key], 16)
		b.custom_minimum_size = Vector2(104, 44)
		b.pressed.connect(func() -> void:
			hud_selected = key
			status_l.text = "Editando: " + Settings.HUD_NAMES[key])
		brow.add_child(b)
	var moves := HBoxContainer.new()
	moves.alignment = BoxContainer.ALIGNMENT_CENTER
	moves.add_theme_constant_override("separation", 8)
	v.add_child(moves)
	for spec in [["◀", -18, 0], ["▲", 0, -18], ["▼", 0, 18], ["▶", 18, 0]]:
		var b := _button(spec[0], 24)
		b.custom_minimum_size = Vector2(76, 52)
		var dx: float = spec[1]
		var dy: float = spec[2]
		b.pressed.connect(func() -> void:
			hud_layout[hud_selected]["x"] = clampf(float(hud_layout[hud_selected]["x"]) + dx, -420, 420)
			hud_layout[hud_selected]["y"] = clampf(float(hud_layout[hud_selected]["y"]) + dy, -420, 420)
			_save()
			status_l.text = "%s movido a (%d, %d)." % [Settings.HUD_NAMES[hud_selected], int(hud_layout[hud_selected]["x"]), int(hud_layout[hud_selected]["y"])])
		moves.add_child(b)
	_hud_slider(v, "Tamaño del botón elegido", "scale", 0.55, 1.9)
	_hud_slider(v, "Opacidad del botón elegido", "opacity", 0.25, 1.0)
	return v.get_parent()

func _hud_slider(parent: VBoxContainer, text: String, field: String, min_v: float, max_v: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := _label(text, 19)
	l.custom_minimum_size = Vector2(330, 34)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = 0.05
	s.value = float(hud_layout[hud_selected][field])
	s.custom_minimum_size = Vector2(300, 34)
	row.add_child(s)
	s.value_changed.connect(func(val: float) -> void:
		hud_layout[hud_selected][field] = val
		_save())

func _tab_graficos() -> Control:
	var v := _scroll_tab("Gráficos")
	v.add_child(_label("Gráficos y rendimiento", 24, Color(1, 0.85, 0.25)))
	_toggle(v, "Modo automático (según teléfono y FPS real)", "auto_graphics")
	_options(v, "Calidad general", "graphics_quality", ["Suave", "Estándar", "Alta"])
	var nota := _label("Suave: sin sombras, 75% resolución, visión 95 m.\nEstándar: sombras, 90%, 140 m. Alta: sombras largas, 100%, 4x, 170 m.\nTocar un control de abajo pasa a personalizado.", 17, Color(0.75, 0.9, 1))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nota)
	_options(v, "Texturas", "texture_quality", ["Suave", "Media", "Máxima"])
	_toggle(v, "Sombras", "shadows")
	_options(v, "Antialias (suavizado de bordes)", "antialias", ["Off", "2x", "4x", "8x"])
	_slider(v, "Escala de resolución", "resolution_scale", 0.5, 1.0, 0.05)
	_slider(v, "Distancia de visión", "view_distance", 60.0, 200.0, 5.0, " m")
	_options(v, "FPS máximos", "fps_cap", [30, 60, 90, 120])
	_toggle(v, "Contador de FPS", "show_fps")
	_toggle(v, "Ping (cuando haya servidor online)", "show_ping")
	_slider(v, "Campo de visión (FOV)", "fov", 45.0, 85.0, 1.0, "°")
	v.add_child(_label("90/120 FPS solo se notan si la pantalla del teléfono los soporta.", 17, Color(0.75, 0.9, 1)))
	return v.get_parent()

func _tab_descargas() -> Control:
	var v := _scroll_tab("Descargas")
	v.add_child(_label("Paquetes como Free Fire: lo esencial en la APK, el resto solo con tu permiso.", 19, Color(1, 0.85, 0.25)))
	for pack in PACKS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var l := _label("%s — %s" % [pack["name"], ("en la APK" if pack["mb"] == 0 else "~%d MB" % pack["mb"])], 19)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if pack["mb"] > 0:
			var dl := _button("Descargar", 18)
			var p: Dictionary = pack
			dl.pressed.connect(func() -> void: _ask_download(p))
			row.add_child(dl)
			var del := _button("Borrar", 18)
			del.pressed.connect(func() -> void: _delete_pack(p))
			row.add_child(del)
	v.add_child(_label("Actualizaciones por parches pequeños (PCK), sin bajar la APK completa.", 17, Color(0.75, 0.9, 1)))
	return v.get_parent()

func _ask_download(pack: Dictionary) -> void:
	pending_pack = pack
	confirm_dlg.dialog_text = "¿Descargar «%s»?\nPesa ~%d MB. Si estás con datos móviles, se gastan de tu paquete.\nRecomendado: Wi-Fi." % [pack["name"], pack["mb"]]
	confirm_dlg.popup_centered()

func _do_download() -> void:
	status_l.text = "Paquete «%s» (~%d MB): listo para bajar en cuanto conectemos el servidor de recursos. No se gastó ningún mega." % [pending_pack["name"], pending_pack["mb"]]

func _delete_pack(pack: Dictionary) -> void:
	var path := "user://packs/" + str(pack["id"]) + ".pck"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		status_l.text = "Paquete borrado: " + pack["name"]
	else:
		status_l.text = "Ese paquete no está descargado todavía."
