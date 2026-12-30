extends CharacterBody2D

# Enemigos comunes y clones con comportamientos de Cálculo Diferencial:
# - corredor: persecución con suavizado exponencial
# - saltador_parabolico: trayectoria parabólica exacta hacia el jugador
# - centinela_armonico: movimiento armónico simple dv_y/dt = -w^2 * (y - y0)

signal enemigo_derrotado(enemigo_ref)

const NUMERO_DANO_SCRIPT = preload("res://scripts/numero_dano.gd")

@export_enum("corredor", "saltador_parabolico", "centinela_armonico", "clon_espejo") var tipo: String = "corredor"

var velocidad: float = 155.0
var fuerza_salto: float = -460.0
var gravedad: float = 1320.0
var max_vida: float = 160.0
var vida: float = 160.0
var dano_contacto: float = 55.0
var altura_base: float = 0.0
var espera_accion: float = 0.0
var jugador = null
var _flash: float = 0.0
var _cd_golpe: float = 0.0
var _anim_t: float = 0.0
var _mirando_der: bool = false

func _ready():
	add_to_group("enemigo")
	collision_layer = 1
	collision_mask = 2
	altura_base = global_position.y
	jugador = get_tree().get_first_node_in_group("jugador")

	match tipo:
		"centinela_armonico":
			max_vida = 120.0
			dano_contacto = 48.0
			velocity.y = 75.0
		"saltador_parabolico":
			max_vida = 170.0
			dano_contacto = 62.0
		"clon_espejo":
			max_vida = 110.0
			velocidad = 240.0
			dano_contacto = 58.0
		_:
			max_vida = 145.0
			dano_contacto = 50.0
	vida = max_vida

	var zona = get_node_or_null("ZonaDaño")
	if zona != null and not zona.body_entered.is_connected(_on_zona_daño_body_entered):
		zona.body_entered.connect(_on_zona_daño_body_entered)
	queue_redraw()

func _physics_process(delta):
	_anim_t += delta
	_flash = max(0.0, _flash - delta)
	_cd_golpe = max(0.0, _cd_golpe - delta)
	espera_accion = max(0.0, espera_accion - delta)

	if jugador == null or not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("jugador")
		if jugador == null:
			return

	var dx = jugador.global_position.x - global_position.x
	var dy = jugador.global_position.y - global_position.y
	if abs(dx) > 6.0:
		_mirando_der = dx > 0

	if tipo == "centinela_armonico":
		# Movimiento Armónico Simple: dv_y/dt = -w^2 * (y - y0)
		var omega = 3.2
		velocity.y = velocity.y - (omega * omega * (global_position.y - altura_base)) * delta
		if abs(dx) < 520.0:
			velocity.x = sign(dx) * 85.0
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 4.0)
	elif tipo == "saltador_parabolico":
		if not is_on_floor():
			velocity.y = velocity.y + gravedad * delta
		elif abs(dx) < 420.0 and abs(dy) < 220.0 and espera_accion <= 0.0:
			# Salto parabólico calculado: v_y = (dy - 0.5*g*t^2) / t
			var tiempo = clamp(abs(dx) / 310.0, 0.42, 0.78)
			velocity.x = clamp(dx / tiempo, -320.0, 320.0)
			velocity.y = clamp((dy - 0.5 * gravedad * tiempo * tiempo) / tiempo, -620.0, -340.0)
			espera_accion = 1.35
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
	elif tipo == "clon_espejo":
		if not is_on_floor():
			velocity.y += gravedad * delta
		if abs(dx) < 800.0:
			velocity.x = lerp(velocity.x, sign(dx) * velocidad, delta * 9.0)
			if is_on_floor() and espera_accion <= 0.0 and abs(dx) > 120.0:
				velocity.y = -480.0
				espera_accion = 1.8
	else:
		if not is_on_floor():
			velocity.y = velocity.y + gravedad * delta
		if abs(dx) < 560.0:
			velocity.x = lerp(velocity.x, sign(dx) * velocidad, delta * 8.0)
			if is_on_wall() and is_on_floor():
				velocity.y = fuerza_salto
		else:
			velocity.x = lerp(velocity.x, 0.0, delta * 5.0)

	move_and_slide()

	# Chequeo continuo por contacto con el jugador si sigue superpuesto
	var zona = get_node_or_null("ZonaDaño")
	if zona != null and _cd_golpe <= 0.0:
		for b in zona.get_overlapping_bodies():
			if b.is_in_group("jugador"):
				_aplicar_dano_a_jugador(b)
				break

	queue_redraw()

