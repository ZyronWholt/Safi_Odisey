extends "res://Misiones/Ingenieria_Mecatronica/scripts/core/LevelBase.gd"
## SEMESTRE 2 - Programación Básica (MTD-1024): ordenar el código y esquivar bugs.

const CODE: Array = ["int suma = 0;", "for (i = 1; i <= 5; i++)", "    suma = suma + i;", "print(suma);"]
const HINTS: Array = [
	"Primero se DECLARA la variable que guardará el resultado.",
	"Después se REPITE con un ciclo para recorrer los números del 1 al 5.",
	"Dentro del ciclo se ACUMULA cada número en la variable.",
	"Al final se IMPRIME el resultado.",
]

var compiled: bool = false
var next_block: int = 0
var _blocks: Array = []
var _monitor_lbl: Label = null


func _define() -> void:
	level_index = 2
	theme = "server"
	semester_text = "Semestre 2"
	subject_text = "Programación Básica"
	code_text = "MTD-1024"
	professor_name = "Ing. Ramírez"
	mission_title = "Compilar el programa de la suma"
	mission_text = "Un programa se ejecuta de arriba hacia abajo. Reúne las 4 líneas de código en el orden lógico, compílalo y esquiva los bugs del servidor."
	steps = [
		"Leer el manual y responder sobre tipos de datos",
		"Reunir las 4 líneas de código en el orden correcto",
		"Compilar el programa sin errores",
		"Predecir la salida y ejecutarlo en la terminal",
	]
	step_hints = [
		"Lee el manual (libro rojo, arriba a la izquierda) y contesta su pregunta.",
		"Busca las 4 tarjetas de código por la sala. Recógelas en el orden lógico: declarar, repetir, acumular, imprimir.",
		"Con las 4 líneas listas, usa la terminal de arriba a la derecha para compilar.",
		"Vuelve a usar la terminal y predice qué imprimirá el programa.",
	]
	par_time = 220.0
	start_cell = Vector2i(4, 3)
	blank_map()
	wall_rect(3, 5, 8, 6)
	wall_rect(12, 5, 17, 6)
	wall_rect(21, 5, 26, 6)
	wall_rect(3, 12, 8, 13)
	wall_rect(12, 12, 17, 13)
	wall_rect(21, 12, 26, 13)


func _intro_lines() -> Array:
	return [
		"Ing. Ramírez|Bienvenido a la sala de servidores. En Programación Básica aprenderás a darle instrucciones precisas a una máquina.",
		"Ing. Ramírez|Un bug se coló al sistema y desordenó el programa: tiene que SUMAR los números del 1 al 5 e imprimir el resultado.",
		"Ing. Ramírez|Lee el manual, recoge las 4 líneas de código en orden y compílalo. Los bugs rojos te quitan vidas; los cafés te dan velocidad.",
	]


func _build_level() -> void:
	add_professor(cpos(2, 3), Callable())
	# monitor grande con el programa
	add_decor("monitor_big", Vector2(480, 56), Vector2(192, 70))
	_monitor_lbl = add_world_label("_", Vector2(396, 24), 11, Color(0.45, 1.0, 0.6))
	# manual y terminal
	var man = add_station("manual", cpos(6, 2), "Leer el manual", _on_manual, Vector2(24, 20), 46.0)
	man.set_caption("Manual de C", 13, Color(1, 1, 1), 18.0)
	var term = add_station("terminal", cpos(24, 2), "Usar la terminal", _on_terminal, Vector2(26, 22), 46.0)
	term.set_caption("Terminal", 13, Color(1, 1, 1), 18.0)
	# tarjetas de código
	var spots: Array = [Vector2i(5, 10), Vector2i(24, 10), Vector2i(5, 14), Vector2i(24, 14)]
	var assign: Array = [2, 0, 3, 1]
	for i in range(4):
		var idx: int = assign[i]
		var it = add_item("code_block", cpos(spots[i].x, spots[i].y), "Recoger línea de código", "Línea %s" % ["A", "B", "C", "D"][i], _on_block.bind(idx, i))
		_blocks.append(it)
	# cafés
	for c in [Vector2i(2, 17), Vector2i(27, 3)]:
		var cf = add_item("coffee", cpos(c.x, c.y), "Tomar café (velocidad)", "Café", Callable())
		cf.interacted.connect(_on_coffee.bind(cf))
	# bugs
	add_patrol("bug", [cpos(2, 9), cpos(27, 9)], 85.0, Vector2(11, 11), true)
	add_patrol("bug", [cpos(27, 16), cpos(2, 16)], 75.0, Vector2(11, 11), true)
	add_patrol("bug", [cpos(10, 3), cpos(10, 17)], 70.0, Vector2(11, 11), true)
	add_patrol("bug", [cpos(19, 17), cpos(19, 3)], 65.0, Vector2(11, 11), true)


