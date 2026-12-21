class_name CRSettings
extends RefCounted
## Ajustes persistentes de CUBAN ROYALE (user://cuban_royale.cfg).

const CFG := "user://cuban_royale.cfg"
const DEFAULTS := {
	"sens_general": 1.0, "sens_camera": 1.0, "sens_ads": 0.75,
	"sens_scope2": 0.70, "sens_scope4": 0.55, "sens_scope8": 0.40,
	"fire_size": 1.0, "gyro": false, "gyro_sens": 1.0,
	"texture_quality": "Media", "graphics_quality": "Estándar",
	"shadows": true, "antialias": "2x", "resolution_scale": 0.9,
	"view_distance": 140.0, "shadow_distance": 100.0,
	"auto_graphics": true, "graphics_custom": false,
	"fps_cap": 60, "show_fps": true, "show_ping": false, "fov": 58.0,
	"hud_profile": 1,
}
const HUD_DEFAULTS := {
	"joystick": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.9},
	"fire": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.95},
	"jump": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.9},
	"reload": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.9},
	"swap": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.9},
	"crouch": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.9},
	"minimap": {"x": 0.0, "y": 0.0, "scale": 1.0, "opacity": 0.95},
}
const HUD_NAMES := {"joystick":"Joystick", "fire":"Disparo", "jump":"Salto",
	"reload":"Recarga", "swap":"Cambiar arma", "crouch":"Agacharse", "minimap":"Minimapa"}
# Presets reales tipo Free Fire: la calidad general ajusta todo de una vez.
# Suave = telefonos modestos (sin sombras ni antialias, menos resolucion y
# distancia); Alta = todo al maximo que aguanta Compatibility.
const PRESETS := {
	"Suave": {"texture_quality": "Suave", "shadows": false,
		"antialias": "Off", "resolution_scale": 0.75,
		"view_distance": 95.0, "shadow_distance": 0.0},
	"Estándar": {"texture_quality": "Media", "shadows": true,
		"antialias": "2x", "resolution_scale": 0.9,
		"view_distance": 140.0, "shadow_distance": 100.0},
	"Alta": {"texture_quality": "Máxima", "shadows": true,
		"antialias": "4x", "resolution_scale": 1.0,
		"view_distance": 170.0, "shadow_distance": 150.0},
}
# Controles individuales: tocarlos pasa a modo personalizado.
const GRAPHIC_KEYS := ["texture_quality", "shadows", "antialias",
	"resolution_scale", "view_distance"]

static func apply_preset(values: Dictionary, quality: String) -> Dictionary:
	var v := values.duplicate(true)
	var q := quality if PRESETS.has(quality) else "Estándar"
	v["graphics_quality"] = q
	for key in PRESETS[q]:
		v[key] = PRESETS[q][key]
	v["graphics_custom"] = false
	return v

static func load_all() -> Dictionary:
	var c := ConfigFile.new()
	c.load(CFG)
	var out := DEFAULTS.duplicate(true)
	for key in DEFAULTS:
		out[key] = c.get_value("ajustes", key, DEFAULTS[key])
	return out

static func save_all(values: Dictionary) -> void:
	var c := ConfigFile.new()
	c.load(CFG)
	for key in values:
		c.set_value("ajustes", key, values[key])
	c.save(CFG)

static func load_hud(profile: int) -> Dictionary:
	var c := ConfigFile.new()
	c.load(CFG)
	var out := HUD_DEFAULTS.duplicate(true)
	for key in HUD_DEFAULTS:
		for field in HUD_DEFAULTS[key]:
			out[key][field] = c.get_value("hud%d" % profile, key + "_" + field, HUD_DEFAULTS[key][field])
	return out

static func save_hud(profile: int, layout: Dictionary) -> void:
	var c := ConfigFile.new()
	c.load(CFG)
	for key in layout:
		for field in layout[key]:
			c.set_value("hud%d" % profile, key + "_" + field, layout[key][field])
	c.save(CFG)

static func reset_hud(profile: int) -> void:
	save_hud(profile, HUD_DEFAULTS.duplicate(true))

static func effective_graphics(values: Dictionary) -> Dictionary:
	var v := values.duplicate(true)
	if v.get("auto_graphics", true):
		# Automático: elige preset por resolución del teléfono; en partida
		# además baja/sube escala según el FPS real (ver game.gd).
		var screen := DisplayServer.screen_get_size()
		var pixels := float(screen.x * screen.y)
		var q := "Estándar"
		if pixels <= 1280.0 * 720.0:
			q = "Suave"
		elif pixels >= 2400.0 * 1080.0:
			q = "Alta"
		return apply_preset(v, q)
	if not bool(v.get("graphics_custom", false)):
		# Manual sin tocar controles individuales: manda el preset elegido.
		return apply_preset(v, str(v.get("graphics_quality", "Estándar")))
	# Personalizado: se respetan los controles individuales; la distancia
	# de sombras sale del preset base.
	var q2 := str(v.get("graphics_quality", "Estándar"))
	if not PRESETS.has(q2):
		q2 = "Estándar"
	v["shadow_distance"] = PRESETS[q2]["shadow_distance"]
	return v

static func apply(values: Dictionary, viewport: Viewport) -> Dictionary:
	var v := effective_graphics(values)
	Engine.max_fps = int(v["fps_cap"])
	match str(v["antialias"]):
		"Off": viewport.msaa_3d = Viewport.MSAA_DISABLED
		"2x": viewport.msaa_3d = Viewport.MSAA_2X
		"4x": viewport.msaa_3d = Viewport.MSAA_4X
		"8x": viewport.msaa_3d = Viewport.MSAA_8X
	viewport.scaling_3d_scale = clampf(float(v["resolution_scale"]), 0.5, 1.0)
	# Texturas: filtra/mipmaps según calidad en materiales procedurales;
	# la escala de render es el efecto principal en teléfonos modestos.
	match str(v["texture_quality"]):
		"Suave": viewport.texture_mipmap_bias = 0.7
		"Máxima": viewport.texture_mipmap_bias = -0.35
		_: viewport.texture_mipmap_bias = 0.0
	return v
