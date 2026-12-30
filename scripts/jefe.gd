extends CharacterBody2D

# Controlador unificado de los 4 jefes del PDF STICKMAN LEGACY REVENGE:
# 1. Narvex - Tajo Carmesí (Dominio Escarlata)
# 2. Karvos - Inamovible (Bosque de la Agonía)
# 3. Sysreth - Réplica Perfecta (Abismo de los Espejos)
# 4. Azrael - El Fin de Todo (Arena del Fin)

signal vida_cambiada(actual: float, maximo: float)
signal energia_cambiada(actual: float, maximo: float)
signal habilidad_activada(nombre: String)
signal fase2_activada()
signal jefe_derrotado()
signal solicitud_sacudida(intensidad: float)

const PROYECTIL_SCRIPT = preload("res://scripts/proyectil.gd")
const NUMERO_DANO_SCRIPT = preload("res://scripts/numero_dano.gd")
const ESCENA_ENEMIGO = preload("res://Escenas/enemigo.tscn")
const TEX_GUADANA = preload("res://imagenes/objetos/proyectil_guadana.png")
const TEX_DAGA = preload("res://imagenes/objetos/proyectil_daga.png")
const TEX_ONDA = preload("res://imagenes/objetos/onda_sismica.png")
const TEX_HAZ = preload("res://imagenes/objetos/proyectil_haz.png")
const TEX_PARTICULA = preload("res://imagenes/objetos/particula.png")

var datos_etapa: Dictionary = {}
var id_jefe: String = "narvex"
var max_vida: float = 1200.0
var vida: float = 1200.0
var max_energia: float = 250.0
var energia: float = 250.0
var defensa: float = 0.20
var vel_mov_stat: float = 10.0
var vel_ataque_stat: float = 7.0
var recup_energia: float = 12.0

var velocidad_px: float = 240.0
var gravedad: float = 1380.0
var fase: int = 1
var activo: bool = false
var derrotado: bool = false
var mirando_der: bool = false

var jugador = null
var limite_izq: float = 48.0
var limite_der: float = 1232.0
var suelo_y: float = 588.0

var _flash: float = 0.0
var _anim_t: float = 0.0
var _en_ataque: bool = false
var _cd_accion: float = 1.0
var _indice_patron: int = 0
var _telegrafiando: bool = false
var _color_acento: Color = Color(0.95, 0.18, 0.25)
var _estado_visual: String = "idle" # "idle", "carga", "slash", "salto", "giro", "cadena"
var _azrael_anim: String = "idle"
var _alcance_cadena: float = 0.0
var _clones_activos: Array = []

var _zona_dano: Area2D = null
var _cd_contacto: float = 0.0
var _sprite_anim: AnimatedSprite2D = null
var _usa_sprite: bool = false

const FRAMES_NARVEX = [
	"res://imagenes/narvex/Narvex_1.png",
	"res://imagenes/narvex/Narvex_2.png",
	"res://imagenes/narvex/narvex_3.png",
	"res://imagenes/narvex/narvex_4.png",
]

const FRAMES_KARVOS = [
	"res://imagenes/karvos/karvos_1.png",
	"res://imagenes/karvos/karvos_2.png",
	"res://imagenes/karvos/karvos_3.png",
	"res://imagenes/karvos/karvos_4.png",
	"res://imagenes/karvos/karvos_5.png",
	"res://imagenes/karvos/karvos_6.png",
	"res://imagenes/karvos/karvos_7.png",
	"res://imagenes/karvos/karvos_8.png",
	"res://imagenes/karvos/karvos_9.png",
	"res://imagenes/karvos/karvos_10.png",
	"res://imagenes/karvos/karvos_11.png",
	"res://imagenes/karvos/karvos_12.png",
	"res://imagenes/karvos/karvos_13.png",
	"res://imagenes/karvos/karvos_14.png",
	"res://imagenes/karvos/karvos_15.png",
]

func _ready():
	add_to_group("jefe")
	collision_layer = 1
	collision_mask = 2
	_zona_dano = get_node_or_null("ZonaDaño")
	if _zona_dano != null and not _zona_dano.body_entered.is_connected(_on_zona_dano_entered):
		_zona_dano.body_entered.connect(_on_zona_dano_entered)
	jugador = get_tree().get_first_node_in_group("jugador")

	_sprite_anim = AnimatedSprite2D.new()
	_sprite_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_anim.visible = false
	_sprite_anim.z_index = 2
	add_child(_sprite_anim)

const KARVOS_ANIMS = {
	"idle": {"fps": 4.5, "loop": true, "frames": ["k_01", "k_14", "k_15", "k_16", "k_02"]},
	"caminar": {"fps": 8.0, "loop": true, "frames": ["k_02", "k_06", "k_13", "k_05"]},
	"carga": {"fps": 6.0, "loop": true, "frames": ["k_04", "k_12", "k_03", "k_07"]},
	"ataque": {"fps": 13.0, "loop": true, "frames": ["k_03", "k_09", "k_10", "k_11", "k_16", "k_14"]},
	"giro": {"fps": 15.0, "loop": true, "frames": ["k_07", "k_09", "k_11", "k_16", "k_04"]},
	"salto": {"fps": 5.0, "loop": true, "frames": ["k_03", "k_09", "k_10"]},
}

func _cargar_sprite_jefe():
	_usa_sprite = false
	if _sprite_anim == null:
		return
	var lista: Array = []
	var fps: float = 6.0
	var esc: Vector2 = Vector2.ONE
	var offset_y: float = 0.0

	match id_jefe:
		"narvex":
			lista = FRAMES_NARVEX
			fps = 5.5
			esc = Vector2(1.9, 1.9)
			offset_y = -10.0
		"karvos":
			lista = FRAMES_KARVOS
			fps = 8.0
			esc = Vector2(1.65, 1.65)
			offset_y = -24.0
		"azrael":
			_cargar_sprite_azrael()
			return
		_:
			_sprite_anim.visible = false
			return

	var sf = SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_speed("idle", fps)
	sf.set_animation_loop("idle", true)
	var cargados = 0

	if id_jefe == "karvos":
		# Animaciones desde la nueva hoja karvos.jpeg separada en PNGs transparentes
		esc = Vector2(0.58, 0.58)
		offset_y = -26.31
		var total_nuevos = 0
		for nombre in KARVOS_ANIMS.keys():
			var cfg: Dictionary = KARVOS_ANIMS[nombre]
			if sf.has_animation(nombre):
				sf.remove_animation(nombre)
			sf.add_animation(nombre)
			sf.set_animation_speed(nombre, float(cfg["fps"]))
			sf.set_animation_loop(nombre, bool(cfg["loop"]))
			for clave in cfg["frames"]:
				var ruta_nueva = "res://imagenes/karvos/acciones/%s.png" % clave
				if ResourceLoader.exists(ruta_nueva):
					var tex_nueva = load(ruta_nueva)
					if tex_nueva != null:
						sf.add_frame(nombre, tex_nueva)
						total_nuevos += 1
		if total_nuevos > 0:
			cargados = sf.get_frame_count("idle")
		else:
			# Respaldo si la hoja nueva aun no se ha importado
			for anim_extra in ["caminar", "carga", "ataque", "giro", "salto"]:
				if sf.has_animation(anim_extra):
					sf.remove_animation(anim_extra)
			for ruta in lista:
				if ResourceLoader.exists(ruta):
					var tex = load(ruta)
					if tex != null:
						sf.add_frame("idle", tex)
						cargados += 1
	else:
		for ruta in lista:
			if ResourceLoader.exists(ruta):
				var tex = load(ruta)
				if tex != null:
					sf.add_frame("idle", tex)
					cargados += 1

	if cargados > 0:
		_sprite_anim.sprite_frames = sf
		_sprite_anim.scale = esc
		_sprite_anim.position = Vector2(0, offset_y)
		_sprite_anim.visible = true
		_sprite_anim.play("idle")
		_usa_sprite = true
	else:
		_sprite_anim.visible = false

