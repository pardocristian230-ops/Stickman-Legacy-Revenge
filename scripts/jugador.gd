extends CharacterBody2D

# Jugador principal: Hijo de Angust
# Estadísticas exactas del PDF STICKMAN LEGACY REVENGE + mecánicas de Cálculo Diferencial.

signal vida_cambiada(actual: float, maximo: float)
signal energia_cambiada(actual: float, maximo: float)
signal botellas_cambiadas(actual: int, maximo: int)
signal carga_botella_cambiada(porcentaje: float)
signal combo_cambiado(combo: int)
signal especial_listo_cambiado(listo: bool)
signal jugador_murio()
signal solicitud_sacudida(intensidad: float)
signal parry_exitoso()

const PROYECTIL_SCRIPT = preload("res://scripts/proyectil.gd")
const NUMERO_DANO_SCRIPT = preload("res://scripts/numero_dano.gd")
const TEX_ESPADA_NORMAL = preload("res://imagenes/objetos/espada_jugador.png")
const TEX_ESPADA_LUX = preload("res://imagenes/objetos/espada_padre.png")
const TEX_TAJO = preload("res://imagenes/objetos/efecto_tajo.png")
const TEX_ESCUDO = preload("res://imagenes/objetos/escudo_parry.png")
const TEX_HAZ = preload("res://imagenes/objetos/proyectil_haz.png")
const TEX_PARTICULA = preload("res://imagenes/objetos/particula.png")

var max_vida: float = 1000.0
var vida: float = 1000.0
var max_energia: float = 200.0
var energia: float = 200.0
var defensa: float = 0.40 # 40% según PDF
var recup_energia: float = 15.0 # +15/s si no recibe daño
var velocidad: float = 340.0 # basado en vel_mov = 8
var fuerza_salto: float = -590.0
var gravedad: float = 1380.0

var botellas_amarillas: int = 1
var max_botellas: int = 5
var carga_botella: float = 0.0
var racha_combate: float = 0.0
var combo_actual: int = 0
var _timer_combo: float = 0.0

var mirando_derecha: bool = true
var puede_atacar: bool = true
var atacando: bool = false
var paso_combo: int = 0
var _timer_reset_combo_ataque: float = 0.0
var haciendo_dash: bool = false
var agachado: bool = false
var _cd_dash: float = 0.0
var haciendo_parry: bool = false
var _cd_parry: float = 0.0
var _invulnerable: float = 0.0
var _tiempo_sin_dano: float = 5.0
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _bloqueado: bool = false
var _muerto: bool = false
var _golpeados_en_swing: Array = []

var limite_izq_arena: float = -99999.0
var limite_der_arena: float = 99999.0
var usar_limites_arena: bool = false

var _ghost_timer: float = 0.0
var _anim_espada: float = 0.0
var _es_especial_anim: bool = false
var _timer_tajo: float = 0.0

@onready var zona_ataque: Area2D = $ZonaAtaque
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var sprite_arma: Sprite2D = null
var sprite_tajo: Sprite2D = null
var sprite_escudo: Sprite2D = null

func _ready():
	add_to_group("jugador")
	max_vida = float(DatosJuego.STATS_PROTAGONISTA["vida"])
	vida = max_vida
	max_energia = float(DatosJuego.STATS_PROTAGONISTA["energia"])
	energia = max_energia
	defensa = float(DatosJuego.STATS_PROTAGONISTA["defensa"])
	recup_energia = float(DatosJuego.STATS_PROTAGONISTA["recup_energia"])

	zona_ataque.monitoring = false
	zona_ataque.monitorable = false
	_crear_nodos_visuales()
	_cargar_animaciones_extra()
	_emitir_todo()

