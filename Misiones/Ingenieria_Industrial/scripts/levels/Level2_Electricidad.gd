extends "res://Misiones/Ingenieria_Industrial/scripts/core/LevelBase.gd"

const PARTS = ["bateria", "cable", "led", "interruptor"]
const PART_TEX = {"bateria":"comp_batt6", "cable":"shaft", "led":"comp_led", "interruptor":"comp_switch"}
const PART_LABEL = {"bateria":"Pila o batería", "cable":"Cable de conexión", "led":"Foco LED", "interruptor":"Interruptor"}
const ASSEMBLY_ORDER = ["bateria", "cable", "led", "interruptor"]

var items: Dictionary = {}
var placed: Array = []
var tested: bool = false
var wiring_done: bool = false

func _define() -> void:
	level_index = 2
	theme = "lab"
	semester_text = "Misión 2"
	subject_text = "Electricidad y Electrónica Industrial"
	code_text = "II-EEI-02"
	professor_name = "Ing. Salinas"
	mission_title = "Construye y pon a prueba un circuito eléctrico"
	mission_text = "Identifica los componentes, arma el circuito en el orden correcto, realiza una conexión de precisión y comprueba que el LED encienda."
	steps = [
		"Reconocer los componentes eléctricos",
		"Reunir batería, cable, LED e interruptor",
		"Armar el circuito en el orden correcto",
		"Comprobar el circuito y registrar el resultado"
	]
	step_hints = [
		"Habla con el Ing. Salinas para conocer la función de cada componente.",
		"Recoge los cuatro componentes del taller y llévalos a la mesa de armado.",
		"Coloca batería, cable, LED e interruptor siguiendo el esquema, sin saltarte pasos.",
		"Completa el reto de conexión y acciona el interruptor para probar el LED."
	]
	par_time = 260.0
	start_cell = Vector2i(3, 16)
	blank_map()
	wall_rect(10, 3, 10, 7)
	wall_rect(19, 12, 19, 17)

func _intro_lines() -> Array:
	return [
		"Ing. Salinas|¡Bienvenido al taller de electricidad industrial! Hoy serás responsable de poner en marcha un pequeño circuito de señalización.",
		"Ing. Salinas|Primero identifica la batería, el cable, el LED y el interruptor. Después llévalos a la estación de armado en el orden indicado por el diagrama.",
		"Ing. Salinas|No basta con colocar las piezas: tendrás que completar una conexión de precisión y demostrar que el circuito funciona."
	]

func _build_level() -> void:
	add_professor(cpos(4, 4), _on_professor)
	for i in range(PARTS.size()):
		var id: String = PARTS[i]
		var it = add_item(PART_TEX[id], cpos(5 + i * 5, 16), "Tomar: " + PART_LABEL[id], id, _on_part.bind(id))
		it.set_caption(PART_LABEL[id], 11, Color.WHITE, 15.0)
		items[id] = it
	var board = add_station("circuit_industrial", cpos(23, 8), "Armar circuito por etapas", _on_board, Vector2(54, 28), 62.0)
	board.sprite.scale = Vector2(1.25, 1.25)
	board.set_caption("ESTACIÓN DE ARMADO", 13, Color(1.0, 0.88, 0.35), 38.0)
	var sw = add_station("switch_big", cpos(23, 14), "Accionar interruptor de prueba", _on_test, Vector2(24, 22), 52.0)
	sw.sprite.scale = Vector2(1.2, 1.2)
	sw.set_caption("PRUEBA DE ENCENDIDO", 12, Color.WHITE, 22.0)
	add_decor("inspect_bench", cpos(14, 5), Vector2(54, 22))
	add_decor("server_rack", cpos(2, 10), Vector2(24, 24))
	add_decor("plant", cpos(27, 3))
	add_world_label("IDENTIFICA Y REÚNE", cpos(8, 2), 12, Color(0.65, 0.85, 1.0))
	add_world_label("CONEXIÓN Y PRUEBA", cpos(21, 3), 12, Color(0.65, 0.85, 1.0))

