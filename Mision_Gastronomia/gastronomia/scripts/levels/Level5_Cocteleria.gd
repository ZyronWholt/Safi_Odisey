extends "res://Mision_Gastronomia/gastronomia/scripts/core/LevelBase.gd"
## Semestre 5 - Coctelería
## Misión: Creación de una bebida con diferentes ingredientes y elementos decorativos.
## (Se prepara una bebida sin alcohol: "Tropical de la casa").

const UTENSILS: Array = [
	{"tex": "u_jigger", "name": "Jigger"}, {"tex": "u_shaker", "name": "Shaker"},
	{"tex": "u_colador", "name": "Colador"}, {"tex": "u_muddler", "name": "Muddler"},
	{"tex": "u_cuchara_bar", "name": "Cuchara bar"}, {"tex": "u_batidor", "name": "Batidor"},
	{"tex": "u_rodillo", "name": "Rodillo"}, {"tex": "u_cucharon", "name": "Cucharón"},
]
const GLASSES: Array = [
	{"tex": "g_highball", "name": "Highball"}, {"tex": "g_martini", "name": "Copa martini"},
	{"tex": "g_rocks", "name": "Old fashioned"}, {"tex": "g_vino", "name": "Copa de vino"},
	{"tex": "g_shot", "name": "Caballito"},
]

var fruit_cut: bool = false
var drink_node = null


func _define() -> void:
	level_index = 5
	theme = "bar"
	semester_text = "Semestre 5"
	subject_text = "Coctelería"
	code_text = "Bebidas"
	professor_name = "Bartender Sofía"
	chef_tex = "npc_chef5"
	mission_title = "Bebida \"Tropical de la casa\""
	mission_text = "Crea una bebida sin alcohol con jugos, jarabe y fruta, combinada en shaker y decorada para el cliente."
	steps = [
		"Identificar los utensilios de coctelería",
		"Seleccionar los ingredientes",
		"Limpiar y cortar frutas",
		"Medir las cantidades con el jigger",
		"Combinar los ingredientes en el shaker",
		"Elegir el tipo de vaso adecuado",
		"Decorar la bebida",
		"Presentar la bebida al cliente",
	]
	step_hints = [
		"Revisa la repisa de utensilios (arriba a la izquierda).",
		"Toma los ingredientes del refrigerador de la barra (arriba a la derecha).",
		"Lava y corta la fruta en la tabla (izquierda).",
		"Mide los jugos y el jarabe con el jigger en la barra (centro).",
		"Agita todo en la estación del shaker (centro).",
		"Elige el vaso en la cristalería (derecha).",
		"Decora la bebida en la estación de decoración (abajo al centro).",
		"Lleva la bebida al cliente sentado en la mesa (abajo a la derecha).",
	]
	par_time = 420.0
	start_cell = Vector2i(3, 17)
	blank_map()
	wall_rect(8, 1, 8, 6)
	wall_rect(21, 12, 28, 12)
	stripe_rect(1, 15, 6, 18)


func _intro_lines() -> Array:
	return [
		"Bartender Sofía|¡Bienvenido a la barra, %s! En Coctelería estudiamos la preparación, combinación y presentación de bebidas." % GastroGame.display_name(),
		"Bartender Sofía|Hoy crearás nuestra bebida sin alcohol \"Tropical de la casa\": piña, naranja, limón, jarabe y granadina.",
		"Bartender Sofía|El bar está lleno: cuidado con los meseros, los hielos que patinan, los vidrios rotos y los charcos.",
	]


