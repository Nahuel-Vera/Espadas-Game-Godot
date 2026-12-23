extends RigidBody2D

var agarrado = true
var punto_agarre_local: Vector2 = Vector2.ZERO
var vida = 100

# Ajustes físicos de agarre:
@export var fuerza_agarre: float = 350.0
@export var amortiguacion: float = 0.85
@export var velocidad_tope_en_mano: float = 3000.0

# Ajustes de persecución y combate:
@export var nombre_jugador: String = "RigidBody2D3_Monito2_player"
@export var velocidad_giro_normal: float = 7.0
@export var radio_circulo_normal: Vector2 = Vector2(70.0, 60.0)

# --- Velocidad variable por tiempo ---
@export var velocidad_desplazamiento_min: float = 250.0
@export var velocidad_desplazamiento_max: float = 1050.0
@export var tiempo_cambio_velocidad_min: float = 1.0
@export var tiempo_cambio_velocidad_max: float = 2.5

@export var distancia_ataque: float = 260.0 # A qué distancia empieza a atacar
@export var distancia_ideal_combate: float = 130.0 # Qué tan cerca del jugador se posiciona

# --- NUEVO: Ajustes de ACECHO (Stalking) ---
@export_range(0.0, 1.0) var probabilidad_acecho: float = 0.45 # 45% de probabilidad de acechar en vez de atacar directo
@export var distancia_acecho: float = 230.0 # Distancia desde donde rodea a su presa
@export var velocidad_giro_acecho: float = 2.2 # Giro lento y tenso como midiendo al rival
@export var radio_circulo_acecho: Vector2 = Vector2(25.0, 20.0) # Órbita cerrada (arma lista/contenida)
@export var duracion_acecho_min: float = 1.5
@export var duracion_acecho_max: float = 3.2

# Límites del mapa y margen para que no toque las paredes:
@export var limite_mapa_min: Vector2 = Vector2(-2532.0, -538.0)
@export var limite_mapa_max: Vector2 = Vector2(2554.0, 1418.0)
@export var margen_seguridad_pared: float = 150.0

# Ajustes de ATAQUE CIRCULAR:
@export var velocidad_giro_ataque: float = 12.0
@export var radio_circulo_ataque: Vector2 = Vector2(140.0, 140.0)
@export var duracion_ataque: float = 1.2
@export var tiempo_entre_ataques: float = 0.5

# Stun
var tiempo_stun: float = 0.0

# Estados de IA
enum EstadoIA { GUARDIA, ACECHANDO, ATACANDO }
var estado_actual: EstadoIA = EstadoIA.GUARDIA
var direccion_rodeo_acecho: float = 1.0 # 1 = rodea por la derecha, -1 = por la izquierda

# Categorías y subcapas de ataque
var patrones_ataque: Dictionary = {
	"circulares": [
		Vector2(90.0, 90.0),
		Vector2(140.0, 140.0),
		Vector2(200.0, 200.0)
	],
	"horizontalmente_largos": [
		Vector2(160.0, 65.0),
		Vector2(220.0, 80.0),
		Vector2(280.0, 95.0)
	],
	"verticalmente_largos": [
		Vector2(65.0, 160.0),
		Vector2(80.0, 210.0),
		Vector2(95.0, 260.0)
	],
	"diagonales_o_irregulares": [
		Vector2(180.0, 110.0),
		Vector2(110.0, 180.0)
	]
}

@onready var nodo_mango: CollisionShape2D = $CollisionShape2D_mango_enemy

var jugador: Node2D = null
var pos_mouse_ia: Vector2 = Vector2.ZERO
var centro_orbita_actual: Vector2 = Vector2.ZERO
var centro_orbita_objetivo: Vector2 = Vector2.ZERO

var angulo_orbita: float = 0.0
var sentido_giro: float = 1.0
var radio_ataque_elegido: Vector2 = Vector2(140.0, 140.0)
var velocidad_ataque_elegida: float = 11.0
var temporizador_estado: float = 0.0

var velocidad_desplazamiento_actual: float = 650.0
var velocidad_desplazamiento_objetivo: float = 650.0
var temporizador_velocidad: float = 0.0

