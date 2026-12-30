extends Node2D

# Nivel previo estilo plataformeo (1 por cada jefe) y Tutorial interactivo.
# Usa los enemigos de Cálculo Diferencial de enemigo.gd:
#   corredor, saltador_parabolico y centinela_armonico.

const ANCHO_VIEW = 1280.0
const ALTO_VIEW = 720.0
const ESCENA_ENEMIGO = preload("res://Escenas/enemigo.tscn")

@onready var jugador = $Jugador
@onready var camara: Camera2D = $Camera2D
@onready var suelo_col: CollisionShape2D = $Suelo/CollisionShape2D

# HUD
@onready var barra_vida: ProgressBar = $Interfaz/PanelJugador/BarraVida
@onready var label_vida: Label = $Interfaz/PanelJugador/LabelVida
@onready var barra_energia: ProgressBar = $Interfaz/PanelJugador/BarraEnergia
@onready var label_botellas: Label = $Interfaz/PanelJugador/LabelBotellas
@onready var barra_carga_botella: ProgressBar = $Interfaz/PanelJugador/BarraCargaBotella
@onready var label_puntaje: Label = $Interfaz/PanelJugador/LabelPuntaje
@onready var label_titulo: Label = $Interfaz/LabelTitulo
@onready var label_objetivo: Label = $Interfaz/LabelObjetivo
@onready var panel_tutorial: PanelContainer = $Interfaz/PanelTutorial
@onready var label_tutorial: Label = $Interfaz/PanelTutorial/LabelTutorial
@onready var btn_saltar_tut: Button = $Interfaz/BtnSaltarTutorial
@onready var overlay_pausa: ColorRect = $Interfaz/OverlayPausa
@onready var overlay_derrota: ColorRect = $Interfaz/OverlayDerrota

var es_tutorial: bool = false
var _etapa: Dictionary = {}
var ancho_nivel: float = 2800.0
var suelo_y: float = 620.0
var _color_acento: Color = Color(0.95, 0.22, 0.28)
var _portal_x: float = 2640.0
var _portal_rect: Area2D = null
var _portal_visual: Node2D = null
var _sacudida: float = 0.0
var _transicionando: bool = false
var _enemigos: Array = []
var _anim_t: float = 0.0
var _activo: bool = true

# Estado del tutorial interactivo
var _tut_pasos = {
	"mover": false,
	"saltar": false,
	"atacar": false,
	"dash": false,
	"parry": false,
	"especial": false,
	"curar": false,
}
var _tut_dano_prueba_hecho: bool = false
var _tut_muneco = null

func _ready():
	es_tutorial = DatosJuego.es_tutorial or (DatosJuego.modo_actual == DatosJuego.ModoJuego.TUTORIAL)
	_etapa = DatosJuego.obtener_etapa_actual()

	_configurar_nivel()
	_conectar_jugador()

	overlay_pausa.visible = false
	overlay_derrota.visible = false
	panel_tutorial.visible = es_tutorial
	btn_saltar_tut.visible = es_tutorial

	if es_tutorial:
		_actualizar_texto_tutorial()

