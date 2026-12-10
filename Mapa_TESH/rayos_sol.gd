extends Control

const COLOR_RAYO := Color(1.0, 0.88, 0.66)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	_dibujar_rayo(0.02, 0.11, 0.065)
	_dibujar_rayo(0.34, 0.14, 0.05)
	_dibujar_rayo(0.70, 0.10, 0.055)


func _dibujar_rayo(inicio: float, ancho: float, intensidad: float) -> void:
	var izquierda := size.x * inicio
	var centro := izquierda + size.x * ancho * 0.5
	var derecha := izquierda + size.x * ancho
	var inclinacion := size.x * 0.18
	var transparente := Color(COLOR_RAYO, 0.0)
	var luz_superior := Color(COLOR_RAYO, intensidad)
	var luz_inferior := Color(COLOR_RAYO, intensidad * 0.25)

	draw_primitive(
		PackedVector2Array([
			Vector2(izquierda, 0), Vector2(centro, 0),
			Vector2(centro + inclinacion, size.y), Vector2(izquierda + inclinacion, size.y)
		]),
		PackedColorArray([transparente, luz_superior, luz_inferior, transparente]),
		PackedVector2Array()
	)
	draw_primitive(
		PackedVector2Array([
			Vector2(centro, 0), Vector2(derecha, 0),
			Vector2(derecha + inclinacion, size.y), Vector2(centro + inclinacion, size.y)
		]),
		PackedColorArray([luz_superior, transparente, transparente, luz_inferior]),
		PackedVector2Array()
	)
