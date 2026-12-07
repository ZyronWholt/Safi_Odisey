extends "res://Misiones/Biologia/scripts/core/LevelBase.gd"
## SEMESTRE 2 - Protozoología (LBC-1029): preparar una muestra de estanque e identificar protozoarios.

const QUESTIONS: Array = [
	{
		"q": "Al microscopio ves un organismo con forma de zapatilla que nada con miles de pelitos cortos (cilios) sobre su superficie. ¿Qué protozoario es?",
		"o": ["Paramecium", "Amoeba", "Euglena", "Volvox"],
		"e": "Paramecium es un ciliado: los cilios le sirven para desplazarse y para barrer el alimento hacia su citostoma.",
	},
	{
		"q": "Ahora observas una célula que cambia de forma y avanza extendiendo prolongaciones del citoplasma llamadas pseudópodos. ¿Qué protozoario es?",
		"o": ["Amoeba", "Paramecium", "Euglena", "Giardia"],
		"e": "Amoeba se mueve y captura alimento con pseudópodos, en un proceso llamado fagocitosis.",
	},
	{
		"q": "El tercer organismo es verde, tiene un flagelo largo y una mancha roja (estigma) sensible a la luz; además hace fotosíntesis. ¿Cuál es?",
		"o": ["Euglena", "Amoeba", "Paramecium", "Trypanosoma"],
		"e": "Euglena tiene cloroplastos y un flagelo; el estigma le ayuda a orientarse hacia la luz, así que es mixotrófica.",
	},
]

var ppe: bool = false
var scope_ready: bool = false
var stage: int = 0


func _define() -> void:
	level_index = 2
	theme = "bio"
	semester_text = "Semestre 2"
	subject_text = "Protozoología"
	code_text = "LBC-1029"
	professor_name = "Dra. Villalobos"
	mission_title = "Identificar protozoarios del estanque"
	mission_text = "Los protozoarios son organismos unicelulares eucariontes. Toma agua del estanque, prepara el portaobjetos y observa al microscopio. ¡Cuidado con los microbios!"
	steps = [
		"Ponerte la bata y los guantes",
		"Recolectar una muestra de agua del estanque",
		"Preparar el portaobjetos en la mesa de preparación",
		"Observar al microscopio e identificar 3 protozoarios",
		"Entregar el reporte a la Dra. Villalobos",
	]
	step_hints = [
		"Abre tu casillero (arriba a la izquierda) para ponerte la bata y los guantes.",
		"Ve al estanque (arriba a la derecha) y llena el tubo de ensayo.",
		"Lleva el tubo a la mesa de preparación (al centro) para montar el portaobjetos.",
		"Entra al cuarto de la derecha y usa el microscopio. ¡Cuidado con los microbios!",
		"Regresa con la Dra. Villalobos para entregarle tu reporte.",
	]
	par_time = 280.0
	start_cell = Vector2i(3, 14)
	blank_map()
	wall_rect(14, 1, 14, 5)
	wall_rect(20, 10, 20, 18)


func _intro_lines() -> Array:
	return [
		"Dra. Villalobos|Bienvenido al laboratorio de Protozoología. Hoy exploraremos un mundo que no se ve a simple vista.",
		"Dra. Villalobos|Una sola gota de agua de estanque puede contener cientos de organismos unicelulares. Tu misión: recolectar una muestra, prepararla y reconocer tres protozoarios.",
		"Dra. Villalobos|Usa la bata y los guantes siempre. Los microbios morados flotan por el laboratorio y las manchas de tinte resbalan: esquívalos.",
	]