# Animaciones de Azrael desde las 3 hojas de imagenes/azrael separadas en PNGs transparentes:
# Fase 1 usa la hoja del Segador acorazado (fase1/) y Fase 2 las formas carmesies del Vacio (fase2/).
const AZRAEL_ANIMS_F1 = {
	"idle": {"fps": 4.0, "loop": true, "count": 4},
	"caminar": {"fps": 6.5, "loop": true, "count": 4},
	"corte": {"fps": 15.0, "loop": true, "count": 5},
	"tajo": {"fps": 12.0, "loop": true, "count": 3},
	"giro": {"fps": 14.0, "loop": true, "count": 4},
	"onda": {"fps": 12.0, "loop": true, "count": 4},
	"carga": {"fps": 6.0, "loop": true, "count": 2},
	"ritual": {"fps": 9.0, "loop": true, "count": 3},
}

const AZRAEL_ANIMS_F2 = {
	"idle": {"fps": 4.0, "loop": true, "count": 2},
	"caminar": {"fps": 8.0, "loop": true, "count": 4},
	"corte": {"fps": 15.0, "loop": true, "count": 4},
	"tajo": {"fps": 14.0, "loop": true, "count": 4},
	"giro": {"fps": 14.0, "loop": true, "count": 4},
	"onda": {"fps": 14.0, "loop": true, "count": 4},
	"carga": {"fps": 5.0, "loop": true, "count": 2},
	"ritual": {"fps": 10.0, "loop": true, "count": 4},
}

const RUTAS_AZ_EFECTOS = [
	"res://imagenes/azrael/efectos/az_proy_1.png",
	"res://imagenes/azrael/efectos/az_proy_2.png",
	"res://imagenes/azrael/efectos/az_proy_3.png",
	"res://imagenes/azrael/efectos/az_proy_4.png",
	"res://imagenes/azrael/efectos/az_onda_vacio.png",
]

func _cargar_sprite_azrael():
	_azrael_anim = "idle"
	var sf = SpriteFrames.new()
	for fase_num in [1, 2]:
		var defs: Dictionary = AZRAEL_ANIMS_F1 if fase_num == 1 else AZRAEL_ANIMS_F2
		var carpeta = "res://imagenes/azrael/fase%d/" % fase_num
		for nombre in defs.keys():
			var cfg: Dictionary = defs[nombre]
			var anim = "f%d_%s" % [fase_num, nombre]
			sf.add_animation(anim)
			sf.set_animation_speed(anim, float(cfg["fps"]))
			sf.set_animation_loop(anim, bool(cfg["loop"]))
			for i in range(int(cfg["count"])):
				var ruta = "%s%s_%d.png" % [carpeta, nombre, i + 1]
				if ResourceLoader.exists(ruta):
					var tex = load(ruta)
					if tex != null:
						sf.add_frame(anim, tex)
			if sf.get_frame_count(anim) == 0:
				var idle_name = "f%d_idle" % fase_num
				if sf.has_animation(idle_name) and sf.get_frame_count(idle_name) > 0:
					for fi in range(sf.get_frame_count(idle_name)):
						sf.add_frame(anim, sf.get_frame_texture(idle_name, fi))

	if sf.get_frame_count("f1_idle") > 0:
		_sprite_anim.sprite_frames = sf
		_sprite_anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sprite_anim.scale = Vector2(1.1, 1.1)
		_sprite_anim.position = Vector2(0, -20.8)
		_sprite_anim.rotation = 0.0
		_sprite_anim.speed_scale = 1.0
		_sprite_anim.visible = true
		_sprite_anim.play("f1_idle")
		_usa_sprite = true
	else:
		_sprite_anim.visible = false

func _tex_az_proy(indice: int) -> Texture2D:
	if indice < 0 or indice >= RUTAS_AZ_EFECTOS.size():
		return null
	var ruta: String = RUTAS_AZ_EFECTOS[indice]
	if ResourceLoader.exists(ruta):
		return load(ruta)
	return null

# Si la textura de Azrael existe la asigna con su tinte; si no, deja el color/forma de respaldo.
func _cfg_proy_az(cfg: Dictionary, tex_idx: int, color_tinte: Color = Color.WHITE) -> Dictionary:
	var tex = _tex_az_proy(tex_idx)
	if tex != null:
		cfg["textura"] = tex
		cfg["color"] = color_tinte
	return cfg

func configurar_jefe(etapa: Dictionary):
	datos_etapa = etapa
	id_jefe = str(etapa.get("id", "narvex"))
	max_vida = float(etapa.get("vida", 1200.0))
	vida = max_vida
	max_energia = float(etapa.get("energia", 250.0))
	energia = max_energia
	defensa = float(etapa.get("defensa", 0.20))
	vel_mov_stat = float(etapa.get("velocidad_mov", 8.0))
	vel_ataque_stat = float(etapa.get("velocidad_ataque", 5.0))
	recup_energia = float(etapa.get("recup_energia", 12.0))
	_color_acento = etapa.get("color_acento", Color(0.95, 0.18, 0.25))

	# Escalar velocidad de movimiento según la tabla del PDF
	velocidad_px = 105.0 + vel_mov_stat * 21.0
	fase = 1
	_azrael_anim = "idle"
	derrotado = false
	_en_ataque = false
	_cd_accion = 1.15
	_indice_patron = 0

	# Ajustar tamaño de colisión para Karvos y Azrael
	var col = get_node_or_null("CollisionShape2D")
	var col_d = get_node_or_null("ZonaDaño/CollisionShape2D")
	if col != null and col.shape is RectangleShape2D:
		match id_jefe:
			"karvos":
				col.shape.size = Vector2(72, 114)
				col.position = Vector2(0, -14)
				if col_d != null and col_d.shape is RectangleShape2D:
					col_d.shape.size = Vector2(84, 118)
					col_d.position = Vector2(0, -14)
			"azrael":
				col.shape.size = Vector2(58, 108)
				col.position = Vector2(0, -10)
				if col_d != null and col_d.shape is RectangleShape2D:
					col_d.shape.size = Vector2(70, 114)
					col_d.position = Vector2(0, -10)
			_:
				col.shape.size = Vector2(46, 86)
				col.position = Vector2(0, 0)
				if col_d != null and col_d.shape is RectangleShape2D:
					col_d.shape.size = Vector2(56, 90)
					col_d.position = Vector2(0, 0)

	_cargar_sprite_jefe()
	vida_cambiada.emit(vida, max_vida)
	energia_cambiada.emit(energia, max_energia)
	queue_redraw()

func activar():
	activo = true

func _physics_process(delta):
	_anim_t += delta
	_flash = max(0.0, _flash - delta)
	_cd_contacto = max(0.0, _cd_contacto - delta)

	if derrotado:
		queue_redraw()
		return

	if jugador == null or not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("jugador")
		if jugador == null:
			return

	# Recuperación de energía del jefe según PDF
	if energia < max_energia:
		energia = min(max_energia, energia + recup_energia * delta)
		energia_cambiada.emit(energia, max_energia)

	# Gravedad
	if not is_on_floor():
		velocity.y = min(1150.0, velocity.y + gravedad * delta)

	if activo and not _en_ataque:
		var dx = jugador.global_position.x - global_position.x
		if abs(dx) > 10.0:
			mirando_der = dx > 0

		# Posicionamiento inteligente según jefe
		var dist_optima = 210.0
		match id_jefe:
			"karvos":
				dist_optima = 240.0
			"narvex":
				dist_optima = 200.0
			"sysreth":
				dist_optima = 185.0
			"azrael":
				dist_optima = 260.0

		if abs(dx) > dist_optima + 40.0:
			velocity.x = lerp(velocity.x, sign(dx) * velocidad_px, delta * 7.0)
		elif abs(dx) < dist_optima - 80.0 and id_jefe != "karvos":
			velocity.x = lerp(velocity.x, -sign(dx) * velocidad_px * 0.55, delta * 6.0)
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 8.0)

		_cd_accion -= delta
		if _cd_accion <= 0.0:
			_elegir_ataque()

	move_and_slide()
	global_position.x = clamp(global_position.x, limite_izq, limite_der)

	# Daño de contacto continuo si se superpone
	if activo and _zona_dano != null and _cd_contacto <= 0.0:
		for b in _zona_dano.get_overlapping_bodies():
			if b.is_in_group("jugador"):
				var d = 78.0 if id_jefe == "karvos" else 56.0
				if _estado_visual in ["slash", "giro", "cadena"]:
					d *= 1.35
				if b.has_method("recibir_daño"):
					b.recibir_daño(d, global_position.x)
				_cd_contacto = 0.72
				break

	_actualizar_sprite_anim()
	queue_redraw()

