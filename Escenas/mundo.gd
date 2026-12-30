extends Node2D

@export var tramos: Array[PackedScene] = []
@export var escena_enemigo: PackedScene
@export var ancho_tramo = 800.0
@export var altura_suelo = 500.0 # Ajusta este número a la Y donde camina tu jugador

var siguiente_x = 0.0
var jugador = null
var tramos_creados = []
var enemigos_creados = []
var tipos_enemigos = ["corredor", "saltador_parabolico", "centinela_armonico"]

func _ready():
	jugador = get_tree().get_first_node_in_group("jugador")
	# Crea 3 tramos iniciales para que no empieces en el vacío
	for i in range(3):
		crear_tramo(i > 0)

func _process(_delta):
	if jugador == null or tramos.is_empty():
		return

	# Si el jugador se acerca al final, crea otro tramo adelante
	if jugador.global_position.x + 1200.0 > siguiente_x:
		crear_tramo(true)

	# Borra tramos viejos muy atrás del jugador
	if tramos_creados.size() > 0:
		var primero = tramos_creados[0]
		if primero.global_position.x + ancho_tramo < jugador.global_position.x - 900.0:
			tramos_creados.pop_front()
			primero.queue_free()

	# Limpia enemigos que hayan quedado muy atrás o muertos
	for i in range(enemigos_creados.size() - 1, -1, -1):
		var e = enemigos_creados[i]
		if not is_instance_valid(e):
			enemigos_creados.remove_at(i)
		elif e.global_position.x < jugador.global_position.x - 900.0:
			enemigos_creados.remove_at(i)
			e.queue_free()

func crear_tramo(con_enemigo):
	var tramo = tramos.pick_random().instantiate()
	tramo.global_position = Vector2(siguiente_x, 0)
	add_child(tramo)
	tramos_creados.append(tramo)

	if con_enemigo and escena_enemigo != null:
		var enemigo = escena_enemigo.instantiate()
		var tipo = tipos_enemigos.pick_random()
		enemigo.tipo = tipo
		var pos_x = siguiente_x + randf_range(250.0, ancho_tramo - 150.0)
		var pos_y = altura_suelo - 40.0
		if tipo == "centinela_armonico":
			pos_y = altura_suelo - 160.0 # Que aparezca flotando arriba
		# Importante: fijar la posición ANTES de add_child para el centinela
		enemigo.position = Vector2(pos_x, pos_y)
		add_child(enemigo)
		enemigos_creados.append(enemigo)

	siguiente_x += ancho_tramo
