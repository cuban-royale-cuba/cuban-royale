extends Node
## Efectos de sonido procedurales de CUBAN ROYALE: se generan por codigo al
## arrancar (ruido + tonos con envolvente), sin descargar archivos ni gastar
## megas de la APK. Pool de reproductores para disparos solapados.

const RATE := 22050
var streams: Dictionary = {}
var pool: Array = []
var next_player := 0
var rng := RandomNumberGenerator.new()
var musica_player: AudioStreamPlayer
var musica_stream: AudioStreamWAV

func _ready() -> void:
	rng.seed = 20261220
	for i in range(14):
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	_build()
	musica_player = AudioStreamPlayer.new()
	musica_player.volume_db = -7.0
	add_child(musica_player)

func play(nombre: String, pitch := 1.0, vol_db := 0.0) -> void:
	if not streams.has(nombre):
		return
	var p: AudioStreamPlayer = pool[next_player]
	next_player = (next_player + 1) % pool.size()
	p.stream = streams[nombre]
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.volume_db = vol_db
	p.play()

# ------------------------------------------------------------ generacion
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * RATE))
	return b

## Ruido con caida exponencial + golpe grave opcional (disparos/explosion).
func _ruido(dur: float, decay: float, grave_hz: float, grave_vol: float, suavizado: float) -> PackedFloat32Array:
	var b := _buf(dur)
	var lp := 0.0
	for i in range(b.size()):
		var t := float(i) / RATE
		var env := exp(-decay * t)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), suavizado)
		var s := lp * env
		if grave_hz > 0.0:
			s += sin(TAU * grave_hz * t) * grave_vol * exp(-decay * 0.55 * t)
		b[i] = s * 0.58
	return b