func _actualizar_sprite_anim():
	if _sprite_anim == null or not _usa_sprite:
		return
	_sprite_anim.visible = not derrotado
	if derrotado:
		return

	# Orientación: Narvex mira a la izquierda en su PNG original; Karvos mira a la derecha
	if id_jefe == "narvex":
		_sprite_anim.flip_h = mirando_der
	else:
		_sprite_anim.flip_h = not mirando_der

	# Destello al recibir daño o cargar ataque
	if _flash > 0.0:
		_sprite_anim.modulate = Color(2.5, 2.5, 2.5, 1.0)
	elif _telegrafiando:
		var pulso = 0.8 + 0.4 * sin(_anim_t * 28.0)
		_sprite_anim.modulate = Color(1.0 + 0.45 * _color_acento.r * pulso, 0.9 + 0.25 * _color_acento.g, 0.9 + 0.25 * _color_acento.b, 1.0)
	elif fase == 2:
		_sprite_anim.modulate = Color(1.18, 0.92, 0.95, 1.0)
	else:
		_sprite_anim.modulate = Color.WHITE

	# Animaciones especificas de Azrael (prefijadas f1_ y f2_ segun la fase)
	if id_jefe == "azrael" and _sprite_anim.sprite_frames != null and _sprite_anim.sprite_frames.has_animation("f1_idle"):
		var base = _azrael_anim
		if not _en_ataque:
			base = "caminar" if abs(velocity.x) > 25.0 else "idle"
		var anim_az = "f%d_%s" % [fase, base]
		if not _sprite_anim.sprite_frames.has_animation(anim_az):
			anim_az = "f%d_idle" % fase
		if _sprite_anim.animation != anim_az:
			_sprite_anim.play(anim_az)
		_sprite_anim.speed_scale = 1.0
		_sprite_anim.rotation = 0.0
		if fase == 2 and _flash <= 0.0 and not _telegrafiando:
			_sprite_anim.modulate = Color(1.08, 0.96, 1.06, 1.0)
		return

	# Animaciones especificas para Karvos con la hoja separada
	if id_jefe == "karvos" and _sprite_anim.sprite_frames != null and _sprite_anim.sprite_frames.has_animation("caminar"):
		var anim = "idle"
		match _estado_visual:
			"carga":
				anim = "carga"
			"slash", "cadena":
				anim = "ataque"
			"giro":
				anim = "giro"
			"salto":
				anim = "salto"
			_:
				anim = "caminar" if abs(velocity.x) > 25.0 else "idle"
		if _sprite_anim.animation != anim:
			_sprite_anim.play(anim)

		if _estado_visual in ["slash", "giro", "cadena"]:
			_sprite_anim.speed_scale = 1.15
			_sprite_anim.rotation = (0.08 if mirando_der else -0.08)
		elif anim == "caminar":
			_sprite_anim.speed_scale = 1.2
			_sprite_anim.rotation = (0.04 if mirando_der else -0.04)
		else:
			_sprite_anim.speed_scale = 1.0
			_sprite_anim.rotation = 0.0
		return

	# Velocidad e inclinación dinámica al atacar/moverse
	if _estado_visual in ["slash", "giro", "cadena"]:
		_sprite_anim.speed_scale = 2.0
		_sprite_anim.rotation = (0.14 if mirando_der else -0.14)
	elif abs(velocity.x) > 25.0:
		_sprite_anim.speed_scale = 1.45
		_sprite_anim.rotation = (0.06 if mirando_der else -0.06)
	else:
		_sprite_anim.speed_scale = 1.0
		_sprite_anim.rotation = 0.0

func _on_zona_dano_entered(body):
	if not activo or derrotado:
		return
	if body.is_in_group("jugador") and _cd_contacto <= 0.0:
		var d = 75.0 if id_jefe == "karvos" else 55.0
		if _estado_visual in ["slash", "giro", "cadena"]:
			d *= 1.35
		if body.has_method("recibir_daño"):
			body.recibir_daño(d, global_position.x)
		_cd_contacto = 0.72

func _cadencia_base() -> float:
	var c = clamp(2.15 - vel_ataque_stat * 0.14, 0.85, 2.0)
	if fase == 2:
		c *= 0.76
	return c

func _elegir_ataque():
	_en_ataque = true
	_indice_patron += 1
	var p: int = 0
	match id_jefe:
		"narvex":
			p = _indice_patron % (5 if fase == 2 else 4)
			if p == 0:
				await _narvex_agujas_sanguineas()
			elif p == 1:
				await _narvex_danza_sangrienta()
			elif p == 2:
				await _narvex_control_sangre()
			elif p == 3:
				await _narvex_veneno_necrotico()
			else:
				await _narvex_pacto_sangre()
		"karvos":
			p = _indice_patron % (4 if fase == 2 else 3)
			if p == 0:
				await _karvos_latigazo_hierro()
			elif p == 1:
				await _karvos_onda_mortal()
			elif p == 2:
				await _karvos_captura_brutal()
			else:
				await _karvos_torbellino_metal()
		"sysreth":
			p = _indice_patron % (4 if fase == 2 else 3)
			if p == 0:
				await _sysreth_replica_fisica()
			elif p == 1:
				await _sysreth_robo_habilidades()
			elif p == 2:
				await _sysreth_creacion_clones()
			else:
				await _sysreth_imitacion_combate()
		"azrael":
			if fase == 1:
				p = _indice_patron % 4
				if p == 0:
					await _azrael_corte_vacio()
				elif p == 1:
					await _azrael_ruptura_dimensional()
				elif p == 2:
					await _azrael_lluvia_destruccion()
				else:
					await _azrael_absorcion_esencia()
			else:
				p = _indice_patron % 5
				if p == 0:
					await _azrael_guadana_carmesi()
				elif p == 1:
					await _azrael_ruptura_dimensional()
				elif p == 2:
					await _azrael_lluvia_destruccion()
				elif p == 3:
					await _azrael_embestida_abismo()
				else:
					await _azrael_extincion_absoluta()

	if not derrotado:
		_azrael_anim = "idle"
		_estado_visual = "idle"
		_telegrafiando = false
		_alcance_cadena = 0.0
		_cd_accion = _cadencia_base()
		_en_ataque = false

func _telegrafo(nombre_hab: String, duracion: float):
	habilidad_activada.emit(nombre_hab)
	_telegrafiando = true
	_estado_visual = "carga"
	velocity.x = 0
	if jugador != null and is_instance_valid(jugador):
		mirando_der = jugador.global_position.x > global_position.x
	AudioSFX.reproducir("jefe_ataque", 0.08, -2.0)
	await get_tree().create_timer(duracion).timeout
	_telegrafiando = false

func _spawn_proyectil(cfg: Dictionary, pos: Vector2):
	var p = Area2D.new()
	p.set_script(PROYECTIL_SCRIPT)
	p.global_position = pos
	p.configurar(cfg)
	get_parent().add_child(p)

# ==================== NARVEX ====================

