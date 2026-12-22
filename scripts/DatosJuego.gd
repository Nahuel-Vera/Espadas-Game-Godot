extends Node

var ronda: int = 1

# Acumuladores del Jugador
var player_dano_extra: int = 0
var player_vida_extra: int = 0
var player_escala_minion: float = 1.0
var player_escala_arma: float = 1.0

# Acumuladores del Enemigo
var enemy_dano_extra: int = 0
var enemy_vida_extra: int = 0
var enemy_escala_minion: float = 1.0
var enemy_escala_arma: float = 1.0

func siguiente_ronda() -> void:
	ronda += 1
	# El enemigo elige una mejora al azar cada ronda igual que tú
	var opciones = ["fuerza", "vida", "menor_tamaño_minion", "tamano_arma", "menor_tamaño_arma"]
	var elegida = opciones.pick_random()
	
	match elegida:
		"fuerza": enemy_dano_extra += 10
		"vida": enemy_vida_extra += 50
		"menor_tamaño_minion": enemy_escala_minion *= 0.85
		"tamano_arma": enemy_escala_arma *= 1.15
		"menor_tamaño_arma": enemy_escala_arma *= 0.85

func reiniciar_partida() -> void:
	ronda = 1
	player_dano_extra = 0
	player_vida_extra = 0
	player_escala_minion = 1.0
	player_escala_arma = 1.0
	
	enemy_dano_extra = 0
	enemy_vida_extra = 0
	enemy_escala_minion = 1.0
	enemy_escala_arma = 1.0
