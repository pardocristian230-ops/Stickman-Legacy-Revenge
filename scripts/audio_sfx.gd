extends Node

# Autoload: AudioSFX
# Sintetizador procedural de efectos de sonido en memoria (sin archivos externos).

const SAMPLE_RATE = 22050
var _sonidos: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(10):
		var player = AudioStreamPlayer.new()
		player.volume_db = -8.0
		add_child(player)
		_pool.append(player)
	_generar_sonidos()

func _generar_sonidos():
	_sonidos["espada"] = _crear_sweep(0.11, 520.0, 140.0, 0.38, true)
	_sonidos["especial"] = _crear_sweep(0.28, 920.0, 260.0, 0.45, false)
	_sonidos["impacto"] = _crear_impacto(0.12, 160.0, 0.55)
	_sonidos["impacto_pesado"] = _crear_impacto(0.22, 95.0, 0.65)
	_sonidos["parry"] = _crear_campana(0.26, 980.0, 1480.0, 0.50)
	_sonidos["dash"] = _crear_ruido_filtrado(0.13, 0.30)
	_sonidos["salto"] = _crear_sweep(0.10, 210.0, 460.0, 0.28, false)
	_sonidos["curar"] = _crear_arpegio([523.25, 659.25, 783.99, 1046.5], 0.06, 0.32)
	_sonidos["dano_jugador"] = _crear_impacto(0.18, 120.0, 0.55)
	_sonidos["jefe_ataque"] = _crear_sweep(0.22, 240.0, 80.0, 0.42, true)
	_sonidos["victoria"] = _crear_arpegio([392.0, 523.25, 659.25, 783.99, 1046.5], 0.11, 0.42)
	_sonidos["derrota"] = _crear_arpegio([293.66, 261.63, 220.0, 174.61], 0.14, 0.38)
	_sonidos["click"] = _crear_sweep(0.05, 680.0, 520.0, 0.22, false)
	_sonidos["fase2"] = _crear_impacto(0.45, 72.0, 0.70)

func reproducir(nombre: String, variacion_pitch: float = 0.06, volumen_extra_db: float = 0.0):
	if not DatosJuego.sonido_activo:
		return
	if not _sonidos.has(nombre) or _pool.is_empty():
		return
	var player = _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	player.stream = _sonidos[nombre]
	player.pitch_scale = 1.0 + randf_range(-variacion_pitch, variacion_pitch)
	player.volume_db = -8.0 + volumen_extra_db
	player.play()

func _empaquetar_wav(muestras: PackedByteArray) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = muestras
	return wav

func _escribir_muestra(datos: PackedByteArray, i: int, valor: float):
	var s = int(clamp(valor, -1.0, 1.0) * 127.0)
	if s < 0:
		s += 256
	datos[i] = s

func _crear_sweep(duracion: float, f0: float, f1: float, amp: float, con_ruido: bool) -> AudioStreamWAV:
	var n = int(SAMPLE_RATE * duracion)
	var datos = PackedByteArray()
	datos.resize(n)
	var fase = 0.0
	for i in range(n):
		var t = float(i) / float(max(1, n - 1))
		var freq = lerp(f0, f1, t)
		fase += TAU * freq / float(SAMPLE_RATE)
		var env = pow(1.0 - t, 1.5)
		var v = sin(fase) * 0.65
		if con_ruido:
			v += randf_range(-1.0, 1.0) * 0.35
		_escribir_muestra(datos, i, v * env * amp)
	return _empaquetar_wav(datos)

func _crear_impacto(duracion: float, freq_base: float, amp: float) -> AudioStreamWAV:
	var n = int(SAMPLE_RATE * duracion)
	var datos = PackedByteArray()
	datos.resize(n)
	var fase = 0.0
	for i in range(n):
		var t = float(i) / float(max(1, n - 1))
		var freq = lerp(freq_base * 1.8, freq_base * 0.45, pow(t, 0.5))
		fase += TAU * freq / float(SAMPLE_RATE)
		var env = exp(-t * 6.5)
		var v = sin(fase) * 0.6 + randf_range(-1.0, 1.0) * 0.45 * exp(-t * 9.0)
		_escribir_muestra(datos, i, v * env * amp)
	return _empaquetar_wav(datos)

func _crear_campana(duracion: float, f1: float, f2: float, amp: float) -> AudioStreamWAV:
	var n = int(SAMPLE_RATE * duracion)
	var datos = PackedByteArray()
	datos.resize(n)
	for i in range(n):
		var t = float(i) / float(SAMPLE_RATE)
		var p = float(i) / float(max(1, n - 1))
		var env = exp(-p * 5.0)
		var v = sin(TAU * f1 * t) * 0.55 + sin(TAU * f2 * t) * 0.45
		_escribir_muestra(datos, i, v * env * amp)
	return _empaquetar_wav(datos)

func _crear_ruido_filtrado(duracion: float, amp: float) -> AudioStreamWAV:
	var n = int(SAMPLE_RATE * duracion)
	var datos = PackedByteArray()
	datos.resize(n)
	var prev = 0.0
	for i in range(n):
		var t = float(i) / float(max(1, n - 1))
		var env = sin(PI * t)
		var r = randf_range(-1.0, 1.0)
		prev = lerp(prev, r, 0.35)
		_escribir_muestra(datos, i, prev * env * amp)
	return _empaquetar_wav(datos)

func _crear_arpegio(notas: Array, paso: float, amp: float) -> AudioStreamWAV:
	var dur_total = paso * float(notas.size()) + 0.22
	var n = int(SAMPLE_RATE * dur_total)
	var datos = PackedByteArray()
	datos.resize(n)
	for i in range(n):
		var t = float(i) / float(SAMPLE_RATE)
		var idx = min(int(t / paso), notas.size() - 1)
		var t_nota = t - float(idx) * paso
		var freq = float(notas[idx])
		var env = exp(-t_nota * 4.5)
		var v = sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.25
		_escribir_muestra(datos, i, v * env * amp)
	return _empaquetar_wav(datos)