func _narvex_agujas_sanguineas():
	await _telegrafo("Agujas Sanguíneas", 0.42)
	if derrotado: return
	_estado_visual = "slash"
	var dir = 1.0 if mirando_der else -1.0
	var cant = 5 if fase == 2 else 3
	for i in range(cant):
		var vy = -210.0 - float(i) * 58.0
		var vx = dir * (310.0 + float(i) * 65.0)
		_spawn_proyectil({
			"trayectoria": "parabolico",
			"velocidad": Vector2(vx, vy),
			"dano": 68.0,
			"color": Color(0.96, 0.14, 0.24),
			"radio": 13.0,
			"gravedad": 660.0,
			"forma": "aguja",
			"vida_max": 3.0,
		}, global_position + Vector2(dir * 28.0, -24.0))
		await get_tree().create_timer(0.08).timeout
	await get_tree().create_timer(0.32).timeout

func _narvex_danza_sangrienta():
	await _telegrafo("Danza Sangrienta", 0.46)
	if derrotado: return
	_estado_visual = "slash"
	var repeticiones = 3 if fase == 2 else 2
	for r in range(repeticiones):
		if derrotado or jugador == null: return
		var dir = sign(jugador.global_position.x - global_position.x)
		if dir == 0.0: dir = -1.0
		mirando_der = dir > 0
		velocity.x = dir * 700.0
		AudioSFX.reproducir("espada", 0.12, 1.0)
		_emitir_particulas(_color_acento, 6)
		await get_tree().create_timer(0.22).timeout
		velocity.x = 0
		await get_tree().create_timer(0.14).timeout

func _narvex_control_sangre():
	await _telegrafo("Control de Sangre", 0.45)
	if derrotado: return
	_estado_visual = "slash"
	var dir = 1.0 if mirando_der else -1.0
	_spawn_proyectil({
		"trayectoria": "recto",
		"velocidad": Vector2(dir * (480.0 if fase == 1 else 580.0), 0),
		"dano": 92.0,
		"color": Color(0.92, 0.10, 0.22),
		"radio": 24.0,
		"forma": "guadana",
		"textura": TEX_GUADANA,
		"rotar": true,
		"vida_max": 3.2,
	}, global_position + Vector2(dir * 32.0, -6.0))
	solicitud_sacudida.emit(4.5)
	await get_tree().create_timer(0.38).timeout

func _narvex_veneno_necrotico():
	await _telegrafo("Veneno Necrótico", 0.45)
	if derrotado: return
	var dir = 1.0 if mirando_der else -1.0
	for i in range(3):
		_spawn_proyectil({
			"trayectoria": "armonico",
			"velocidad": Vector2(dir * 320.0, 0),
			"dano": 62.0,
			"color": Color(0.68, 0.18, 0.78),
			"radio": 16.0,
			"amplitud": 54.0,
			"frecuencia": 6.5 + float(i) * 1.1,
			"forma": "orbe",
			"vida_max": 3.8,
		}, global_position + Vector2(dir * 26.0, -18.0))
		await get_tree().create_timer(0.18).timeout
	await get_tree().create_timer(0.25).timeout

func _narvex_pacto_sangre():
	await _telegrafo("Pacto de Sangre", 0.60)
	if derrotado: return
	var cura = 90.0
	vida = min(max_vida, vida + cura)
	vida_cambiada.emit(vida, max_vida)
	_spawn_texto("+%d" % int(cura), Color(0.98, 0.22, 0.35), 1.2)
	_emitir_particulas(Color(0.98, 0.12, 0.28), 18)
	solicitud_sacudida.emit(6.5)
	# Lanza agujas en ambas direcciones
	for s in [-1.0, 1.0]:
		for i in range(2):
			_spawn_proyectil({
				"trayectoria": "parabolico",
				"velocidad": Vector2(s * (260.0 + float(i) * 140.0), -260.0 - float(i) * 80.0),
				"dano": 75.0,
				"color": Color(1.0, 0.18, 0.28),
				"radio": 14.0,
				"forma": "aguja",
			}, global_position + Vector2(0, -24.0))
	await get_tree().create_timer(0.45).timeout

# ==================== KARVOS ====================

func _karvos_latigazo_hierro():
	await _telegrafo("Latigazo de Hierro", 0.58)
	if derrotado: return
	_estado_visual = "cadena"
	var dir = 1.0 if mirando_der else -1.0
	AudioSFX.reproducir("impacto_pesado", 0.12, 1.5)
	var tw = get_tree().create_tween()
	tw.tween_property(self, "_alcance_cadena", 270.0, 0.16)
	tw.tween_callback(_golpear_con_cadena)
	tw.tween_interval(0.16)
	tw.tween_property(self, "_alcance_cadena", 0.0, 0.22)
	await tw.finished
	_spawn_proyectil({
		"trayectoria": "recto",
		"velocidad": Vector2(dir * 380.0, 0),
		"dano": 95.0,
		"color": Color(0.75, 0.80, 0.35),
		"radio": 16.0,
		"forma": "orbe",
		"vida_max": 0.45,
		"reflejable": false,
	}, global_position + Vector2(dir * 210.0, -8.0))
	await get_tree().create_timer(0.32).timeout

func _golpear_con_cadena():
	if derrotado or jugador == null or not is_instance_valid(jugador):
		return
	var dir = 1.0 if mirando_der else -1.0
	var punta_x = global_position.x + dir * 240.0
	var min_x = min(global_position.x, punta_x)
	var max_x = max(global_position.x, punta_x)
	if jugador.global_position.x >= min_x - 32.0 and jugador.global_position.x <= max_x + 32.0:
		if abs(jugador.global_position.y - global_position.y) < 92.0:
			if jugador.has_method("recibir_daño"):
				jugador.recibir_daño(115.0, global_position.x)
	solicitud_sacudida.emit(8.0)

func _karvos_onda_mortal():
	await _telegrafo("Onda Mortal", 0.65)
	if derrotado: return
	_estado_visual = "salto"
	velocity.y = -460.0
	await get_tree().create_timer(0.55).timeout
	velocity.y = 850.0
	await get_tree().create_timer(0.28).timeout
	solicitud_sacudida.emit(12.0)
	AudioSFX.reproducir("impacto_pesado", 0.08, 3.0)
	_emitir_particulas(Color(0.68, 0.82, 0.35), 18, Vector2(0, 34))

	for dir in [-1.0, 1.0]:
		_spawn_proyectil({
			"trayectoria": "onda_suelo",
			"velocidad": Vector2(dir * (400.0 if fase == 1 else 500.0), 0),
			"dano": 105.0,
			"color": Color(0.68, 0.88, 0.32),
			"radio": 26.0,
			"forma": "onda",
			"textura": TEX_ONDA,
			"reflejable": false,
			"vida_max": 2.8,
		}, Vector2(global_position.x + dir * 40.0, suelo_y - 26.0))
	await get_tree().create_timer(0.45).timeout

func _karvos_captura_brutal():
	await _telegrafo("Captura Brutal", 0.56)
	if derrotado: return
	_estado_visual = "giro"
	var dir = sign(jugador.global_position.x - global_position.x) if jugador != null else -1.0
	if dir == 0.0: dir = -1.0
	mirando_der = dir > 0
	velocity.x = dir * 470.0
	await get_tree().create_timer(0.58).timeout
	velocity.x = 0
	solicitud_sacudida.emit(6.5)
	await get_tree().create_timer(0.32).timeout

func _karvos_torbellino_metal():
	await _telegrafo("Torbellino de Metal", 0.60)
	if derrotado: return
	_estado_visual = "giro"
	for i in range(2):
		if derrotado or jugador == null: return
		var dir = sign(jugador.global_position.x - global_position.x)
		if dir == 0.0: dir = -1.0
		mirando_der = dir > 0
		velocity.x = dir * 560.0
		solicitud_sacudida.emit(5.0)
		_spawn_proyectil({
			"trayectoria": "onda_suelo",
			"velocidad": Vector2(-dir * 320.0, 0),
			"dano": 85.0,
			"color": Color(0.75, 0.90, 0.35),
			"radio": 20.0,
			"forma": "onda",
			"reflejable": false,
			"vida_max": 1.8,
		}, Vector2(global_position.x, suelo_y - 24.0))
		await get_tree().create_timer(0.44).timeout
		velocity.x = 0
		await get_tree().create_timer(0.20).timeout