func _configurar_nivel():
	var ruta_fondo = ""
	var usar_nearest = true
	var color_plat = Color(0.28, 0.20, 0.24)
	var color_borde = Color(0.95, 0.22, 0.28)

	if es_tutorial:
		ancho_nivel = 1920.0
		suelo_y = 620.0
		ruta_fondo = "res://imagenes/fondos/Arena de entrenamiento.png"
		usar_nearest = true
		_color_acento = Color(1.0, 0.62, 0.75)
		color_plat = Color(0.24, 0.16, 0.22)
		color_borde = Color(1.0, 0.62, 0.75)
		label_titulo.text = "TUTORIAL  -  ARENA DE ENTRENAMIENTO"
		label_objetivo.text = "Aprende los controles y entra al portal para comenzar el Nivel 1-1 ->"
	else:
		_color_acento = _etapa["color_acento"]
		color_borde = _color_acento
		match DatosJuego.etapa_actual:
			0:
				ancho_nivel = 2680.0
				suelo_y = 620.0
				ruta_fondo = "res://imagenes/fondos/dominio_escarlata.png"
				usar_nearest = false
				color_plat = Color(0.22, 0.08, 0.12)
				label_titulo.text = "NIVEL %s  -  CAMINO AL DOMINIO ESCARLATA (NARVEX)" % DatosJuego.nombre_nivel_plataforma()
			1:
				ancho_nivel = 2880.0
				suelo_y = 616.0
				ruta_fondo = "res://imagenes/fondos/bosque_previo.png"
				usar_nearest = true
				color_plat = Color(0.18, 0.22, 0.12)
				label_titulo.text = "NIVEL %s  -  SENDA DEL BOSQUE DE LA AGONIA (KARVOS)" % DatosJuego.nombre_nivel_plataforma()
			2:
				ancho_nivel = 2960.0
				suelo_y = 596.0
				ruta_fondo = "res://imagenes/fondos/abismo_espejos.png"
				usar_nearest = false
				color_plat = Color(0.12, 0.20, 0.36)
				label_titulo.text = "NIVEL %s  -  CORREDOR DE LOS ESPEJOS (SYSRETH)" % DatosJuego.nombre_nivel_plataforma()
			_:
				ancho_nivel = 3200.0
				suelo_y = 640.0
				ruta_fondo = "res://imagenes/fondos/mazmorra_previo.png"
				usar_nearest = true
				color_plat = Color(0.22, 0.11, 0.12)
				label_titulo.text = "NIVEL %s  -  MAZMORRA HACIA LA ARENA DEL FIN (AZRAEL)" % DatosJuego.nombre_nivel_plataforma()
		label_objetivo.text = "Avanza por las plataformas, derrota enemigos y entra al portal del jefe %s ->" % DatosJuego.nombre_nivel_jefe()

	label_titulo.add_theme_color_override("font_color", _color_acento)

	# Fondo repetido a lo largo del nivel
	_construir_fondos(ruta_fondo, usar_nearest)

	# Suelo continuo sólido
	var rect_suelo = RectangleShape2D.new()
	rect_suelo.size = Vector2(ancho_nivel + 400.0, 180.0)
	suelo_col.shape = rect_suelo
	suelo_col.position = Vector2(ancho_nivel * 0.5, suelo_y + 90.0)

	# Posición y límites del jugador
	jugador.limite_izq_arena = 32.0
	jugador.limite_der_arena = ancho_nivel - 32.0
	jugador.usar_limites_arena = true
	jugador.global_position = Vector2(140.0, suelo_y - 28.0)
	jugador.actualizar_arma_lux()

	_construir_layout(color_plat, color_borde)

	# Portal final hacia el jefe (o hacia Nivel 1 desde el tutorial)
	_portal_x = ancho_nivel - 135.0
	_crear_portal(_portal_x, suelo_y)

	camara.position = Vector2(ANCHO_VIEW * 0.5, ALTO_VIEW * 0.5)

func _construir_fondos(ruta: String, nearest: bool):
	# Un solo fondo cubriendo todo el nivel: sin repetir ni duplicar espacios
	var color_fondo = get_node_or_null("FondoColor") as ColorRect
	if color_fondo != null:
		color_fondo.offset_right = ancho_nivel + 400.0

	if not ResourceLoader.exists(ruta):
		return
	var tex = load(ruta) as Texture2D
	if tex == null:
		return

	var sp = Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.z_index = -15
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if nearest else CanvasItem.TEXTURE_FILTER_LINEAR
	sp.position = Vector2(0.0, 0.0)
	var sz = tex.get_size()
	sp.scale = Vector2(ancho_nivel / sz.x, ALTO_VIEW / sz.y)
	add_child(sp)

func _crear_plataforma(px: float, py: float, ancho: float, color_cuerpo: Color, color_borde: Color):
	var body = StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = Vector2(px, py)

	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(ancho, 18.0)
	col.shape = shape
	col.one_way_collision = true
	col.one_way_collision_margin = 10.0
	body.add_child(col)

	var vis = ColorRect.new()
	vis.color = color_cuerpo
	vis.position = Vector2(-ancho * 0.5, -9.0)
	vis.size = Vector2(ancho, 18.0)
	vis.z_index = -1
	body.add_child(vis)

	var top = ColorRect.new()
	top.color = color_borde
	top.position = Vector2(-ancho * 0.5, -9.0)
	top.size = Vector2(ancho, 4.0)
	top.z_index = -1
	body.add_child(top)

	add_child(body)

