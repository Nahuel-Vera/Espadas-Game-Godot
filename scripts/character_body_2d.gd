extends RigidBody2D

var agarrado = false
var punto_agarre_local: Vector2 = Vector2.ZERO

# Ajustá estos valores en el Inspector:
@export var fuerza_agarre: float = 350.0         # Qué tan fuerte sigue al mouse (más bajo = más pesada)
@export var amortiguacion: float = 0.82         # Evita que rebote como un yo-yo (0.8 a 0.95)
@export var velocidad_soltar: float = 2500.0    # Si supera esto al moverla, se suelta de la mano
@export var velocidad_tope_en_mano: float = 3000.0 # Tope máximo SOLO mientras la tenés agarrada

func _ready():
	input_pickable = true

func _physics_process(_delta):
	if agarrado:
		# Calculamos dónde está actualmente en el mundo el punto exacto donde hiciste clic
		var punto_agarre_global = to_global(punto_agarre_local)
		var pos_mouse = get_global_mouse_position()
		
		# Calculamos la fuerza hacia el cursor
		var direccion = pos_mouse - punto_agarre_global
		var fuerza = direccion * fuerza_agarre * mass
		
		# Aplicamos la fuerza en el punto exacto donde agarraste la espada (para que rote natural)
		apply_force(fuerza, punto_agarre_global - global_position)
		
		# Amortiguamos un poco para que no oscile infinitamente
		linear_velocity *= amortiguacion
		angular_velocity *= amortiguacion
		
		# Si supera la velocidad de agarre, se resbala de la mano
		if linear_velocity.length() > velocidad_soltar:
			soltar_objeto()

func _integrate_forces(state: PhysicsDirectBodyState2D):
	# El límite de velocidad SOLO aplica mientras la tenés agarrada.
	# Al soltarla, la gravedad la acelera con todo su peso real.
	if agarrado:
		if state.linear_velocity.length() > velocidad_tope_en_mano:
			state.linear_velocity = state.linear_velocity.limit_length(velocidad_tope_en_mano)

func _input_event(_viewport, event, shape_idx):
	# shape_idx == 0 asegura que SOLO detecte el primer CollisionShape2D (el de arriba en el árbol)
	if shape_idx == 0 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not agarrado:
			agarrar_objeto()

# Usamos _input para detectar cuando soltás el clic incluso si el mouse salió fuera de la espada
func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed and agarrado:
			soltar_objeto()

func agarrar_objeto():
	agarrado = true
	sleeping = false
	# Guardamos el punto exacto de la espada donde hiciste clic (ej: el mango o la punta)
	punto_agarre_local = to_local(get_global_mouse_position())

func soltar_objeto():
	agarrado = false
