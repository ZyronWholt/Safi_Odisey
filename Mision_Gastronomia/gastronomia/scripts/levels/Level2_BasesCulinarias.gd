extends "res://Mision_Gastronomia/gastronomia/scripts/core/LevelBase.gd"
## Semestre 2 - Bases culinarias
## Misión: Preparar un platillo sencillo con diferentes tipos de cortes y tipo de cocciones.

const PRODUCE: Array = ["zanahoria", "calabacita", "papa", "cebolla", "jitomate", "pepino", "brocoli", "lechuga"]
const KNIVES: Array = [
	{"tex": "u_cuchillo_chef", "name": "Cuchillo de chef"},
	{"tex": "u_cuchillo_mondador", "name": "Mondador"},
	{"tex": "u_cuchillo_pan", "name": "Cuchillo de pan"},
	{"tex": "u_cuchillo_hachuela", "name": "Hachuela"},
	{"tex": "u_cuchillo_filetero", "name": "Filetero"},
]
const METHODS: Dictionary = {
	"hervir": {"vessel": "olla", "lo": 0.55, "hi": 0.78, "label": "HERVIR: agua a 100 °C, burbujeo constante", "liquid": Color(0.55, 0.78, 0.92)},
	"freir": {"vessel": "freidora", "lo": 0.62, "hi": 0.8, "label": "FREÍR: aceite a 170-180 °C (sin humear)", "liquid": Color(0.85, 0.65, 0.2)},
	"hornear": {"vessel": "horno", "lo": 0.45, "hi": 0.66, "label": "HORNEAR: calor seco y parejo a 180 °C", "liquid": Color(0, 0, 0, 0)},
	"asar": {"vessel": "parrilla", "lo": 0.66, "hi": 0.86, "label": "ASAR: fuego alto y directo en la parrilla", "liquid": Color(0, 0, 0, 0)},
	"saltear": {"vessel": "sarten", "lo": 0.58, "hi": 0.8, "label": "SALTEAR: sartén muy caliente, poco aceite y movimiento", "liquid": Color(0, 0, 0, 0)},
}

var method: String = ""
var dish_node = null


func _define() -> void:
	level_index = 2
	theme = "cocina"
	semester_text = "Semestre 2"
	subject_text = "Bases culinarias"
	code_text = "Técnicas básicas"
	professor_name = "Chef Laura"
	chef_tex = "npc_chef2"
	mission_title = "Un platillo sencillo"
	mission_text = "Prepara verduras con distintos cortes y un método de cocción, y emplátalas como un profesional."
	steps = [
		"Separar frutas y verduras en buen estado",
		"Limpiar las frutas y verduras",
		"Identificar el cuchillo adecuado para cada corte",
		"Realizar cortes: juliana, brunoise, bastones y rodajas",
		"Realizar una cocción (hervir, freír, hornear, asar o saltear)",
		"Preparar el platillo y entregarlo a la chef",
	]
	step_hints = [
		"Revisa la caja de verduras de la entrada (izquierda) y separa lo que está en buen estado.",
		"Lava las verduras en la tarja (arriba a la izquierda).",
		"Ve al cuchillero (arriba al centro) y elige el cuchillo correcto para cada tarea.",
		"Usa la tabla de picar (centro) para hacer los cuatro cortes clásicos.",
		"Elige UNA estación de cocción a la derecha: olla, freidora, horno, parrilla o sartén. ¡Cuidado con las llamas!",
		"Emplata en la mesa de emplatado (abajo) y lleva el plato a la Chef Laura.",
	]
	par_time = 360.0
	start_cell = Vector2i(2, 10)
	blank_map()
	wall_rect(19, 1, 19, 7)
	wall_rect(19, 12, 19, 18)
	stripe_rect(19, 8, 19, 11)


func _intro_lines() -> Array:
	return [
		"Chef Laura|¡Hola, %s! Bienvenido a Bases culinarias: aquí se aprenden los cimientos de toda cocina." % GastroGame.display_name(),
		"Chef Laura|Hoy harás un platillo sencillo: seleccionar, lavar, cortar con el cuchillo correcto, cocinar y emplatar.",
		"Chef Laura|Esta cocina está en servicio: esquiva a los meseros, los derrames de aceite y las llamas de la estufa.",
	]