func _build_level() -> void:
	add_professor(cpos(13, 13), _on_chef)
	var shelf = add_station("botellero", Vector2(4 * TILE, 1 * TILE + 16), "Revisar los utensilios", _on_utensils, Vector2(62, 24), 58.0)
	shelf.set_caption("Utensilios", 13, Color(1, 1, 1), 22.0)
	var fridge = add_station("refri", cpos(27, 2), "Tomar ingredientes", _on_ingredients, Vector2(26, 24), 50.0)
	fridge.set_caption("Refri de barra", 13, Color(1, 1, 1), 18.0)
	add_decor("botellero", Vector2(20 * TILE, 1 * TILE + 16), Vector2(62, 24))
	var board = add_station("tabla", cpos(2, 9), "Limpiar y cortar fruta", _on_fruit, Vector2(26, 22), 50.0)
	board.set_caption("Tabla de fruta", 13, Color(1, 1, 1), 18.0)
	add_decor("caja_fruta", cpos(2, 12), Vector2(26, 22))
	# barra central
	add_decor("barra", Vector2(12 * TILE, 7 * TILE), Vector2(62, 22))
	add_decor("barra", Vector2(16 * TILE, 7 * TILE), Vector2(62, 22))
	var jig = add_station("u_jigger", cpos(11, 8) + Vector2(0, 6), "Medir con el jigger", _on_jigger, Vector2.ZERO, 46.0)
	jig.set_caption("Jigger", 13, Color(1, 1, 1), 16.0)
	var shk = add_station("u_shaker", cpos(17, 8) + Vector2(0, 6), "Agitar en el shaker", _on_shaker, Vector2.ZERO, 46.0)
	shk.set_caption("Shaker", 13, Color(1, 1, 1), 16.0)
	var glasses = add_station("g_highball", cpos(26, 8), "Elegir el vaso", _on_glass, Vector2(18, 18), 48.0)
	glasses.set_caption("Cristalería", 13, Color(1, 1, 1), 18.0)
	add_decor("g_martini", cpos(27, 8), Vector2.ZERO)
	add_decor("g_vino", cpos(28, 8), Vector2.ZERO)
	var deco = add_station("mesa_madera", Vector2(14 * TILE, 18 * TILE), "Decorar la bebida", _on_decorate, Vector2(62, 24), 58.0)
	deco.set_caption("Decoración", 13, Color(1, 1, 1), 22.0)
	add_decor("d_sombrilla", Vector2(14 * TILE - 12, 18 * TILE - 10), Vector2.ZERO, 2)
	add_decor("f_menta", Vector2(14 * TILE + 14, 18 * TILE - 8), Vector2.ZERO, 2)
	var client = add_station("npc_cliente", cpos(25, 16), "Servir al cliente", _on_client, Vector2(18, 16), 52.0)
	client.set_caption("Cliente", 13, Color(1, 0.95, 0.8), 18.0)
	add_decor("mesa_redonda", cpos(26, 17), Vector2(24, 18))
	add_decor("mesa_redonda", cpos(22, 17), Vector2(24, 18))
	add_decor("planta", cpos(28, 14), Vector2(16, 14))
	# peligros
	add_patrol("mesero", [cpos(10, 11), cpos(20, 11)], 110.0, Vector2(12, 12), true)
	add_patrol("mesero", [cpos(20, 15), cpos(9, 15)], 100.0, Vector2(12, 12), true)
	add_patrol("hielo_cubo", [cpos(10, 4), cpos(19, 4)], 130.0, Vector2(10, 10), false, 4.0)
	add_patrol("hielo_cubo", [cpos(22, 5), cpos(22, 10), cpos(28, 10), cpos(28, 5)], 120.0, Vector2(10, 10), false, -4.0)
	for c in [Vector2i(6, 13), Vector2i(19, 17)]:
		add_static_hazard("vidrio", cpos(c.x, c.y), Vector2(12, 10))
	for c in [Vector2i(14, 3), Vector2i(4, 6), Vector2i(24, 14)]:
		add_static_hazard("charco", cpos(c.x, c.y), Vector2(13, 8))


func _on_utensils() -> void:
	if is_done(0):
		toast("Ya conoces los utensilios de la barra.", UiKit.C_INFO)
		return
	var g = PickGame.new()
	g.title = "UTENSILIOS DE COCTELERÍA"
	g.instruction = "Lee la descripción y atrapa el utensilio correcto. ¡Aquí no hay nombres: reconócelos por su forma!"
	g.show_names = false
	g.rounds = [
		{"prompt": "JIGGER: medidor doble de acero para servir onzas exactas.", "options": UTENSILS.slice(0, 6), "correct": 0,
			"explain": "El jigger tiene dos lados (por ejemplo 1 oz y 2 oz)."},
		{"prompt": "SHAKER: recipiente con tapa para agitar con hielo.", "options": UTENSILS.slice(0, 6), "correct": 1,
			"explain": "El shaker enfría, mezcla y airea la bebida."},
		{"prompt": "COLADOR (strainer): retiene el hielo y la pulpa al servir.", "options": UTENSILS.slice(0, 6), "correct": 2,
			"explain": "El colador tiene un resorte que se ajusta al shaker."},
		{"prompt": "MUDDLER: macerador para machacar fruta y hierbas.", "options": UTENSILS.slice(2, 8), "correct": 1,
			"explain": "El muddler libera jugos y aceites de la fruta y la menta."},
	]
	if await run_game(g):
		step_done(0)


