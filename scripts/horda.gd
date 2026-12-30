extends Node2D

# Modo Horda / Cálculo Diferencial
# Conserva los enemigos originales del proyecto:
# corredor, saltador_parabolico y centinela_armonico en el Bosque de la Agonía.

const ANCHO = 1280.0
const ALTO = 720.0
const ESCENA_ENEMIGO = preload("res://Escenas/enemigo.tscn")

# Ajusta suelo_y si quieres subir o bajar dónde caminan los personajes en cada oleada
const FONDOS_HORDA = [
	{"nombre": "ARENA DE ENTRENAMIENTO", "ruta": "res://imagenes/fondos/Arena de entrenamiento.png", "suelo_y": 620.0, "offset_y": 0.0},
	{"nombre": "SALIDA AL BOSQUE", "ruta": "res://imagenes/fondos/Salida arena.png", "suelo_y": 688.0, "offset_y": 0.0},
	{"nombre": "MAZMORRA CARMESÍ I", "ruta": "res://imagenes/fondos/ultimo1.png", "suelo_y": 642.0, "offset_y": 0.0},
	{"nombre": "MAZMORRA CARMESÍ II", "ruta": "res://imagenes/fondos/ultimo2.png", "suelo_y": 642.0, "offset_y": 0.0},
]

var suelo_y: float = 620.0

@onready var jugador = $Jugador
@onready var fondo_bosque: Sprite2D = $Bosque
@onready var camara: Camera2D = $Camera2D
@onready var barra_vida: ProgressBar = $Interfaz/PanelJugador/BarraVida
@onready var label_vida: Label = $Interfaz/PanelJugador/LabelVida
@onready var barra_energia: ProgressBar = $Interfaz/PanelJugador/BarraEnergia
@onready var label_botellas: Label = $Interfaz/PanelJugador/LabelBotellas
@onready var barra_carga_botella: ProgressBar = $Interfaz/PanelJugador/BarraCargaBotella
@onready var label_oleada: Label = $Interfaz/LabelOleada
@onready var label_puntaje: Label = $Interfaz/LabelPuntaje
@onready var overlay_pausa: ColorRect = $Interfaz/OverlayPausa
@onready var overlay_derrota: ColorRect = $Interfaz/OverlayDerrota
@onready var derr_stats: Label = $Interfaz/OverlayDerrota/VBox/LabelStats

var oleada: int = 1
var enemigos_restantes_spawn: int = 0
var enemigos_vivos: Array = []
var _timer_spawn: float = 0.8
var _sacudida: float = 0.0
var _tipos = ["corredor", "saltador_parabolico", "centinela_armonico"]
var _activo: bool = true

func _ready():
	jugador.limite_izq_arena = 32.0
	jugador.limite_der_arena = ANCHO - 32.0
	jugador.usar_limites_arena = true
	jugador.global_position = Vector2(280.0, suelo_y - 28.0)
	jugador.actualizar_arma_lux()

	jugador.vida_cambiada.connect(func(a, m):
		barra_vida.max_value = m
		barra_vida.value = a
		label_vida.text = "HP  %d / %d" % [int(a), int(m)]
	)
	jugador.energia_cambiada.connect(func(a, m):
		barra_energia.max_value = m
		barra_energia.value = a
	)
	jugador.botellas_cambiadas.connect(func(a, _m):
		label_botellas.text = "x%d" % a
	)
	jugador.carga_botella_cambiada.connect(func(p):
		barra_carga_botella.value = p
	)
	jugador.solicitud_sacudida.connect(func(i):
		_sacudida = max(_sacudida, i)
	)
	jugador.jugador_murio.connect(_on_derrota)

	overlay_pausa.visible = false
	overlay_derrota.visible = false
	_iniciar_oleada(1)

func _iniciar_oleada(num: int):
	oleada = num
	enemigos_restantes_spawn = 3 + num * 2
	_timer_spawn = 0.6
	var fondo_info = FONDOS_HORDA[(num - 1) % FONDOS_HORDA.size()]
	suelo_y = float(fondo_info.get("suelo_y", 620.0))
	var offset_y = float(fondo_info.get("offset_y", 0.0))
	$Suelo/CollisionShape2D.position = Vector2(640.0, suelo_y + 70.0)
	var ruta = str(fondo_info["ruta"])
	if fondo_bosque != null and ResourceLoader.exists(ruta):
		var tex = load(ruta)
		if tex != null:
			var sz = tex.get_size()
			fondo_bosque.texture = tex
			fondo_bosque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			fondo_bosque.centered = false
			fondo_bosque.position = Vector2(0, offset_y)
			fondo_bosque.scale = Vector2(ANCHO / sz.x, (ALTO - offset_y) / sz.y)
	if jugador != null and is_instance_valid(jugador):
		jugador.global_position.y = min(jugador.global_position.y, suelo_y - 28.0)
	label_oleada.text = "OLEADA %d  —  %s" % [oleada, str(fondo_info["nombre"])]

func _process(delta):
	if not _activo or get_tree().paused:
		return

	DatosJuego.tiempo_partida += delta
	label_puntaje.text = "Puntaje: %d  |  Enemigos: %d" % [DatosJuego.puntaje, enemigos_vivos.size() + enemigos_restantes_spawn]

	if _sacudida > 0.0:
		_sacudida = max(0.0, _sacudida - delta * 24.0)
		camara.offset = Vector2(randf_range(-_sacudida, _sacudida), randf_range(-_sacudida, _sacudida))
	else:
		camara.offset = Vector2.ZERO

	enemigos_vivos = enemigos_vivos.filter(func(e): return is_instance_valid(e))

	if enemigos_restantes_spawn > 0:
		_timer_spawn -= delta
		if _timer_spawn <= 0.0 and enemigos_vivos.size() < 6:
			_spawn_enemigo()
			enemigos_restantes_spawn -= 1
			_timer_spawn = max(0.65, 1.8 - float(oleada) * 0.1)
	elif enemigos_vivos.is_empty():
		jugador.sumar_carga_botella(45.0)
		_iniciar_oleada(oleada + 1)

func _spawn_enemigo():
	var e = ESCENA_ENEMIGO.instantiate()
	var tipo = _tipos.pick_random()
	e.tipo = tipo
	var lado = 1.0 if randf() > 0.35 else -1.0
	var px = clamp(jugador.global_position.x + lado * randf_range(340.0, 620.0), 60.0, ANCHO - 60.0)
	var py = suelo_y - 31.0
	if tipo == "centinela_armonico":
		py = suelo_y - randf_range(135.0, 210.0)
	e.position = Vector2(px, py)
	add_child(e)
	enemigos_vivos.append(e)

func _unhandled_input(event):
	if event.is_action_pressed("pausa") and not overlay_derrota.visible:
		_alternar_pausa()

func _alternar_pausa():
	var nuevo = not get_tree().paused
	get_tree().paused = nuevo
	overlay_pausa.visible = nuevo
	AudioSFX.reproducir("click")

func _on_derrota():
	_activo = false
	await get_tree().create_timer(0.6).timeout
	overlay_derrota.visible = true
	derr_stats.text = "Oleada alcanzada: %d   |   Puntaje: %d   |   Tiempo: %s" % [
		oleada,
		DatosJuego.puntaje,
		DatosJuego.formatear_tiempo(DatosJuego.tiempo_partida),
	]

func _on_btn_reintentar_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.iniciar_horda()
	DatosJuego.ir_a_escena("res://Escenas/horda.tscn")

func _on_btn_menu_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.ir_a_escena("res://Escenas/menu_principal.tscn")
