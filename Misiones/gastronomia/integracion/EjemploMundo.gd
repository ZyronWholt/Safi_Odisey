extends Node2D
## EJEMPLO: copia lo de _ready() al script de la escena principal de tu juego
## (el mapa/escuela donde camina tu personaje). Cambia $Jugador por el nombre
## real del nodo de tu personaje.

@onready var jugador: Node2D = $Jugador


func _ready() -> void:
	# 1) Si venimos de la misión, reaparecer frente a la puerta del salón.
	var pos: Variant = GastroGame.take_return_position()
	if pos != null:
		jugador.global_position = pos

	# 2) Revisar cómo le fue al jugador en la misión.
	var r: Dictionary = GastroGame.take_last_result()
	if not r.is_empty():
		if r["completada"]:
			print("¡Misión del semestre %d completada con %d estrellas!" % [r["nivel"], r["estrellas"]])
			# Aquí actualiza TU sistema de misiones, por ejemplo:
			# MisMisiones.marcar_completada("gastronomia")
			# $Puerta2.queue_free()   # abrir el siguiente camino, dar recompensa, etc.
		else:
			print("El jugador salió de la misión sin terminarla.")

	# 3) En cualquier momento puedes preguntar si ya pasó un semestre:
	# if GastroGame.is_level_completed(2): ...
