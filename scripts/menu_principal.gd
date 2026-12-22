extends Control


func _on_jugar_pressed() -> void:
	get_tree().change_scene_to_file("res://scenas/scena.tscn")


func _on_opciones_pressed() -> void:
	get_tree().change_scene_to_file("res://scenas/opciones.tscn")


func _on_salir_pressed() -> void:
	get_tree().quit()
