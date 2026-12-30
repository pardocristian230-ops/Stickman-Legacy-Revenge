extends Control

# Menú Principal de STICKMAN LEGACY REVENGE
# Incluye: Jugar (Historia con prólogo), Selección de Jefe (4 jefes del PDF),
# Modo Horda (Cálculo Diferencial), Controles + Ecuaciones y control de sonido.

const TEX_PARTICULA = preload("res://imagenes/objetos/particula.png")

@onready var fondo_menu: TextureRect = $FondoMenu
@onready var overlay_prologo: ColorRect = $OverlayPrologo
@onready var texto_prologo: Label = $OverlayPrologo/VBox/TextoPrologo
@onready var overlay_jefes: ColorRect = $OverlayJefes
@onready var grid_jefes: GridContainer = $OverlayJefes/VBox/GridJefes
@onready var overlay_controles: ColorRect = $OverlayControles
@onready var texto_calculo: Label = $OverlayControles/VBox/TextoCalculo
@onready var btn_sonido: Button = $BtnSonido
@onready var label_mejor: Label = $LabelMejor

var _particulas: Array = []

func _ready():
	get_tree().paused = false
	Engine.time_scale = 1.0
	if ResourceLoader.exists("res://imagenes/fondos/menu_fondo.png"):
		fondo_menu.texture = load("res://imagenes/fondos/menu_fondo.png")

	overlay_prologo.visible = false
	overlay_jefes.visible = false
	overlay_controles.visible = false
	texto_prologo.text = DatosJuego.HISTORIA_PROLOGO
	texto_calculo.text = "\n".join(DatosJuego.PROGRESION_CALCULO)
	label_mejor.text = "Mejor puntaje: %d" % DatosJuego.mejor_puntaje
	_actualizar_btn_sonido()
	_construir_tarjetas_jefes()
	_crear_brasas()

func _construir_tarjetas_jefes():
	for child in grid_jefes.get_children():
		child.queue_free()

	for i in range(DatosJuego.ETAPAS.size()):
		var e: Dictionary = DatosJuego.ETAPAS[i]
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(360, 148)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.11, 0.92)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = e["color_acento"]
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		panel.add_theme_stylebox_override("panel", sb)

		var vbox = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)

		var lbl_t = Label.new()
		lbl_t.text = "%d. %s — %s" % [i + 1, str(e["nombre_jefe"]).to_upper(), str(e["titulo_jefe"])]
		lbl_t.add_theme_color_override("font_color", e["color_acento"])
		lbl_t.add_theme_font_size_override("font_size", 17)
		vbox.add_child(lbl_t)

		var lbl_esc = Label.new()
		lbl_esc.text = str(e["escenario"])
		lbl_esc.add_theme_color_override("font_color", Color(0.86, 0.86, 0.92))
		lbl_esc.add_theme_font_size_override("font_size", 13)
		vbox.add_child(lbl_esc)

		var lbl_stats = Label.new()
		lbl_stats.text = "Vida: %d  |  EN: %d  |  Def: %d%%  |  Vel: %s" % [
			int(e["vida"]), int(e["energia"]), int(float(e["defensa"]) * 100.0), str(e["velocidad_mov"])
		]
		lbl_stats.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98))
		lbl_stats.add_theme_font_size_override("font_size", 12)
		vbox.add_child(lbl_stats)

		var btn = Button.new()
		btn.text = "ENFRENTAR"
		btn.custom_minimum_size = Vector2(0, 34)
		var idx = i
		btn.pressed.connect(func():
			AudioSFX.reproducir("click")
			DatosJuego.iniciar_jefe(idx)
			DatosJuego.ir_a_escena("res://Escenas/arena.tscn")
		)
		vbox.add_child(btn)

		panel.add_child(vbox)
		grid_jefes.add_child(panel)

func _crear_brasas():
	for i in range(28):
		var s = Sprite2D.new()
		s.texture = TEX_PARTICULA
		s.position = Vector2(randf_range(0, 1280), randf_range(0, 720))
		s.scale = Vector2.ONE * randf_range(0.5, 1.35)
		s.modulate = Color(1.0, randf_range(0.25, 0.82), 0.22, randf_range(0.22, 0.65))
		s.z_index = 0
		add_child(s)
		_particulas.append({
			"nodo": s,
			"vx": randf_range(-16.0, 28.0),
			"vy": randf_range(-48.0, -18.0),
		})

func _process(delta):
	for item in _particulas:
		var s: Sprite2D = item["nodo"]
		s.position.x += item["vx"] * delta
		s.position.y += item["vy"] * delta
		if s.position.y < -12.0:
			s.position.y = 732.0
			s.position.x = randf_range(0, 1280)
		if s.position.x > 1292.0:
			s.position.x = -12.0
		elif s.position.x < -12.0:
			s.position.x = 1292.0

func _actualizar_btn_sonido():
	btn_sonido.text = "SONIDO: ON" if DatosJuego.sonido_activo else "SONIDO: OFF"

func _on_btn_jugar_pressed():
	AudioSFX.reproducir("click")
	overlay_prologo.visible = true

func _on_btn_iniciar_historia_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.iniciar_tutorial()
	DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")

func _on_btn_tutorial_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.iniciar_tutorial()
	DatosJuego.ir_a_escena("res://Escenas/nivel_plataforma.tscn")

func _on_btn_jefes_pressed():
	AudioSFX.reproducir("click")
	overlay_jefes.visible = true

func _on_btn_horda_pressed():
	AudioSFX.reproducir("click")
	DatosJuego.iniciar_horda()
	DatosJuego.ir_a_escena("res://Escenas/horda.tscn")

func _on_btn_controles_pressed():
	AudioSFX.reproducir("click")
	overlay_controles.visible = true

func _on_btn_cerrar_overlays_pressed():
	AudioSFX.reproducir("click")
	overlay_prologo.visible = false
	overlay_jefes.visible = false
	overlay_controles.visible = false

func _on_btn_sonido_pressed():
	DatosJuego.sonido_activo = not DatosJuego.sonido_activo
	_actualizar_btn_sonido()
	if DatosJuego.sonido_activo:
		AudioSFX.reproducir("click")

func _on_btn_salir_pressed():
	AudioSFX.reproducir("click")
	get_tree().quit()