# ==================== SYSRETH ====================

func _sysreth_replica_fisica():
	await _telegrafo("Réplica Física", 0.38)
	if derrotado: return
	_estado_visual = "slash"
	var reps = 3 if fase == 2 else 2
	for r in range(reps):
		if derrotado or jugador == null: return
		var dir = sign(jugador.global_position.x - global_position.x)
		if dir == 0.0: dir = -1.0
		mirando_der = dir > 0
		velocity.x = dir * 680.0
		AudioSFX.reproducir("espada", 0.16, 0.5)
		await get_tree().create_timer(0.20).timeout
		velocity.x = 0
		_spawn_proyectil({
			"trayectoria": "recto",
			"velocidad": Vector2(dir * 520.0, 0),
			"dano": 68.0,
			"color": Color(0.35, 0.88, 1.0),
			"radio": 15.0,
			"forma": "daga",
			"textura": TEX_DAGA,
		}, global_position + Vector2(dir * 28.0, -8.0))
		await get_tree().create_timer(0.16).timeout

func _sysreth_robo_habilidades():
	await _telegrafo("Robo de Habilidades", 0.44)
	if derrotado: return
	_estado_visual = "slash"
	var dir = 1.0 if mirando_der else -1.0
	AudioSFX.reproducir("especial", 0.14)
	_spawn_proyectil({
		"trayectoria": "recto",
		"velocidad": Vector2(dir * 610.0, 0),
		"dano": 110.0,
		"color": Color(0.38, 0.82, 1.0),
		"radio": 22.0,
		"forma": "haz",
		"textura": TEX_HAZ,
		"vida_max": 2.4,
	}, global_position + Vector2(dir * 32.0, -6.0))
	await get_tree().create_timer(0.42).timeout

func _sysreth_creacion_clones():
	await _telegrafo("Creación de Clones", 0.52)
	if derrotado: return
	# Limpiar referencias muertas
	_clones_activos = _clones_activos.filter(func(c): return is_instance_valid(c))
	if _clones_activos.size() >= (2 if fase == 2 else 1):
		await _sysreth_robo_habilidades()
		return
	var cant = 2 if (fase == 2 and _clones_activos.is_empty()) else 1
	for i in range(cant):
		var clon = ESCENA_ENEMIGO.instantiate()
		clon.tipo = "clon_espejo"
		var offset_x = -90.0 if i == 0 else 90.0
		clon.global_position = Vector2(clamp(global_position.x + offset_x, limite_izq + 30.0, limite_der - 30.0), suelo_y - 36.0)
		get_parent().add_child(clon)
		_clones_activos.append(clon)
	_emitir_particulas(Color(0.35, 0.90, 1.0), 16)
	await get_tree().create_timer(0.42).timeout

func _sysreth_imitacion_combate():
	await _telegrafo("Imitación de Combate", 0.42)
	if derrotado or jugador == null: return
	_emitir_particulas(Color(0.35, 0.90, 1.0), 14)
	# Destello espejo detrás del jugador
	var dest_x = clamp(jugador.global_position.x + (140.0 if jugador.global_position.x < 640.0 else -140.0), limite_izq + 24.0, limite_der - 24.0)
	global_position.x = dest_x
	mirando_der = jugador.global_position.x > global_position.x
	var dir = 1.0 if mirando_der else -1.0
	for i in range(2):
		_spawn_proyectil({
			"trayectoria": "armonico",
			"velocidad": Vector2(dir * 460.0, 0),
			"dano": 75.0,
			"color": Color(0.55, 0.72, 1.0),
			"radio": 16.0,
			"amplitud": 38.0,
			"frecuencia": 8.0,
			"forma": "daga",
			"textura": TEX_DAGA,
		}, global_position + Vector2(dir * 26.0, -14.0 + float(i) * 18.0))
		await get_tree().create_timer(0.14).timeout
	await get_tree().create_timer(0.32).timeout

# ==================== AZRAEL ====================
# Fase 1 (Segador acorazado, hoja B): Corte del Vacio, Ruptura Dimensional, Lluvia de Destruccion y Absorcion de Esencia.
# Fase 2 (Rey del Vacio carmesi, hojas A y C): Guadana Carmesi, Ruptura Doble, Lluvia de Meteoros, Embestida del Abismo y Extincion Absoluta.
# Indices de _tex_az_proy: 0=meteoro oro/carmesi, 1=meteoro oscuro, 2=orbe vacio, 3=orbe espectral, 4=onda dorada.

func _azrael_corte_vacio():
	_azrael_anim = "corte"
	await _telegrafo("Corte del Vacío", 0.46)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "slash"
	_azrael_anim = "corte"
	var dir = 1.0 if mirando_der else -1.0
	velocity.x = dir * 340.0
	AudioSFX.reproducir("especial", -0.15)
	_spawn_proyectil(_cfg_proy_az({
		"trayectoria": "recto",
		"velocidad": Vector2(dir * 530.0, 0),
		"dano": 110.0,
		"color": Color(0.78, 0.32, 1.0),
		"radio": 15.0,
		"forma": "orbe",
		"reflejable": true,
		"vida_max": 2.5,
	}, 4), global_position + Vector2(dir * 46.0, -12.0))
	solicitud_sacudida.emit(6.5)
	await get_tree().create_timer(0.22).timeout
	velocity.x = 0
	if derrotado:
		_azrael_anim = "idle"
		return
	_azrael_anim = "tajo"
	_spawn_proyectil({
		"trayectoria": "recto",
		"velocidad": Vector2(dir * 560.0, 0),
		"dano": 105.0,
		"color": Color(0.75, 0.25, 1.0),
		"radio": 22.0,
		"forma": "guadana",
		"textura": TEX_GUADANA,
		"rotar": true,
		"vida_max": 2.8,
	}, global_position + Vector2(dir * 36.0, -14.0))
	await get_tree().create_timer(0.28).timeout
	_azrael_anim = "idle"

func _azrael_ruptura_dimensional():
	_azrael_anim = "onda"
	await _telegrafo("Ruptura Dimensional" if fase == 1 else "Ruptura Dimensional Doble", 0.44 if fase == 2 else 0.50)
	if derrotado or jugador == null:
		_azrael_anim = "idle"
		return
	_estado_visual = "slash"
	var veces = 2 if fase == 2 else 1
	for intento in range(veces):
		if derrotado or jugador == null:
			modulate.a = 1.0
			_azrael_anim = "idle"
			return
		_emitir_particulas(Color(0.72, 0.28, 1.0) if fase == 1 else Color(1.0, 0.25, 0.40), 20)
		modulate.a = 0.15
		velocity.x = 0
		await get_tree().create_timer(0.20).timeout
		if derrotado or jugador == null:
			modulate.a = 1.0
			_azrael_anim = "idle"
			return
		var offset = -115.0 if jugador.mirando_derecha else 115.0
		if intento == 1:
			offset = -offset
		global_position.x = clamp(jugador.global_position.x + offset, limite_izq + 30.0, limite_der - 30.0)
		modulate.a = 1.0
		mirando_der = jugador.global_position.x > global_position.x
		_estado_visual = "slash"
		_azrael_anim = "onda"
		var dir = 1.0 if mirando_der else -1.0
		velocity.x = dir * 520.0
		AudioSFX.reproducir("impacto_pesado", 0.1, 2.0)
		solicitud_sacudida.emit(8.0)
		_emitir_particulas(Color(1.0, 0.80, 0.30), 14)
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "recto",
			"velocidad": Vector2(dir * (560.0 + float(intento) * 70.0), 0),
			"dano": 105.0,
			"color": Color(0.85, 0.35, 1.0),
			"radio": 14.0,
			"forma": "orbe",
			"reflejable": true,
			"vida_max": 2.2,
		}, 4, Color(1.0, 0.85, 1.15) if fase == 2 else Color.WHITE), global_position + Vector2(dir * 40.0, -14.0))
		await get_tree().create_timer(0.26).timeout
		velocity.x = 0
	_azrael_anim = "idle"

