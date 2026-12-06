extends "res://Mision_Gastronomia/gastronomia/scripts/core/LevelBase.gd"
## Semestre 3 - Cocina mexicana
## Misión: Identificación y elaboración de mole.

var chicken_node = null
var chicken_in: bool = false
var dish_node = null


func _define() -> void:
	level_index = 3
	theme = "mexicana"
	semester_text = "Semestre 3"
	subject_text = "Cocina mexicana"
	code_text = "Cocina tradicional"
	professor_name = "Doña Rosa"
	chef_tex = "npc_chef3"
	mission_title = "Identificación y elaboración de mole"
	mission_text = "El mole es uno de los platillos más emblemáticos de México: lleva chiles secos, frutos secos, semillas, especias, chocolate y pollo. ¡Prepáralo como en casa de Doña Rosa!"
	steps = [
		"Identificar los ingredientes principales del mole",
		"Limpiar los alimentos que se utilizarán",
		"Tostar y preparar ingredientes",
		"Moler y combinar los ingredientes",
		"Preparar el platillo",
		"Presentar el platillo",
	]
	step_hints = [
		"Revisa la despensa (arriba a la izquierda) y separa los ingredientes del mole.",
		"Limpia los chiles y el jitomate en la tarja (abajo a la izquierda).",
		"Tuesta los ingredientes en el comal (arriba al centro). ¡Que no se quemen!",
		"Muele todo en el molcajete (derecha).",
		"Trae el pollo cocido del refrigerador a la cazuela y cocina el mole sin dejar que se pegue.",
		"Emplata en la mesa (abajo al centro) y presenta el platillo a Doña Rosa.",
	]
	par_time = 420.0
	start_cell = Vector2i(14, 17)
	blank_map()
	wall_rect(8, 7, 12, 7)
	wall_rect(18, 7, 22, 7)
	stripe_rect(13, 15, 16, 18)


func _intro_lines() -> Array:
	return [
		"Doña Rosa|¡Bienvenido a mi cocina, %s! En Cocina mexicana estudiamos los ingredientes y las tradiciones de nuestro país." % GastroGame.display_name(),
		"Doña Rosa|Hoy haremos mole: chiles ancho, mulato y pasilla, almendras, cacahuate, ajonjolí, pasas, jitomate, cebolla, ajo, canela, tortilla, chocolate... y pollo.",
		"Doña Rosa|Cuidado con las llamas del fogón, el vapor de la cazuela y las moscas. ¡Manos a la obra!",
	]


func _build_level() -> void:
	add_professor(cpos(14, 12), _on_chef)
	var pantry = add_station("estante_mole", Vector2(4 * TILE, 1 * TILE + 16), "Revisar la despensa", _on_pantry, Vector2(62, 24), 58.0)
	pantry.set_caption("Despensa", 13, Color(1, 1, 1), 22.0)
	add_decor("costales", cpos(1, 4), Vector2(26, 20))
	add_decor("barril", cpos(7, 2), Vector2(18, 18))
	var sink = add_station("tarja", Vector2(4 * TILE, 17 * TILE), "Limpiar ingredientes", _on_sink, Vector2(62, 24), 58.0)
	sink.set_caption("Tarja", 13, Color(1, 1, 1), 22.0)
	var comal = add_station("comal", cpos(15, 3), "Tostar en el comal", _on_comal, Vector2(26, 22), 50.0)
	comal.set_caption("Comal", 13, Color(1, 0.9, 0.6), 18.0)
	add_decor("estufa", Vector2(15 * TILE, 1 * TILE + 8), Vector2(62, 20))
	var mol = add_station("molcajete", cpos(26, 9), "Moler en el molcajete", _on_molcajete, Vector2(24, 20), 50.0)
	mol.set_caption("Molcajete", 13, Color(1, 1, 1), 18.0)
	var fridge = add_station("refri", cpos(28, 2), "Abrir el refrigerador", _on_fridge, Vector2(26, 24), 48.0)
	fridge.set_caption("Refri", 13, Color(1, 1, 1), 18.0)
	var pot = add_station("pot_mole", cpos(25, 16), "Cocinar el mole en la cazuela", _on_pot, Vector2(26, 22), 52.0)
	pot.set_caption("Cazuela", 13, Color(1, 0.9, 0.6), 18.0)
	var plating = add_station("mesa_madera", Vector2(10 * TILE, 18 * TILE), "Emplatar el mole", _on_plate, Vector2(62, 24), 58.0)
	plating.set_caption("Mesa de emplatado", 13, Color(1, 1, 1), 22.0)
	add_decor("plato", Vector2(10 * TILE, 18 * TILE - 8), Vector2.ZERO, 2)
	add_decor("hierbas", cpos(1, 10), Vector2(16, 14))
	add_decor("planta", cpos(28, 12), Vector2(16, 14))
	# peligros: fogón, vapor y moscas
	add_zone(cpos(15, 5), Vector2(96, 32), 1.3, 2.2, 0.8, 0.0)
	add_zone(cpos(25, 14), Vector2(64, 32), 1.4, 2.6, 0.8, 1.2, "steam")
	add_patrol("mosca", [cpos(3, 9), cpos(11, 9), cpos(11, 13), cpos(3, 13)], 75.0, Vector2(10, 10))
	add_patrol("mosca", [cpos(18, 9), cpos(23, 12)], 80.0, Vector2(10, 10))
	add_patrol("raton", [cpos(17, 18), cpos(28, 18)], 100.0, Vector2(14, 10), true)
	add_patrol("mesero", [cpos(2, 15), cpos(11, 15)], 90.0, Vector2(12, 12), true)
	for c in [Vector2i(20, 4), Vector2i(7, 11), Vector2i(21, 15)]:
		add_static_hazard("aceite_derrame", cpos(c.x, c.y), Vector2(13, 8))