func _ready():
	can_sleep = false
	sleeping = false
	gravity_scale = 0.0
	
	punto_agarre_local = nodo_mango.position
	centro_orbita_actual = global_position
	temporizador_estado = 0.5
	
	elegir_nueva_velocidad()
	velocidad_desplazamiento_actual = velocidad_desplazamiento_objetivo
	
	jugador = get_tree().current_scene.find_child(nombre_jugador, true, false)

func _physics_process(delta):
	if tiempo_stun > 0.0:
		tiempo_stun -= delta
		if tiempo_stun <= 0.0:
			agarrado = true
			estado_actual = EstadoIA.GUARDIA
			centro_orbita_actual = global_position
		return

	if not is_instance_valid(jugador):
		jugador = get_tree().current_scene.find_child(nombre_jugador, true, false)
		return

	var pos_jugador = jugador.global_position
	var distancia_al_jugador = centro_orbita_actual.distance_to(pos_jugador)

	# 0. Controla los cambios aleatorios de velocidad
	temporizador_velocidad -= delta
	if temporizador_velocidad <= 0.0:
		elegir_nueva_velocidad()
	
	velocidad_desplazamiento_actual = move_toward(
		velocidad_desplazamiento_actual, 
		velocidad_desplazamiento_objetivo, 
		1500.0 * delta
	)

	# 1. Máquina de estados (Guardia -> Acecho / Ataque -> Guardia)
	temporizador_estado -= delta
	match estado_actual:
		EstadoIA.ATACANDO:
			if temporizador_estado <= 0.0:
				estado_actual = EstadoIA.GUARDIA
				temporizador_estado = tiempo_entre_ataques + randf_range(-0.3, 0.3)
				
		EstadoIA.ACECHANDO:
			# Cuando termina de acechar, se lanza directo a atacar a la presa
			if temporizador_estado <= 0.0:
				iniciar_ataque()
				
		EstadoIA.GUARDIA:
			if temporizador_estado <= 0.0 and distancia_al_jugador <= distancia_ataque:
				# Decide aleatoriamente si acecha primero o si ataca de inmediato
				if randf() < probabilidad_acecho:
					iniciar_acecho()
				else:
					iniciar_ataque()

	# 2. Calcula hacia dónde mover el centro de órbita
	actualizar_objetivo_persecucion(pos_jugador, delta)
	
	# Modificador de velocidad según el estado:
	# - Atacar: rápido (1.35x) para emboscar tras acechar
	# - Acechar: lento y sigiloso (0.45x)
	# - Guardia: normal (1.0x)
	var multiplicador_vel = 1.0
	if estado_actual == EstadoIA.ATACANDO:
		multiplicador_vel = 1.35
	elif estado_actual == EstadoIA.ACECHANDO:
		multiplicador_vel = 0.45
		
	var vel_movimiento = velocidad_desplazamiento_actual * multiplicador_vel
	centro_orbita_actual = centro_orbita_actual.move_toward(centro_orbita_objetivo, vel_movimiento * delta)
	
	# 3. Define velocidad y tamaño del círculo según el estado
	var vel_actual = velocidad_giro_normal
	var radio_actual = radio_circulo_normal
	
	if estado_actual == EstadoIA.ATACANDO:
		vel_actual = velocidad_ataque_elegida
		radio_actual = radio_ataque_elegido
	elif estado_actual == EstadoIA.ACECHANDO:
		vel_actual = velocidad_giro_acecho
		radio_actual = radio_circulo_acecho
	
	angulo_orbita += vel_actual * sentido_giro * delta
	var offset_circular = Vector2(
		cos(angulo_orbita) * radio_actual.x,
		sin(angulo_orbita) * radio_actual.y
	)
	
	pos_mouse_ia = centro_orbita_actual + offset_circular

	if agarrado:
		gravity_scale = 0.0
		var punto_agarre_global = to_global(punto_agarre_local)
		
		var direccion = pos_mouse_ia - punto_agarre_global
		var fuerza = direccion * fuerza_agarre * mass
		
		apply_force(fuerza, punto_agarre_global - global_position)
		
		linear_velocity *= amortiguacion
		var amort_angular = 0.96 if estado_actual == EstadoIA.ATACANDO else amortiguacion
		angular_velocity *= amort_angular
	else:
		gravity_scale = 1.0

