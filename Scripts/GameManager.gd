
extends Node

# Estado global del juego
var dialogo_activo: bool = false

signal dialogo_iniciado
signal dialogo_cerrado


func activar_dialogo() -> void:
	if dialogo_activo:
		return

	dialogo_activo = true
	dialogo_iniciado.emit()


func desactivar_dialogo() -> void:
	if not dialogo_activo:
		return

	dialogo_activo = false
	dialogo_cerrado.emit()
