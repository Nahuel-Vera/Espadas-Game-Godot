extends Camera2D

# Te permite arrastrar el nodo objetivo directamente desde el Inspector
@export var objetivo: Node2D

func _process(_delta: float) -> void:
	if is_instance_valid(objetivo):
		global_position = objetivo.global_position
