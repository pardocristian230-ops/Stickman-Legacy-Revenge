extends Area2D

# Proyectil reutilizable para el jugador y los 4 jefes.
# Soporta trayectorias lineales, parabólicas, armónicas y lluvia vertical.

@export_enum("recto", "parabolico", "armonico", "lluvia", "onda_suelo") var trayectoria = "recto"

var velocidad: Vector2 = Vector2.RIGHT * 420.0
var dano: float = 45.0
var equipo: String = "enemigo" # "jugador" o "enemigo"
var color_principal: Color = Color(1.0, 0.2, 0.3)
var radio: float = 14.0
var vida_max: float = 3.2
var gravedad: float = 680.0
var amplitud_armonica: float = 45.0
var frecuencia_armonica: float = 7.0
var rotar_sprite: bool = false
var reflejable: bool = true
var perforante: bool = false
var forma_visual: String = "orbe" # "orbe", "aguja", "guadana", "onda", "haz", "daga"
var textura_custom: Texture2D = null

var _tiempo: float = 0.0
var _y_inicial: float = 0.0
var _ya_golpeo: Array = []
var _sprite: Sprite2D = null
var _col: CollisionShape2D = null

func _ready():
	_y_inicial = global_position.y
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)

	_col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = radio
	_col.shape = shape
	add_child(_col)

	if textura_custom != null:
		_sprite = Sprite2D.new()
		_sprite.texture = textura_custom
		_sprite.modulate = color_principal
		_sprite.scale = Vector2.ONE * clamp(radio / 6.0, 1.4, 3.2)
		add_child(_sprite)

	queue_redraw()

func configurar(datos: Dictionary):
	trayectoria = datos.get("trayectoria", "recto")
	velocidad = datos.get("velocidad", Vector2.RIGHT * 420.0)
	dano = datos.get("dano", 45.0)
	equipo = datos.get("equipo", "enemigo")
	color_principal = datos.get("color", Color(1.0, 0.2, 0.3))
	radio = datos.get("radio", 14.0)
	vida_max = datos.get("vida_max", 3.2)
	gravedad = datos.get("gravedad", 680.0)
	amplitud_armonica = datos.get("amplitud", 42.0)
	frecuencia_armonica = datos.get("frecuencia", 7.0)
	rotar_sprite = datos.get("rotar", false)
	reflejable = datos.get("reflejable", true)
	perforante = datos.get("perforante", false)
	forma_visual = datos.get("forma", "orbe")
	textura_custom = datos.get("textura", null)

func _physics_process(delta):
	_tiempo += delta
	if _tiempo >= vida_max:
		queue_free()
		return

	match trayectoria:
		"parabolico":
			velocidad.y += gravedad * delta
			position += velocidad * delta
		"armonico":
			position.x += velocidad.x * delta
			global_position.y = _y_inicial + sin(_tiempo * frecuencia_armonica) * amplitud_armonica
		"lluvia":
			position += velocidad * delta
		"onda_suelo":
			position.x += velocidad.x * delta
		_:
			position += velocidad * delta

	if rotar_sprite:
		rotation += delta * 14.0
	elif forma_visual in ["aguja", "daga", "haz"] and velocidad.length() > 1.0:
		rotation = velocidad.angle()

	if _sprite == null:
		queue_redraw()

func _draw():
	if _sprite != null:
		# halo de energia detras del sprite
		draw_circle(Vector2.ZERO, radio * 1.15, Color(color_principal.r, color_principal.g, color_principal.b, 0.28))
		return

	match forma_visual:
		"aguja":
			var pts = PackedVector2Array([
				Vector2(radio * 1.9, 0),
				Vector2(-radio * 0.9, -radio * 0.48),
				Vector2(-radio * 0.4, 0),
				Vector2(-radio * 0.9, radio * 0.48),
			])
			draw_colored_polygon(pts, color_principal)
			draw_line(Vector2(-radio * 0.6, 0), Vector2(radio * 1.5, 0), Color.WHITE, 2.0)
		"guadana":
			draw_arc(Vector2.ZERO, radio * 1.15, -PI * 0.7, PI * 0.7, 16, color_principal, 5.0)
			draw_arc(Vector2.ZERO, radio * 0.95, -PI * 0.6, PI * 0.6, 14, Color.WHITE, 2.0)
		"onda":
			draw_rect(Rect2(-radio * 0.9, -radio * 1.6, radio * 1.8, radio * 1.6), Color(color_principal.r, color_principal.g, color_principal.b, 0.45))
			draw_rect(Rect2(-radio * 0.5, -radio * 2.1, radio, radio * 2.1), color_principal)
			draw_line(Vector2(0, 0), Vector2(0, -radio * 2.2), Color.WHITE, 3.0)
		"haz":
			draw_circle(Vector2.ZERO, radio * 1.1, Color(color_principal.r, color_principal.g, color_principal.b, 0.35))
			var pts_h = PackedVector2Array([
				Vector2(radio * 2.0, 0),
				Vector2(0, -radio * 0.75),
				Vector2(-radio * 1.8, 0),
				Vector2(0, radio * 0.75),
			])
			draw_colored_polygon(pts_h, color_principal)
			draw_line(Vector2(-radio * 1.2, 0), Vector2(radio * 1.6, 0), Color.WHITE, 3.0)
		_:
			draw_circle(Vector2.ZERO, radio * 1.25, Color(color_principal.r, color_principal.g, color_principal.b, 0.30))
			draw_circle(Vector2.ZERO, radio * 0.85, color_principal)
			draw_circle(Vector2.ZERO, radio * 0.42, Color.WHITE)

func reflejar(nueva_dir: Vector2, mult_dano: float = 1.6):
	if not reflejable or equipo == "jugador":
		return
	equipo = "jugador"
	velocidad = nueva_dir.normalized() * max(520.0, velocidad.length() * 1.35)
	if trayectoria == "parabolico":
		trayectoria = "recto"
	dano *= mult_dano
	color_principal = Color(1.0, 0.92, 0.35)
	_tiempo = 0.0
	_ya_golpeo.clear()
	if _sprite != null:
		_sprite.modulate = color_principal
	queue_redraw()

func _on_body_entered(body):
	if body in _ya_golpeo:
		return

	if equipo == "jugador":
		if body.is_in_group("enemigo") or body.is_in_group("jefe"):
			if body.has_method("recibir_daño"):
				body.recibir_daño(dano, true)
			elif body.has_method("recibir_dano"):
				body.recibir_dano(dano, true)
			_ya_golpeo.append(body)
			if not perforante:
				queue_free()
	else:
		if body.is_in_group("jugador"):
			var bloqueado = false
			if body.has_method("intentar_reflejar_proyectil") and reflejable:
				bloqueado = body.intentar_reflejar_proyectil(self)
			if bloqueado:
				return
			if body.has_method("recibir_daño"):
				body.recibir_daño(dano)
			_ya_golpeo.append(body)
			queue_free()