func _build_level() -> void:
	add_professor(cpos(10, 17), _on_chef)
	add_world_label("ZONA DE PREPARACIÓN", cpos(4, 1) + Vector2(0, 10), 13, Color(0.3, 0.2, 0.15))
	add_world_label("ZONA CALIENTE", cpos(22, 1) + Vector2(0, 10), 13, Color(0.6, 0.15, 0.1))
	var crate = add_station("caja_verdura", cpos(2, 14), "Revisar la caja de verduras", _on_crate, Vector2(26, 22), 50.0)
	crate.set_caption("Caja de verduras", 13, Color(1, 1, 1), 18.0)
	var sink = add_station("tarja", Vector2(4 * TILE, 3 * TILE), "Lavar en la tarja", _on_sink, Vector2(62, 24), 58.0)
	sink.set_caption("Tarja", 13, Color(1, 1, 1), 22.0)
	var rack = add_station("cuchillos", cpos(10, 2), "Elegir cuchillos", _on_knives, Vector2(24, 22), 48.0)
	rack.set_caption("Cuchillero", 13, Color(1, 1, 1), 18.0)
	var board = add_station("mesa_madera", Vector2(10 * TILE, 9 * TILE), "Cortar en la tabla de picar", _on_board, Vector2(62, 24), 60.0)
	board.set_caption("Tabla de picar", 13, Color(1, 1, 1), 22.0)
	add_decor("tabla", Vector2(10 * TILE, 9 * TILE - 8), Vector2.ZERO, 2)
	add_decor("refri", cpos(15, 1), Vector2(26, 24))
	add_decor("estante", cpos(16, 18) + Vector2(16, 0), Vector2(60, 24))
	# estaciones de cocción (zona caliente)
	var defs: Array = [["olla", "hervir", "Hervir en la olla", cpos(22, 3)], ["freidora", "freir", "Freír en la freidora", cpos(26, 3)],
		["horno", "hornear", "Hornear", Vector2(24 * TILE, 9 * TILE)], ["parrilla", "asar", "Asar en la parrilla", cpos(22, 15)],
		["sarten", "saltear", "Saltear en sartén", cpos(26, 15)]]
	for d in defs:
		var st = add_station(str(d[0]), d[3], str(d[2]), _on_cook.bind(str(d[1])), Vector2(26, 22) if str(d[0]) != "horno" else Vector2(62, 24), 50.0)
		st.set_caption(str(d[1]).to_upper(), 13, Color(1, 0.9, 0.6), 20.0)
	var plating = add_station("mesa_acero", Vector2(5 * TILE, 18 * TILE), "Emplatar", _on_plate, Vector2(62, 24), 58.0)
	plating.set_caption("Mesa de emplatado", 13, Color(1, 1, 1), 22.0)
	add_decor("plato", Vector2(5 * TILE, 18 * TILE - 8), Vector2.ZERO, 2)
	# peligros
	add_patrol("mesero", [cpos(2, 6), cpos(17, 6)], 110.0, Vector2(12, 12), true)
	add_patrol("mesero", [cpos(17, 12), cpos(5, 12)], 100.0, Vector2(12, 12), true)
	add_patrol("mesero", [cpos(21, 11), cpos(28, 11), cpos(28, 6), cpos(21, 6)], 95.0, Vector2(12, 12), true)
	add_zone(cpos(24, 5), Vector2(64, 32), 1.2, 2.4, 0.8, 0.0)
	add_zone(cpos(24, 13), Vector2(64, 32), 1.2, 2.4, 0.8, 1.6)
	for c in [Vector2i(7, 14), Vector2i(14, 4), Vector2i(27, 9)]:
		add_static_hazard("aceite_derrame", cpos(c.x, c.y), Vector2(13, 8))


func _on_crate() -> void:
	if is_done(0):
		toast("Ya separaste las verduras.", UiKit.C_INFO)
		return
	var items: Array = []
	for k in range(10):
		var nm: String = PRODUCE[k % PRODUCE.size()]
		var bad: bool = k % 3 == 1
		items.append({"tex": "f_%s_mal" % nm if bad else "f_" + nm, "good": not bad})
	var g = SortGame.new()
	g.title = "SEPARAR LO QUE SIRVE"
	g.instruction = "Arriba las verduras en buen estado (las usarás), abajo las que tienen moho o golpes."
	g.items = items
	g.top_label = "BUEN ESTADO → a la receta"
	g.top_tex = "caja_verdura"
	g.speed = 130.0
	if await run_game(g):
		step_done(0)


func _on_sink() -> void:
	if not is_done(0):
		toast("Primero separa las verduras en buen estado.", UiKit.C_INFO)
		return
	if is_done(1):
		toast("Las verduras ya están limpias.", UiKit.C_INFO)
		return
	var g = ScrubGame.new()
	g.title = "LAVAR LAS VERDURAS"
	g.instruction = "Talla la tierra y las bacterias de cada verdura antes de cortarla."
	g.items = ["f_zanahoria", "f_papa", "f_calabacita", "f_cebolla"]
	g.spots_per_item = 5
	if await run_game(g):
		step_done(1)


func _on_knives() -> void:
	if not is_done(1):
		toast("Primero lava las verduras.", UiKit.C_INFO)
		return
	if is_done(2):
		toast("Ya tienes tus cuchillos. Ve a la tabla de picar.", UiKit.C_INFO)
		return
	var g = PickGame.new()
	g.title = "EL CUCHILLO ADECUADO"
	g.instruction = "Cada tarea necesita su cuchillo. Atrapa con un clic el correcto mientras se mueven."
	g.rounds = [
		{"prompt": "Cortar zanahoria en juliana y cebolla en brunoise (cortes finos y precisos).", "options": KNIVES, "correct": 0,
			"explain": "El cuchillo de chef (cebollero) es el más versátil para cortes clásicos."},
		{"prompt": "Pelar y tornear una papa pequeña con precisión.", "options": KNIVES, "correct": 1,
			"explain": "El mondador es pequeño y da control para pelar y tornear."},
		{"prompt": "Rebanar un bolillo crujiente sin aplastarlo.", "options": KNIVES, "correct": 2,
			"explain": "La sierra del cuchillo de pan corta la costra sin aplastar la miga."},
		{"prompt": "Separar los huesos de un pollo.", "options": KNIVES, "correct": 3,
			"explain": "La hachuela es pesada y corta huesos con un golpe."},
	]
	if await run_game(g):
		step_done(2)