func _on_pantry() -> void:
	if is_done(0):
		toast("Ya separaste los ingredientes del mole.", UiKit.C_INFO)
		return
	var targets: Array = [
		["f_chile_ancho", "Chile ancho"], ["f_chile_mulato", "Chile mulato"], ["f_chile_pasilla", "Chile pasilla"],
		["f_almendra", "Almendras (fruto seco)"], ["f_cacahuate", "Cacahuate"], ["f_ajonjoli", "Ajonjolí (semilla)"],
		["f_pasas", "Pasas"], ["f_jitomate", "Jitomate (verdura)"], ["f_cebolla", "Cebolla"], ["f_ajo", "Ajo"],
		["f_chocolate", "Chocolate de mesa"], ["f_pollo", "Pollo"]]
	var others: Array = [["f_queso", "el queso no va en el mole."], ["f_pescado", "el pescado no va en el mole."],
		["f_brocoli", "el brócoli no es del mole."], ["f_lechuga", "la lechuga no va en el mole."],
		["f_pina", "la piña no es del mole poblano."], ["f_leche", "la leche no lleva mole."]]
	var items: Array = []
	for t in targets:
		items.append({"tex": t[0], "target": true, "info": str(t[1])})
	for o in others:
		items.append({"tex": o[0], "target": false, "info": str(o[1])})
	var g = SpotGame.new()
	g.title = "INGREDIENTES DEL MOLE"
	g.instruction = "Marca SOLO los ingredientes del mole: chiles secos, frutos secos, semillas, verduras, chocolate y pollo. ¡Se reacomodan cada tanto!"
	g.items = items
	g.cols = 6
	g.time_limit = 70.0
	g.shuffle_every = 9.0
	g.target_word = "ingredientes del mole"
	if await run_game(g):
		step_done(0)


func _on_sink() -> void:
	if not is_done(0):
		toast("Primero identifica los ingredientes en la despensa.", UiKit.C_INFO)
		return
	if is_done(1):
		toast("Los ingredientes ya están limpios.", UiKit.C_INFO)
		return
	var g = ScrubGame.new()
	g.title = "LIMPIAR LOS INGREDIENTES"
	g.instruction = "Limpia con un trapo húmedo el polvo de los chiles secos y lava el jitomate. Elimina las bacterias antes de que se multipliquen."
	g.items = ["f_chile_ancho", "f_chile_mulato", "f_chile_pasilla", "f_jitomate"]
	g.spots_per_item = 5
	g.word = "Limpios"
	if await run_game(g):
		step_done(1)


func _on_comal() -> void:
	if not is_done(1):
		toast("Primero limpia los ingredientes.", UiKit.C_INFO)
		return
	if is_done(2):
		toast("Todo está tostado. Ahora a moler.", UiKit.C_INFO)
		return
	var g = ToastGame.new()
	g.title = "TOSTAR EN EL COMAL"
	g.instruction = "Cada ingrediente se dora a su ritmo. Retíralo cuando su anillo brille dorado: si se quema, el mole sabe amargo."
	g.pool = ["f_chile_ancho", "f_chile_mulato", "f_chile_pasilla", "f_ajonjoli", "f_almendra", "f_cacahuate", "f_tortilla", "f_canela"]
	g.needed = 10
	if await run_game(g):
		step_done(2)