func _build_level() -> void:
	add_professor(cpos(5, 16), _on_professor)
	add_decor("locker", cpos(2, 1), Vector2(28, 28))
	add_decor("locker", cpos(4, 1), Vector2(28, 28))
	add_station("locker", cpos(3, 1), "Abrir casillero", _on_locker, Vector2(28, 28), 52.0)
	add_decor("plant", cpos(7, 2), Vector2(18, 16))
	add_decor("plant", cpos(1, 18), Vector2(18, 16))
	add_decor("plant", cpos(28, 9), Vector2(18, 16))
	var pd = add_station("pond", Vector2(26 * TILE, 3 * TILE + 16), "Tomar agua del estanque", _on_pond, Vector2(86, 50), 74.0)
	pd.set_caption("Estanque", 13, Color(1, 1, 1), 36.0)
	var pt = add_station("bench_lab", Vector2(10 * TILE, 8 * TILE + 16), "Preparar el portaobjetos", _on_prep, Vector2(64, 26), 58.0)
	pt.set_caption("Mesa de preparación", 13, Color(1, 1, 1), 22.0)
	var ms = add_station("microscope", cpos(25, 16), "Usar el microscopio", _on_scope, Vector2(26, 22), 48.0)
	ms.set_caption("Microscopio", 13, Color(1, 1, 1), 18.0)
	# peligros
	add_patrol("germ", [cpos(2, 7), cpos(27, 7)], 70.0, Vector2(12, 12))
	add_patrol("germ", [cpos(12, 10), cpos(12, 17)], 60.0, Vector2(12, 12))
	add_patrol("germ", [cpos(21, 12), cpos(28, 12)], 60.0, Vector2(12, 12))
	for c in [Vector2i(8, 11), Vector2i(16, 13), Vector2i(23, 8), Vector2i(17, 3)]:
		add_static_hazard("stain", cpos(c.x, c.y), Vector2(14, 10))


# ------------------------------------------------------------------ eventos
func _on_locker() -> void:
	if ppe:
		toast("Ya llevas puesta tu bata y tus guantes.", UiKit.C_INFO)
		return
	ppe = true
	BiologiaSfx.play("pickup")
	step_done(0)


func _on_pond() -> void:
	if not ppe:
		mistake("¡Sin bata y guantes no puedes tomar muestras! Ve al casillero.", 10)
		return
	if is_done(1):
		toast("Ya tienes tu muestra de agua.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Ya llevas un objeto. Suéltalo con Q.", UiKit.C_INFO)
		return
	var ok: bool = await run_timing("MUESTREO DE AGUA", "Sumerge el tubo y detén el nivel en la zona verde para llenarlo sin burbujas.", 2)
	if ok:
		transform_carried("tubo", "vial")
		step_done(1)
		toast("Llévalo a la mesa de preparación (centro del laboratorio).", UiKit.C_GOOD)


func _on_prep() -> void:
	if player.carrying != "tubo":
		if is_done(2):
			toast("El portaobjetos ya está preparado.", UiKit.C_INFO)
		else:
			toast("Necesitas el tubo con la muestra del estanque.", UiKit.C_INFO)
		return
	var ok: bool = await run_timing("MONTAJE EN FRESCO", "Coloca la gota y baja el cubreobjetos con cuidado: detén la barra en la zona verde.", 2)
	if ok:
		transform_carried("portaobjetos", "slide")
		step_done(2)
		toast("Llévalo al microscopio (cuarto de la derecha).", UiKit.C_GOOD)


func _on_scope() -> void:
	if is_done(3):
		toast("Ya identificaste los tres protozoarios.", UiKit.C_INFO)
		return
	if not scope_ready:
		if player.carrying != "portaobjetos":
			toast("Necesitas el portaobjetos preparado.", UiKit.C_INFO)
			return
		var ok_f: bool = await run_mash("ENFOQUE", "Gira el tornillo micrométrico hasta enfocar la muestra. Presiona E rápidamente.", 0.08)
		if not ok_f:
			return
		consume_carried()
		scope_ready = true
		BiologiaSfx.play("ok")
	while stage < QUESTIONS.size():
		var qd: Dictionary = QUESTIONS[stage]
		var ok: bool = await run_quiz("MICROSCOPIO - ORGANISMO %d DE 3" % (stage + 1), str(qd["q"]), qd["o"], 0, str(qd["e"]))
		if not ok:
			return
		stage += 1
		add_score(20)
		if stage < QUESTIONS.size():
			toast("¡Identificado! Sigue observando el siguiente organismo.", UiKit.C_GOOD)
	step_done(3)
	toast("Regresa con la Dra. Villalobos para entregar tu reporte.", UiKit.C_GOOD)


func _on_professor() -> void:
	if is_done(3) and not is_done(4):
		step_done(4)
		await say([
			"Dra. Villalobos|¡Reporte impecable! Paramecium, Amoeba y Euglena: tres formas distintas de moverse y de vivir dentro de una sola célula.",
			"Dra. Villalobos|Los protozoarios son clave en las cadenas alimenticias y en la salud. Ahora entraremos a la unidad de la vida: ¡la célula!",
		])
		complete_mission()
	else:
		await say(_professor_lines())
