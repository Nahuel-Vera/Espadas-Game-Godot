@tool
extends RigidBody2D

# --- Variables de Vida ---
@onready var barra_vida: ProgressBar = $BarraVida_enemy
@export var vida_maxima: int = 100
var vida_actual: int

# --- Variables de Movimiento ---
@export var velocidad_huida: float = 1000.0
@export var velocidad_paseo: float = 200.0
@export var distancia_segura: float = 320.0
@export var suavizado_giro: float = 10.0 # Subido un poco para respuestas más ágiles
@export var objetivo: Node2D

# --- Variables Anti-Paredes ---
@export var distancia_vision_pared: float = 200.0 # Detecta paredes desde más lejos
@export var distancia_minima_pared: float = 100.0  # Margen de seguridad (nunca se acerca más que esto)

# --- Variables de Dash ---
#@export var distancia_activacion_dash: float = 110.0
@export var velocidad_dash: float = 2000.0
@export var duracion_dash: float = 2.0
@export var cooldown_dash: float = 2.0

var tiempo_cooldown_dash: float = 0.0
var tiempo_dash_restante: float = 0.0
var direccion_dash: Vector2 = Vector2.ZERO

# --- Radar (Context Steering) ---
const CANTIDAD_RAYOS: int = 16
var direcciones_radar: Array[Vector2] = []
var peligro: Array[float] = []
var interes: Array[float] = []

var direccion_actual: Vector2 = Vector2.ZERO
var direccion_paseo: Vector2 = Vector2.ZERO
var tiempo_cambio_paseo: float = 0.0
var tiempo_impulso_extra: float = 0.0


#--  --
@export var distancia_activacion_dash: float = 250.0:
	set(valor):
		distancia_activacion_dash = valor
		queue_redraw()

@export var mostrar_rango_debug: bool = true:
	set(valor):
		mostrar_rango_debug = valor
		queue_redraw()

func _draw() -> void:
	if mostrar_rango_debug and Engine.is_editor_hint():
		draw_arc(Vector2.ZERO, distancia_activacion_dash, 0, TAU, 64, Color(0, 1, 0, 0.8), 2.0)
		draw_circle(Vector2.ZERO, distancia_activacion_dash, Color(0, 1, 0, 0.15))


func _ready() -> void:
	# 1. Minion del Jugador
	var monito_p = get_tree().get_first_node_in_group("monito_player")
	if monito_p != null:
		monito_p.vida_maxima += DatosJuego.player_vida_extra
		monito_p.vida_actual = monito_p.vida_maxima
		monito_p.barra_vida.max_value = monito_p.vida_maxima
		monito_p.barra_vida.value = monito_p.vida_actual
		
		for hijo in monito_p.get_children():
			hijo.scale *= DatosJuego.player_escala_minion

	# 2. Espada del Jugador
	var espada_p = get_tree().get_first_node_in_group("espada_player")
	if espada_p != null:
		espada_p.get_node("Area2D_Daño_player").cantidad_daño += DatosJuego.player_dano_extra
		for hijo in espada_p.get_children():
			hijo.scale *= DatosJuego.player_escala_arma

	# 3. Minion del Enemigo
	var monito_e = get_node_or_null("RigidBody2D3_Monito_enmemy")
	if monito_e != null:
		monito_e.vida_maxima += DatosJuego.enemy_vida_extra
		monito_e.vida_actual = monito_e.vida_maxima
		monito_e.barra_vida.max_value = monito_e.vida_maxima
		monito_e.barra_vida.value = monito_e.vida_actual
		
		for hijo in monito_e.get_children():
			hijo.scale *= DatosJuego.enemy_escala_minion

	# 4. Espada del Enemigo
	var espada_e = get_node_or_null("RigidBody2D_enemy")
	if espada_e != null:
		for hijo in espada_e.get_children():
			hijo.scale *= DatosJuego.enemy_escala_arma

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	sleeping = false
	
	if tiempo_cooldown_dash > 0:
		tiempo_cooldown_dash -= delta

	# Escaneamos las paredes SIEMPRE (sirve para huir, pasear y frenar el dash)
	var repulsion_emergencia = escanear_entorno()

	# Prioridad 1: Empujón por daño
	if tiempo_impulso_extra > 0:
		tiempo_impulso_extra -= delta
		# Incluso si recibe daño, evita que se incruste en la pared
		linear_velocity += repulsion_emergencia * 800.0 * delta
		return

	# Prioridad 2: Ejecutando el dash
	if tiempo_dash_restante > 0:
		tiempo_dash_restante -= delta
		# Si durante el dash se acerca demasiado a una pared, corta el dash y rebota suave
		if repulsion_emergencia.length() > 0.3:
			tiempo_dash_restante = 0.0
			direccion_actual = repulsion_emergencia * velocidad_huida
			linear_velocity = direccion_actual
			return
			
		linear_velocity = direccion_dash * velocidad_dash
		direccion_actual = linear_velocity
		return

	var velocidad_objetivo: float = velocidad_paseo
	var direccion_base: Vector2 = Vector2.ZERO

	# Prioridad 3: Decidir objetivo (Huir vs Pasear)
	if objetivo and global_position.distance_to(objetivo.global_position) < distancia_segura:
		var distancia = global_position.distance_to(objetivo.global_position)
		if distancia <= distancia_activacion_dash and tiempo_cooldown_dash <= 0:
			iniciar_dash()
			return
			
		velocidad_objetivo = velocidad_huida
		direccion_base = calcular_vector_huida()
	else:
		tiempo_cambio_paseo -= delta
		if tiempo_cambio_paseo <= 0:
			elegir_nuevo_rumbo_paseo()
		direccion_base = direccion_paseo

	# Combinar el deseo de movimiento con el radar anti-paredes
	var direccion_segura = resolver_direccion_segura(direccion_base)
	
	# Sumar el campo de fuerza si está entrando en la zona prohibida (< 48px)
	var velocidad_deseada = (direccion_segura * velocidad_objetivo) + (repulsion_emergencia * velocidad_huida * 1.5)
	
	# Si hay peligro inminente de choque, giramos mucho más rápido
	var factor_giro = suavizado_giro * (2.5 if repulsion_emergencia != Vector2.ZERO else 1.0)
	direccion_actual = direccion_actual.lerp(velocidad_deseada, clamp(factor_giro * delta, 0.0, 1.0))
	linear_velocity = direccion_actual