func _on_board() -> void:
	if not is_done(2):
		toast("Primero elige los cuchillos correctos en el cuchillero.", UiKit.C_INFO)
		return
	if is_done(3):
		toast("Los cortes están listos. ¡A cocinar!", UiKit.C_INFO)
		return
	var g = CutGame.new()
	g.title = "CORTES CLÁSICOS"
	g.instruction = "Presiona justo cuando el cuchillo pase sobre cada guía azul. Juliana y brunoise exigen más precisión."
	g.rounds = [
		{"tex": "f_zanahoria", "name": "Zanahoria", "color": "#ef7d22", "cut": "juliana"},
		{"tex": "f_cebolla", "name": "Cebolla", "color": "#e8c8e0", "cut": "brunoise"},
		{"tex": "f_papa", "name": "Papa", "color": "#e8cf9a", "cut": "bastones"},
		{"tex": "f_calabacita", "name": "Calabacita", "color": "#6fae4a", "cut": "rodajas"},
	]
	if await run_game(g):
		step_done(3)


func _on_cook(m: String) -> void:
	if not is_done(3):
		toast("Primero corta las verduras en la tabla de picar.", UiKit.C_INFO)
		return
	if is_done(4):
		toast("Ya cocinaste las verduras (%s). Ahora emplata." % method, UiKit.C_INFO)
		return
	var d: Dictionary = METHODS[m]
	var g = HeatGame.new()
	g.title = "COCCIÓN: " + m.to_upper()
	g.instruction = "Mantén presionado para subir el fuego y suelta para bajarlo. Solo se cocina dentro de la zona verde; arriba se quema."
	g.vessel = str(d["vessel"])
	g.band_lo = float(d["lo"])
	g.band_hi = float(d["hi"])
	g.temp_label = str(d["label"])
	g.liquid = d["liquid"]
	g.stir = m == "saltear"
	g.food = ["f_zanahoria", "f_calabacita", "f_papa", "f_cebolla"]
	g.cook_time = 9.0
	if await run_game(g):
		method = m
		step_done(4)


func _on_plate() -> void:
	if not is_done(4):
		toast("Primero cocina las verduras en alguna estación de la zona caliente.", UiKit.C_INFO)
		return
	if dish_node != null or is_done(5):
		toast("El platillo ya está listo. Llévaselo a la Chef Laura.", UiKit.C_INFO)
		return
	var g = PlateGame.new()
	g.title = "EMPLATAR: VERDURAS " + _method_word().to_upper()
	g.instruction = "Acomoda cada corte sobre su silueta. Una buena presentación combina colores, alturas y orden. ¡Hay cosas que no van!"
	g.slots = [
		{"tex": "f_zanahoria", "pos": Vector2(-62, -50), "name": "Zanahoria", "scale": 2.0},
		{"tex": "f_calabacita", "pos": Vector2(62, -50), "name": "Calabacita", "scale": 2.0},
		{"tex": "f_papa", "pos": Vector2(-62, 52), "name": "Papa", "scale": 2.0},
		{"tex": "f_cebolla", "pos": Vector2(62, 52), "name": "Cebolla", "scale": 2.0},
		{"tex": "hierbas", "pos": Vector2(0, 0), "name": "Hierbas", "scale": 2.0},
	]
	g.extras = [{"tex": "f_chocolate", "name": "Chocolate"}, {"tex": "f_pescado", "name": "Pescado"}]
	if await run_game(g):
		dish_node = add_item("platillo_verduras", Vector2(5 * TILE, 16 * TILE + 16), "Tomar el platillo", "Platillo", _on_dish)
		toast("¡Plato listo! Llévaselo a la Chef Laura.", UiKit.C_GOOD)


func _on_dish() -> void:
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	pickup_item(dish_node, "platillo", "platillo_verduras")


func _on_chef() -> void:
	if player.carrying == "platillo":
		consume_carried()
		step_done(5)
		await say([
			"Chef Laura|¡Qué buena presentación! Cortes parejos y verduras %s en su punto." % _method_word(),
			"Chef Laura|Dominar los cortes y las cocciones es la base de todo. Sigue la Cocina mexicana: ¡prepárate para el mole!",
		])
		complete_mission()
	else:
		await say(_professor_lines())


func _method_word() -> String:
	match method:
		"hervir":
			return "hervidas"
		"freir":
			return "fritas"
		"hornear":
			return "horneadas"
		"asar":
			return "asadas"
	return "salteadas"
