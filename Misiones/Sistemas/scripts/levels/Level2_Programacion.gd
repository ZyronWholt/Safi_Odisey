extends "res://Misiones/Sistemas/scripts/core/LevelBase.gd"

var manual_read := false
var class_known := false
var objects_done := []
var door_open := false

func _define() -> void:
	level_index = 2
	theme = "server"
	semester_text = "Semestre 2"
	subject_text = "Programación Orientada a Objetos"
	code_text = "ISC-202"
	professor_name = "SAFI"
	mission_title = "La misión de los objetos"
	mission_text = "Explora el laboratorio de objetos: reconoce clases, objetos, atributos y métodos para activar el núcleo y abrir la salida."
	steps = ["Aprender los conceptos de POO", "Identificar objetos y sus características", "Relacionar métodos con sus funciones", "Activar el mecanismo de salida"]
	step_hints = ["Consulta el panel de conceptos de programación orientada a objetos.", "Identifica los objetos del laboratorio a partir de sus atributos.", "Selecciona qué acción corresponde al método de cada objeto.", "Usa los conceptos aprendidos para desbloquear la puerta."]
	par_time = 220.0
	start_cell = Vector2i(3, 16)
	blank_map()
	wall_rect(3, 5, 8, 6); wall_rect(11, 5, 16, 6); wall_rect(20, 5, 26, 6)
	wall_rect(3, 12, 8, 13); wall_rect(11, 12, 16, 13); wall_rect(20, 12, 26, 13)

func _intro_lines() -> Array:
	return ["SAFI|Bienvenido a la cámara de programación orientada a objetos.", "SAFI|Aquí los objetos digitales representan elementos con datos y comportamientos.", "SAFI|Estudia el panel y después analiza cada objeto. ¡La salida se abrirá cuando conectes las ideas correctamente!"]

func _build_level() -> void:
	add_professor(cpos(3, 3))
	var manual = add_station("board_white", cpos(7, 3), "Consultar conceptos POO", _read_manual, Vector2(24, 18))
	manual.set_caption("Guía POO", 13)
	var monitor = add_station("monitor_big", cpos(24, 3), "Analizar la estación", _activate_core, Vector2(28, 20))
	monitor.set_caption("Núcleo", 13)
	var obj1 = add_station("server_rack", cpos(5, 9), "Analizar objeto servidor", _object_server, Vector2(25, 24))
	obj1.set_caption("Servidor", 13)
	var obj2 = add_station("monitor_big", cpos(14, 9), "Analizar objeto monitor", _object_monitor, Vector2(25, 20))
	obj2.set_caption("Monitor", 13)
	var obj3 = add_station("terminal", cpos(24, 9), "Analizar objeto terminal", _object_terminal, Vector2(24, 18))
	obj3.set_caption("Terminal", 13)
	add_decor("crate", cpos(14, 16), Vector2(28, 24))
	add_patrol("bug", [cpos(10, 15), cpos(20, 15)], 55.0, Vector2(10, 10), true)

func _read_manual() -> void:
	if manual_read: toast("Ya revisaste la guía POO.", UiKit.C_INFO); return
	await say(["Guía POO|Una CLASE es el molde que define datos y comportamientos. Un OBJETO es una instancia concreta de esa clase.", "Guía POO|Los ATRIBUTOS describen al objeto (por ejemplo, memoria o color). Los MÉTODOS son acciones (encender, procesar o mostrar)."])
	var ok = await run_quiz("CONCEPTOS POO", "¿Cuál opción describe un MÉTODO?", ["La memoria RAM de un servidor", "La acción encender() de un monitor", "El color de una pantalla"], 1, "Un método representa una acción o comportamiento del objeto.")
	if ok:
		manual_read = true
		step_done(0)

func _check_ready() -> bool:
	if not manual_read:
		mistake("Primero estudia la guía de POO."); return false
	return true

func _object_server() -> void:
	if not _check_ready(): return
	if "servidor" in objects_done: toast("Servidor ya analizado."); return
	var ok = await run_quiz("OBJETO: SERVIDOR", "Un servidor tiene 32 GB de RAM y puede procesar_peticion(). ¿Cuál es un atributo?", ["32 GB de RAM", "procesar_peticion()", "reiniciar()"], 0, "La memoria RAM describe al servidor, por eso es un atributo.")
	if ok: objects_done.append("servidor"); _update_objects()

func _object_monitor() -> void:
	if not _check_ready(): return
	if "monitor" in objects_done: toast("Monitor ya analizado."); return
	var ok = await run_quiz("OBJETO: MONITOR", "En un monitor, ¿cuál sería un método?", ["resolución", "tamaño", "mostrar_imagen()"], 2, "mostrar_imagen() es una acción que puede realizar el monitor.")
	if ok: objects_done.append("monitor"); _update_objects()

func _object_terminal() -> void:
	if not _check_ready(): return
	if "terminal" in objects_done: toast("Terminal ya analizada."); return
	var ok = await run_quiz("OBJETO: TERMINAL", "Si Terminal es una clase, ¿qué representa terminal_aula creado a partir de ella?", ["Un atributo", "Un objeto", "Un método"], 1, "El objeto es una instancia concreta creada a partir de una clase.")
	if ok: objects_done.append("terminal"); _update_objects()

func _update_objects() -> void:
	if objects_done.size() >= 3 and not is_done(1):
		step_done(1); step_done(2)
		await say(["SAFI|¡Excelente! Reconociste una clase, sus objetos, atributos y métodos.", "SAFI|El núcleo del laboratorio ya puede recibir la orden de apertura."])

func _activate_core() -> void:
	if objects_done.size() < 3:
		mistake("El núcleo necesita que analices los tres objetos."); return
	if door_open: return
	var ok = await run_mash("NÚCLEO POO", "Sincroniza los objetos: presiona E repetidamente para activar la puerta.", 0.085)
	if ok:
		door_open = true
		step_done(3)
		await say(["SAFI|¡Puerta desbloqueada! Has conectado atributos y métodos con sus objetos.", "SAFI|La programación orientada a objetos permite organizar programas complejos en componentes reutilizables."])
		complete_mission()