func _azrael_lluvia_destruccion():
	_azrael_anim = "carga"
	await _telegrafo("Lluvia de Destrucción" if fase == 1 else "Lluvia de Meteoros Carmesí", 0.55)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "carga"
	_azrael_anim = "carga"
	var cant = 8 if fase == 2 else 4
	var puntos: Array[float] = []
	for i in range(cant):
		var px = randf_range(limite_izq + 60.0, limite_der - 60.0)
		if i == 0 and jugador != null:
			px = clamp(jugador.global_position.x, limite_izq + 60.0, limite_der - 60.0)
		puntos.append(px)
		_crear_marca_peligro(px, 0.65)
	await get_tree().create_timer(0.55).timeout
	if derrotado:
		_azrael_anim = "idle"
		return
	_azrael_anim = "onda" if fase == 2 else "tajo"
	for i in range(puntos.size()):
		var px = puntos[i]
		var cfg = {
			"trayectoria": "lluvia",
			"velocidad": Vector2(0, 760.0 if fase == 2 else 680.0),
			"dano": 96.0 if fase == 2 else 92.0,
			"color": Color(0.95, 0.35, 1.0),
			"radio": 18.0,
			"forma": "orbe",
			"reflejable": false,
			"vida_max": 1.35,
		}
		_spawn_proyectil(_cfg_proy_az(cfg, (i % 2) if fase == 2 else 0), Vector2(px, 40.0 if fase == 2 else 50.0))
	solicitud_sacudida.emit(7.0)
	await get_tree().create_timer(0.45).timeout
	_azrael_anim = "idle"

func _crear_marca_peligro(px: float, dur: float):
	var rect = ColorRect.new()
	rect.color = Color(0.90, 0.22, 1.0, 0.32) if fase == 1 else Color(1.0, 0.18, 0.32, 0.34)
	rect.position = Vector2(px - 18.0, 120.0)
	rect.size = Vector2(36.0, suelo_y - 120.0)
	rect.z_index = -1
	get_parent().add_child(rect)
	var tw = get_tree().create_tween()
	tw.tween_property(rect, "color:a", 0.05, dur)
	tw.tween_callback(rect.queue_free)

func _azrael_absorcion_esencia():
	_azrael_anim = "ritual"
	await _telegrafo("Absorción de Esencia", 0.50)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "carga"
	_azrael_anim = "ritual"
	var dir = 1.0 if mirando_der else -1.0
	for i in range(4):
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "armonico",
			"velocidad": Vector2(dir * 350.0, 0),
			"dano": 72.0,
			"color": Color(1.0, 0.78, 0.28),
			"radio": 14.0,
			"amplitud": 54.0,
			"frecuencia": 5.5 + float(i) * 0.9,
			"forma": "orbe",
			"reflejable": true,
			"vida_max": 3.8,
		}, 0, Color(1.25, 0.85, 1.45)), global_position + Vector2(dir * 26.0, -24.0))
		await get_tree().create_timer(0.16).timeout
	await get_tree().create_timer(0.26).timeout
	_azrael_anim = "idle"

# FASE 2 EXCLUSIVO 1: Combo furioso de guadana carmesi (poses A11-A16) con abanico de guadañas/meteoros oscuros
func _azrael_guadana_carmesi():
	_azrael_anim = "carga"
	await _telegrafo("Guadaña Carmesí", 0.42)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "slash"
	_azrael_anim = "corte"
	for i in range(3):
		if derrotado or jugador == null:
			_azrael_anim = "idle"
			return
		mirando_der = jugador.global_position.x > global_position.x
		var dir = 1.0 if mirando_der else -1.0
		velocity.x = dir * 420.0
		AudioSFX.reproducir("especial", -0.12)
		solicitud_sacudida.emit(6.0)
		var vy = -65.0 if i == 0 else (65.0 if i == 2 else 0.0)
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "recto",
			"velocidad": Vector2(dir * (560.0 + float(i) * 45.0), vy),
			"dano": 108.0,
			"color": Color(1.0, 0.20, 0.32),
			"radio": 17.0,
			"forma": "guadana",
			"rotar": true,
			"reflejable": true,
			"vida_max": 2.8,
		}, 1, Color(1.55, 0.75, 0.85)), global_position + Vector2(dir * 40.0, -14.0))
		await get_tree().create_timer(0.18).timeout
		velocity.x = 0
		await get_tree().create_timer(0.08).timeout
	_azrael_anim = "idle"

# FASE 2 EXCLUSIVO 2: Embestida berserker del Abismo (poses bajas de giro A12/A14) y golpe sismico al terminar
func _azrael_embestida_abismo():
	_azrael_anim = "carga"
	await _telegrafo("Embestida del Abismo", 0.52)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "giro"
	_azrael_anim = "giro"
	var dir = 1.0 if mirando_der else -1.0
	velocity.x = dir * 880.0
	AudioSFX.reproducir("impacto_pesado", 0.1, 1.0)
	await get_tree().create_timer(0.32).timeout
	velocity.x = 0
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "slash"
	_azrael_anim = "onda"
	solicitud_sacudida.emit(11.0)
	_emitir_particulas(Color(1.0, 0.25, 0.4), 22)
	for d in [-1.0, 1.0]:
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "onda_suelo",
			"velocidad": Vector2(d * 520.0, 0),
			"dano": 115.0,
			"color": Color(1.0, 0.24, 0.38),
			"radio": 15.0,
			"forma": "onda",
			"reflejable": false,
			"vida_max": 2.8,
		}, 4, Color(1.45, 0.75, 0.85)), Vector2(global_position.x + d * 36.0, suelo_y - 24.0))
	await get_tree().create_timer(0.38).timeout
	_azrael_anim = "idle"

func _azrael_extincion_absoluta():
	_azrael_anim = "ritual"
	await _telegrafo("EXTINCIÓN ABSOLUTA", 0.78)
	if derrotado:
		_azrael_anim = "idle"
		return
	_estado_visual = "carga"
	_azrael_anim = "ritual"
	solicitud_sacudida.emit(14.0)
	AudioSFX.reproducir("fase2", 0.05, 2.0)
	_emitir_particulas(Color(1.0, 0.80, 0.28), 26)
	for dir in [-1.0, 1.0]:
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "onda_suelo",
			"velocidad": Vector2(dir * 500.0, 0),
			"dano": 120.0,
			"color": Color(0.88, 0.30, 1.0),
			"radio": 15.0,
			"forma": "onda",
			"reflejable": false,
			"vida_max": 3.0,
		}, 4, Color(1.25, 0.85, 1.35)), Vector2(global_position.x + dir * 40.0, suelo_y - 24.0))
	var puntos_ext: Array[float] = []
	for i in range(5):
		var px = 140.0 + float(i) * 245.0
		puntos_ext.append(px)
		_crear_marca_peligro(px, 0.55)
	await get_tree().create_timer(0.55).timeout
	if derrotado:
		_azrael_anim = "idle"
		return
	_azrael_anim = "onda"
	for px in puntos_ext:
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "lluvia",
			"velocidad": Vector2(0, 740.0),
			"dano": 98.0,
			"color": Color(1.0, 0.75, 0.25),
			"radio": 18.0,
			"forma": "orbe",
			"reflejable": false,
			"vida_max": 1.3,
		}, 0), Vector2(px, 50.0))
	await get_tree().create_timer(0.30).timeout
	if derrotado:
		_azrael_anim = "idle"
		return
	_azrael_anim = "corte"
	var dir_f = 1.0 if mirando_der else -1.0
	for i in range(3):
		_spawn_proyectil(_cfg_proy_az({
			"trayectoria": "recto",
			"velocidad": Vector2(dir_f * 600.0, -70.0 + float(i) * 70.0),
			"dano": 96.0,
			"color": Color(0.85, 0.25, 1.0),
			"radio": 15.0,
			"forma": "guadana",
			"rotar": true,
			"reflejable": true,
			"vida_max": 2.6,
		}, 3, Color(1.5, 0.85, 1.7)), global_position + Vector2(dir_f * 36.0, -16.0))
	await get_tree().create_timer(0.35).timeout
	_azrael_anim = "idle"