## Notas senoidales seguidas con armonico suave (recoger/baja/victoria).
func _notas(freqs: Array, nota_dur: float, vol := 0.5) -> PackedFloat32Array:
	var b := _buf(nota_dur * freqs.size() + 0.08)
	for n in range(freqs.size()):
		var f := float(freqs[n])
		var start := int(n * nota_dur * RATE)
		var largo := int((nota_dur + 0.08) * RATE)
		for i in range(largo):
			var idx := start + i
			if idx >= b.size():
				break
			var t := float(i) / RATE
			var env := exp(-6.0 * t) * minf(1.0, t * 90.0)
			b[idx] += (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * vol * env
	return b

## Barrido de frecuencia (salto/machete/silbato de emote).
func _barrido(f0: float, f1: float, dur: float, vol := 0.4, con_ruido := 0.0) -> PackedFloat32Array:
	var b := _buf(dur)
	var fase := 0.0
	var lp := 0.0
	for i in range(b.size()):
		var t := float(i) / RATE
		var k := t / dur
		var f := lerpf(f0, f1, k)
		fase += TAU * f / RATE
		var env := sin(PI * clampf(k, 0.0, 1.0))
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
		b[i] = (sin(fase) * (1.0 - con_ruido) + lp * con_ruido) * vol * env
	return b

## Clics mecanicos en instantes dados (recarga).
func _clics(instantes: Array, dur := 0.62) -> PackedFloat32Array:
	var b := _buf(dur)
	for inst in instantes:
		var start := int(float(inst) * RATE)
		for i in range(int(0.045 * RATE)):
			var idx := start + i
			if idx >= b.size():
				break
			var t := float(i) / RATE
			b[idx] += (rng.randf_range(-1.0, 1.0) * 0.55 + sin(TAU * 190.0 * t) * 0.45) * exp(-90.0 * t)
	return b

func _build() -> void:
	streams["disparo"] = _wav(_ruido(0.20, 26.0, 95.0, 0.55, 0.85))
	streams["disparo_grave"] = _wav(_ruido(0.38, 13.0, 62.0, 0.85, 0.45))
	streams["silenciado"] = _wav(_ruido(0.11, 34.0, 0.0, 0.0, 0.22))
	streams["explosion"] = _wav(_ruido(0.75, 6.5, 48.0, 1.0, 0.16))
	streams["machete"] = _wav(_barrido(1500.0, 320.0, 0.20, 0.42, 0.55))
	streams["recarga"] = _wav(_clics([0.0, 0.17, 0.42]))
	streams["recoger"] = _wav(_notas([659.0, 988.0], 0.09, 0.42))
	streams["baja"] = _wav(_notas([523.0, 659.0, 784.0], 0.10, 0.46))
	streams["victoria"] = _wav(_notas([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0], 0.16, 0.5))
	streams["impacto"] = _wav(_notas([1568.0], 0.05, 0.30))
	streams["salto"] = _wav(_barrido(280.0, 620.0, 0.16, 0.26))
	streams["emote"] = _wav(_barrido(880.0, 1568.0, 0.28, 0.34))
	streams["dano"] = _wav(_ruido(0.16, 20.0, 72.0, 0.8, 0.30))
	streams["pared"] = _wav(_ruido(0.22, 16.0, 85.0, 0.7, 0.25))
	streams["click"] = _wav(_notas([1047.0], 0.045, 0.32))

# ------------------------------------------------------------ musica lobby
## Bucle de lobby estilo son cubano generado por codigo: clave 3-2, bajo
## tumbao, arpegio tipo tres y guiro suave sobre Am-F-C-G. 4 compases a
## 100 bpm = 9,6 s en bucle, sin archivos (peso cero en la APK).
func _suma(buf: PackedFloat32Array, inicio: float, freq: float, dur: float, vol: float, decay: float, armonicos: float) -> void:
	var start := int(inicio * RATE)
	var largo := int(dur * RATE)
	for i in range(largo):
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / RATE
		var env := exp(-decay * t) * minf(1.0, t * 120.0)
		buf[idx] += (sin(TAU * freq * t) + armonicos * sin(TAU * freq * 2.0 * t) + armonicos * 0.4 * sin(TAU * freq * 3.0 * t)) * vol * env

func _golpe(buf: PackedFloat32Array, inicio: float, freq: float, vol: float, decay: float) -> void:
	var start := int(inicio * RATE)
	for i in range(int(0.09 * RATE)):
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / RATE
		buf[idx] += sin(TAU * freq * t) * vol * exp(-decay * t)

func generar_musica() -> AudioStreamWAV:
	if musica_stream:
		return musica_stream
	var beat := 0.6  # 100 bpm
	var buf := _buf(beat * 16.0)  # 4 compases
	# Acordes Am - F - C - G: [bajo, quinta, tonos del tres]
	var acordes := [
		[110.0, 164.8, [220.0, 261.6, 329.6, 440.0]],
		[87.3, 130.8, [174.6, 220.0, 261.6, 349.2]],
		[130.8, 196.0, [261.6, 329.6, 392.0, 523.3]],
		[98.0, 146.8, [196.0, 246.9, 293.7, 392.0]],
	]
	for bar in range(4):
		var t0 := bar * 4.0 * beat
		var bajo: float = acordes[bar][0]
		var quinta: float = acordes[bar][1]
		var tonos: Array = acordes[bar][2]
		# Bajo tumbao: anticipa el siguiente compas en el 4 y medio
		_suma(buf, t0 + 1.5 * beat, bajo, 0.5, 0.42, 5.0, 0.25)
		_suma(buf, t0 + 2.5 * beat, quinta, 0.4, 0.34, 5.5, 0.25)
		_suma(buf, t0 + 3.5 * beat, bajo * 2.0, 0.35, 0.30, 6.0, 0.2)
		# Tres: arpegio sincopado en corcheas
		var patron := [0, 2, 1, 3, 2, 1, 3, 2]
		for e in range(8):
			if e == 4:
				continue  # respiro en el 3
			_suma(buf, t0 + e * 0.5 * beat, float(tonos[patron[e]]), 0.34, 0.20, 7.0, 0.45)
		# Guiro: raspado suave en corcheas
		for e in range(8):
			var start := int((t0 + e * 0.5 * beat) * RATE)
			var lp := 0.0
			for i in range(int(0.07 * RATE)):
				var idx := start + i
				if idx >= buf.size():
					break
				lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.55)
				buf[idx] += lp * 0.055 * sin(PI * float(i) / (0.07 * RATE))
	# Clave de son 3-2 (dos veces en los 4 compases)
	for rep in range(2):
		for pos in [0.0, 1.5, 3.0, 5.0, 6.0]:
			_golpe(buf, (rep * 8.0 + pos) * beat, 1700.0, 0.30, 55.0)
	# Normalizar pico a 0,72 para no saturar con los efectos encima
	var pico := 0.0
	for v in buf:
		pico = maxf(pico, absf(v))
	if pico > 0.001:
		var escala := 0.72 / pico
		for i in range(buf.size()):
			buf[i] *= escala
	musica_stream = _wav(buf)
	musica_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	musica_stream.loop_begin = 0
	musica_stream.loop_end = buf.size()
	return musica_stream

func iniciar_musica() -> void:
	if musica_player.playing:
		return
	musica_player.stream = generar_musica()
	musica_player.play()

func detener_musica() -> void:
	musica_player.stop()

func musica_sonando() -> bool:
	return musica_player != null and musica_player.playing