func _on_ingredients() -> void:
	if not is_done(0):
		toast("Primero identifica los utensilios.", UiKit.C_INFO)
		return
	if is_done(1):
		toast("Ya tienes los ingredientes.", UiKit.C_INFO)
		return
	var g = CatchGame.new()
	g.title = "SELECCIONAR INGREDIENTES"
	g.instruction = "Atrapa los ingredientes de la bebida Tropical. Lo salado o lo que no combina, ¡déjalo caer!"
	g.basket_tex = "canasta"
	g.needed = [{"tex": "f_jugo_pina", "name": "Jugo de piña"}, {"tex": "f_jugo_naranja", "name": "Jugo de naranja"},
		{"tex": "f_limon", "name": "Limón"}, {"tex": "f_jarabe", "name": "Jarabe natural"},
		{"tex": "f_granadina", "name": "Granadina"}, {"tex": "f_hielo", "name": "Hielo"}, {"tex": "f_menta", "name": "Menta"}]
	g.wrong = [{"tex": "f_leche", "name": "La leche"}, {"tex": "f_salsa", "name": "La salsa picante"},
		{"tex": "f_aceite", "name": "El aceite"}, {"tex": "f_vinagre", "name": "El vinagre"},
		{"tex": "f_cebolla", "name": "La cebolla"}, {"tex": "f_ajo", "name": "El ajo"}]
	if await run_game(g):
		step_done(1)


func _on_fruit() -> void:
	if not is_done(1):
		toast("Primero toma los ingredientes del refrigerador.", UiKit.C_INFO)
		return
	if is_done(2):
		toast("La fruta ya está lista.", UiKit.C_INFO)
		return
	if not fruit_cut:
		var g = ScrubGame.new()
		g.title = "LIMPIAR LA FRUTA"
		g.instruction = "Lava la cáscara: la decoración toca la bebida, así que debe estar perfectamente limpia."
		g.items = ["f_limon", "f_naranja", "f_cereza"]
		g.spots_per_item = 4
		if not await run_game(g):
			return
		fruit_cut = true
	var c = CutGame.new()
	c.title = "CORTAR LA FRUTA"
	c.instruction = "Corta rodajas parejas de naranja y limón para exprimir y decorar."
	c.rounds = [{"tex": "f_naranja", "name": "Naranja", "color": "#f28c1e", "cut": "rodajas"},
		{"tex": "f_limon", "name": "Limón", "color": "#7cc43a", "cut": "rodajas"}]
	if await run_game(c):
		step_done(2)


func _on_jigger() -> void:
	if not is_done(2):
		toast("Primero limpia y corta la fruta.", UiKit.C_INFO)
		return
	if is_done(3):
		toast("Ya mediste todo. Pasa al shaker.", UiKit.C_INFO)
		return
	var g = PourGame.new()
	g.title = "MEDIR CON EL JIGGER"
	g.instruction = "Llena el jigger hasta la marca verde de cada ingrediente. Las medidas exactas hacen que la bebida sepa igual siempre."
	g.tool = "jigger"
	g.steps = [
		{"name": "Jugo de piña", "tex": "f_jugo_pina", "target": 2.0, "tol": 0.15, "max": 2.5, "unit": "oz", "color": "#f2c63d"},
		{"name": "Jugo de naranja", "tex": "f_jugo_naranja", "target": 1.5, "tol": 0.15, "max": 2.5, "unit": "oz", "color": "#f28c1e"},
		{"name": "Jugo de limón", "tex": "f_limon", "target": 0.5, "tol": 0.12, "max": 2.5, "unit": "oz", "color": "#c8e86a"},
		{"name": "Jarabe natural", "tex": "f_jarabe", "target": 0.5, "tol": 0.12, "max": 2.5, "unit": "oz", "color": "#f6e9c8"},
	]
	if await run_game(g):
		step_done(3)