func _cargar_animaciones_extra():
	if sprite == null or sprite.sprite_frames == null:
		return
	var sf = sprite.sprite_frames
	var defs = {
		"agachado_idle": {"speed": 4.0, "loop": true, "frames": ["agachado_08"]},
		"agachado": {"speed": 9.0, "loop": true, "frames": ["agachado_09", "agachado_10", "agachado_13", "agachado_10"]},
		"dash": {"speed": 44.0, "loop": false, "frames": ["agachado_01", "agachado_02", "agachado_03", "agachado_04", "agachado_05", "agachado_06", "agachado_07", "agachado_08"]},
	}
	for nombre in defs.keys():
		var cfg: Dictionary = defs[nombre]
		var texturas: Array = []
		for clave in cfg["frames"]:
			var ruta = "res://imagenes/prota/%s.png" % clave
			if ResourceLoader.exists(ruta):
				var tex = load(ruta)
				if tex != null:
					texturas.append(tex)
		if texturas.is_empty():
			continue
		if sf.has_animation(nombre):
			sf.remove_animation(nombre)
		sf.add_animation(nombre)
		sf.set_animation_speed(nombre, float(cfg["speed"]))
		sf.set_animation_loop(nombre, bool(cfg["loop"]))
		for tex in texturas:
			sf.add_frame(nombre, tex)

func _crear_nodos_visuales():
	sprite_arma = Sprite2D.new()
	sprite_arma.texture = TEX_ESPADA_LUX if DatosJuego.espada_lux_activa else TEX_ESPADA_NORMAL
	sprite_arma.scale = Vector2(2.2, 2.2)
	sprite_arma.position = Vector2(18, -2)
	sprite_arma.rotation = 0.45
	sprite_arma.z_index = 2
	add_child(sprite_arma)

	sprite_tajo = Sprite2D.new()
	sprite_tajo.texture = TEX_TAJO
	sprite_tajo.scale = Vector2(3.4, 3.4)
	sprite_tajo.position = Vector2(38, -2)
	sprite_tajo.visible = false
	sprite_tajo.z_index = 5
	add_child(sprite_tajo)

	sprite_escudo = Sprite2D.new()
	sprite_escudo.texture = TEX_ESCUDO
	sprite_escudo.scale = Vector2(2.6, 2.6)
	sprite_escudo.position = Vector2(20, -2)
	sprite_escudo.modulate = Color(0.55, 0.92, 1.0, 0.92)
	sprite_escudo.visible = false
	sprite_escudo.z_index = 6
	add_child(sprite_escudo)

func actualizar_arma_lux():
	if sprite_arma != null:
		sprite_arma.texture = TEX_ESPADA_LUX if DatosJuego.espada_lux_activa else TEX_ESPADA_NORMAL
		if DatosJuego.espada_lux_activa:
			sprite_arma.modulate = Color(1.15, 1.05, 0.72)
		else:
			sprite_arma.modulate = Color.WHITE

func _emitir_todo():
	vida_cambiada.emit(vida, max_vida)
	energia_cambiada.emit(energia, max_energia)
	botellas_cambiadas.emit(botellas_amarillas, max_botellas)
	carga_botella_cambiada.emit(carga_botella)
	combo_cambiado.emit(combo_actual)
	especial_listo_cambiado.emit(energia >= 50.0)

func set_bloqueado(estado: bool):
	_bloqueado = estado
	if estado:
		velocity.x = 0