func _draw():
	var color_cuerpo = Color(0.08, 0.08, 0.11)
	var color_aura = Color(0.95, 0.22, 0.28)
	match tipo:
		"saltador_parabolico":
			color_aura = Color(1.0, 0.65, 0.18)
		"centinela_armonico":
			color_aura = Color(0.70, 0.35, 1.0)
		"clon_espejo":
			color_cuerpo = Color(0.10, 0.28, 0.45, 0.85)
			color_aura = Color(0.35, 0.90, 1.0)

	if _flash > 0.0:
		color_cuerpo = Color.WHITE
		color_aura = Color.WHITE

	var dir = 1.0 if _mirando_der else -1.0
	var paso = sin(_anim_t * 10.0) * (10.0 if abs(velocity.x) > 15.0 else 1.5)

	if tipo == "centinela_armonico":
		# Centinela flotante con ojo brillante
		draw_circle(Vector2(0, 0), 22.0, Color(color_aura.r, color_aura.g, color_aura.b, 0.22))
		draw_circle(Vector2(0, 0), 16.0, color_cuerpo)
		draw_arc(Vector2(0, 0), 17.0, 0, TAU, 24, color_aura, 2.5)
		draw_circle(Vector2(dir * 5.0, -1.0), 5.0, color_aura)
		draw_line(Vector2(-24, 0), Vector2(-16, -8), color_aura, 2.5)
		draw_line(Vector2(24, 0), Vector2(16, -8), color_aura, 2.5)
	else:
		# Stickman enemigo articulado
		# Halo sutil
		draw_circle(Vector2(0, -4), 26.0, Color(color_aura.r, color_aura.g, color_aura.b, 0.14))
		# Cabeza
		draw_circle(Vector2(0, -22), 11.0, color_cuerpo)
		draw_circle(Vector2(dir * 4.5, -23.0), 2.8, color_aura)
		# Torso
		draw_line(Vector2(0, -11), Vector2(0, 12), color_cuerpo, 5.0)
		# Piernas
		draw_line(Vector2(0, 12), Vector2(-8 + paso, 30), color_cuerpo, 4.5)
		draw_line(Vector2(0, 12), Vector2(8 - paso, 30), color_cuerpo, 4.5)
		# Brazos y hoja
		draw_line(Vector2(0, -6), Vector2(-dir * 12, 6), color_cuerpo, 4.0)
		draw_line(Vector2(0, -6), Vector2(dir * 16, 2), color_cuerpo, 4.0)
		draw_line(Vector2(dir * 14, 2), Vector2(dir * 28, -10), color_aura, 3.0)

		if tipo == "clon_espejo":
			draw_line(Vector2(-dir * 10, 4), Vector2(-dir * 24, -8), color_aura, 2.5)

	# Mini barra de vida sobre el enemigo si recibió daño
	if vida < max_vida:
		var bw = 38.0
		var ratio = clamp(vida / max_vida, 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, -42, bw, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-bw * 0.5, -42, bw * ratio, 5), color_aura)

func _on_zona_daño_body_entered(body):
	if body.is_in_group("jugador") and _cd_golpe <= 0.0:
		_aplicar_dano_a_jugador(body)

func _aplicar_dano_a_jugador(body):
	_cd_golpe = 0.85
	if body.has_method("recibir_daño"):
		body.recibir_daño(dano_contacto, global_position.x)
		velocity.x = -sign(body.global_position.x - global_position.x) * 140.0

func recibir_dano(dano: float, critico: bool = false):
	recibir_daño(dano, critico)

func recibir_daño(dano: float, critico: bool = false):
	vida -= dano
	_flash = 0.14
	var txt = Node2D.new()
	txt.set_script(NUMERO_DANO_SCRIPT)
	txt.global_position = global_position + Vector2(randf_range(-10.0, 10.0), -34.0)
	txt.configurar("%d" % int(dano), Color(1.0, 0.86, 0.25) if critico else Color.WHITE, 1.15 if critico else 0.92)
	get_parent().add_child(txt)

	if jugador != null and is_instance_valid(jugador):
		velocity.x = sign(global_position.x - jugador.global_position.x) * 180.0

	if vida <= 0.0:
		DatosJuego.sumar_puntaje(100 if tipo != "clon_espejo" else 60)
		AudioSFX.reproducir("impacto_pesado", 0.15, -4.0)
		enemigo_derrotado.emit(self)
		queue_free()