func _on_shaker() -> void:
	if not is_done(3):
		toast("Primero mide los ingredientes con el jigger.", UiKit.C_INFO)
		return
	if is_done(4):
		toast("La bebida ya está agitada. Elige el vaso.", UiKit.C_INFO)
		return
	var g = MotionGame.new()
	g.title = "AGITAR EN EL SHAKER"
	g.instruction = "Con el shaker lleno de hielo, agita con fuerza y ritmo (unos 10-15 segundos) hasta que el metal se escarche."
	g.mode = "alternate"
	g.axis_vertical = true
	g.look = "shaker"
	g.work = 28.0
	g.par_time = 18.0
	g.pieces = ["f_hielo", "f_hielo", "f_limon", "f_pina"]
	if await run_game(g):
		step_done(4)


func _on_glass() -> void:
	if not is_done(4):
		toast("Primero agita la bebida en el shaker.", UiKit.C_INFO)
		return
	if is_done(5):
		toast("Ya elegiste el vaso highball.", UiKit.C_INFO)
		return
	var g = PickGame.new()
	g.title = "ELEGIR EL VASO"
	g.instruction = "Cada bebida tiene su vaso. Atrapa el correcto."
	g.rounds = [
		{"prompt": "Tu bebida es LARGA, con mucho hielo y jugos. ¿Qué vaso usas?", "options": GLASSES, "correct": 0,
			"explain": "El highball (vaso alto) es para bebidas largas con hielo.",
			"wrong": "Ese vaso es para otro tipo de bebida (corta, sin hielo o de un trago)."},
	]
	if await run_game(g):
		step_done(5)


func _on_decorate() -> void:
	if not is_done(5):
		toast("Primero elige el vaso adecuado.", UiKit.C_INFO)
		return
	if drink_node != null or is_done(6):
		toast("La bebida está decorada. ¡Llévala al cliente!", UiKit.C_INFO)
		return
	var g = PlateGame.new()
	g.title = "DECORAR LA BEBIDA"
	g.instruction = "Coloca la rodaja de naranja en el borde, la cereza, la menta, la sombrilla y el popote. ¡Lo que no combina se queda fuera!"
	g.base = "vaso"
	g.glass_tex = "g_highball"
	g.base_fill = Color(0.95, 0.55, 0.12, 0.85)
	g.slots = [
		{"tex": "d_rodaja_naranja", "pos": Vector2(55, -120), "name": "Rodaja de naranja"},
		{"tex": "f_cereza", "pos": Vector2(-20, -125), "name": "Cereza", "scale": 2.0},
		{"tex": "f_menta", "pos": Vector2(0, -80), "name": "Menta", "scale": 2.0},
		{"tex": "d_sombrilla", "pos": Vector2(-70, -150), "name": "Sombrilla"},
		{"tex": "d_popote", "pos": Vector2(30, -160), "name": "Popote"},
	]
	g.extras = [{"tex": "f_ajo", "name": "Ajo"}, {"tex": "f_chile_ancho", "name": "Chile"}]
	if await run_game(g):
		step_done(6)
		drink_node = add_item("bebida", Vector2(14 * TILE, 16 * TILE + 16), "Tomar la bebida", "Tropical", _on_drink)
		toast("¡Bebida lista! Llévala al cliente.", UiKit.C_GOOD)


func _on_drink() -> void:
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	pickup_item(drink_node, "bebida", "bebida")


func _on_client() -> void:
	if player.carrying == "bebida":
		consume_carried()
		step_done(7)
		await say([
			"Cliente|¡Qué bonita se ve! Y está bien fría... ¡deliciosa!",
			"Bartender Sofía|¡Excelente, %s! Utensilios, medidas exactas, buen agitado, vaso correcto y una decoración de revista." % GastroGame.display_name(),
		])
		complete_mission()
	elif is_done(6):
		toast("Trae la bebida decorada.", UiKit.C_INFO)
	else:
		toast("El cliente espera su bebida Tropical.", UiKit.C_INFO)


func _on_chef() -> void:
	await say(_professor_lines())