func _physics_process(delta):
	if _muerto:
		return

	# Actualizar temporizadores
	_invulnerable = max(0.0, _invulnerable - delta)
	_cd_dash = max(0.0, _cd_dash - delta)
	_cd_parry = max(0.0, _cd_parry - delta)
	_tiempo_sin_dano += delta
	_timer_reset_combo_ataque = max(0.0, _timer_reset_combo_ataque - delta)
	if _timer_reset_combo_ataque <= 0.0:
		paso_combo = 0

	if combo_actual > 0:
		_timer_combo -= delta
		if _timer_combo <= 0.0:
			combo_actual = 0
			combo_cambiado.emit(0)

	# Decaimiento exponencial de racha de combate: R(t) = R0 * e^(-0.35t)
	racha_combate = max(0.0, racha_combate * exp(-0.35 * delta))

	# Recarga logística de botellas amarillas: dc/dt = r * c * (1 - c)
	if botellas_amarillas < max_botellas:
		var c = clamp(carga_botella / 100.0, 0.0, 0.999)
		var factor_logistico = max(0.18, 4.0 * c * (1.0 - c))
		var tasa = 0.35 + (0.6 + 1.2 * racha_combate) * factor_logistico
		sumar_carga_botella(tasa * delta)

	# Recuperación de energía (+15/s solo si no recibe daño recientemente, según PDF)
	if _tiempo_sin_dano >= 1.15 and energia < max_energia:
		energia = min(max_energia, energia + recup_energia * delta)
		energia_cambiada.emit(energia, max_energia)
		especial_listo_cambiado.emit(energia >= 50.0)

	# Gravedad
	if not is_on_floor():
		velocity.y = min(1100.0, velocity.y + gravedad * delta)
		_coyote_timer = max(0.0, _coyote_timer - delta)
	else:
		_coyote_timer = 0.11

	if _bloqueado:
		velocity.x = lerp(velocity.x, 0.0, delta * 10.0)
		move_and_slide()
		_actualizar_visuales(delta, 0.0)
		return

	# Salto con buffer y coyote time
	if Input.is_action_just_pressed("saltar"):
		_jump_buffer = 0.12
	else:
		_jump_buffer = max(0.0, _jump_buffer - delta)

	if _jump_buffer > 0.0 and _coyote_timer > 0.0 and not haciendo_dash:
		velocity.y = fuerza_salto
		_coyote_timer = 0.0
		_jump_buffer = 0.0
		AudioSFX.reproducir("salto")
		_emitir_particulas(Color(0.85, 0.85, 0.9), 5, Vector2(0, 24))

	# Movimiento horizontal
	agachado = Input.is_action_pressed("abajo") and is_on_floor() and not haciendo_dash
	var direccion = Input.get_axis("izquierda", "derecha")
	if not haciendo_dash:
		var vel_obj = direccion * velocidad
		if haciendo_parry:
			vel_obj *= 0.35
		if agachado:
			vel_obj *= 0.45
		velocity.x = lerp(velocity.x, vel_obj, min(1.0, delta * 18.0))
	else:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_crear_rastro_dash()
			_ghost_timer = 0.035

	if direccion > 0.1 and not atacando:
		mirando_derecha = true
	elif direccion < -0.1 and not atacando:
		mirando_derecha = false

	# Dash / Esquiva
	if Input.is_action_just_pressed("dash") and not haciendo_dash and _cd_dash <= 0.0:
		if energia >= 15.0:
			energia -= 15.0
			energia_cambiada.emit(energia, max_energia)
			hacer_dash()

	# Parry / Bloqueo
	if Input.is_action_just_pressed("parry") and not haciendo_parry and _cd_parry <= 0.0:
		hacer_parry()

	# Curarse con botella amarilla
	if Input.is_action_just_pressed("curar"):
		tomar_botella()

	# Ataque básico (combo 3 golpes)
	if Input.is_action_just_pressed("atacar") and puede_atacar and not haciendo_parry:
		atacar()

	# Habilidad especial: Haz de Lux (cuesta 50 energía)
	if Input.is_action_just_pressed("especial") and puede_atacar and not haciendo_parry:
		if energia >= 50.0:
			ataque_especial()
		else:
			_spawn_texto("Sin Energía", Color(0.55, 0.85, 1.0), 0.85)

	move_and_slide()

	if usar_limites_arena:
		global_position.x = clamp(global_position.x, limite_izq_arena, limite_der_arena)

	_actualizar_visuales(delta, direccion)