# ==================== DAÑO Y MUERTE ====================

func recibir_dano(dano: float, critico: bool = false):
	recibir_daño(dano, critico)

func recibir_daño(dano: float, critico: bool = false):
	if derrotado:
		return
	var mult_fase = 0.90 if fase == 2 else 1.0
	var dano_real = max(8.0, dano * (1.0 - defensa) * mult_fase)
	vida = max(0.0, vida - dano_real)
	_flash = 0.14
	vida_cambiada.emit(vida, max_vida)

	_spawn_texto("%d" % int(dano_real), Color(1.0, 0.88, 0.25) if critico else Color.WHITE, 1.32 if critico else 1.05)

	# Activar Fase 2 al bajar del 50% de vida
	if fase == 1 and vida > 0.0 and vida <= max_vida * 0.5:
		fase = 2
		AudioSFX.reproducir("fase2")
		solicitud_sacudida.emit(12.0)
		_emitir_particulas(_color_acento, 28)
		if id_jefe == "azrael":
			_azrael_anim = "idle"
			_color_acento = Color(0.95, 0.20, 0.42)
			_emitir_particulas(Color(1.0, 0.80, 0.28), 24)
			habilidad_activada.emit("¡FASE 2 — EL REY DEL VACÍO!")
		else:
			habilidad_activada.emit("¡FASE 2 — DESPERTAR!")
		fase2_activada.emit()

	if vida <= 0.0:
		derrotado = true
		activo = false
		_en_ataque = false
		velocity = Vector2.ZERO
		# Eliminar clones si quedan vivos
		for c in _clones_activos:
			if is_instance_valid(c):
				c.queue_free()
		_clones_activos.clear()
		DatosJuego.sumar_puntaje(1000 * (DatosJuego.etapa_actual + 1))
		AudioSFX.reproducir("victoria")
		_emitir_particulas(_color_acento, 36)
		solicitud_sacudida.emit(14.0)
		jefe_derrotado.emit()

func _spawn_texto(texto: String, color: Color, tamano: float = 1.0):
	var txt = Node2D.new()
	txt.set_script(NUMERO_DANO_SCRIPT)
	txt.global_position = global_position + Vector2(randf_range(-20.0, 20.0), -64.0)
	txt.configurar(texto, color, tamano)
	get_parent().add_child(txt)

func _emitir_particulas(color: Color, cantidad: int, offset_local: Vector2 = Vector2.ZERO):
	var base = global_position + offset_local
	for i in range(cantidad):
		var p = Sprite2D.new()
		p.texture = TEX_PARTICULA
		p.modulate = color
		p.global_position = base
		p.scale = Vector2.ONE * randf_range(1.0, 2.2)
		p.z_index = 25
		get_parent().add_child(p)
		var vel = Vector2(randf_range(-210.0, 210.0), randf_range(-240.0, 60.0))
		var tw = get_tree().create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "global_position", base + vel * 0.42, 0.42)
		tw.tween_property(p, "modulate:a", 0.0, 0.42)
		tw.tween_property(p, "scale", Vector2.ZERO, 0.42)
		tw.chain().tween_callback(p.queue_free)

# ==================== DIBUJO ARTÍSTICO PROCEDURAL ====================

func _draw():
	if derrotado:
		return

	var dir = 1.0 if mirando_der else -1.0
	var bob = sin(_anim_t * 4.5) * 3.5
	var paso = sin(_anim_t * 9.0) * (12.0 if abs(velocity.x) > 20.0 else 2.0)

	var cuerpo = Color(0.06, 0.05, 0.08)
	var acento = _color_acento
	if _flash > 0.0:
		cuerpo = Color.WHITE
		acento = Color.WHITE
	elif _telegrafiando:
		var pulso = 0.5 + 0.5 * sin(_anim_t * 28.0)
		draw_circle(Vector2(0, -14), 56.0 + pulso * 18.0, Color(acento.r, acento.g, acento.b, 0.25))

	# Aura de Fase 2
	if fase == 2 and _flash <= 0.0:
		var r_aura = 52.0 + sin(_anim_t * 8.0) * 6.0
		draw_circle(Vector2(0, -12), r_aura, Color(acento.r, acento.g, acento.b, 0.16))

	# Si el jefe usa sprites pixel-art propios (Narvex / Karvos), solo dibujamos efectos extra
	if _usa_sprite:
		if id_jefe == "karvos" and (_estado_visual in ["cadena", "giro"] or _alcance_cadena > 4.0):
			var mano_d = Vector2(dir * 26.0, -8.0)
			var bola_pos = mano_d + Vector2(dir * (52.0 + _alcance_cadena), 18.0)
			if _estado_visual == "giro":
				bola_pos = Vector2(0, -14) + Vector2(cos(_anim_t * 16.0), sin(_anim_t * 16.0)) * 96.0
			draw_line(mano_d, bola_pos, Color(0.62, 0.66, 0.70), 4.0)
			draw_circle(bola_pos, 18.0, Color(0.24, 0.26, 0.28))
			draw_arc(bola_pos, 18.0, 0, TAU, 16, acento, 2.5)
		if id_jefe == "azrael" and _estado_visual in ["slash", "giro"]:
			var col_tajo = Color(0.85, 0.35, 1.0, 0.60) if fase == 1 else Color(1.0, 0.22, 0.38, 0.68)
			var ang_c = 0.0 if mirando_der else PI
			draw_arc(Vector2(0, -12), 66.0, ang_c - 1.15, ang_c + 1.15, 20, col_tajo, 5.0)
		return

	match id_jefe:
		"narvex":
			_dibujar_narvex(dir, bob, paso, cuerpo, acento)
		"karvos":
			_dibujar_karvos(dir, bob, paso, cuerpo, acento)
		"sysreth":
			_dibujar_sysreth(dir, bob, paso, cuerpo, acento)
		"azrael":
			_dibujar_azrael(dir, bob, paso, cuerpo, acento)

func _dibujar_narvex(dir: float, bob: float, paso: float, cuerpo: Color, acento: Color):
	# Capa escarlata ondeante
	var ola = sin(_anim_t * 7.0) * 8.0
	var capa = PackedVector2Array([
		Vector2(-dir * 4, -18 + bob),
		Vector2(-dir * 42, 18 + ola),
		Vector2(-dir * 26, 36 + ola * 0.5),
		Vector2(-dir * 6, 16),
	])
	draw_colored_polygon(capa, Color(0.62, 0.06, 0.12, 0.92))

	# Cuerpo elfo oscuro estilizado
	draw_circle(Vector2(0, -30 + bob), 14.0, cuerpo)
	# Cuernos/orejas de elfo oscuro
	draw_line(Vector2(-dir * 6, -34 + bob), Vector2(-dir * 22, -44 + bob), acento, 3.5)
	draw_circle(Vector2(dir * 5, -31 + bob), 3.4, acento)
	draw_line(Vector2(0, -16 + bob), Vector2(0, 14 + bob), cuerpo, 6.5)
	# Piernas
	draw_line(Vector2(0, 14 + bob), Vector2(-10 + paso, 42), cuerpo, 5.5)
	draw_line(Vector2(0, 14 + bob), Vector2(10 - paso, 42), cuerpo, 5.5)
	# Brazos y Guadaña Carmesí
	var mano = Vector2(dir * 22, -4 + bob)
	draw_line(Vector2(0, -10 + bob), mano, cuerpo, 4.8)
	draw_line(Vector2(0, -10 + bob), Vector2(-dir * 16, 4 + bob), cuerpo, 4.5)
	var mango_ini = mano + Vector2(-dir * 24, 34)
	var mango_fin = mano + Vector2(dir * 28, -42)
	draw_line(mango_ini, mango_fin, Color(0.24, 0.08, 0.10), 4.5)
	draw_arc(mango_fin + Vector2(-dir * 10, 10), 28.0, -PI * 0.5 if dir > 0 else PI * 0.5, PI * 0.25 if dir > 0 else PI * 1.45, 16, acento, 5.5)
	draw_arc(mango_fin + Vector2(-dir * 10, 10), 26.0, -PI * 0.5 if dir > 0 else PI * 0.5, PI * 0.2 if dir > 0 else PI * 1.4, 14, Color.WHITE, 1.8)

