extends "res://Misiones/Ingenieria_Industrial/scripts/core/LevelBase.gd"

const PIECES = ["acero", "aluminio", "placa"]
const TEX = {"acero":"bar_acero", "aluminio":"bar_aluminio", "placa":"shaft"}
const LABEL = {"acero":"Barra de acero", "aluminio":"Barra de aluminio", "placa":"Pieza tipo placa"}
const LENGTH_READINGS = {"acero":"80 mm", "aluminio":"60 mm", "placa":"40 mm"}
# Dimensiones de referencia de cada muestra: largo x ancho x grosor.
const DIMENSIONS = {
	"acero": {"largo":"80 mm", "ancho":"20 mm", "grosor":"10 mm"},
	"aluminio": {"largo":"60 mm", "ancho":"15 mm", "grosor":"8 mm"},
	"placa": {"largo":"40 mm", "ancho":"30 mm", "grosor":"5 mm"}
}
const PIECE_QUESTIONS = {
	"acero": {
		"question":"En la ficha de la barra de acero, ¿qué lectura de largo debes registrar?",
		"options":["80 mm", "8 mm", "800 mm", "18 mm"],
		"correct":0,
		"explanation":"La lectura de largo de esta muestra es 80 mm. Regístrala junto con ancho y grosor."
	},
	"aluminio": {
		"question":"El calibrador indica 60 mm en el largo de la barra de aluminio. ¿Qué valor anotas?",
		"options":["60 mm", "6 mm", "16 mm", "600 mm"],
		"correct":0,
		"explanation":"El valor se registra con su unidad: 60 mm. No debes cambiar la escala ni omitir unidades."
	},
	"placa": {
		"question":"La placa tiene un largo indicado de 40 mm. ¿Cuál es el registro correcto?",
		"options":["40 mm", "4 mm", "400 mm", "14 mm"],
		"correct":0,
		"explanation":"La lectura correcta es 40 mm. Cada dato debe anotarse claramente y con su unidad."
	}
}

var objects: Dictionary = {}
var measured: Dictionary = {}
var instrument_selected: bool = false
var report_done: bool = false
var precision_checked: bool = false

func _define() -> void:
	level_index = 3
	theme = "taller"
	semester_text = "Misión 3"
	subject_text = "Metrología y Normalización"
	code_text = "II-MN-03"
	professor_name = "Ing. Ortega"
	mission_title = "Inspecciona y mide piezas industriales"
	mission_text = "Selecciona el instrumento adecuado, calibra tu medición, mide tres piezas, registra lecturas y decide si cumplen las especificaciones."
	steps = [
		"Identificar las piezas de muestra",
		"Seleccionar y preparar el instrumento de medición",
		"Medir y registrar las dimensiones de las tres piezas",
		"Comparar resultados y entregar el reporte de calidad"
	]
	step_hints = [
		"Observa las tres muestras del área de inspección.",
		"Ve al banco de metrología y selecciona regla o calibrador según la precisión requerida.",
		"Lleva cada pieza al banco, lee su dimensión y registra el valor correcto.",
		"Revisa la tolerancia, completa el control de precisión y entrega el reporte."
	]
	par_time = 280.0
	start_cell = Vector2i(3, 16)
	blank_map()
	wall_rect(9, 3, 9, 7)
	wall_rect(20, 11, 20, 17)

func _intro_lines() -> Array:
	return [
		"Ing. Ortega|Bienvenido al laboratorio de metrología. Aquí comprobamos que las piezas fabricadas tengan las dimensiones solicitadas.",
		"Ing. Ortega|Inspeccionarás una barra de acero, una barra de aluminio y una pieza tipo placa. Cada muestra tiene una lectura de referencia.",
		"Ing. Ortega|Primero elige el instrumento, después lleva las piezas al banco, registra sus medidas y finalmente decide si los resultados cumplen la especificación."
	]

func _build_level() -> void:
	add_professor(cpos(4, 4), _on_professor)
	for i in range(PIECES.size()):
		var id: String = PIECES[i]
		var it = add_item(TEX[id], cpos(6 + i * 5, 16), "Tomar: " + LABEL[id], id, _on_piece.bind(id))
		it.set_caption(LABEL[id], 11, Color.WHITE, 15.0)
		objects[id] = it
	var instrument = add_station("scale_lab", cpos(22, 6), "Seleccionar instrumento de medición", _on_instrument, Vector2(34, 24), 58.0)
	instrument.sprite.scale = Vector2(1.2, 1.2)
	instrument.set_caption("BANCO DE METROLOGÍA", 12, Color(1.0, 0.88, 0.35), 30.0)
	var bench = add_station("inspect_bench", cpos(22, 10), "Medir pieza y registrar lectura", _on_measure, Vector2(50, 24), 58.0)
	bench.sprite.scale = Vector2(1.15, 1.15)
	bench.set_caption("MESA DE MEDICIÓN", 12, Color.WHITE, 28.0)
	var qc = add_station("qc_table", cpos(22, 15), "Comparar resultados y entregar reporte", _on_report, Vector2(48, 22), 56.0)
	qc.set_caption("CONTROL DE CALIDAD", 12, Color.WHITE, 22.0)
	add_decor("locker", cpos(2, 11), Vector2(24, 24))
	add_decor("crate", cpos(27, 3), Vector2(24, 24))
	add_decor("plant", cpos(27, 18))
	add_world_label("MUESTRAS", cpos(8, 2), 12, Color(0.65, 0.85, 1.0))
	add_world_label("MEDICIÓN Y REGISTRO", cpos(20, 2), 12, Color(0.65, 0.85, 1.0))

