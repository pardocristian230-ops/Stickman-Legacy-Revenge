extends Node

# Autoload: DatosJuego
# Contiene las estadísticas oficiales del documento STICKMAN LEGACY REVENGE
# y gestiona la progresión de historia, etapas, puntaje y configuración.

enum ModoJuego { HISTORIA, SELECCION_JEFE, HORDA, TUTORIAL }

var modo_actual: int = ModoJuego.HISTORIA
var es_tutorial: bool = false
var etapa_actual: int = 0
var puntaje: int = 0
var mejor_puntaje: int = 0
var combo_maximo: int = 0
var dano_recibido_total: float = 0.0
var parries_totales: int = 0
var tiempo_partida: float = 0.0
var espada_lux_activa: bool = false
var sonido_activo: bool = true

# Tabla de estadísticas exactas del PDF (página 8)
const STATS_PROTAGONISTA = {
	"nombre": "Hijo de Angust",
	"vida": 1000.0,
	"energia": 200.0,
	"defensa": 0.40,
	"velocidad_mov": 8.0,
	"velocidad_ataque": 6.0,
	"recup_energia": 15.0,
}

const ETAPAS = [
	{
		"id": "narvex",
		"nombre_jefe": "Narvex",
		"titulo_jefe": "Tajo Carmesí",
		"escenario": "Dominio Escarlata",
		"descripcion_jefe": "Elfo oscuro que blande una guadaña. Rápido, elegante y letal.",
		"historia_intro": "Tras el asesinato de Angust, sigues el rastro carmesí hasta el territorio de Narvex.\nDerrótalo para descubrir dónde se oculta Azrael.",
		"historia_victoria": "Narvex cae de rodillas: \"¿Eres... el hijo de Angust? Tu padre no murió sin luchar...\nKarvos ya sabe que sigues con vida. Te espera en el Bosque de la Agonía.\"",
		"fondo": "res://imagenes/fondos/dominio_escarlata.png",
		"suelo_y": 620.0,
		"fondo_offset_y": 0.0,
		"color_cielo": Color(0.14, 0.02, 0.05),
		"color_suelo": Color(0.16, 0.07, 0.09),
		"color_borde_suelo": Color(0.75, 0.12, 0.18),
		"color_acento": Color(0.95, 0.18, 0.25),
		"color_particula": Color(1.0, 0.30, 0.22),
		"vida": 1200.0,
		"energia": 250.0,
		"defensa": 0.20,
		"velocidad_mov": 10.0,
		"velocidad_ataque": 7.0,
		"recup_energia": 12.0,
		"habilidades": ["Control de Sangre", "Agujas Sanguíneas", "Danza Sangrienta", "Pacto de Sangre", "Veneno Necrótico"],
	},
	{
		"id": "karvos",
		"nombre_jefe": "Karvos",
		"titulo_jefe": "Inamovible",
		"escenario": "Bosque de la Agonía",
		"descripcion_jefe": "Gigante creado por Azrael. Blande una cadena de hierro con bola de púas.",
		"historia_intro": "La niebla del Bosque de la Agonía se estremece bajo los pasos de Karvos.\nAzrael lo envió para aplastar el legado de Angust.",
		"historia_victoria": "El coloso se derrumba entre raíces rotas. En el suelo encuentras un fragmento del sello\ndel Abismo de los Espejos... allí te aguarda la mano derecha de Azrael: Sysreth.",
		"fondo": "res://imagenes/fondos/2lugarpelea.png",
		"suelo_y": 592.0,
		"fondo_offset_y": 0.0,
		"color_cielo": Color(0.06, 0.09, 0.10),
		"color_suelo": Color(0.11, 0.14, 0.09),
		"color_borde_suelo": Color(0.45, 0.68, 0.28),
		"color_acento": Color(0.68, 0.76, 0.32),
		"color_particula": Color(0.65, 0.90, 0.45),
		"vida": 1800.0,
		"energia": 220.0,
		"defensa": 0.35,
		"velocidad_mov": 4.0,
		"velocidad_ataque": 2.5,
		"recup_energia": 10.0,
		"habilidades": ["Latigazo de Hierro", "Captura Brutal", "Torbellino de Metal", "Onda Mortal"],
	},
	{
		"id": "sysreth",
		"nombre_jefe": "Sysreth",
		"titulo_jefe": "Réplica Perfecta",
		"escenario": "Abismo de los Espejos",
		"descripcion_jefe": "Doppelgänger de espadas gemelas. Mano derecha de Azrael e imitador letal.",
		"historia_intro": "El cristal refleja tus propios miedos. Sysreth conoce la verdad oculta\nsobre la muerte de tu padre... y planea replicar cada uno de tus golpes.",
		"historia_victoria": "El espejo se quiebra: \"Angust entregó su vida para sellar la espada Lux...\nTómala, heredero. Solo su luz puede enfrentar a Azrael en la Arena del Fin.\"",
		"fondo": "res://imagenes/fondos/abismo_espejos.png",
		"suelo_y": 596.0,
		"fondo_offset_y": 0.0,
		"color_cielo": Color(0.04, 0.06, 0.16),
		"color_suelo": Color(0.08, 0.11, 0.22),
		"color_borde_suelo": Color(0.28, 0.78, 0.98),
		"color_acento": Color(0.35, 0.85, 1.0),
		"color_particula": Color(0.62, 0.85, 1.0),
		"vida": 1400.0,
		"energia": 300.0,
		"defensa": 0.25,
		"velocidad_mov": 9.0,
		"velocidad_ataque": 6.5,
		"recup_energia": 18.0,
		"habilidades": ["Réplica Física", "Robo de Habilidades", "Creación de Clones", "Imitación de Combate"],
	},
	{
		"id": "azrael",
		"nombre_jefe": "Azrael",
		"titulo_jefe": "El Fin de Todo",
		"escenario": "Arena del Fin",
		"descripcion_jefe": "Demonio y antagonista final. Portador de la Guadaña del Vacío.",
		"historia_intro": "Con la espada Lux ardiendo en tu mano, entras en la Arena del Fin.\nEs hora de vengar a Angust y poner fin a la oscuridad de Azrael.",
		"historia_victoria": "La Guadaña del Vacío se desvanece en cenizas doradas.\nLa verdad sale a la luz, la dignidad de tu familia ha sido restaurada\ny la espada Lux brilla de nuevo en tu mano.",
		"fondo": "res://imagenes/fondos/jefe final.png",
		"suelo_y": 644.0,
		"fondo_offset_y": 0.0,
		"color_cielo": Color(0.08, 0.03, 0.12),
		"color_suelo": Color(0.10, 0.07, 0.14),
		"color_borde_suelo": Color(0.95, 0.78, 0.30),
		"color_acento": Color(0.72, 0.32, 1.0),
		"color_particula": Color(1.0, 0.82, 0.35),
		"vida": 2500.0,
		"energia": 400.0,
		"defensa": 0.30,
		"velocidad_mov": 7.0,
		"velocidad_ataque": 5.0,
		"recup_energia": 22.0,
		"habilidades": ["Corte del Vacío", "Absorción de Esencia", "Ruptura Dimensional", "Lluvia de Destrucción", "Extinción Absoluta"],
	},
]