func _dibujar_karvos(dir: float, bob: float, paso: float, cuerpo: Color, acento: Color):
	# Silueta colosal de gigante acorazado
	# Hombreras
	draw_circle(Vector2(-24, -36 + bob), 14.0, Color(0.16, 0.18, 0.15))
	draw_circle(Vector2(24, -36 + bob), 14.0, Color(0.16, 0.18, 0.15))
	draw_arc(Vector2(-24, -36 + bob), 14.0, 0, TAU, 16, acento, 2.5)
	draw_arc(Vector2(24, -36 + bob), 14.0, 0, TAU, 16, acento, 2.5)
	# Torso masivo
	draw_rect(Rect2(-22, -40 + bob, 44, 56), cuerpo)
	draw_circle(Vector2(0, -14 + bob), 8.0, acento) # núcleo genético
	# Cabeza pequeña amenazante
	draw_circle(Vector2(0, -56 + bob), 17.0, cuerpo)
	draw_rect(Rect2(dir * 2 - 4, -60 + bob, 10, 5), acento)
	# Piernas gruesas
	draw_line(Vector2(-12, 16 + bob), Vector2(-16 + paso * 0.7, 42), cuerpo, 12.0)
	draw_line(Vector2(12, 16 + bob), Vector2(16 - paso * 0.7, 42), cuerpo, 12.0)
	# Brazos
	draw_line(Vector2(-24, -26 + bob), Vector2(-34, 8 + bob), cuerpo, 10.0)
	var mano_d = Vector2(dir * 32, -8 + bob)
	draw_line(Vector2(dir * 24, -26 + bob), mano_d, cuerpo, 10.0)

	# Cadena de hierro con bola de púas
	var bola_pos = mano_d + Vector2(dir * (52.0 + _alcance_cadena), 18.0 + sin(_anim_t * 6.0) * 6.0)
	if _estado_visual == "giro":
		bola_pos = Vector2(0, -14) + Vector2(cos(_anim_t * 16.0), sin(_anim_t * 16.0)) * 78.0
	draw_line(mano_d, bola_pos, Color(0.55, 0.58, 0.62), 4.0)
	draw_circle(bola_pos, 18.0, Color(0.22, 0.24, 0.26))
	draw_arc(bola_pos, 18.0, 0, TAU, 16, acento, 2.5)
	for i in range(6):
		var ang = float(i) * TAU / 6.0 + _anim_t * 3.0
		var p1 = bola_pos + Vector2(cos(ang), sin(ang)) * 16.0
		var p2 = bola_pos + Vector2(cos(ang), sin(ang)) * 27.0
		draw_line(p1, p2, Color(0.85, 0.90, 0.85), 3.0)

func _dibujar_sysreth(dir: float, bob: float, paso: float, _cuerpo: Color, acento: Color):
	# Halo de espejo fragmentado detrás de la cabeza
	draw_arc(Vector2(0, -28 + bob), 24.0, 0, TAU, 10, Color(acento.r, acento.g, acento.b, 0.55), 2.5)
	# Cuerpo ágil doppelgänger
	draw_circle(Vector2(0, -30 + bob), 14.0, Color(0.08, 0.14, 0.28))
	draw_circle(Vector2(dir * 5, -31 + bob), 3.5, acento)
	draw_line(Vector2(0, -16 + bob), Vector2(0, 14 + bob), Color(0.08, 0.14, 0.28), 6.0)
	draw_line(Vector2(0, 14 + bob), Vector2(-10 + paso, 42), Color(0.08, 0.14, 0.28), 5.0)
	draw_line(Vector2(0, 14 + bob), Vector2(10 - paso, 42), Color(0.08, 0.14, 0.28), 5.0)
	# Espadas gemelas brillantes
	draw_line(Vector2(0, -10 + bob), Vector2(dir * 20, -2 + bob), Color(0.08, 0.14, 0.28), 4.5)
	draw_line(Vector2(dir * 18, -2 + bob), Vector2(dir * 46, -24 + bob), acento, 4.0)
	draw_line(Vector2(dir * 18, -2 + bob), Vector2(dir * 46, -24 + bob), Color.WHITE, 1.8)

	draw_line(Vector2(0, -10 + bob), Vector2(-dir * 18, 4 + bob), Color(0.08, 0.14, 0.28), 4.5)
	draw_line(Vector2(-dir * 16, 4 + bob), Vector2(-dir * 42, -14 + bob), Color(0.65, 0.45, 1.0), 4.0)
	draw_line(Vector2(-dir * 16, 4 + bob), Vector2(-dir * 42, -14 + bob), Color.WHITE, 1.8)

func _dibujar_azrael(dir: float, bob: float, paso: float, cuerpo: Color, acento: Color):
	# Enormes alas demoníacas del vacío
	var batir = sin(_anim_t * 3.8) * 12.0
	for s in [-1.0, 1.0]:
		var ala = PackedVector2Array([
			Vector2(s * 6, -22 + bob),
			Vector2(s * 76, -68 + bob + batir),
			Vector2(s * 96, -26 + bob + batir * 0.5),
			Vector2(s * 64, 4 + bob),
			Vector2(s * 12, -4 + bob),
		])
		draw_colored_polygon(ala, Color(0.16, 0.05, 0.26, 0.90))
		draw_polyline(ala, acento, 2.5)

	# Cuerpo demoníaco imponente
	draw_circle(Vector2(0, -48 + bob), 18.0, cuerpo)
	# Corona y cuernos dorados/púrpuras
	draw_line(Vector2(-10, -60 + bob), Vector2(-24, -84 + bob), Color(1.0, 0.80, 0.28), 4.5)
	draw_line(Vector2(10, -60 + bob), Vector2(24, -84 + bob), Color(1.0, 0.80, 0.28), 4.5)
	draw_circle(Vector2(dir * 6, -49 + bob), 4.2, Color(1.0, 0.82, 0.28))
	draw_line(Vector2(0, -30 + bob), Vector2(0, 12 + bob), cuerpo, 10.0)
	draw_line(Vector2(0, 12 + bob), Vector2(-14 + paso * 0.8, 42), cuerpo, 7.0)
	draw_line(Vector2(0, 12 + bob), Vector2(14 - paso * 0.8, 42), cuerpo, 7.0)
	# Brazos y Guadaña del Vacío
	var mano = Vector2(dir * 28, -14 + bob)
	draw_line(Vector2(0, -20 + bob), mano, cuerpo, 6.5)
	draw_line(Vector2(0, -20 + bob), Vector2(-dir * 24, 0 + bob), cuerpo, 6.0)
	var m_ini = mano + Vector2(-dir * 28, 48)
	var m_fin = mano + Vector2(dir * 38, -62)
	draw_line(m_ini, m_fin, Color(0.28, 0.14, 0.36), 5.5)
	draw_arc(m_fin + Vector2(-dir * 12, 16), 38.0, -PI * 0.5 if dir > 0 else PI * 0.5, PI * 0.3 if dir > 0 else PI * 1.5, 18, acento, 6.5)
	draw_arc(m_fin + Vector2(-dir * 12, 16), 35.0, -PI * 0.5 if dir > 0 else PI * 0.5, PI * 0.25 if dir > 0 else PI * 1.45, 16, Color(1.0, 0.85, 0.32), 2.5)