func _actualizar_visuales(delta: float, direccion: float):
	var sign_dir = 1.0 if mirando_derecha else -1.0
	sprite.flip_h = not mirando_derecha
	zona_ataque.position.x = sign_dir * 38.0

	var sf = sprite.sprite_frames
	var usa_agachado = sf != null and sf.has_animation("agachado") and sf.get_frame_count("agachado") > 0
	var usa_dash = sf != null and sf.has_animation("dash") and sf.get_frame_count("dash") > 0

	if haciendo_dash and usa_dash:
		if sprite.animation != "dash":
			sprite.play("dash")
		sprite.speed_scale = 1.0
		sprite.position.y = -2.48
	elif agachado and usa_agachado and not atacando:
		if abs(direccion) > 0.1:
			if sprite.animation != "agachado":
				sprite.play("agachado")
			sprite.speed_scale = 1.0
		else:
			if sprite.animation != "agachado_idle":
				sprite.play("agachado_idle")
			sprite.speed_scale = 1.0
		sprite.position.y = -2.48
	else:
		sprite.position.y = 0.0
		if abs(direccion) > 0.1 and is_on_floor():
			if sprite.animation != "caminar":
				sprite.play("caminar")
			sprite.speed_scale = 1.65
		else:
			if sprite.animation != "idle":
				sprite.play("idle")
			sprite.speed_scale = 1.0

	if sprite_arma != null:
		sprite_arma.flip_h = not mirando_derecha
		if atacando:
			_anim_espada += delta * 18.0
			sprite_arma.position = Vector2(sign_dir * 26.0, -4.0 + sin(_anim_espada) * 8.0)
			sprite_arma.rotation = sign_dir * (lerp(-1.2, 1.5, clamp(_anim_espada * 0.5, 0.0, 1.0)))
		else:
			var bob = sin(Time.get_ticks_msec() * 0.005) * 2.5
			sprite_arma.position = Vector2(sign_dir * 16.0, 1.0 + bob + (9.0 if agachado else 0.0))
			sprite_arma.rotation = sign_dir * 0.55

	if _timer_tajo > 0.0:
		_timer_tajo -= delta
		sprite_tajo.visible = true
		sprite_tajo.position = Vector2(sign_dir * 48.0, -2.0)
		sprite_tajo.flip_h = not mirando_derecha
		sprite_tajo.modulate = Color(1.0, 0.88, 0.35, _timer_tajo / 0.16) if (DatosJuego.espada_lux_activa or _es_especial_anim) else Color(1.0, 1.0, 1.0, _timer_tajo / 0.16)
	elif sprite_tajo != null:
		sprite_tajo.visible = false

	if sprite_escudo != null:
		sprite_escudo.visible = haciendo_parry
		sprite_escudo.position = Vector2(sign_dir * 24.0, -2.0)

	# Parpadeo durante invulnerabilidad tras daño
	if _invulnerable > 0.0 and not haciendo_dash:
		sprite.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.04)
	else:
		sprite.modulate.a = 1.0

func hacer_dash():
	haciendo_dash = true
	_cd_dash = 0.52
	_invulnerable = max(_invulnerable, 0.24)
	velocity.y = 0
	var sign_dir = 1.0 if mirando_derecha else -1.0
	velocity.x = sign_dir * 760.0
	_ghost_timer = 0.0
	AudioSFX.reproducir("dash")
	_emitir_particulas(Color(0.95, 0.25, 0.35), 7)
	await get_tree().create_timer(0.16).timeout
	haciendo_dash = false

func _crear_rastro_dash():
	var ghost = Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.flip_h = sprite.flip_h
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.modulate = Color(0.95, 0.22, 0.35, 0.5) if not DatosJuego.espada_lux_activa else Color(1.0, 0.85, 0.3, 0.55)
	ghost.z_index = -1
	get_parent().add_child(ghost)
	var tw = get_tree().create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.20)
	tw.tween_callback(ghost.queue_free)

func hacer_parry():
	haciendo_parry = true
	_cd_parry = 0.48
	AudioSFX.reproducir("espada", 0.1, -6.0)
	await get_tree().create_timer(0.30).timeout
	haciendo_parry = false

func sumar_carga_botella(cantidad: float):
	if botellas_amarillas >= max_botellas:
		carga_botella = 0.0
		carga_botella_cambiada.emit(0.0)
		return
	carga_botella += cantidad
	while carga_botella >= 100.0 and botellas_amarillas < max_botellas:
		carga_botella -= 100.0
		botellas_amarillas += 1
		botellas_cambiadas.emit(botellas_amarillas, max_botellas)
		_spawn_texto("+1 Poción", Color(1.0, 0.85, 0.25), 0.95)
	carga_botella_cambiada.emit(carga_botella)