func _update_monitor() -> void:
	var txt: String = ""
	for i in range(next_block):
		txt += str(CODE[i]) + "\n"
	if next_block < 4:
		txt += "_"
	else:
		txt += "// listo para compilar"
	_monitor_lbl.text = txt


# ------------------------------------------------------------------ eventos
func _on_coffee(_p, node) -> void:
	node.visible = false
	node.set_enabled(false)
	player.boost(7.0)
	MecatronicaSfx.play("pickup")
	toast("¡Café! Velocidad aumentada por 7 segundos.", UiKit.C_GOOD)


func _on_manual() -> void:
	if is_done(0):
		toast("Ya estudiaste el manual.", UiKit.C_INFO)
		return
	await say([
		"Manual de C|Una variable guarda un dato. int es para enteros, float para decimales y string para texto.",
		"Manual de C|Un ciclo for repite instrucciones. Dentro de él se puede acumular un valor. Todo se ejecuta de arriba hacia abajo.",
	])
	var ok: bool = await run_quiz(
		"QUIZ DEL MANUAL",
		"Necesitas guardar el número entero 7 en una variable. ¿Qué tipo de dato es el adecuado?",
		["int", "string", "float", "bool"], 0,
		"Los números enteros se guardan con int. float es para decimales y string para texto.")
	if ok:
		step_done(0)


func _on_block(order_idx: int, spot: int) -> void:
	if order_idx == next_block:
		var node = _blocks[spot]
		node.visible = false
		node.set_enabled(false)
		next_block += 1
		MecatronicaSfx.play("pickup")
		_update_monitor()
		toast("Línea añadida: %s" % str(CODE[order_idx]).strip_edges(), UiKit.C_GOOD)
		if next_block == 4:
			step_done(1)
	else:
		mistake("Esa línea no va todavía. " + str(HINTS[next_block]))


func _on_terminal() -> void:
	if not is_done(1):
		toast("Faltan líneas de código. Reúnelas en orden (se muestran en el monitor).", UiKit.C_INFO)
		return
	if not compiled:
		var ok: bool = await run_mash("COMPILANDO...", "¡Presiona E rápido para compilar el programa!")
		if ok:
			compiled = true
			step_done(2)
		return
	if is_done(3):
		return
	var ok2: bool = await run_quiz(
		"EJECUCIÓN",
		"El programa compilado suma los números del 1 al 5 con un ciclo for y luego imprime el resultado. ¿Qué valor aparece en pantalla?",
		["15", "5", "10", "0"], 0,
		"El ciclo acumula 1 + 2 + 3 + 4 + 5 = 15 y print(suma) lo muestra.")
	if ok2:
		step_done(3)
		await say([
			"Ing. Ramírez|¡Compiló y imprimió 15! Pensar en pasos ordenados (algoritmos) es la base para programar microcontroladores y robots.",
			"Ing. Ramírez|En tercer semestre pasarás del código a la manufactura de piezas reales. ¡Vamos al taller!",
		])
		complete_mission()
