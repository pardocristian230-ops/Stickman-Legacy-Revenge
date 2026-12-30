extends Node2D

# Escena principal de combate contra los 4 jefes.
# Configura automáticamente el fondo, paleta, partículas, HUD, intro narrativa,
# pausa, victoria por etapa, final del juego y derrota.

const ANCHO = 1280.0
const ALTO = 720.0
const TEX_PARTICULA = preload("res://imagenes/objetos/particula.png")

var suelo_y: float = 604.0

@onready var jugador = $Jugador
@onready var jefe = $Jefe
@onready var camara: Camera2D = $Camera2D
@onready var fondo_sprite: Sprite2D = $Fondo
@onready var fondo_color: ColorRect = $FondoColor
@onready var suelo_visual: ColorRect = $Suelo/ColorSuelo
@onready var borde_suelo: ColorRect = $Suelo/BordeSuelo

# HUD
@onready var barra_vida_j: ProgressBar = $Interfaz/PanelJugador/BarraVida
@onready var label_vida_j: Label = $Interfaz/PanelJugador/LabelVida
@onready var barra_energia_j: ProgressBar = $Interfaz/PanelJugador/BarraEnergia
@onready var label_energia_j: Label = $Interfaz/PanelJugador/LabelEnergia
@onready var label_botellas: Label = $Interfaz/PanelJugador/LabelBotellas
@onready var barra_carga_botella: ProgressBar = $Interfaz/PanelJugador/BarraCargaBotella
@onready var label_puntaje: Label = $Interfaz/PanelJugador/LabelPuntaje
@onready var label_combo: Label = $Interfaz/PanelJugador/LabelCombo

@onready var label_etapa: Label = $Interfaz/PanelJefe/LabelEtapa
@onready var label_nombre_jefe: Label = $Interfaz/PanelJefe/LabelNombre
@onready var barra_vida_b_lag: ProgressBar = $Interfaz/PanelJefe/BarraVidaLag
@onready var barra_vida_b: ProgressBar = $Interfaz/PanelJefe/BarraVida
@onready var barra_energia_b: ProgressBar = $Interfaz/PanelJefe/BarraEnergia
@onready var label_habilidad: Label = $Interfaz/LabelHabilidad

# Overlays
@onready var overlay_intro: ColorRect = $Interfaz/OverlayIntro
@onready var intro_etapa: Label = $Interfaz/OverlayIntro/VBox/LabelEtapaIntro
@onready var intro_titulo: Label = $Interfaz/OverlayIntro/VBox/LabelTituloIntro
@onready var intro_texto: Label = $Interfaz/OverlayIntro/VBox/LabelTextoIntro

@onready var overlay_pausa: ColorRect = $Interfaz/OverlayPausa
@onready var overlay_victoria: ColorRect = $Interfaz/OverlayVictoria
@onready var vict_titulo: Label = $Interfaz/OverlayVictoria/VBox/LabelTitulo
@onready var vict_texto: Label = $Interfaz/OverlayVictoria/VBox/LabelHistoria
@onready var vict_stats: Label = $Interfaz/OverlayVictoria/VBox/LabelStats
@onready var btn_siguiente: Button = $Interfaz/OverlayVictoria/VBox/Botones/BtnSiguiente

@onready var overlay_derrota: ColorRect = $Interfaz/OverlayDerrota
@onready var derr_stats: Label = $Interfaz/OverlayDerrota/VBox/LabelStats

var _etapa: Dictionary = {}
var _sacudida: float = 0.0
var _en_pelea: bool = false
var _timer_habilidad: float = 0.0
var _particulas_ambiente: Array = []

func _ready():
	_etapa = DatosJuego.obtener_etapa_actual()
	_configurar_escenario()
	_conectar_senales()
	_iniciar_ambiente()
	_mostrar_intro()

