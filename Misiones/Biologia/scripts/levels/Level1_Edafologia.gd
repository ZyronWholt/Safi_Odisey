extends "res://Misiones/Biologia/scripts/core/LevelBase.gd"
## SEMESTRE 1 - Edafología (AEF-1019): muestreo y análisis de suelo en campo.

var samples: Array = [false, false, false]
var profile_done: bool = false
var ph_done: bool = false
var texture_done: bool = false
var _spots: Array = []
var _auger = null
var _bag = null


func _define() -> void:
	level_index = 1
	theme = "campo"
	semester_text = "Semestre 1"
	subject_text = "Edafología"
	code_text = "AEF-1019"
	professor_name = "Dr. Ortega"
	mission_title = "Muestreo y análisis de suelo"
	mission_text = "La edafología estudia el suelo. Toma muestras en campo, mide su pH, clasifica su textura y entrégalas etiquetadas. ¡Cuidado con las avispas y el lodo!"
	steps = [
		"Estudiar el perfil del suelo y responder",
		"Recoger la barrena en la mesa de campo",
		"Tomar 3 muestras en los puntos marcados con banderas",
		"Medir el pH de las muestras",
		"Clasificar la textura con el tamiz",
		"Entregar las muestras etiquetadas al Dr. Ortega",
	]
	step_hints = [
		"Acércate al perfil del suelo (letrero de arriba) y responde su pregunta.",
		"Toma la barrena de la mesa de campo (abajo, al centro).",
		"Con la barrena en las manos, ve a las 3 banderas rojas y perfora. Esquiva avispas y lodo.",
		"Usa el kit de pH (centro de la pradera) para medir la acidez.",
		"Usa el tamiz (junto al kit de pH) para clasificar la textura.",
		"Toma la bolsa con las muestras etiquetadas y llévasela al Dr. Ortega.",
	]
	par_time = 300.0
	start_cell = Vector2i(3, 15)
	blank_map()
	stripe_rect(1, 9, 28, 10)
	wall_rect(11, 5, 13, 6)
	wall_rect(23, 2, 25, 3)
	wall_rect(16, 12, 18, 13)


func _intro_lines() -> Array:
	return [
		"Dr. Ortega|¡Bienvenido a tu primer semestre de Biología! Hoy trabajaremos en campo con Edafología, la ciencia que estudia el suelo.",
		"Dr. Ortega|El suelo es la base de los ecosistemas: de él dependen las plantas, los hongos y miles de organismos.",
		"Dr. Ortega|Tu misión: estudiar el perfil del suelo, tomar 3 muestras con la barrena, medir su pH y clasificar su textura. Cuidado con las avispas y los charcos de lodo.",
		"Dr. Ortega|Muévete con WASD o flechas, interactúa con E y suelta lo que cargas con Q. Sigue los objetivos del panel derecho. ¡Suerte!",
	]


func _build_level() -> void:
	add_professor(cpos(5, 17), _on_professor)
	# árboles
	for c in [Vector2i(2, 4), Vector2i(27, 17), Vector2i(3, 11), Vector2i(21, 16)]:
		add_decor("tree", cpos(c.x, c.y), Vector2(22, 22))
	add_decor("plant", cpos(8, 14), Vector2(18, 16))
	# perfil del suelo
	var pf = add_station("soil_profile", Vector2(256, 70), "Estudiar el perfil del suelo", _on_profile, Vector2(60, 40), 60.0)
	pf.set_caption("Perfil del suelo", 13, Color(1, 1, 1), 28.0)
	# mesa de campo con la barrena
	add_decor("bench_lab", Vector2(14 * TILE, 17 * TILE + 16), Vector2(64, 26))
	_auger = add_item("auger", Vector2(14 * TILE, 17 * TILE - 4), "Tomar la barrena", "Barrena", _on_auger)
	# puntos de muestreo
	var pts: Array = [Vector2i(7, 7), Vector2i(21, 8), Vector2i(25, 14)]
	for i in range(3):
		var sp = add_station("soil_spot", cpos(pts[i].x, pts[i].y), "Tomar muestra de suelo %d" % (i + 1), _on_spot.bind(i), Vector2.ZERO, 44.0)
		sp.set_caption("Punto %d" % (i + 1), 12, Color(1, 1, 1), 14.0)
		_spots.append(sp)
	# análisis
	var kit = add_station("ph_kit", cpos(10, 12), "Medir el pH", _on_ph, Vector2(26, 20), 46.0)
	kit.set_caption("Kit de pH", 12, Color(1, 1, 1), 18.0)
	var sv = add_station("sieve", cpos(13, 12), "Usar el tamiz", _on_sieve, Vector2(24, 20), 46.0)
	sv.set_caption("Tamiz", 12, Color(1, 1, 1), 18.0)
	# peligros
	add_patrol("wasp", [cpos(4, 7), cpos(27, 7)], 80.0, Vector2(11, 11), true)
	add_patrol("wasp", [cpos(15, 2), cpos(15, 17)], 65.0, Vector2(11, 11), true)
	add_patrol("wasp", [cpos(19, 16), cpos(27, 11)], 75.0, Vector2(11, 11), true)
	for c in [Vector2i(9, 10), Vector2i(18, 10), Vector2i(24, 12), Vector2i(6, 13)]:
		add_static_hazard("mud", cpos(c.x, c.y), Vector2(13, 10))


