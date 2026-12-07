extends "res://Misiones/Sistemas/scripts/core/LevelBase.gd"

var opened := false
var project_created := false
var code_written := false
var executed := false
var screen_label: Label

func _define() -> void:
	level_index = 1
	theme = "server"
	semester_text = "Semestre 1"
	subject_text = "Fundamentos de Programación"
	code_text = "ISC-101"
	professor_name = "SAFI"
	mission_title = "Primer Hola mundo"
	mission_text = "Entra al laboratorio digital, prepara tu primer proyecto y ejecuta un programa que salude al mundo."
	steps = ["Abrir el entorno de programación", "Crear un proyecto nuevo", "Escribir el código Hola mundo", "Ejecutar y mostrar el mensaje"]
	step_hints = ["Acércate a la estación IDE y abre el entorno de programación.", "Crea un proyecto nuevo para comenzar a trabajar.", "Escribe la instrucción que muestra Hola mundo.", "Ejecuta el programa y comprueba el mensaje en pantalla."]
	par_time = 180.0
	start_cell = Vector2i(3, 16)
	blank_map()
	wall_rect(4, 5, 9, 6)
	wall_rect(13, 5, 18, 6)
	wall_rect(22, 5, 27, 6)
	wall_rect(4, 12, 9, 13)
	wall_rect(22, 12, 27, 13)

func _intro_lines() -> Array:
	return ["SAFI|¡Hola! Soy SAFI, tu guía en Ingeniería en Sistemas Computacionales.", "SAFI|Tu primera misión será crear y ejecutar tu primer programa. No necesitas experiencia: iremos paso a paso.", "SAFI|Explora las estaciones del laboratorio y completa los cuatro objetivos para encender la pantalla principal."]

func _build_level() -> void:
	add_professor(cpos(3, 3))
	add_decor("monitor_big", Vector2(480, 58), Vector2(190, 72))
	screen_label = add_world_label("IDE\n> esperando proyecto...", Vector2(410, 22), 12, Color(0.45, 1.0, 0.7))
	var ide = add_station("terminal", cpos(8, 3), "Abrir entorno de programación", _open_ide, Vector2(28, 20))
	ide.set_caption("IDE", 14)
	var project = add_station("code_block", cpos(15, 3), "Crear proyecto", _create_project, Vector2(20, 16))
	project.set_caption("Nuevo proyecto", 12)
	var editor = add_station("board_white", cpos(24, 3), "Escribir código", _write_code, Vector2(28, 18))
	editor.set_caption("Editor", 13)
	var run = add_station("monitor_big", cpos(15, 10), "Ejecutar programa", _run_program, Vector2(28, 20))
	run.set_caption("Consola", 13)
	add_decor("server_rack", cpos(26, 16), Vector2(34, 28))
	add_decor("server_rack", cpos(5, 16), Vector2(34, 28))
	add_patrol("bug", [cpos(11, 9), cpos(20, 9)], 48.0, Vector2(10, 10), true)

func _open_ide() -> void:
	if opened:
		toast("El entorno IDE ya está abierto.", UiKit.C_INFO); return
	opened = true
	screen_label.text = "IDE ABIERTO\n> listo para crear proyecto"
	step_done(0)
	await say(["SAFI|Un IDE es un entorno que reúne herramientas para escribir, organizar y ejecutar código.", "SAFI|¡Perfecto! Ya abriste tu espacio de trabajo."])

func _create_project() -> void:
	if not opened:
		mistake("Primero abre el entorno IDE."); return
	if project_created:
		toast("El proyecto ya existe.", UiKit.C_INFO); return
	project_created = true
	screen_label.text = "PROYECTO: HolaMundo\n> carpeta creada"
	step_done(1)
	await say(["SAFI|Un proyecto organiza los archivos y recursos de un programa.", "SAFI|Tu proyecto HolaMundo está listo. Ahora vamos a escribir una instrucción."])

func _write_code() -> void:
	if not project_created:
		mistake("Crea primero el proyecto HolaMundo."); return
	if code_written:
		toast("El código ya está escrito.", UiKit.C_INFO); return
	var ok = await run_quiz("EDITOR DE CÓDIGO", "¿Qué instrucción sencilla muestra el texto Hola mundo en pantalla?", ["print(\"Hola mundo\")", "borrar_pantalla()", "cerrar_programa()"], 0, "print() muestra información en la salida del programa.")
	if ok:
		code_written = true
		screen_label.text = "HolaMundo.py\nprint(\"Hola mundo\")"
		step_done(2)

func _run_program() -> void:
	if not code_written:
		mistake("Primero escribe correctamente el código en el editor."); return
	if executed: return
	var ok = await run_mash("EJECUTANDO PROGRAMA", "Presiona E rápidamente para iniciar tu primer programa.", 0.09)
	if ok:
		executed = true
		screen_label.text = "SALIDA\n> Hola mundo"
		step_done(3)
		await say(["SAFI|¡Lo lograste! La consola muestra: Hola mundo.", "SAFI|Acabas de completar el ciclo básico: abrir, crear, escribir y ejecutar. ¡Tu camino en sistemas comienza aquí!"])
		complete_mission()