func _configurar_escenario():
	suelo_y = float(_etapa.get("suelo_y", 604.0))
	var fondo_offset_y = float(_etapa.get("fondo_offset_y", 0.0))
	fondo_color.color = _etapa["color_cielo"]
	suelo_visual.color = _etapa["color_suelo"]
	borde_suelo.color = _etapa["color_borde_suelo"]
	suelo_visual.visible = false
	borde_suelo.visible = false
	# Alinear colisión del suelo exactamente con el piso dibujado en el fondo
	suelo_visual.offset_top = suelo_y
	borde_suelo.offset_top = suelo_y
	borde_suelo.offset_bottom = suelo_y + 5.0
	$Suelo/CollisionShape2D.position = Vector2(640.0, suelo_y + 70.0)

	var ruta_fondo = str(_etapa.get("fondo", ""))
	if ResourceLoader.exists(ruta_fondo):
		var tex = load(ruta_fondo)
		if tex != null:
			fondo_sprite.texture = tex
			var sz = tex.get_size()
			fondo_sprite.centered = false
			fondo_sprite.modulate = Color.WHITE
			if _etapa["id"] in ["karvos", "azrael"]:
				# Pixel-art propio de 128 px de alto: filtro Nearest para máxima nitidez
				fondo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				fondo_sprite.scale = Vector2(ANCHO / sz.x, ALTO / sz.y)
				fondo_sprite.position = Vector2(0, fondo_offset_y)
			else:
				# Fondos panorámicos HD 16:9
				fondo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				fondo_sprite.scale = Vector2(ANCHO / sz.x, ALTO / sz.y)
				fondo_sprite.position = Vector2(0, fondo_offset_y)

	# Configurar límites del jugador y jefe
	jugador.limite_izq_arena = 32.0
	jugador.limite_der_arena = ANCHO - 32.0
	jugador.usar_limites_arena = true
	jugador.global_position = Vector2(210.0, suelo_y - 28.0)
	if DatosJuego.etapa_actual >= 3:
		DatosJuego.espada_lux_activa = true
	jugador.actualizar_arma_lux()
	jugador.set_bloqueado(true)

	jefe.limite_izq = 48.0
	jefe.limite_der = ANCHO - 48.0
	jefe.suelo_y = suelo_y
	jefe.global_position = Vector2(1010.0, suelo_y - 43.0)
	jefe.configurar_jefe(_etapa)

	# Configurar HUD inicial
	label_etapa.text = "NIVEL %s (JEFE)  -  %s" % [DatosJuego.nombre_nivel_jefe(), str(_etapa["escenario"]).to_upper()]
	label_nombre_jefe.text = "%s — %s" % [str(_etapa["nombre_jefe"]).to_upper(), str(_etapa["titulo_jefe"])]
	label_nombre_jefe.add_theme_color_override("font_color", _etapa["color_acento"])
	barra_vida_b.max_value = float(_etapa["vida"])
	barra_vida_b.value = float(_etapa["vida"])
	barra_vida_b_lag.max_value = float(_etapa["vida"])
	barra_vida_b_lag.value = float(_etapa["vida"])
	barra_energia_b.max_value = float(_etapa["energia"])
	barra_energia_b.value = float(_etapa["energia"])
	_actualizar_barra_jefe_color(_etapa["color_acento"])

	label_puntaje.text = "Puntaje: %d" % DatosJuego.puntaje
	label_combo.text = ""
	label_habilidad.text = ""
	overlay_pausa.visible = false
	overlay_victoria.visible = false
	overlay_derrota.visible = false

func _actualizar_barra_jefe_color(col: Color):
	var sb = StyleBoxFlat.new()
	sb.bg_color = col
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	barra_vida_b.add_theme_stylebox_override("fill", sb)

func _conectar_senales():
	label_botellas.text = "x%d" % jugador.botellas_amarillas
	barra_carga_botella.value = jugador.carga_botella
	jugador.vida_cambiada.connect(_on_vida_jugador)
	jugador.energia_cambiada.connect(_on_energia_jugador)
	jugador.botellas_cambiadas.connect(_on_botellas_jugador)
	jugador.carga_botella_cambiada.connect(_on_carga_botella)
	jugador.combo_cambiado.connect(_on_combo_jugador)
	jugador.jugador_murio.connect(_on_derrota)
	jugador.solicitud_sacudida.connect(_agregar_sacudida)
	jugador.parry_exitoso.connect(_on_hitstop_parry)

	jefe.vida_cambiada.connect(_on_vida_jefe)
	jefe.energia_cambiada.connect(_on_energia_jefe)
	jefe.habilidad_activada.connect(_on_habilidad_jefe)
	jefe.jefe_derrotado.connect(_on_victoria)
	jefe.solicitud_sacudida.connect(_agregar_sacudida)