func _crear_espinas(px: float, py: float, ancho: float):
	var area = Area2D.new()
	area.position = Vector2(px, py)
	area.collision_layer = 0
	area.collision_mask = 1

	var col = CollisionShape2D.new()
	var shp = RectangleShape2D.new()
	shp.size = Vector2(ancho, 20.0)
	col.shape = shp
	col.position = Vector2(0, -10.0)
	area.add_child(col)

	var visual = Node2D.new()
	var cant = max(2, int(ancho / 18.0))
	var paso = ancho / float(cant)
	for i in range(cant):
		var x0 = -ancho * 0.5 + float(i) * paso
		var poly = Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(x0, 0),
			Vector2(x0 + paso * 0.5, -26.0),
			Vector2(x0 + paso, 0),
		])
		poly.color = Color(0.88, 0.14, 0.22)
		visual.add_child(poly)
	area.add_child(visual)

	area.body_entered.connect(func(body):
		if body.is_in_group("jugador") and body.has_method("recibir_daño"):
			body.recibir_daño(85.0, px)
	)
	add_child(area)

func _spawn_enemigo(tipo: String, px: float, py: float):
	var e = ESCENA_ENEMIGO.instantiate()
	e.tipo = tipo
	e.position = Vector2(px, py)
	add_child(e)
	_enemigos.append(e)
	return e

func _construir_layout(color_plat: Color, color_borde: Color):
	if es_tutorial:
		# Plataformas sencillas para practicar saltos
		_crear_plataforma(620.0, suelo_y - 105.0, 220.0, color_plat, color_borde)
		_crear_plataforma(960.0, suelo_y - 185.0, 220.0, color_plat, color_borde)
		_crear_plataforma(1310.0, suelo_y - 105.0, 220.0, color_plat, color_borde)
		# Enemigos de practica para probar ataque / parry / especial (tipos del script)
		_tut_muneco = _spawn_enemigo("corredor", 1120.0, suelo_y - 31.0)
		_tut_muneco.max_vida = 260.0
		_tut_muneco.vida = 260.0
		_tut_muneco.dano_contacto = 30.0
		_spawn_enemigo("saltador_parabolico", 1500.0, suelo_y - 31.0)
		_spawn_enemigo("centinela_armonico", 760.0, suelo_y - 190.0)
		return

	match DatosJuego.etapa_actual:
		0:
			# Nivel 1 — Camino al Dominio Escarlata (Narvex)
			var plats = [
				[460, -100, 210], [770, -175, 220], [1120, -110, 240],
				[1480, -185, 220], [1840, -115, 260], [2180, -170, 220],
			]
			for p in plats:
				_crear_plataforma(p[0], suelo_y + p[1], p[2], color_plat, color_borde)
			_spawn_enemigo("corredor", 580.0, suelo_y - 31.0)
			_spawn_enemigo("corredor", 960.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 1360.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 1620.0, suelo_y - 190.0)
			_spawn_enemigo("corredor", 1980.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 2260.0, suelo_y - 31.0)
		1:
			# Nivel 2 — Senda del Bosque de la Agonía (Karvos)
			var plats = [
				[450, -110, 220], [780, -195, 200], [1120, -120, 220],
				[1440, -210, 240], [1780, -125, 220], [2120, -200, 240], [2440, -110, 200],
			]
			for p in plats:
				_crear_plataforma(p[0], suelo_y + p[1], p[2], color_plat, color_borde)
			_crear_espinas(940.0, suelo_y, 72.0)
			_crear_espinas(1940.0, suelo_y, 72.0)
			_spawn_enemigo("corredor", 540.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 820.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 1220.0, suelo_y - 200.0)
			_spawn_enemigo("corredor", 1500.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 1740.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 2060.0, suelo_y - 210.0)
			_spawn_enemigo("corredor", 2380.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 2520.0, suelo_y - 31.0)
		2:
			# Nivel 3 — Corredor de los Espejos (Sysreth)
			var plats = [
				[420, -105, 190], [700, -195, 190], [1020, -135, 200],
				[1340, -220, 210], [1680, -140, 200], [2010, -225, 210],
				[2340, -130, 210], [2600, -190, 180],
			]
			for p in plats:
				_crear_plataforma(p[0], suelo_y + p[1], p[2], color_plat, color_borde)
			_crear_espinas(860.0, suelo_y, 90.0)
			_crear_espinas(1520.0, suelo_y, 90.0)
			_crear_espinas(2180.0, suelo_y, 90.0)
			_spawn_enemigo("centinela_armonico", 580.0, suelo_y - 190.0)
			_spawn_enemigo("saltador_parabolico", 760.0, suelo_y - 31.0)
			_spawn_enemigo("corredor", 1120.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 1360.0, suelo_y - 210.0)
			_spawn_enemigo("saltador_parabolico", 1680.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 1960.0, suelo_y - 220.0)
			_spawn_enemigo("corredor", 2280.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 2480.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 2620.0, suelo_y - 195.0)
		_:
			# Nivel 4 — Mazmorra hacia la Arena del Fin (Azrael)
			var plats = [
				[420, -110, 190], [720, -200, 190], [1040, -120, 210],
				[1360, -210, 190], [1680, -135, 220], [2020, -225, 200],
				[2360, -125, 210], [2680, -205, 200], [2900, -110, 180],
			]
			for p in plats:
				_crear_plataforma(p[0], suelo_y + p[1], p[2], color_plat, color_borde)
			_crear_espinas(580.0, suelo_y, 72.0)
			_crear_espinas(1200.0, suelo_y, 90.0)
			_crear_espinas(1860.0, suelo_y, 90.0)
			_crear_espinas(2520.0, suelo_y, 90.0)
			_spawn_enemigo("corredor", 500.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 780.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 980.0, suelo_y - 200.0)
			_spawn_enemigo("corredor", 1320.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 1560.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 1740.0, suelo_y - 210.0)
			_spawn_enemigo("corredor", 2040.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 2280.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 2420.0, suelo_y - 195.0)
			_spawn_enemigo("corredor", 2720.0, suelo_y - 31.0)
			_spawn_enemigo("saltador_parabolico", 2840.0, suelo_y - 31.0)
			_spawn_enemigo("centinela_armonico", 2940.0, suelo_y - 205.0)