func _on_professor() -> void:
	if not is_done(0):
		step_done(0, 125)
		await say([
			"Ing. Salinas|La batería suministra energía, el cable conduce la corriente, el LED la transforma en luz y el interruptor abre o cierra el circuito.",
			"Ing. Salinas|Reúne las cuatro piezas. En la estación central tendrás que colocarlas en el orden del esquema."
		])
	else:
		await say(_professor_lines())

func _on_part(id: String) -> void:
	if placed.has(id):
		toast("Ese componente ya está instalado en el circuito.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Lleva un componente a la vez. Coloca el que tienes antes de recoger otro.", UiKit.C_INFO)
		return
	pickup_item(items[id], id, PART_TEX[id])
	toast("Componente recogido: " + PART_LABEL[id] + ". Llévalo a la estación de armado.", UiKit.C_GOOD)

func _on_board() -> void:
	var id: String = player.carrying
	if id == "":
		if placed.size() == PARTS.size():
			toast("Circuito armado. Ve al interruptor para realizar la prueba.", UiKit.C_GOOD)
		else:
			toast("Acércate con un componente en las manos para instalarlo.", UiKit.C_INFO)
		return
	if not PARTS.has(id):
		return
	var expected: String = ASSEMBLY_ORDER[placed.size()]
	if id != expected:
		mistake("Orden incorrecto. El esquema pide: " + PART_LABEL[expected] + ". Revisa el diagrama y vuelve a intentarlo.", 15)
		return
	placed.append(id)
	consume_carried()
	toast("%s instalado (%d/4)." % [PART_LABEL[id], placed.size()], UiKit.C_GOOD)
	if placed.size() == 1:
		await say(["Estación de armado|Primera conexión lista. La batería es la fuente de energía. Ahora instala el cable para conducir la corriente."])
	elif placed.size() == 2:
		await say(["Estación de armado|Bien. El cable conecta los elementos del circuito. Continúa con el LED, que será el indicador luminoso."])
	elif placed.size() == 3:
		await say(["Estación de armado|El LED está colocado. Falta el interruptor para controlar el paso de corriente."])
	elif placed.size() == 4:
		step_done(2, 175)
		step_done(1, 125)
		await say(["Ing. Salinas|¡Montaje completo! Antes de energizarlo, realiza una conexión de precisión y verifica que el camino de corriente esté cerrado."])

func _on_test() -> void:
	if placed.size() < PARTS.size():
		toast("Primero instala batería, cable, LED e interruptor en ese orden.", UiKit.C_INFO)
		return
	if tested:
		toast("Prueba superada: el LED ya está encendido.", UiKit.C_GOOD)
		return
	if not wiring_done:
		var precision_ok = await run_timing("CONEXIÓN DE PRECISIÓN", "Presiona E o Espacio cuando el indicador coincida con la zona verde para cerrar la conexión.", 3)
		if not precision_ok:
			toast("La conexión quedó floja. Inténtalo otra vez antes de energizar el circuito.", UiKit.C_INFO)
			return
		wiring_done = true
		await say(["Estación de armado|Conexiones verificadas. Ahora responde la comprobación de seguridad antes de accionar el interruptor."])
	var ok = await run_quiz("VERIFICACIÓN ELÉCTRICA", "¿Qué debes hacer para comprobar el funcionamiento del circuito ya conectado?", [
		"Cerrar el interruptor y observar si enciende el LED",
		"Retirar la batería mientras está conectado",
		"Unir directamente los extremos de los cables",
		"Desconectar el LED"
	], 0, "Al cerrar el interruptor se completa el camino de corriente. Si las conexiones son correctas, el LED enciende.")
	if ok:
		tested = true
		step_done(3, 175)
		add_decor("comp_led_on", cpos(23, 8), Vector2.ZERO, 2)
		await say([
			"Ing. Salinas|¡El LED encendió! Completaste el montaje, verificaste las conexiones y registraste una prueba funcional.",
			"Ing. Salinas|En la industria, revisar un circuito antes de energizar un equipo ayuda a prevenir fallas y trabajar con seguridad."
		])
		complete_mission()