func _iniciar_ambiente():
	var col_p = _etapa["color_particula"]
	for i in range(26):
		var s = Sprite2D.new()
		s.texture = TEX_PARTICULA
		s.modulate = Color(col_p.r, col_p.g, col_p.b, randf_range(0.18, 0.55))
		s.scale = Vector2.ONE * randf_range(0.45, 1.1)
		s.position = Vector2(randf_range(0, ANCHO), randf_range(0, suelo_y))
		s.z_index = -2
		add_child(s)
		_particulas_ambiente.append({
			"nodo": s,
			"vx": randf_range(-18.0, 26.0),
			"vy": randf_range(-42.0, -14.0),
		})

func _mostrar_intro():
	overlay_intro.visible = true
	overlay_intro.modulate.a = 1.0
	intro_etapa.text = "NIVEL %s (JEFE)  -  %s" % [DatosJuego.nombre_nivel_jefe(), str(_etapa["escenario"]).to_upper()]
	intro_titulo.text = "%s, %s" % [str(_etapa["nombre_jefe"]).to_upper(), str(_etapa["titulo_jefe"])]
	intro_titulo.add_theme_color_override("font_color", _etapa["color_acento"])
	intro_texto.text = str(_etapa["historia_intro"])

func _on_btn_luchar_pressed():
	AudioSFX.reproducir("click")
	var tw = get_tree().create_tween()
	tw.tween_property(overlay_intro, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		overlay_intro.visible = false
		_en_pelea = true
		jugador.set_bloqueado(false)
		jefe.activar()
	)

func _process(delta):
	if _en_pelea and not get_tree().paused:
		DatosJuego.tiempo_partida += delta
		label_puntaje.text = "Puntaje: %d" % DatosJuego.puntaje

	# Lag suave en la barra de vida del jefe
	if barra_vida_b_lag.value > barra_vida_b.value:
		barra_vida_b_lag.value = lerp(barra_vida_b_lag.value, barra_vida_b.value, min(1.0, delta * 3.8))

	# Ocultar texto de habilidad
	if _timer_habilidad > 0.0:
		_timer_habilidad -= delta
		label_habilidad.modulate.a = clamp(_timer_habilidad / 0.35, 0.0, 1.0)
		if _timer_habilidad <= 0.0:
			label_habilidad.text = ""

	# Sacudida de cámara
	if _sacudida > 0.0:
		_sacudida = max(0.0, _sacudida - delta * 26.0)
		camara.offset = Vector2(randf_range(-_sacudida, _sacudida), randf_range(-_sacudida, _sacudida))
	else:
		camara.offset = Vector2.ZERO

	# Partículas atmosféricas
	for item in _particulas_ambiente:
		var s: Sprite2D = item["nodo"]
		s.position.x += item["vx"] * delta
		s.position.y += item["vy"] * delta
		if s.position.y < -16.0:
			s.position.y = suelo_y + 8.0
			s.position.x = randf_range(0, ANCHO)
		if s.position.x < -16.0:
			s.position.x = ANCHO + 10.0
		elif s.position.x > ANCHO + 16.0:
			s.position.x = -10.0

func _unhandled_input(event):
	if event.is_action_pressed("pausa") and not overlay_victoria.visible and not overlay_derrota.visible and not overlay_intro.visible:
		_alternar_pausa()
	elif overlay_intro.visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("saltar")):
		_on_btn_luchar_pressed()

func _alternar_pausa():
	var nuevo = not get_tree().paused
	get_tree().paused = nuevo
	overlay_pausa.visible = nuevo
	AudioSFX.reproducir("click")

func _agregar_sacudida(intensidad: float):
	_sacudida = max(_sacudida, intensidad)

func _on_hitstop_parry():
	Engine.time_scale = 0.25
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0

