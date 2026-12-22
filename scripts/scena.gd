extends Node2D

# Variable de seguridad para evitar que se disparen ambos finales a la vez
var partida_terminada: bool = false

# Ajusta estas rutas si pusiste el CanvasLayer con otro nombre
@onready var sub_viewport: SubViewport = $CanvasLayer/PanelContainer/SubViewportContainer/SubViewport
@onready var mini_camara: Camera2D = $CanvasLayer/PanelContainer/SubViewportContainer/SubViewport/Camera2D
@onready var monito_p: RigidBody2D = $RigidBody2D3_Monito2_player

func _ready() -> void:
	# 4. Conectar la minicámara al mundo principal
	sub_viewport.world_2d = get_viewport().world_2d
	
	# 1. Aplicar mejoras al Minion y Espada del Jugador
	#var monito_p = $RigidBody2D3_Monito2_player
	monito_p.vida_maxima += DatosJuego.player_vida_extra
	monito_p.vida_actual = monito_p.vida_maxima
	monito_p.barra_vida.max_value = monito_p.vida_maxima
	monito_p.barra_vida.value = monito_p.vida_actual
	
	monito_p.get_node("Sprite2D").scale *= DatosJuego.player_escala_minion
	monito_p.get_node("CollisionShape2D").scale *= DatosJuego.player_escala_minion
	monito_p.get_node("BarraVida_aliado").scale *= DatosJuego.player_escala_minion
	
	var espada_p = $RigidBody2D_player
	espada_p.get_node("Area2D_Daño_player").cantidad_daño += DatosJuego.player_dano_extra
	for hijo in espada_p.get_children():
		hijo.scale *= DatosJuego.player_escala_arma

	# 2. Aplicar mejoras al Minion y Espada del Enemigo
	var monito_e = $RigidBody2D3_Monito_enmemy
	monito_e.vida_maxima += DatosJuego.enemy_vida_extra
	monito_e.vida_actual = monito_e.vida_maxima
	monito_e.barra_vida.max_value = monito_e.vida_maxima
	monito_e.barra_vida.value = monito_e.vida_actual
	
	for hijo in monito_e.get_children():
		hijo.scale *= DatosJuego.enemy_escala_minion
		
	var espada_e = $RigidBody2D_enemy
	for hijo in espada_e.get_children():
		hijo.scale *= DatosJuego.enemy_escala_arma

	# 3. Conectar finales de la ronda (Ganar / Perder)
	monito_e.tree_exited.connect(_on_ganaste)
	monito_p.tree_exited.connect(_on_perdiste)

func _on_ganaste() -> void:
	if partida_terminada or not is_inside_tree():
		return
	partida_terminada = true
	print("ganaste")
	var escena_mejoras = preload("res://scenas/mejoras.tscn").instantiate()
	escena_mejoras.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(escena_mejoras)
	get_tree().paused = true

func _on_perdiste() -> void:
	if partida_terminada or not is_inside_tree():
		return
	partida_terminada = true
	print("perdiste")
	# Reiniciamos las mejoras acumuladas al perder la partida
	DatosJuego.reiniciar_partida()
	get_tree().call_deferred("change_scene_to_file", "res://scenas/menu_principal.tscn")


func _process(_delta: float) -> void:
	# Si el monito sigue vivo, la minicámara copia su posición en cada frame
	if is_instance_valid(monito_p):
		mini_camara.global_position = monito_p.global_position
