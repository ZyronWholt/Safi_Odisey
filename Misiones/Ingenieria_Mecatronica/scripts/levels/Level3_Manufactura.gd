extends "res://Misiones/Ingenieria_Mecatronica/scripts/core/LevelBase.gd"
## SEMESTRE 3 - Procesos de Fabricación (MTC-1022): fabricar un eje en el torno.

var blueprint_read: bool = false
var _bars: Dictionary = {}
var _bar_names: Dictionary = {
	"aluminio": "Aluminio 6061", "acero": "Acero 1018", "plastico": "Plástico ABS", "madera": "Madera de pino",
}


func _define() -> void:
	level_index = 3
	theme = "taller"
	semester_text = "Semestre 3"
	subject_text = "Procesos de Fabricación"
	code_text = "MTC-1022"
	professor_name = "M.C. Herrera"
	mission_title = "Fabricar un eje de transmisión"
	mission_text = "Sigue el proceso de manufactura: lee el plano, elige la materia prima, maquínala, inspecciónala y entrégala. ¡Cuidado con los montacargas!"
	steps = [
		"Revisar el plano de la pieza",
		"Seleccionar la materia prima correcta",
		"Tornear la pieza al diámetro del plano",
		"Perforar el barreno en el taladro",
		"Inspeccionar la pieza con el calibrador vernier",
		"Entregar la pieza a Control de Calidad",
	]
	step_hints = [
		"Lee el plano en la mesa de arriba a la izquierda.",
		"Elige la barra correcta en el estante superior y cruza el carril del montacargas hacia el torno.",
		"Con la barra en las manos, usa el torno (abajo a la izquierda).",
		"Lleva la pieza torneada al taladro (abajo al centro).",
		"Mide la pieza en la mesa de inspección (abajo a la derecha).",
		"Cruza de nuevo el carril y entrega la pieza en Control de Calidad (arriba a la derecha).",
	]
	par_time = 300.0
	start_cell = Vector2i(3, 7)
	blank_map()
	stripe_rect(1, 9, 28, 10)


func _intro_lines() -> Array:
	return [
		"M.C. Herrera|Bienvenido al taller. En Procesos de Fabricación aprenderás a transformar materia prima en piezas útiles.",
		"M.C. Herrera|Hoy fabricarás un eje de transmisión: plano, material, torneado, taladrado, inspección y entrega.",
		"M.C. Herrera|Ojo: el montacargas circula por el carril amarillo y las chispas de las máquinas intermitentes queman. Mide tus tiempos.",
	]


func _build_level() -> void:
	add_professor(cpos(3, 5), Callable())
	# arriba: plano, materiales, control de calidad
	var bp = add_station("board_white", Vector2(192, 80), "Revisar el plano", _on_blueprint, Vector2(60, 24), 56.0)
	bp.set_caption("Plano", 13, Color(1, 1, 1), 20.0)
	var names: Array = ["aluminio", "acero", "plastico", "madera"]
	for i in range(names.size()):
		var id: String = names[i]
		var it = add_item("bar_" + id, cpos(11 + i * 3, 1), "Tomar: " + str(_bar_names[id]), str(_bar_names[id]), _on_bar.bind(id))
		_bars[id] = it
	var qc = add_station("qc_table", Vector2(26 * TILE, 80), "Entregar a Control de Calidad", _on_qc, Vector2(60, 24), 58.0)
	qc.set_caption("Control de Calidad", 13, Color(1, 1, 1), 20.0)
	# abajo: máquinas
	var tn = add_station("lathe", Vector2(6 * TILE, 13 * TILE + 16), "Usar el torno", _on_lathe, Vector2(60, 24), 58.0)
	tn.set_caption("Torno", 13, Color(1, 1, 1), 20.0)
	var tl = add_station("drill", cpos(14, 13), "Usar el taladro", _on_drill, Vector2(24, 22), 46.0)
	tl.set_caption("Taladro", 13, Color(1, 1, 1), 18.0)
	var ib = add_station("inspect_bench", Vector2(24 * TILE, 13 * TILE + 16), "Medir con el calibrador", _on_inspect, Vector2(60, 24), 58.0)
	ib.set_caption("Inspección", 13, Color(1, 1, 1), 20.0)
	# decoración
	add_decor("crate", cpos(1, 18), Vector2(28, 28))
	add_decor("crate", cpos(2, 18), Vector2(28, 28))
	add_decor("barrel", cpos(28, 18), Vector2(22, 22))
	add_decor("barrel", cpos(28, 17), Vector2(22, 22))
	add_decor("crate", cpos(27, 1), Vector2(28, 28))
	# peligros
	add_patrol("forklift", [Vector2(48, 320), Vector2(912, 320)], 120.0, Vector2(30, 14), true)
	add_zone(cpos(10, 15), Vector2(64, 64), 1.3, 2.4, 0.8, 0.0)
	add_zone(cpos(19, 15), Vector2(64, 64), 1.3, 2.4, 0.8, 1.7)