func tomar_botella():
	if botellas_amarillas > 0 and vida < max_vida:
		botellas_amarillas -= 1
		var cura = 180.0
		vida = min(max_vida, vida + cura)
		botellas_cambiadas.emit(botellas_amarillas, max_botellas)
		vida_cambiada.emit(vida, max_vida)
		AudioSFX.reproducir("curar")
		_spawn_texto("+%d" % int(cura), Color(0.35, 1.0, 0.45), 1.15)
		_emitir_particulas(Color(1.0, 0.85, 0.25), 14)

func atacar():
	puede_atacar = false
	atacando = true
	_es_especial_anim = false
	_anim_espada = 0.0
	_timer_tajo = 0.16
	_golpeados_en_swing.clear()
	paso_combo = (paso_combo % 3) + 1
	_timer_reset_combo_ataque = 0.72

	AudioSFX.reproducir("espada", 0.12)
	zona_ataque.monitoring = true
	# pequeño impulso hacia adelante para mejor sensación
	var sign_dir = 1.0 if mirando_derecha else -1.0
	velocity.x += sign_dir * 85.0

	await get_tree().create_timer(0.14).timeout
	zona_ataque.monitoring = false
	atacando = false
	await get_tree().create_timer(0.12 if paso_combo < 3 else 0.22).timeout
	puede_atacar = true

func ataque_especial():
	puede_atacar = false
	atacando = true
	_es_especial_anim = true
	_anim_espada = 0.0
	_timer_tajo = 0.22
	energia = max(0.0, energia - 50.0)
	energia_cambiada.emit(energia, max_energia)
	especial_listo_cambiado.emit(energia >= 50.0)

	AudioSFX.reproducir("especial")
	solicitud_sacudida.emit(5.0)
	_emitir_particulas(Color(1.0, 0.86, 0.30), 12)

	var p = Area2D.new()
	p.set_script(PROYECTIL_SCRIPT)
	var sign_dir = 1.0 if mirando_derecha else -1.0
	p.global_position = global_position + Vector2(sign_dir * 34.0, -4.0)
	var dmg = 125.0 if DatosJuego.espada_lux_activa else 95.0
	p.configurar({
		"trayectoria": "recto",
		"velocidad": Vector2(sign_dir * 660.0, 0.0),
		"dano": dmg,
		"equipo": "jugador",
		"color": Color(1.0, 0.85, 0.28) if DatosJuego.espada_lux_activa else Color(0.95, 0.92, 0.55),
		"radio": 20.0,
		"vida_max": 2.0,
		"perforante": true,
		"reflejable": false,
		"forma": "haz",
		"textura": TEX_HAZ,
	})
	get_parent().add_child(p)

	await get_tree().create_timer(0.24).timeout
	atacando = false
	await get_tree().create_timer(0.20).timeout
	puede_atacar = true

func _on_zona_ataque_body_entered(body):
	if body in _golpeados_en_swing:
		return
	if body.is_in_group("enemigo") or body.is_in_group("jefe"):
		_golpeados_en_swing.append(body)
		var base_dmg = 32.0
		if paso_combo == 2:
			base_dmg = 42.0
		elif paso_combo == 3:
			base_dmg = 62.0
		if DatosJuego.espada_lux_activa:
			base_dmg *= 1.18

		if body.has_method("recibir_daño"):
			body.recibir_daño(base_dmg, paso_combo == 3)
		elif body.has_method("recibir_dano"):
			body.recibir_dano(base_dmg, paso_combo == 3)

		combo_actual += 1
		_timer_combo = 2.6
		DatosJuego.registrar_combo(combo_actual)
		combo_cambiado.emit(combo_actual)
		DatosJuego.sumar_puntaje(25 * paso_combo)

		racha_combate = min(3.5, racha_combate + 0.5)
		sumar_carga_botella(4.0)
		energia = min(max_energia, energia + 12.0)
		energia_cambiada.emit(energia, max_energia)
		especial_listo_cambiado.emit(energia >= 50.0)
		solicitud_sacudida.emit(3.5 if paso_combo < 3 else 7.0)
		AudioSFX.reproducir("impacto_pesado" if paso_combo == 3 else "impacto")
		_emitir_particulas(Color(1.0, 0.85, 0.35), 8 if paso_combo == 3 else 5, Vector2((1.0 if mirando_derecha else -1.0) * 34.0, -2.0))

