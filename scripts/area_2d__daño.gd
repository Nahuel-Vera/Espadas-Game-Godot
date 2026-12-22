extends Area2D

@export var cantidad_daño: int = 10
@export var cooldown_ataque: float = 0.6
@export var duracion_stun: float = 0.50

var tiempo_restante: float = 0.0

func _ready() -> void:
	body_shape_entered.connect(_on_body_shape_entered)

func _physics_process(delta: float) -> void:
	if tiempo_restante > 0.0:
		tiempo_restante -= delta
		return

	for body in get_overlapping_bodies():
		if body == get_parent():
			continue
			
		if body.has_method("recibir_daño"):
			hacer_daño(body)
			tiempo_restante = cooldown_ataque
			break

func _on_body_shape_entered(body_rid: RID, body: Node2D, body_shape_index: int, local_shape_index: int) -> void:
	if body == get_parent() or not is_instance_valid(body):
		return

	# Obtenemos el nodo CollisionShape2D exacto que fue golpeado
	var shape_owner = body.shape_find_owner(body_shape_index)
	var shape_node = body.shape_owner_get_owner(shape_owner)

	# Si es el mango y el cuerpo tiene la función de stun, la ejecutamos
	if shape_node and shape_node.name == "CollisionShape2D_mango_enemy":
		if body.has_method("aplicar_stun"):
			body.aplicar_stun(duracion_stun)

func hacer_daño(objetivo: Node2D) -> void:
	print("HAGO DAÑO a: ", objetivo.name)
	objetivo.recibir_daño(cantidad_daño)