# Escanea los 16 rayos y devuelve un vector de empuje si alguna pared viola distancia_minima_pared
func escanear_entorno() -> Vector2:
	# Si los rayos aún no se crearon, los inicializamos aquí para evitar el error
	if direcciones_radar.is_empty():
		direcciones_radar.resize(CANTIDAD_RAYOS)
		peligro.resize(CANTIDAD_RAYOS)
		interes.resize(CANTIDAD_RAYOS)
		for i in range(CANTIDAD_RAYOS):
			var angulo = i * TAU / CANTIDAD_RAYOS
			direcciones_radar[i] = Vector2(cos(angulo), sin(angulo))

	var space_state = get_world_2d().direct_space_state
	var fuerza_repulsion = Vector2.ZERO
	
	for i in range(CANTIDAD_RAYOS):
		var dir = direcciones_radar[i]
		var query = PhysicsRayQueryParameters2D.create(
			global_position, 
			global_position + dir * distancia_vision_pared
		)
		query.exclude = [self]
		query.collision_mask = 1 
		
		var resultado = space_state.intersect_ray(query)
		if resultado:
			var dist_pared = global_position.distance_to(resultado.position)
			peligro[i] = 1.0 - (dist_pared / distancia_vision_pared)
			
			if dist_pared < distancia_minima_pared:
				var intensidad = 1.0 - (dist_pared / distancia_minima_pared)
				fuerza_repulsion += resultado.normal * intensidad
		else:
			peligro[i] = 0.0
			
	return fuerza_repulsion.limit_length(1.0)

func calcular_vector_huida() -> Vector2:
	var pos_amenaza = objetivo.global_position
	if "velocity" in objetivo:
		pos_amenaza += objetivo.velocity * 0.35
	elif "linear_velocity" in objetivo:
		pos_amenaza += objetivo.linear_velocity * 0.35
	return (global_position - pos_amenaza).normalized()

func resolver_direccion_segura(dir_deseada: Vector2) -> Vector2:
	if dir_deseada == Vector2.ZERO:
		return Vector2.ZERO
		
	var distancia_jugador = global_position.distance_to(objetivo.global_position) if objetivo else 999.0

	for i in range(CANTIDAD_RAYOS):
		var dir = direcciones_radar[i]
		var dot = dir.dot(dir_deseada)
		interes[i] = max(0.0, dot)
		
		if distancia_jugador < 120.0:
			var lateralidad = 1.0 - abs(dot)
			interes[i] += lateralidad * 0.65

	var direccion_elegida = Vector2.ZERO
	for i in range(CANTIDAD_RAYOS):
		var peligro_total = peligro[i]
		var prev = (i - 1 + CANTIDAD_RAYOS) % CANTIDAD_RAYOS
		var next = (i + 1) % CANTIDAD_RAYOS
		peligro_total = max(peligro_total, peligro[prev] * 0.65, peligro[next] * 0.65)
		
		# Multiplicamos peligro * 2.5 para que jamás elija una ruta que vaya hacia un muro
		var peso_final = max(0.0, interes[i] - peligro_total * 2.5)
		direccion_elegida += direcciones_radar[i] * peso_final

	return direccion_elegida.normalized()

func iniciar_dash() -> void:
	tiempo_cooldown_dash = cooldown_dash
	tiempo_dash_restante = duracion_dash
	direccion_dash = resolver_direccion_segura(calcular_vector_huida())
	
	# Si está completamente rodeado de paredes, cancela el dash para no chocar
	if direccion_dash == Vector2.ZERO:
		tiempo_dash_restante = 0.0
		return
	
	modulate.a = 0.9
	await get_tree().create_timer(duracion_dash).timeout
	if is_instance_valid(self):
		modulate.a = 1.0

func elegir_nuevo_rumbo_paseo() -> void:
	tiempo_cambio_paseo = randf_range(1.5, 3.5)
	if randf() < 0.3:
		direccion_paseo = Vector2.ZERO
	else:
		var angulo = randf() * TAU
		direccion_paseo = Vector2(cos(angulo), sin(angulo))

func recibir_daño(cantidad: int) -> void:
	vida_actual -= cantidad
	vida_actual = clamp(vida_actual, 0, vida_maxima)
	barra_vida.value = vida_actual
	
	if objetivo:
		tiempo_dash_restante = 0.0
		tiempo_impulso_extra = 0.25
		var impulso = resolver_direccion_segura((global_position - objetivo.global_position).normalized()) * 420.0
		linear_velocity = impulso
		direccion_actual = impulso
		
	if vida_actual <= 0:
		morir()

func morir() -> void:
	queue_free()
