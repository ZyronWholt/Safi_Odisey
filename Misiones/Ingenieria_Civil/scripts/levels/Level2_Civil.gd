extends "res://Misiones/Ingenieria_Civil/scripts/core/LevelBase.gd"

var instrument := false
var marked_points := []
var distances := false
var elevations := false
var recorded := false
var _points := []

func _define() -> void:
	level_index = 2
	theme = "terrain"
	semester_text = "Segundo semestre"
	subject_text = "Topografía"
	code_text = "CIV-202"
	professor_name = "Topógrafa Vega"

	mission_title = "Medición y registro de un terreno pequeño"
	mission_text = "Reconoce los instrumentos, establece puntos de referencia, mide distancias y desniveles, registra los datos y dibuja el contorno del terreno."

	steps = [
		"Reconocer nivel, cinta y teodolito",
		"Identificar y marcar puntos de referencia",
		"Medir distancias entre los puntos",
		"Medir diferencias de altura o desniveles",
		"Anotar los datos y dibujar el contorno del terreno"
	]

	step_hints = [
		"Revisa el equipo topográfico junto al campamento.",
		"Marca los cuatro vértices del terreno con las estacas de referencia.",
		"Mide las distancias entre los puntos A, B, C y D.",
		"Usa el nivel para identificar el desnivel entre las estaciones.",
		"Registra las lecturas en la libreta y traza el contorno del lote."
	]

	par_time = 300.0
	start_cell = Vector2i(3, 16)
	blank_map()
	stripe_rect(1, 9, 28, 9)


func _intro_lines() -> Array:
	return [
		"Topógrafa Vega|Estás en el frente de movimiento de tierras de una obra. Antes de excavar y cimentar, el equipo topográfico debe representar fielmente la superficie del terreno.",
		"Topógrafa Vega|Reconoce el nivel, la cinta y el teodolito; luego establecerás referencias, medirás distancias y comprobarás desniveles.",
		"Topógrafa Vega|No olvides registrar cada lectura: un dato sin punto de referencia pierde utilidad."
	]


func _build_level() -> void:
	add_professor(cpos(3, 3))

	var kit = add_station("civil_level", cpos(7, 3), "Revisar instrumentos topográficos", _on_kit, Vector2(24, 20), 48)
	kit.set_caption("Nivel / cinta / teodolito")

	var pts = [
		Vector2i(5, 7),
		Vector2i(23, 7),
		Vector2i(23, 16),
		Vector2i(5, 16)
	]

	for i in range(4):
		var st = add_station(
			"civil_stake",
			cpos(pts[i].x, pts[i].y),
			"Marcar punto %s" % ["A", "B", "C", "D"][i],
			_on_mark.bind(i),
			Vector2(12, 12),
			40
		)
		st.set_caption("Punto %s" % ["A", "B", "C", "D"][i])
		_points.append(st)

	var tape = add_station("civil_tape", cpos(14, 6), "Medir distancias", _on_distance, Vector2(22, 18), 48)
	tape.set_caption("Cinta métrica")

	var level = add_station("civil_prism", cpos(14, 15), "Medir desniveles", _on_elevation, Vector2(22, 18), 48)
	level.set_caption("Nivel topográfico")

	var book = add_station("civil_blueprint", cpos(27, 17), "Registrar datos y dibujar contorno", _on_record, Vector2(24, 18), 50)
	book.set_caption("Libreta de campo")

	# Frente de movimiento de tierras: maquinaria, estacas y zona delimitada.
	add_decor("civil_excavator", cpos(25, 4), Vector2(42, 24))
	add_decor("civil_cones", cpos(3, 11))
	add_decor("civil_bricks", cpos(27, 12), Vector2(25, 18))
	add_decor("civil_crane", cpos(15, 3))


func _on_kit() -> void:
	if instrument:
		toast("Instrumentos identificados: nivel, cinta métrica y teodolito.", UiKit.C_INFO)
		return

	await say([
		"Equipo topográfico|Nivel: determina diferencias de altura. Cinta: mide distancias lineales. Teodolito: mide ángulos horizontales y verticales."
	])

	instrument = true
	step_done(0)


func _on_mark(i: int) -> void:
	if not instrument:
		toast("Primero reconoce los instrumentos.", UiKit.C_INFO)
		return

	if i in marked_points:
		toast("Este punto ya está marcado.", UiKit.C_INFO)
		return

	var ok: bool = await run_quiz(
		"PUNTOS DE CONTROL",
		"¿Para qué se marcan puntos de referencia en un levantamiento?",
		[
			"Para establecer ubicaciones desde las que se relacionan las mediciones",
			"Para decorar el terreno",
			"Para sustituir todas las mediciones",
			"Para indicar únicamente el norte"
		],
		0,
		"Los puntos de referencia permiten ubicar y relacionar las distancias y elevaciones medidas."
	)

	if ok:
		marked_points.append(i)
		toast("Punto %s marcado (%d/4)." % [["A", "B", "C", "D"][i], marked_points.size()], UiKit.C_GOOD)

		if marked_points.size() == 4:
			step_done(1)


func _on_distance() -> void:
	if marked_points.size() < 4:
		toast("Marca primero los cuatro puntos A, B, C y D.", UiKit.C_INFO)
		return

	if distances:
		return

	var ok: bool = await run_timing(
		"MEDICIÓN DE DISTANCIAS",
		"Toma lecturas entre cada par de vértices y detén el cursor en la zona de precisión.",
		3
	)

	if ok:
		distances = true
		step_done(2)


func _on_elevation() -> void:
	if not distances:
		toast("Primero mide las distancias entre los puntos.", UiKit.C_INFO)
		return

	if elevations:
		return

	var ok: bool = await run_quiz(
		"LECTURA DEL NIVEL",
		"La mira marca 1.20 m en A y 1.55 m en B. ¿Cuál es la diferencia de lectura?",
		[
			"0.35 m",
			"2.75 m",
			"1.20 m",
			"1.55 m"
		],
		0,
		"La diferencia es 1.55 − 1.20 = 0.35 m. La lectura permite calcular el desnivel según la referencia del instrumento."
	)

	if ok:
		elevations = true
		step_done(3)


func _on_record() -> void:
	if not elevations:
		toast("Completa las mediciones de distancia y elevación.", UiKit.C_INFO)
		return

	if recorded:
		return

	var ok: bool = await run_quiz(
		"LIBRETA DE CAMPO",
		"¿Qué debe contener el registro topográfico?",
		[
			"Identificación de puntos, distancias, lecturas y desniveles",
			"Solo un dibujo sin valores",
			"Únicamente el nombre del operador",
			"Medidas sin unidades ni referencias"
		],
		0,
		"La libreta debe conservar las observaciones y datos asociados a cada punto para dibujar el contorno."
	)

	if ok:
		recorded = true
		step_done(4)

		await say([
			"Topógrafa Vega|¡Levantamiento completado! Identificaste el equipo, marcaste referencias, mediste distancias y desniveles y registraste el contorno.",
			"Topógrafa Vega|Ahora llevarás esos conocimientos al laboratorio para preparar y controlar una mezcla de concreto."
		])

		complete_mission()