# ------------------------------------------------------------------ eventos
func _on_profile() -> void:
	if profile_done:
		toast("Ya estudiaste el perfil: A (humus), B (subsuelo) y C (material parental).", UiKit.C_INFO)
		return
	await say([
		"Perfil del suelo|Un suelo maduro se organiza en capas llamadas horizontes: A (superficial, con humus), B (subsuelo, acumula minerales y arcillas) y C (material parental poco alterado).",
	])
	var ok: bool = await run_quiz(
		"PERFIL DEL SUELO",
		"¿Cuál horizonte es el más oscuro y rico en materia orgánica, donde se concentran las raíces y los organismos?",
		["Horizonte A", "Horizonte B", "Horizonte C", "La roca madre"], 0,
		"El horizonte A acumula humus (materia orgánica descompuesta), que le da color oscuro y fertilidad. El B acumula minerales y el C es material poco alterado.")
	if ok:
		profile_done = true
		step_done(0)


func _on_auger() -> void:
	if player.carrying != "":
		toast("Ya llevas un objeto en las manos.", UiKit.C_INFO)
		return
	pickup_item(_auger, "barrena", "auger")
	step_done(1)
	toast("Ve a las banderas rojas y perfora el suelo.", UiKit.C_GOOD)


func _on_spot(i: int) -> void:
	if samples[i]:
		toast("En este punto ya tomaste la muestra.", UiKit.C_INFO)
		return
	if player.carrying != "barrena":
		toast("Necesitas la barrena de la mesa de campo.", UiKit.C_INFO)
		return
	var ok: bool = await run_mash("MUESTREO CON BARRENA", "¡Gira la barrena para extraer el núcleo de suelo! Presiona E rápidamente.", 0.09)
	if not ok:
		return
	samples[i] = true
	_spots[i].sprite.modulate = Color(0.6, 0.6, 0.6)
	_spots[i].prompt = "Muestra tomada"
	var n: int = 0
	for v in samples:
		if v:
			n += 1
	BiologiaSfx.play("pickup")
	add_score(15)
	toast("Muestra %d de 3 guardada." % n, UiKit.C_GOOD)
	if n == 3:
		consume_carried()
		step_done(2)


func _on_ph() -> void:
	if not is_done(2):
		toast("Primero toma las 3 muestras en los puntos marcados.", UiKit.C_INFO)
		return
	if ph_done:
		toast("Ya mediste el pH: 4.5, fuertemente ácido.", UiKit.C_INFO)
		return
	var ok: bool = await run_quiz(
		"KIT DE pH",
		"La tira indicadora marca pH 4.5 en una suspensión de tu muestra de suelo. ¿Cómo se clasifica este suelo?",
		["Fuertemente ácido", "Neutro", "Ligeramente alcalino", "Fuertemente alcalino"], 0,
		"Un pH menor a 5.5 es fuertemente ácido; 7 es neutro y arriba de 7.5 es alcalino. En suelos muy ácidos se limita la disponibilidad de fósforo y calcio.")
	if ok:
		ph_done = true
		step_done(3)


func _on_sieve() -> void:
	if not ph_done:
		toast("Primero mide el pH en el kit.", UiKit.C_INFO)
		return
	if texture_done:
		toast("La textura ya está clasificada: predomina la arcilla.", UiKit.C_INFO)
		return
	var ok_t: bool = await run_timing("TAMIZADO", "Agita el tamiz en el momento justo para separar las partículas del suelo.", 2)
	if not ok_t:
		return
	var ok: bool = await run_quiz(
		"TEXTURA DEL SUELO",
		"Al humedecer la muestra se vuelve pegajosa y moldeable, y retiene mucha agua. ¿Qué partícula predomina?",
		["Arcilla", "Arena", "Grava", "Materia orgánica"], 0,
		"La arcilla (menor a 0.002 mm) es pegajosa y retiene agua. La arena es gruesa y drena rápido, y la grava es aún más grande.")
	if ok:
		texture_done = true
		step_done(4)
		_bag = add_item("bag", cpos(11, 14), "Tomar las muestras etiquetadas", "Muestras", _on_bag)


func _on_bag() -> void:
	if player.carrying != "":
		toast("Ya llevas un objeto en las manos.", UiKit.C_INFO)
		return
	pickup_item(_bag, "bolsa", "bag")
	toast("Llévale la bolsa al Dr. Ortega.", UiKit.C_GOOD)


func _on_professor() -> void:
	if player.carrying == "bolsa":
		consume_carried()
		step_done(5)
		await say([
			"Dr. Ortega|¡Excelente trabajo! Un suelo ácido con textura arcillosa limita algunos cultivos, pero es ideal para ciertas plantas y hongos.",
			"Dr. Ortega|Conocer el suelo es conocer la base de la vida. En segundo semestre pasamos al mundo de lo invisible: ¡los protozoarios!",
		])
		complete_mission()
	else:
		await say(_professor_lines())
