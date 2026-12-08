extends RefCounted

static func cargar(codigo_mision: String, cantidad_niveles: int) -> Dictionary:
	var response: Dictionary = await SupabaseManager.get_player_mission_progress()
	if not bool(response.get("ok", false)):
		return response
	var todos: Dictionary = response.get("data", {})
	var registros: Dictionary = todos.get(codigo_mision, {})
	var estrellas: Dictionary = {}
	var puntuaciones: Dictionary = {}
	var nivel_desbloqueado := 1
	for numero in range(1, cantidad_niveles + 1):
		var registro: Variant = registros.get(str(numero))
		if not registro is Dictionary:
			break
		estrellas[numero] = int(registro.get("estrellas", 0))
		puntuaciones[numero] = int(registro.get("puntos", 0))
		nivel_desbloqueado = mini(numero + 1, cantidad_niveles)
	return {
		"ok":true,
		"estrellas":estrellas,
		"puntuaciones":puntuaciones,
		"nivel_desbloqueado":nivel_desbloqueado,
		"registros":registros.duplicate(true)
	}

static func guardar(codigo_mision: String, nivel: int, estrellas: int, puntos: int, errores: int = -1, duracion: int = -1) -> Dictionary:
	return await SupabaseManager.save_mission_result(
		codigo_mision,
		nivel,
		estrellas,
		puntos,
		errores,
		duracion
	)

static func reiniciar(codigo_mision: String) -> Dictionary:
	return await SupabaseManager.reset_mission_progress(codigo_mision)