func _on_professor() -> void:
	if not is_done(0):
		step_done(0, 125)
		await say([
			"Ing. Ortega|La regla sirve para medidas generales. El calibrador permite medir dimensiones pequeñas con mayor precisión.",
			"Ing. Ortega|En este ejercicio registrarás largo, ancho y grosor. Empieza preparando el instrumento en el banco de metrología."
		])
	else:
		await say(_professor_lines())

func _on_instrument() -> void:
	if instrument_selected:
		toast("Instrumento preparado. Ya puedes llevar las muestras a la mesa de medición.", UiKit.C_GOOD)
		return
	var choice = await run_quiz("SELECCIÓN DEL INSTRUMENTO", "Debes medir con precisión el grosor de una pieza pequeña. ¿Qué instrumento conviene utilizar?", [
		"Calibrador",
		"Regla de papel",
		"Compás de dibujo",
		"Transportador"
	], 0, "El calibrador permite medir dimensiones pequeñas con mayor precisión que una regla común.")
	if choice:
		instrument_selected = true
		step_done(1, 150)
		await say(["Ing. Ortega|Instrumento seleccionado y listo. Ahora toma una muestra a la vez, colócala en el banco y registra la lectura indicada."])

func _on_piece(id: String) -> void:
	if measured.has(id):
		toast("Esta muestra ya fue medida y registrada.", UiKit.C_INFO)
		return
	if not instrument_selected:
		toast("Primero selecciona y prepara el instrumento en el banco de metrología.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Lleva una pieza a la vez a la mesa de medición.", UiKit.C_INFO)
		return
	pickup_item(objects[id], id, TEX[id])
	toast("Muestra recogida. Llévala a la mesa para medirla.", UiKit.C_GOOD)

func _on_measure() -> void:
	var id: String = player.carrying
	if not PIECES.has(id):
		toast("Primero recoge una muestra industrial.", UiKit.C_INFO)
		return
	if not instrument_selected:
		toast("Selecciona el calibrador o la regla antes de medir.", UiKit.C_INFO)
		return
	var data: Dictionary = PIECE_QUESTIONS[id]
	var ok = await run_quiz("LECTURA · " + LABEL[id].to_upper(), str(data.question), data.options, int(data.correct), str(data.explanation))
	if not ok:
		return
	var dims: Dictionary = DIMENSIONS[id]
	measured[id] = "%s × %s × %s" % [dims.largo, dims.ancho, dims.grosor]
	consume_carried()
	toast("Medición guardada: %s (%d/3)." % [LABEL[id], measured.size()], UiKit.C_GOOD)
	await say([
		"Ing. Ortega|¡Medición completada: %s!" % LABEL[id],
		"Ing. Ortega|Largo: %s\nAncho: %s\nGrosor: %s" % [dims.largo, dims.ancho, dims.grosor],
		"Ing. Ortega|Anota estas tres dimensiones en tu hoja de inspección. Todas las medidas están expresadas en milímetros."
	])
	if measured.size() == 1:
		await say(["Ing. Ortega|Primera muestra registrada. Continúa con las otras dos piezas; podrás consultar sus dimensiones en cada medición."])
	elif measured.size() == 2:
		await say(["Ing. Ortega|Segunda muestra registrada. Solo falta medir la última pieza."])
	elif measured.size() == 3:
		step_done(2, 200)
		await say([
			"Ing. Ortega|¡Ya tienes las tres muestras medidas! Este es el resumen de tu hoja:",
			"Ing. Ortega|Barra de acero: %s\nBarra de aluminio: %s\nPieza tipo placa: %s" % [measured.acero, measured.aluminio, measured.placa],
			"Ing. Ortega|Ahora revisarás la precisión del registro y compararás los resultados con las especificaciones."
		])

func _on_report() -> void:
	if measured.size() < PIECES.size():
		toast("Debes medir y registrar las tres muestras antes del reporte.", UiKit.C_INFO)
		return
	if report_done:
		toast("El reporte de inspección ya fue entregado.", UiKit.C_GOOD)
		return
	if not precision_checked:
		var precise = await run_timing("VERIFICACIÓN DE PRECISIÓN", "Confirma tres lecturas: presiona E o Espacio cuando el indicador esté dentro de la zona verde.", 3)
		if not precise:
			toast("La lectura necesita una nueva revisión. Vuelve a intentarlo.", UiKit.C_INFO)
			return
		precision_checked = true
		await say(["Ing. Ortega|Lecturas verificadas. Falta decidir qué hacer cuando una dimensión queda fuera de la tolerancia permitida."])
	var ok = await run_quiz("REPORTE DE CALIDAD", "Si una dimensión medida no coincide con la especificación, ¿qué debes hacer?", [
		"Registrar la diferencia y señalar la pieza para revisión",
		"Modificar el dato para que coincida",
		"Ignorar la diferencia",
		"Borrar el registro"
	], 0, "Toda diferencia debe documentarse para que el área de calidad determine la acción correspondiente.")
	if ok:
		report_done = true
		step_done(3, 200)
		await say([
			"Ing. Ortega|¡Reporte entregado! Seleccionaste el instrumento, registraste las lecturas y verificaste los resultados.",
			"Ing. Ortega|La metrología ayuda a detectar desviaciones y mantener la calidad en los procesos industriales. ¡Has completado las tres misiones de Ingeniería Industrial!"
		])
		complete_mission()
