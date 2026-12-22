extends CanvasLayer

var pool_mejoras = [
	{"id": "fuerza", "titulo": "Fuerza +\n(+10 Daño)"},
	{"id": "vida", "titulo": "Vida +\n(+50 HP Máx)"},
	{"id": "menor_tamaño_minion", "titulo": "tamaño -\n(-15% tamaño minion)"},
	{"id": "tamano_arma", "titulo": "Tamaño +\n(+15% tamaño arma)"},
	{"id": "menor_tamaño_arma", "titulo": "Tamaño -\n(-15% tamaño arma)"}
]

@onready var botones = [
	$ColorRect/VBoxContainer/opciones,
	$ColorRect/VBoxContainer/opciones2,
	$ColorRect/VBoxContainer/opciones3
]

var opciones_elegidas = []

func _ready():
	pool_mejoras.shuffle()
	
	for i in range(botones.size()):
		var mejora = pool_mejoras[i]
		opciones_elegidas.append(mejora)
		
		botones[i].text = mejora["titulo"]
		botones[i].pressed.connect(_al_elegir_mejora.bind(i))

func _al_elegir_mejora(indice: int):
	var mejora_seleccionada = opciones_elegidas[indice]
	guardar_mejora(mejora_seleccionada["id"])
	
	# Sube de ronda y le da una mejora aleatoria al enemigo
	DatosJuego.siguiente_ronda()
	
	# Despausa y reinicia toda la arena limpia con las nuevas estadísticas
	get_tree().paused = false
	get_tree().reload_current_scene()

func guardar_mejora(id: String):
	match id:
		"fuerza":
			DatosJuego.player_dano_extra += 10
		"vida":
			DatosJuego.player_vida_extra += 50
		"menor_tamaño_minion":
			DatosJuego.player_escala_minion *= 0.85
		"tamano_arma":
			DatosJuego.player_escala_arma *= 1.15
		"menor_tamaño_arma":
			DatosJuego.player_escala_arma *= 0.85

func aplicar_efecto(id: String):
	# Busca en todo el juego al primer nodo que tenga la etiqueta "jugador"
	var espada_player = get_tree().get_first_node_in_group("espada_player")
	var monito_player = get_tree().get_first_node_in_group("monito_player")
	
	# Si por algún motivo no lo encuentra, evita que el juego tire error
	if espada_player == null or monito_player == null:
		print("Error: No se encontró ningún nodo en el grupo 'espada_player' ni 'monito_player'")
		return
	
	match id:
		"fuerza":
			var nuevo_dano = espada_player.get_node("Area2D_Daño_player")
			nuevo_dano.cantidad_daño += 10 # O el valor que quieras sumar (ej: += 2, *= 1.2, etc.)
			print("Nuevo daño de la espada: ", nuevo_dano.cantidad_daño)
			# jugador.dano += 10
		"vida":
			var nueva_vida = monito_player.get_node("RigidBody2D3_Monito2_player")
			nueva_vida.vida_maxima += 50
			print("Aumentando vida")

		"menor_tamaño_minion":
			print("reduciendo tamaño")
			monito_player.get_node("Sprite2D").scale *= 0.85
			monito_player.get_node("CollisionShape2D").scale *= 0.85
			monito_player.get_node("BarraVida_aliado").scale *= 0.85
			# jugador.velocidad += 50
		"tamano_arma":
			print("Aumentando tamaño")
			espada_player.get_node("Sprite2D_player").scale *=  1.15
			espada_player.get_node("CollisionShape2D_mango_player").scale *= 1.15
			espada_player.get_node("CollisionShape2D_Area_de_espada_player").scale *= 1.15
			espada_player.get_node("Area2D_Daño_player").scale *= 1.15
		"menor_tamaño_arma":
			print("Reduciendo tamaño")
			espada_player.get_node("Sprite2D_player").scale *= 0.85
			espada_player.get_node("CollisionShape2D_mango_player").scale *= 0.85
			espada_player.get_node("CollisionShape2D_Area_de_espada_player").scale *= 0.85
			espada_player.get_node("Area2D_Daño_player").scale *= 0.85
		



func _on_button_pressed() -> void:
	get_tree().paused = false
	queue_free()