const HISTORIA_PROLOGO = "Angust, tu padre, fue asesinado por Azrael durante una lucha por el poder.\n\nTras años de entrenamiento, emprendes tu venganza para recuperar\nla dignidad de tu familia y el legado de tu padre: la espada Lux.\n\nTres guardianes protegen a Azrael: Narvex, Karvos y Sysreth.\n¡Derrótalos a todos y descubre la verdad!"

const PROGRESION_CALCULO = [
	"1. Cinemática (Salto parabólico): y(t) = y0 + vy*t + 0.5*g*t²",
	"2. Recarga logística de pociones: dc/dt = r · c · (1 - c)",
	"3. Decaimiento exponencial de racha: R(t) = R0 · e^(-0.35t)",
	"4. Movimiento armónico simple (Centinela): dv/dt = -ω² · (y - y0)",
	"5. Reducción proporcional por defensa: daño = base · (1 - defensa)",
]

func iniciar_tutorial():
	modo_actual = ModoJuego.TUTORIAL
	es_tutorial = true
	etapa_actual = 0
	puntaje = 0
	combo_maximo = 0
	dano_recibido_total = 0.0
	parries_totales = 0
	tiempo_partida = 0.0
	espada_lux_activa = false

func reiniciar_historia():
	modo_actual = ModoJuego.HISTORIA
	es_tutorial = false
	etapa_actual = 0
	puntaje = 0
	combo_maximo = 0
	dano_recibido_total = 0.0
	parries_totales = 0
	tiempo_partida = 0.0
	espada_lux_activa = false

func nombre_nivel_plataforma() -> String:
	# Nivel previo por jefe: 1-1, 2-1, 3-1, 4-1
	return "%d-1" % (etapa_actual + 1)

func nombre_nivel_jefe() -> String:
	# Jefe: 1-2, 2-2, 3-2, 4-2
	return "%d-2" % (etapa_actual + 1)

func iniciar_jefe(indice: int):
	modo_actual = ModoJuego.SELECCION_JEFE
	es_tutorial = false
	etapa_actual = clamp(indice, 0, ETAPAS.size() - 1)
	puntaje = 0
	combo_maximo = 0
	dano_recibido_total = 0.0
	parries_totales = 0
	tiempo_partida = 0.0
	espada_lux_activa = (etapa_actual >= 3)

func iniciar_horda():
	modo_actual = ModoJuego.HORDA
	es_tutorial = false
	puntaje = 0
	combo_maximo = 0
	tiempo_partida = 0.0
	espada_lux_activa = false

func obtener_etapa_actual() -> Dictionary:
	return ETAPAS[clamp(etapa_actual, 0, ETAPAS.size() - 1)]

func sumar_puntaje(cantidad: int):
	puntaje += cantidad
	if puntaje > mejor_puntaje:
		mejor_puntaje = puntaje

func registrar_combo(valor: int):
	if valor > combo_maximo:
		combo_maximo = valor

func formatear_tiempo(segundos: float) -> String:
	var total = int(max(0.0, segundos))
	var mins: int = floori(float(total) / 60.0)
	var segs: int = total % 60
	return "%02d:%02d" % [mins, segs]

func ir_a_escena(ruta: String):
	get_tree().paused = false
	# Diferir el cambio de escena para no quitar nodos físicos durante callbacks de física
	get_tree().call_deferred("change_scene_to_file", ruta)