# ------------------------------------------------------------------ eventos
func _on_blueprint() -> void:
	if blueprint_read:
		await say(["Plano|EJE DE TRANSMISION: acero 1018, diámetro 20 mm (+/- 0.05 mm), longitud 100 mm."])
		return
	await say([
		"Plano|EJE DE TRANSMISION - Material: acero 1018 (resistente y maquinable).",
		"Plano|Diámetro: 20 mm con tolerancia de +/- 0.05 mm. Longitud: 100 mm. Lleva un barreno para la cuña.",
		"Plano|El eje transmitirá torque en un reductor, así que debe resistir esfuerzos de torsión.",
	])
	blueprint_read = true
	step_done(0)


func _on_bar(id: String) -> void:
	var node = _bars[id]
	if not blueprint_read:
		mistake("Primero revisa el plano para saber qué material pide.", 10)
		return
	if player.carrying != "":
		toast("Ya llevas un objeto. Suéltalo con Q.", UiKit.C_INFO)
		return
	if id == "acero":
		pickup_item(node, "barra_acero", "bar_acero")
		step_done(1)
		toast("Llévala al torno (abajo a la izquierda).", UiKit.C_GOOD)
	elif id == "aluminio":
		mistake("El aluminio es muy blando para un eje que transmite torque. El plano pide acero 1018.")
	elif id == "plastico":
		mistake("El plástico ABS se deformaría con la carga. El plano pide acero 1018.")
	else:
		mistake("La madera no sirve para ejes mecánicos: se fractura y absorbe humedad.")


func _on_lathe() -> void:
	if player.carrying != "barra_acero":
		if is_done(2):
			toast("El torneado ya está listo.", UiKit.C_INFO)
		else:
			toast("Necesitas la barra de acero en las manos.", UiKit.C_INFO)
		return
	var ok: bool = await run_timing("TORNO: PASADAS DE CILINDRADO",
		"Detén el carro cuando el cursor esté en la zona verde para retirar la cantidad exacta de material.", 3)
	if ok:
		transform_carried("eje_torneado", "shaft")
		step_done(2)


func _on_drill() -> void:
	if player.carrying != "eje_torneado":
		toast("Lleva aquí la pieza ya torneada.", UiKit.C_INFO)
		return
	var ok: bool = await run_mash("TALADRO DE COLUMNA", "Mantén el avance: presiona E repetidamente para taladrar el barreno de la cuña.")
	if ok:
		transform_carried("eje_taladrado", "shaft")
		step_done(3)


func _on_inspect() -> void:
	if player.carrying != "eje_taladrado":
		toast("Lleva aquí la pieza taladrada para inspeccionarla.", UiKit.C_INFO)
		return
	var ok: bool = await run_quiz(
		"INSPECCIÓN CON VERNIER",
		"El calibrador vernier marca 20.03 mm. El plano indica 20 mm con tolerancia de +/- 0.05 mm (de 19.95 a 20.05 mm). ¿Qué decides?",
		["Aceptar la pieza: está dentro de tolerancia", "Rechazarla: no mide exactamente 20 mm", "Volver a tornear 1 mm", "Aceptarla sin medir"], 0,
		"20.03 mm está entre 19.95 y 20.05 mm, por lo tanto cumple la tolerancia del plano.")
	if ok:
		transform_carried("eje_aprobado", "shaft")
		step_done(4)
		toast("Pieza aprobada. Llévala a Control de Calidad (cuidado con el montacargas).", UiKit.C_GOOD)


func _on_qc() -> void:
	if player.carrying != "eje_aprobado":
		toast("Aquí se entrega la pieza ya inspeccionada y aprobada.", UiKit.C_INFO)
		return
	consume_carried()
	step_done(5)
	await say([
		"M.C. Herrera|¡Pieza aprobada! Seguiste el proceso completo: plano, material, torneado, taladrado e inspección.",
		"M.C. Herrera|Con esto sabrás fabricar los componentes de tus propios robots. Ahora, a darle energía: ¡Circuitos Eléctricos!",
	])
	complete_mission()