func intentar_reflejar_proyectil(proyectil) -> bool:
	if haciendo_parry:
		var dir = Vector2.RIGHT if mirando_derecha else Vector2.LEFT
		proyectil.reflejar(dir, 1.8)
		_activar_recompensa_parry()
		return true
	return false

func _activar_recompensa_parry():
	DatosJuego.parries_totales += 1
	DatosJuego.sumar_puntaje(120)
	racha_combate = min(3.5, racha_combate + 0.8)
	sumar_carga_botella(10.0)
	energia = min(max_energia, energia + 38.0)
	energia_cambiada.emit(energia, max_energia)
	especial_listo_cambiado.emit(energia >= 50.0)
	AudioSFX.reproducir("parry")
	solicitud_sacudida.emit(6.5)
	_spawn_texto("¡PARRY!", Color(0.35, 0.95, 1.0), 1.35)
	_emitir_particulas(Color(0.35, 0.95, 1.0), 16)
	parry_exitoso.emit()

func recibir_dano(dano: float, origen_x: float = 0.0):
	recibir_daño(dano, origen_x)

func recibir_daño(dano: float, origen_x: float = 0.0):
	if _muerto:
		return
	if haciendo_parry:
		_activar_recompensa_parry()
		return
	if _invulnerable > 0.0:
		return

	# Reducción de daño por defensa (40% según PDF)
	var dano_real = max(5.0, dano * (1.0 - defensa))
	vida = max(0.0, vida - dano_real)
	DatosJuego.dano_recibido_total += dano_real
	_tiempo_sin_dano = 0.0
	_invulnerable = 0.52
	combo_actual = 0
	combo_cambiado.emit(0)
	vida_cambiada.emit(vida, max_vida)

	# Empuje
	var push_dir = -1.0 if mirando_derecha else 1.0
	if abs(origen_x) > 0.001:
		push_dir = sign(global_position.x - origen_x)
		if push_dir == 0.0:
			push_dir = -1.0
	velocity.x = push_dir * 260.0
	velocity.y = -180.0

	AudioSFX.reproducir("dano_jugador")
	solicitud_sacudida.emit(8.5)
	_spawn_texto("-%d" % int(dano_real), Color(1.0, 0.30, 0.30), 1.1)
	_emitir_particulas(Color(0.95, 0.18, 0.25), 10)

	# Destello rojo
	sprite.modulate = Color(1.0, 0.35, 0.35)
	var tw = get_tree().create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.18)

	if vida <= 0.0:
		_muerto = true
		_bloqueado = true
		AudioSFX.reproducir("derrota")
		jugador_murio.emit()

func _spawn_texto(texto: String, color: Color, tamano: float = 1.0):
	var t = Node2D.new()
	t.set_script(NUMERO_DANO_SCRIPT)
	t.global_position = global_position + Vector2(randf_range(-12.0, 12.0), -46.0)
	t.configurar(texto, color, tamano)
	get_parent().add_child(t)

func _emitir_particulas(color: Color, cantidad: int, offset_local: Vector2 = Vector2.ZERO):
	var base = global_position + offset_local
	for i in range(cantidad):
		var p = Sprite2D.new()
		p.texture = TEX_PARTICULA
		p.modulate = color
		p.global_position = base
		p.scale = Vector2.ONE * randf_range(0.7, 1.5)
		p.z_index = 25
		get_parent().add_child(p)
		var vel = Vector2(randf_range(-140.0, 140.0), randf_range(-190.0, 40.0))
		var tw = get_tree().create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "global_position", base + vel * 0.32, 0.32)
		tw.tween_property(p, "modulate:a", 0.0, 0.32)
		tw.tween_property(p, "scale", Vector2.ZERO, 0.32)
		tw.chain().tween_callback(p.queue_free)