func _on_vida_jugador(actual: float, maximo: float):
	barra_vida_j.max_value = maximo
	barra_vida_j.value = actual
	label_vida_j.text = "HP  %d / %d" % [int(actual), int(maximo)]

func _on_energia_jugador(actual: float, maximo: float):
	barra_energia_j.max_value = maximo
	barra_energia_j.value = actual
	label_energia_j.text = "EN  %d / %d" % [int(actual), int(maximo)]

func _on_botellas_jugador(actual: int, _maximo: int):
	label_botellas.text = "x%d" % actual

func _on_carga_botella(porcentaje: float):
	barra_carga_botella.value = porcentaje

func _on_combo_jugador(combo: int):
	if combo >= 2:
		label_combo.text = "COMBO x%d!" % combo
	else:
		label_combo.text = ""

func _on_vida_jefe(actual: float, maximo: float):
	barra_vida_b.max_value = maximo
	barra_vida_b.value = actual

func _on_energia_jefe(actual: float, maximo: float):
	barra_energia_b.max_value = maximo
	barra_energia_b.value = actual

func _on_habilidad_jefe(nombre: String):
	label_habilidad.text = "%s: %s" % [str(_etapa["nombre_jefe"]), nombre]
	label_habilidad.add_theme_color_override("font_color", _etapa["color_acento"])
	label_habilidad.modulate.a = 1.0
	_timer_habilidad = 1.35

func _on_victoria():
	_en_pelea = false
	jugador.set_bloqueado(true)
	if DatosJuego.etapa_actual == 2:
		DatosJuego.espada_lux_activa = true
		jugador.actualizar_arma_lux()

	await get_tree().create_timer(0.9).timeout
	overlay_victoria.visible = true
	var es_final = (DatosJuego.etapa_actual >= DatosJuego.ETAPAS.size() - 1)
	if DatosJuego.modo_actual == DatosJuego.ModoJuego.HISTORIA and not es_final:
		vict_titulo.text = "¡%s DERROTADO!" % str(_etapa["nombre_jefe"]).to_upper()
		btn_siguiente.text = "IR AL SIGUIENTE NIVEL"
	elif es_final and DatosJuego.modo_actual == DatosJuego.ModoJuego.HISTORIA:
		vict_titulo.text = "¡VICTORIA FINAL — LEGADO RESTAURADO!"
		btn_siguiente.text = "JUGAR DE NUEVO"
	else:
		vict_titulo.text = "¡%s DERROTADO!" % str(_etapa["nombre_jefe"]).to_upper()
		btn_siguiente.text = "REVANCHA"

	vict_texto.text = str(_etapa["historia_victoria"])
	vict_stats.text = "Puntaje: %d   |   Combo máx: %d   |   Parries: %d   |   Tiempo: %s" % [
		DatosJuego.puntaje,
		DatosJuego.combo_maximo,
		DatosJuego.parries_totales,
		DatosJuego.formatear_tiempo(DatosJuego.tiempo_partida),
	]

func _on_derrota():
	_en_pelea = false
	await get_tree().create_timer(0.6).timeout
	overlay_derrota.visible = true
	derr_stats.text = "Etapa: %s   |   Puntaje: %d   |   Combo máx: %d" % [
		str(_etapa["nombre_jefe"]),
		DatosJuego.puntaje,
		DatosJuego.combo_maximo,
	]

# Botones UI
func _on_btn_reanudar_pressed():
	_alternar_pausa()

func _on_btn_reintentar_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.ir_a_escena("res://Escenas/arena.tscn")

func _on_btn_menu_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.ir_a_escena("res://Escenas/menu_principal.tscn")

func _on_btn_siguiente_pressed():
	AudioSFX.reproducir("click")
	if DatosJuego.modo_actual == DatosJuego.ModoJuego.HISTORIA:
		if DatosJuego.etapa_actual < DatosJuego.ETAPAS.size() - 1:
			DatosJuego.etapa_actual += 1
			DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")
		else:
			DatosJuego.reiniciar_historia()
			DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")
	else:
		DatosJuego.ir_a_escena("res://Escenas/arena.tscn")
