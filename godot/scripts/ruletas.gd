extends PanelContainer
## Centro de eventos: 4 ruletas con probabilidades visibles, pity,
## duplicados convertidos en fichas y premios acreditados al saldo local.
## Sin premios en dinero real.

signal balance_changed

const CFG := "user://cuban_royale.cfg"
const WHEELS := [
	{"id": "diaria", "name": "RULETA REPARTO", "cost": "1 giro gratis/día",
	 "prizes": [["50 Monedas", 30], ["20 Coronas", 18], ["100 Monedas", 20], ["Emote Saludo", 10], ["40 Coronas", 8], ["200 Monedas", 9], ["Skin Playero", 5]]},
	{"id": "oro", "name": "RULETA ORO", "cost": "300 Monedas",
	 "prizes": [["Mochila Turquesa", 22], ["150 Monedas", 26], ["Skin Guajira", 14], ["30 Coronas", 16], ["Paracaídas Palma", 12], ["Skin Marinero", 10]]},
	{"id": "corona", "name": "RULETA CORONA", "cost": "99 Coronas",
	 "prizes": [["Skin Repartero Legendario", 4], ["AKM Dorada", 8], ["Paracaídas Corona", 12], ["Emote Baile Reparto", 16], ["150 Coronas", 20], ["300 Monedas", 24], ["Fichas x10", 16]]},
	{"id": "evento", "name": "RULETA VARADERO", "cost": "50 Coronas",
	 "prizes": [["Skin Playero Varadero", 10], ["80 Coronas", 18], ["Mochila Concha", 18], ["250 Monedas", 26], ["Emote Ola", 16], ["Tabla de Surf", 12]]},
]

var wheel_idx := 0
var spinning := false
var wheel_draw: Control
var title_l: Label
var info_l: Label
var result_l: Label
var spin_btn: Button
var tabs: HBoxContainer

class WheelDraw:
	extends Control
	var prizes: Array = []
	var angle := 0.0
	var colors := [Color(0.0, 0.65, 0.72), Color(0.98, 0.45, 0.60), Color(1.0, 0.78, 0.15),
		Color(0.35, 0.55, 0.95), Color(0.55, 0.85, 0.40), Color(0.75, 0.45, 0.95), Color(0.98, 0.60, 0.20)]
	func _draw() -> void:
		var c := size * 0.5
		var r: float = min(size.x, size.y) * 0.48
		if prizes.is_empty():
			return
		var total := 0.0
		for p in prizes:
			total += float(p[1])
		var a := angle - PI * 0.5
		for i in range(prizes.size()):
			var sweep := TAU * float(prizes[i][1]) / total
			var pts := PackedVector2Array([c])
			for s in range(17):
				var aa := a + sweep * float(s) / 16.0
				pts.append(c + Vector2(cos(aa), sin(aa)) * r)
			draw_colored_polygon(pts, colors[i % colors.size()])
			var mid := a + sweep * 0.5
			var tp: Vector2 = c + Vector2(cos(mid), sin(mid)) * r * 0.68
			draw_string(get_theme_default_font(), tp + Vector2(-52, 5), str(prizes[i][0]),
				HORIZONTAL_ALIGNMENT_CENTER, 104, 15, Color.WHITE)
			a += sweep
		draw_circle(c, r * 0.20, Color(1.0, 0.80, 0.15))
		draw_arc(c, r, 0, TAU, 72, Color(1, 0.85, 0.3), 6.0)
		# Puntero superior
		draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -r - 6), c + Vector2(16, -r - 6), c + Vector2(0, -r + 26)]), Color(0.92, 0.15, 0.25))
		draw_string(get_theme_default_font(), c + Vector2(-40, 7), "GIRA", HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color(0.25, 0.15, 0.0))

func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(CFG)
	return c

func _save(c: ConfigFile) -> void:
	c.save(CFG)
	balance_changed.emit()