func _on_molcajete() -> void:
	if not is_done(2):
		toast("Primero tuesta los ingredientes en el comal.", UiKit.C_INFO)
		return
	if is_done(3):
		toast("La pasta de mole ya está lista. Llévala a la cazuela.", UiKit.C_INFO)
		return
	var g = MotionGame.new()
	g.title = "MOLER EN EL MOLCAJETE"
	g.instruction = "Gira el tejolote en círculos para moler y combinar chiles, semillas, especias y chocolate hasta lograr una pasta lisa."
	g.mode = "circle"
	g.look = "molcajete"
	g.work = 9.0
	g.par_time = 30.0
	g.pieces = ["f_chile_ancho", "f_chile_mulato", "f_ajonjoli", "f_almendra", "f_chocolate", "f_jitomate", "f_pasas", "f_ajo"]
	if await run_game(g):
		step_done(3)
		toast("Ahora trae el pollo cocido del refrigerador a la cazuela.", UiKit.C_INFO)


func _on_fridge() -> void:
	if not is_done(3):
		toast("Todavía no necesitas nada del refrigerador.", UiKit.C_INFO)
		return
	if chicken_in or player.carrying == "pollo":
		toast("Ya sacaste el pollo.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	player.pickup("pollo", "f_pollo")
	GastroSfx.play("pickup")
	toast("Lleva el pollo cocido a la cazuela.", UiKit.C_GOOD)


func _on_pot() -> void:
	if not is_done(3):
		toast("Primero muele los ingredientes en el molcajete.", UiKit.C_INFO)
		return
	if is_done(4):
		toast("El mole está listo. ¡A emplatar!", UiKit.C_INFO)
		return
	if not chicken_in:
		if player.carrying == "pollo":
			consume_carried()
			chicken_in = true
			GastroSfx.play("ok")
		else:
			toast("Falta el pollo cocido: está en el refrigerador (arriba a la derecha).", UiKit.C_INFO)
			return
	var g = HeatGame.new()
	g.title = "COCINAR EL MOLE"
	g.instruction = "Fríe la pasta y deja que el mole se espese a fuego medio. Remueve cuando te lo pida: el mole se pega muy fácil."
	g.vessel = "cazuela"
	g.liquid = Color(0.36, 0.1, 0.05)
	g.band_lo = 0.4
	g.band_hi = 0.62
	g.temp_label = "Fuego medio y remover seguido"
	g.stir = true
	g.cook_time = 12.0
	g.food = ["f_pollo", "f_pollo", "f_ajonjoli"]
	if await run_game(g):
		step_done(4)


func _on_plate() -> void:
	if not is_done(4):
		toast("Primero cocina el mole en la cazuela.", UiKit.C_INFO)
		return
	if dish_node != null or is_done(5):
		toast("El mole está servido. Preséntalo a Doña Rosa.", UiKit.C_INFO)
		return
	var g = PlateGame.new()
	g.title = "PRESENTACIÓN DEL MOLE"
	g.instruction = "Sirve la pieza de pollo bañada en mole, espolvorea ajonjolí y acompaña con tortillas."
	g.base_fill = Color(0.36, 0.1, 0.05)
	g.slots = [
		{"tex": "f_pollo", "pos": Vector2(-10, 0), "name": "Pollo"},
		{"tex": "f_ajonjoli", "pos": Vector2(-60, -50), "name": "Ajonjolí", "scale": 2.0},
		{"tex": "f_ajonjoli", "pos": Vector2(40, -60), "name": "Ajonjolí", "scale": 2.0},
		{"tex": "f_tortilla", "pos": Vector2(90, 60), "name": "Tortillas"},
	]
	g.extras = [{"tex": "f_queso", "name": "Queso"}, {"tex": "f_pina", "name": "Piña"}]
	if await run_game(g):
		dish_node = add_item("platillo_mole", Vector2(10 * TILE, 16 * TILE + 16), "Tomar el plato de mole", "Mole", _on_dish)
		toast("¡Presenta el mole a Doña Rosa!", UiKit.C_GOOD)


func _on_dish() -> void:
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	pickup_item(dish_node, "mole", "platillo_mole")


func _on_chef() -> void:
	if player.carrying == "mole":
		consume_carried()
		step_done(5)
		await say([
			"Doña Rosa|¡Mmm! Chiles bien tostados, pasta lisa y el punto exacto. ¡Así se hace un mole!",
			"Doña Rosa|El mole mezcla ingredientes prehispánicos y europeos: es historia en un plato. Te espera la Panadería.",
		])
		complete_mission()
	else:
		await say(_professor_lines())
