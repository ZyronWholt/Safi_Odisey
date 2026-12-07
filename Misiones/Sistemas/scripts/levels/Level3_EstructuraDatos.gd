extends "res://Misiones/Sistemas/scripts/core/LevelBase.gd"

var array_read := false
var found := []
var output_label: Label
const VALUES := [4, 9, 2, 7, 5]
const TARGETS := [{"index": 1, "value": 9}, {"index": 3, "value": 7}, {"index": 2, "value": 2}]

func _define() -> void:
	level_index = 3
	theme = "server"
	semester_text = "Semestre 3"
	subject_text = "Estructura de Datos"
	code_text = "ISC-301"
	professor_name = "SAFI"
	mission_title = "El laberinto de los números"
	mission_text = "Recorre el laberinto de memoria, consulta el arreglo y encuentra los valores indicados usando sus posiciones."
	steps = ["Consultar el arreglo de datos", "Encontrar el valor 9 en la posición 1", "Encontrar el valor 7 en la posición 3", "Encontrar el valor 2 en la posición 2 y abrir la salida"]
	step_hints = ["Lee el arreglo en la consola central. Recuerda que las posiciones comienzan en cero.", "Localiza el número 9 en el índice 1.", "Localiza el número 7 en el índice 3.", "Localiza el número 2 en el índice 2 para liberar la salida."]
	par_time = 240.0
	start_cell = Vector2i(2, 17)
	blank_map()
	wall_rect(4, 3, 5, 14); wall_rect(9, 5, 10, 17); wall_rect(14, 3, 15, 14); wall_rect(19, 5, 20, 17); wall_rect(24, 3, 25, 14)
	# Pasos abiertos alternados para formar un recorrido tipo laberinto.
	for c in [4, 9, 14, 19, 24]:
		for r in [4, 8, 12, 16]:
			grid[r][c] = "."

func _intro_lines() -> Array:
	return ["SAFI|Has entrado al laberinto de memoria. Los datos están organizados en un arreglo.", "SAFI|Cada elemento ocupa una posición llamada índice. En este reto empezamos a contar desde cero.", "SAFI|Consulta la consola y encuentra los valores solicitados en el índice correcto. ¡Sigue la ruta hasta la salida!"]

func _build_level() -> void:
	add_professor(cpos(2, 2))
	var console = add_station("terminal", cpos(7, 2), "Consultar arreglo", _read_array, Vector2(24, 18))
	console.set_caption("Memoria", 13)
	output_label = add_world_label("ARREGLO\n[4, 9, 2, 7, 5]", Vector2(210, 18), 13, Color(0.45, 1.0, 0.7))
	var positions = [Vector2i(7, 7), Vector2i(12, 10), Vector2i(17, 7), Vector2i(22, 10), Vector2i(27, 16)]
	for i in range(5):
		var item = add_item("code_block", cpos(positions[i].x, positions[i].y), "Revisar posición del arreglo", "Índice %d" % i, _inspect_index.bind(i))
		item.set_caption("[%d] = %d" % [i, VALUES[i]], 12)
	add_decor("server_rack", cpos(27, 3), Vector2(30, 26))
	add_patrol("bug", [cpos(6, 15), cpos(13, 15)], 48.0, Vector2(10, 10), true)
	add_patrol("bug", [cpos(17, 3), cpos(23, 3)], 42.0, Vector2(10, 10), true)

func _read_array() -> void:
	if array_read: toast("El arreglo ya está visible.", UiKit.C_INFO); return
	await say(["Consola de memoria|int datos[5] = {4, 9, 2, 7, 5};", "Consola de memoria|Índice 0 contiene 4, índice 1 contiene 9, índice 2 contiene 2, índice 3 contiene 7 e índice 4 contiene 5.", "SAFI|Recuerda: el índice indica la posición y el primer elemento está en la posición cero."])
	array_read = true
	step_done(0)

func _inspect_index(index: int) -> void:
	if not array_read:
		mistake("Primero consulta la consola para conocer el arreglo."); return
	if index in found: toast("Ya verificaste ese índice.", UiKit.C_INFO); return
	var target_step := -1
	for i in range(TARGETS.size()):
		if int(TARGETS[i]["index"]) == index:
			target_step = i
	if target_step < 0:
		mistake("Ese índice no es el solicitado. Revisa la pista de la misión."); return
	var target_value := int(TARGETS[target_step]["value"])
	var ok = await run_quiz("BÚSQUEDA EN ARREGLO", "¿Qué valor está almacenado en el índice %d?" % index, [str(target_value), str((target_value + 1) % 10), str((target_value + 3) % 10)], 0, "En el arreglo [4, 9, 2, 7, 5], el índice %d contiene %d." % [index, target_value])
	if ok:
		found.append(index)
		if index == 1: step_done(1)
		elif index == 3: step_done(2)
		elif index == 2:
			step_done(3)
			await say(["SAFI|¡Encontraste los tres valores! Has recorrido el arreglo usando sus índices correctamente.", "SAFI|La estructura de datos está dominada. ¡Laberinto completado!"])
			complete_mission()