func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.09, 0.20, 0.97)
	sb.set_corner_radius_all(20)
	sb.border_color = Color(1, 0.8, 0.2)
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	tabs = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for i in range(WHEELS.size()):
		var b := Button.new()
		b.text = WHEELS[i]["name"].trim_prefix("RULETA ")
		b.add_theme_font_size_override("font_size", 19)
		var idx := i
		b.pressed.connect(func() -> void: _select(idx))
		tabs.add_child(b)
	title_l = Label.new()
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.add_theme_font_size_override("font_size", 34)
	title_l.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
	v.add_child(title_l)
	wheel_draw = WheelDraw.new()
	wheel_draw.custom_minimum_size = Vector2(350, 350)
	wheel_draw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(wheel_draw)
	info_l = Label.new()
	info_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_l.add_theme_font_size_override("font_size", 17)
	v.add_child(info_l)
	result_l = Label.new()
	result_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_l.add_theme_font_size_override("font_size", 24)
	result_l.add_theme_color_override("font_color", Color(0.5, 1, 0.6))
	v.add_child(result_l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	spin_btn = Button.new()
	spin_btn.text = "GIRAR"
	spin_btn.custom_minimum_size = Vector2(240, 58)
	spin_btn.add_theme_font_size_override("font_size", 28)
	spin_btn.pressed.connect(_spin)
	row.add_child(spin_btn)
	var close_b := Button.new()
	close_b.text = "CERRAR"
	close_b.custom_minimum_size = Vector2(150, 58)
	close_b.add_theme_font_size_override("font_size", 22)
	close_b.pressed.connect(func() -> void: visible = false)
	row.add_child(close_b)
	_select(0)

func _select(idx: int) -> void:
	wheel_idx = idx
	var w: Dictionary = WHEELS[idx]
	title_l.text = w["name"]
	wheel_draw.prizes = w["prizes"]
	wheel_draw.angle = 0.0
	wheel_draw.queue_redraw()
	var probs: Array[String] = []
	for p in w["prizes"]:
		probs.append("%s %d%%" % [p[0], p[1]])
	var extra := ""
	if w["id"] == "corona":
		var c := _cfg()
		extra = "\nGarantía: skin legendaria asegurada en el giro 30 (llevas %d). Duplicados = fichas." % int(c.get_value("ruletas", "pity_corona", 0))
	info_l.text = "Costo: " + w["cost"] + "\n" + " · ".join(probs) + extra
	result_l.text = ""

func _spin() -> void:
	if spinning:
		return
	var w: Dictionary = WHEELS[wheel_idx]
	var c := _cfg()
	var coronas := int(c.get_value("saldo", "coronas", 150))
	var monedas := int(c.get_value("saldo", "monedas", 1250))
	var today := Time.get_date_string_from_system()
	match w["id"]:
		"diaria":
			if str(c.get_value("ruletas", "gratis_fecha", "")) == today:
				if monedas < 200:
					result_l.text = "Giro gratis usado. Faltan Monedas (200)."
					return
				monedas -= 200
			else:
				c.set_value("ruletas", "gratis_fecha", today)
		"oro":
			if monedas < 300:
				result_l.text = "Faltan Monedas de Oro."
				return
			monedas -= 300
		"corona":
			if coronas < 99:
				result_l.text = "Faltan Coronas."
				return
			coronas -= 99
		"evento":
			if coronas < 50:
				result_l.text = "Faltan Coronas."
				return
			coronas -= 50
	c.set_value("saldo", "coronas", coronas)
	c.set_value("saldo", "monedas", monedas)
	# Elegir premio por probabilidad (con pity en Corona)
	var prizes: Array = w["prizes"]
	var pity := int(c.get_value("ruletas", "pity_corona", 0))
	var chosen := 0
	if w["id"] == "corona" and pity >= 29:
		chosen = 0
		pity = 0
	else:
		var roll := randf() * 100.0
		var acc := 0.0
		for i in range(prizes.size()):
			acc += float(prizes[i][1])
			if roll <= acc:
				chosen = i
				break
		if w["id"] == "corona":
			pity = 0 if chosen == 0 else pity + 1
	c.set_value("ruletas", "pity_corona", pity)
	_save(c)
	spinning = true
	spin_btn.disabled = true
	result_l.text = "Girando…"
	# Angulo final: el segmento elegido queda bajo el puntero
	var total := 0.0
	for p in prizes:
		total += float(p[1])
	var start := 0.0
	for i in range(chosen):
		start += TAU * float(prizes[i][1]) / total
	var sweep := TAU * float(prizes[chosen][1]) / total
	var target := TAU * 6.0 - (start + sweep * randf_range(0.25, 0.75))
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(a: float) -> void:
		wheel_draw.angle = a
		wheel_draw.queue_redraw(), 0.0, target, 4.2)
	await tween.finished
	# Acreditar premio
	var prize_name: String = prizes[chosen][0]
	c = _cfg()
	coronas = int(c.get_value("saldo", "coronas", 150))
	monedas = int(c.get_value("saldo", "monedas", 1250))
	var fichas := int(c.get_value("saldo", "fichas", 0))
	var owned: Array = c.get_value("inventario", "items", [])
	if prize_name.contains("Coronas"):
		coronas += int(prize_name.split(" ")[0])
	elif prize_name.contains("Monedas"):
		monedas += int(prize_name.split(" ")[0])
	elif prize_name.begins_with("Fichas"):
		fichas += 10
	elif owned.has(prize_name):
		fichas += 5
		prize_name += " (duplicado → +5 fichas)"
	else:
		owned.append(prize_name)
	c.set_value("saldo", "coronas", coronas)
	c.set_value("saldo", "monedas", monedas)
	c.set_value("saldo", "fichas", fichas)
	c.set_value("inventario", "items", owned)
	_save(c)
	result_l.text = "¡Ganaste: " + prize_name + "!"
	spinning = false
	spin_btn.disabled = false
	_select(wheel_idx)
	result_l.text = "¡Ganaste: " + prize_name + "!"