func _crear_portal(px: float, py: float):
	_portal_rect = Area2D.new()
	_portal_rect.position = Vector2(px, py - 56.0)
	_portal_rect.collision_layer = 0
	_portal_rect.collision_mask = 1

	var col = CollisionShape2D.new()
	var shp = RectangleShape2D.new()
	shp.size = Vector2(68.0, 118.0)
	col.shape = shp
	_portal_rect.add_child(col)

	_portal_visual = Node2D.new()
	var outer = ColorRect.new()
	outer.color = Color(_color_acento.r, _color_acento.g, _color_acento.b, 0.35)
	outer.position = Vector2(-34.0, -60.0)
	outer.size = Vector2(68.0, 116.0)
	_portal_visual.add_child(outer)

	var inner = ColorRect.new()
	inner.color = Color(1.0, 0.94, 0.72, 0.65)
	inner.position = Vector2(-20.0, -48.0)
	inner.size = Vector2(40.0, 94.0)
	_portal_visual.add_child(inner)

	var lbl = Label.new()
	lbl.text = "NIVEL 1-1" if es_tutorial else ("JEFE " + DatosJuego.nombre_nivel_jefe())
	lbl.position = Vector2(-44.0, -90.0)
	lbl.size = Vector2(88.0, 26.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", _color_acento)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 16)
	_portal_visual.add_child(lbl)

	_portal_rect.add_child(_portal_visual)
	_portal_rect.body_entered.connect(_on_portal_entered)
	add_child(_portal_rect)

func _on_portal_entered(body):
	if _transicionando or not body.is_in_group("jugador"):
		return
	_transicionando = true
	AudioSFX.reproducir("victoria", 0.05, -3.0)
	if es_tutorial:
		DatosJuego.reiniciar_historia()
		DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")
	else:
		DatosJuego.ir_a_escena("res://Escenas/arena.tscn")

func _conectar_jugador():
	label_botellas.text = "x%d" % jugador.botellas_amarillas
	barra_carga_botella.value = jugador.carga_botella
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

func _process(delta):
	_anim_t += delta
	if not _activo or get_tree().paused:
		return

	if not es_tutorial:
		DatosJuego.tiempo_partida += delta

	# Cámara suave siguiendo al jugador dentro de los límites del nivel
	var cam_x = clamp(jugador.global_position.x, ANCHO_VIEW * 0.5, max(ANCHO_VIEW * 0.5, ancho_nivel - ANCHO_VIEW * 0.5))
	camara.position.x = lerp(camara.position.x, cam_x, min(1.0, delta * 8.0))
	camara.position.y = ALTO_VIEW * 0.5

	if _sacudida > 0.0:
		_sacudida = max(0.0, _sacudida - delta * 24.0)
		camara.offset = Vector2(randf_range(-_sacudida, _sacudida), randf_range(-_sacudida, _sacudida))
	else:
		camara.offset = Vector2.ZERO

	# Pulsar portal
	if _portal_visual != null:
		var s = 1.0 + sin(_anim_t * 4.5) * 0.04
		_portal_visual.scale = Vector2(s, s)

	# Limpiar enemigos derrotados y actualizar HUD
	_enemigos = _enemigos.filter(func(e): return is_instance_valid(e))
	label_puntaje.text = "Puntaje: %d  |  Enemigos: %d" % [DatosJuego.puntaje, _enemigos.size()]

	if es_tutorial:
		_actualizar_progreso_tutorial()

func _actualizar_progreso_tutorial():
	var cambio = false
	if not _tut_pasos["mover"] and (Input.is_action_pressed("izquierda") or Input.is_action_pressed("derecha")):
		_tut_pasos["mover"] = true; cambio = true
	if not _tut_pasos["saltar"] and Input.is_action_just_pressed("saltar"):
		_tut_pasos["saltar"] = true; cambio = true
	if not _tut_pasos["atacar"] and Input.is_action_just_pressed("atacar"):
		_tut_pasos["atacar"] = true; cambio = true
	if not _tut_pasos["dash"] and Input.is_action_just_pressed("dash"):
		_tut_pasos["dash"] = true; cambio = true
	if not _tut_pasos["parry"] and Input.is_action_just_pressed("parry"):
		_tut_pasos["parry"] = true; cambio = true
	if not _tut_pasos["especial"] and Input.is_action_just_pressed("especial"):
		_tut_pasos["especial"] = true; cambio = true
	if not _tut_pasos["curar"] and Input.is_action_just_pressed("curar"):
		_tut_pasos["curar"] = true; cambio = true

	# Bajar un poco la vida una vez para que el jugador pueda probar la poción amarilla con E
	if not _tut_dano_prueba_hecho and _tut_pasos["especial"]:
		_tut_dano_prueba_hecho = true
		jugador.vida = min(jugador.vida, 650.0)
		jugador.vida_cambiada.emit(jugador.vida, jugador.max_vida)

	# Respawnear el muñeco de práctica si lo derrotó antes de terminar el tutorial
	if not is_instance_valid(_tut_muneco) and not _tut_pasos["especial"]:
		_tut_muneco = _spawn_enemigo("corredor", clamp(jugador.global_position.x + 280.0, 200.0, ancho_nivel - 300.0), suelo_y - 31.0)
		_tut_muneco.max_vida = 260.0
		_tut_muneco.vida = 260.0
		_tut_muneco.dano_contacto = 30.0

	if cambio:
		AudioSFX.reproducir("click", 0.1, -4.0)
		_actualizar_texto_tutorial()

func _actualizar_texto_tutorial():
	var marca = func(k): return "[OK]" if _tut_pasos[k] else "[  ]"
	var hechos = 0
	for k in _tut_pasos:
		if _tut_pasos[k]:
			hechos += 1
	label_tutorial.text = "%s A / D o Flechas — Moverse\n%s Espacio / W — Saltar (plataformas)\n%s Clic Izq / J — Atacar (combo x3)\n%s Shift / L — Dash / Esquiva\n%s C / K — Parry (bloquea y refleja)\n%s Q / Clic Der — Haz de Lux (especial)\n%s E — Tomar poción amarilla\nProgreso: %d / 7  —  Luego entra al Portal →" % [
		marca.call("mover"), marca.call("saltar"), marca.call("atacar"),
		marca.call("dash"), marca.call("parry"), marca.call("especial"),
		marca.call("curar"), hechos
	]

func _on_btn_saltar_tutorial_pressed():
	if _transicionando:
		return
	_transicionando = true
	AudioSFX.reproducir("click")
	DatosJuego.reiniciar_historia()
	DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")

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
	await get_tree().create_timer(0.55).timeout
	overlay_derrota.visible = true

func _on_btn_reintentar_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")

func _on_btn_menu_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.ir_a_escena("res://Escenas/menu_principal.tscn")
