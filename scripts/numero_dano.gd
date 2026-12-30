extends Node2D

# Texto flotante animado para mostrar daño, curación, parries o avisos.

var texto: String = ""
var color: Color = Color.WHITE
var velocidad: Vector2 = Vector2(0, -68)
var duracion: float = 0.78
var escala_inicial: float = 1.0
var _tiempo: float = 0.0
var _label: Label = null

func _ready():
	z_index = 40
	_label = Label.new()
	_label.text = texto
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_font_size_override("font_size", int(18 * escala_inicial))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-50, -14)
	_label.size = Vector2(100, 28)
	add_child(_label)
	scale = Vector2.ONE * 1.25

func configurar(nuevo_texto: String, nuevo_color: Color, tamano: float = 1.0):
	texto = nuevo_texto
	color = nuevo_color
	escala_inicial = tamano
	velocidad = Vector2(randf_range(-24.0, 24.0), -76.0)

func _process(delta):
	_tiempo += delta
	position += velocidad * delta
	velocidad.y += 140.0 * delta
	scale = scale.lerp(Vector2.ONE, min(1.0, delta * 12.0))
	var alpha = clamp(1.0 - (_tiempo / duracion), 0.0, 1.0)
	modulate.a = alpha
	if _tiempo >= duracion:
		queue_free()