func iniciar_acecho() -> void:
	estado_actual = EstadoIA.ACECHANDO
	temporizador_estado = randf_range(duracion_acecho_min, duracion_acecho_max)
	direccion_rodeo_acecho = 1.0 if randf() > 0.5 else -1.0
	sentido_giro = direccion_rodeo_acecho

func iniciar_ataque() -> void:
	estado_actual = EstadoIA.ATACANDO
	temporizador_estado = duracion_ataque + randf_range(-0.2, 0.3)
	sentido_giro = 1.0 if randf() > 0.5 else -1.0
	elegir_patron_ataque_random()

func aplicar_stun(duracion: float = 2.0) -> void:
	if not agarrado: 
		return
		
	agarrado = false
	estado_actual = EstadoIA.GUARDIA
	tiempo_stun = duracion
	gravity_scale = 1.0
	
	apply_central_impulse(Vector2(0, -150))
	apply_torque_impulse(randf_range(-800.0, 800.0))

func _integrate_forces(state: PhysicsDirectBodyState2D):
	if agarrado:
		if state.linear_velocity.length() > velocidad_tope_en_mano:
			state.linear_velocity = state.linear_velocity.limit_length(velocidad_tope_en_mano)
		state.angular_velocity = clamp(state.angular_velocity, -14.0, 14.0)

func elegir_nueva_velocidad():
	velocidad_desplazamiento_objetivo = randf_range(velocidad_desplazamiento_min, velocidad_desplazamiento_max)
	temporizador_velocidad = randf_range(tiempo_cambio_velocidad_min, tiempo_cambio_velocidad_max)

func actualizar_objetivo_persecucion(pos_jugador: Vector2, delta: float):
	var min_seguro = limite_mapa_min + Vector2(margen_seguridad_pared, margen_seguridad_pared)
	var max_seguro = limite_mapa_max - Vector2(margen_seguridad_pared, margen_seguridad_pared)
	
	var dir_desde_jugador = (centro_orbita_actual - pos_jugador).normalized()
	if dir_desde_jugador == Vector2.ZERO:
		dir_desde_jugador = Vector2.UP
		
	var destino: Vector2
	
	match estado_actual:
		EstadoIA.ATACANDO:
			print("atacando enemiga")
			# Se lanza encima del jugador
			destino = pos_jugador + (dir_desde_jugador * 20.0)
			
		EstadoIA.ACECHANDO:
			print("acechando enemiga")
			# Mantiene una distancia media y rota lateralmente alrededor de la presa
			var angulo_rodeo = 0.85 * direccion_rodeo_acecho * delta
			var dir_rodeando = dir_desde_jugador.rotated(angulo_rodeo)
			destino = pos_jugador + (dir_rodeando * distancia_acecho)
			
		EstadoIA.GUARDIA:
			print("guardia | dist=", int(centro_orbita_actual.distance_to(pos_jugador)), " | obj=", centro_orbita_objetivo)
			destino = pos_jugador + (dir_desde_jugador * distancia_ideal_combate)
	
	centro_orbita_objetivo = destino.clamp(min_seguro, max_seguro)

func elegir_patron_ataque_random():
	var categorias = patrones_ataque.keys()
	var categoria_elegida = categorias.pick_random()
	
	var lista_subcapas = patrones_ataque[categoria_elegida]
	var base_radio: Vector2 = lista_subcapas.pick_random()
	
	var variacion_x = randf_range(-15.0, 15.0)
	var variacion_y = randf_range(-15.0, 15.0)
	radio_ataque_elegido = Vector2(
		max(50.0, base_radio.x + variacion_x),
		max(50.0, base_radio.y + variacion_y)
	)
	velocidad_ataque_elegida = velocidad_giro_ataque + randf_range(-2.0, 2.5)
