extends "res://Mision_Gastronomia/gastronomia/scripts/core/LevelBase.gd"
## Semestre 4 - Panadería
## Misión: Elaboración de una canasta de panes.

const BREADS: Dictionary = {
	"conchas": {"tex": "b_concha", "temp": 180, "time": 20, "steps": ["Bolear", "Aplanar", "Poner la costra", "Marcar la concha"]},
	"bolillos": {"tex": "b_bolillo", "temp": 200, "time": 18, "steps": ["Bolear", "Enrollar", "Dar forma ovalada", "Hacer el corte"]},
	"cuernitos": {"tex": "b_cuerno", "temp": 190, "time": 15, "steps": ["Estirar", "Cortar triángulo", "Enrollar", "Curvar"]},
}

var bread: String = ""
var basket_node = null


func _define() -> void:
	level_index = 4
	theme = "panaderia"
	semester_text = "Semestre 4"
	subject_text = "Panadería"
	code_text = "Panificación"
	professor_name = "Maestro Tomás"
	chef_tex = "npc_chef4"
	mission_title = "Una canasta de panes"
	mission_text = "Ingredientes, medidas, amasado, fermentación, formado y horneado: el pan es pura técnica y paciencia."
	steps = [
		"Seleccionar los ingredientes para el pan",
		"Medir las cantidades correctas",
		"Mezclar y amasar los ingredientes",
		"Esperar el tiempo de fermentación",
		"Dividir la masa y darle forma al pan elegido",
		"Hornear con la temperatura y el tiempo exactos",
		"Sacar el pan y llevar la canasta a la vitrina",
	]
	step_hints = [
		"Toma los ingredientes de la alacena (arriba a la izquierda).",
		"Mide cada ingrediente en la báscula (centro arriba).",
		"Mezcla y amasa en la mesa enharinada (centro).",
		"Deja reposar la masa en la cámara de fermentación (derecha).",
		"Elige qué pan hacer en uno de los tres moldes (abajo a la izquierda) y dale forma.",
		"Programa el horno de ladrillo (arriba a la derecha) con la temperatura y el tiempo de tu pan.",
		"Saca el pan dorado del horno y lleva la canasta a la vitrina (abajo a la derecha).",
	]
	par_time = 420.0
	start_cell = Vector2i(14, 17)
	blank_map()
	wall_rect(1, 7, 6, 7)
	wall_rect(20, 6, 20, 11)
	stripe_rect(12, 16, 16, 18)


func _intro_lines() -> Array:
	return [
		"Maestro Tomás|¡Buenos días, %s! Bienvenido a la Panadería. Aquí la harina vuela y el horno nunca descansa." % GastroGame.display_name(),
		"Maestro Tomás|Hoy harás una canasta de panes: conchas, bolillos o cuernitos. Tú eliges cuál.",
		"Maestro Tomás|Ojo con las nubes de harina, las charolas calientes y el calor del horno. ¡A trabajar!",
	]


func _build_level() -> void:
	add_professor(cpos(10, 13), _on_chef)
	var pantry = add_station("estante_pan", Vector2(4 * TILE, 1 * TILE + 16), "Tomar ingredientes de la alacena", _on_pantry, Vector2(62, 24), 58.0)
	pantry.set_caption("Alacena", 13, Color(1, 1, 1), 22.0)
	add_decor("costales", cpos(1, 4), Vector2(26, 20))
	add_decor("costales", cpos(7, 4), Vector2(26, 20))
	var scale_st = add_station("mesa_acero", Vector2(12 * TILE, 3 * TILE), "Medir en la báscula", _on_scale, Vector2(62, 24), 58.0)
	scale_st.set_caption("Báscula", 13, Color(1, 1, 1), 22.0)
	add_decor("bowl_masa", Vector2(12 * TILE, 3 * TILE - 8), Vector2.ZERO, 2)
	var knead = add_station("mesa_madera", Vector2(12 * TILE, 9 * TILE), "Mezclar y amasar", _on_knead, Vector2(62, 24), 60.0)
	knead.set_caption("Mesa de amasado", 13, Color(1, 1, 1), 22.0)
	add_decor("masa", Vector2(12 * TILE, 9 * TILE - 8), Vector2.ZERO, 2)
	var proof = add_station("bowl_masa", cpos(24, 13), "Cámara de fermentación", _on_proof, Vector2(24, 20), 50.0)
	proof.set_caption("Fermentación", 13, Color(1, 1, 1), 18.0)
	add_decor("refri", cpos(25, 12), Vector2(26, 24))
	# moldes de pan
	var i: int = 0
	for b in BREADS:
		var st = add_station(str(BREADS[b]["tex"]), cpos(2 + i * 3, 11), "Hacer " + str(b), _on_shape.bind(str(b)), Vector2(20, 16), 40.0)
		st.set_caption(str(b).capitalize(), 13, Color(1, 0.95, 0.8), 16.0)
		i += 1
	add_world_label("ELIGE TU PAN", cpos(2, 9) + Vector2(0, 4), 13, Color(1, 0.95, 0.8))
	var oven = add_station("horno_pan", Vector2(25 * TILE, 3 * TILE), "Usar el horno de ladrillo", _on_oven, Vector2(60, 40), 64.0)
	oven.set_caption("Horno", 13, Color(1, 0.9, 0.6), 36.0)
	var case_st = add_station("vitrina", Vector2(25 * TILE, 18 * TILE), "Vitrina de pan", _on_showcase, Vector2(62, 24), 58.0)
	case_st.set_caption("Vitrina", 13, Color(1, 1, 1), 22.0)
	# peligros
	add_zone(cpos(25, 6), Vector2(96, 32), 1.2, 2.6, 0.8, 0.0)
	add_patrol("nube_harina", [cpos(2, 9), cpos(17, 9)], 55.0, Vector2(14, 14))
	add_patrol("nube_harina", [cpos(16, 2), cpos(16, 15)], 50.0, Vector2(14, 14))
	add_patrol("raton", [cpos(21, 16), cpos(28, 16)], 100.0, Vector2(14, 10), true)
	add_patrol("mesero", [cpos(22, 8), cpos(28, 8), cpos(28, 10), cpos(22, 10)], 85.0, Vector2(12, 12), true)
	for c in [Vector2i(8, 15), Vector2i(18, 6), Vector2i(22, 14)]:
		add_static_hazard("sarten_caliente", cpos(c.x, c.y), Vector2(12, 10))


func _on_pantry() -> void:
	if is_done(0):
		toast("Ya tienes tus ingredientes.", UiKit.C_INFO)
		return
	var g = CatchGame.new()
	g.title = "INGREDIENTES PARA EL PAN"
	g.instruction = "Atrapa con el tazón solo los ingredientes del pan dulce y salado. Lo que no va, ¡esquívalo!"
	g.needed = [{"tex": "f_harina", "name": "Harina"}, {"tex": "f_agua", "name": "Agua"}, {"tex": "f_leche", "name": "Leche"},
		{"tex": "f_huevo", "name": "Huevo"}, {"tex": "f_azucar", "name": "Azúcar"}, {"tex": "f_sal", "name": "Sal"},
		{"tex": "f_levadura", "name": "Levadura"}, {"tex": "f_mantequilla", "name": "Mantequilla"}]
	g.wrong = [{"tex": "f_chile_ancho", "name": "El chile ancho"}, {"tex": "f_pescado", "name": "El pescado"},
		{"tex": "f_cebolla", "name": "La cebolla"}, {"tex": "f_jitomate", "name": "El jitomate"},
		{"tex": "f_aguacate", "name": "El aguacate"}, {"tex": "f_vinagre", "name": "El vinagre"}]
	if await run_game(g):
		step_done(0)


func _on_scale() -> void:
	if not is_done(0):
		toast("Primero reúne los ingredientes de la alacena.", UiKit.C_INFO)
		return
	if is_done(1):
		toast("Todo está medido. Ahora a amasar.", UiKit.C_INFO)
		return
	var g = PourGame.new()
	g.title = "MEDIR EN LA BÁSCULA"
	g.instruction = "En panadería se pesa todo: una medida exacta da un pan uniforme. Mantén para verter y suelta antes de la meta (el chorro sigue un poquito)."
	g.tool = "bascula"
	g.steps = [
		{"name": "Harina", "tex": "f_harina", "target": 500.0, "tol": 25.0, "max": 700.0, "unit": "g", "color": "#f6efe2"},
		{"name": "Leche", "tex": "f_leche", "target": 250.0, "tol": 14.0, "max": 400.0, "unit": "ml", "color": "#ffffff"},
		{"name": "Azúcar", "tex": "f_azucar", "target": 80.0, "tol": 6.0, "max": 150.0, "unit": "g", "color": "#f2e6c8"},
		{"name": "Levadura", "tex": "f_levadura", "target": 10.0, "tol": 1.2, "max": 20.0, "unit": "g", "color": "#e8c070"},
	]
	if await run_game(g):
		step_done(1)


func _on_knead() -> void:
	if not is_done(1):
		toast("Primero mide los ingredientes en la báscula.", UiKit.C_INFO)
		return
	if is_done(2):
		toast("La masa ya está lisa y elástica.", UiKit.C_INFO)
		return
	var g = MotionGame.new()
	g.title = "MEZCLAR Y AMASAR"
	g.instruction = "Empuja y estira la masa alternando las manos hasta que quede lisa y elástica (se desarrolla el gluten)."
	g.mode = "alternate"
	g.look = "masa"
	g.work = 34.0
	g.par_time = 25.0
	g.pieces = ["f_huevo", "f_mantequilla", "f_azucar", "f_harina"]
	if await run_game(g):
		step_done(2)


func _on_proof() -> void:
	if not is_done(2):
		toast("Primero amasa la masa.", UiKit.C_INFO)
		return
	if is_done(3):
		toast("La masa ya fermentó. Elige qué pan harás.", UiKit.C_INFO)
		return
	var g = ProofGame.new()
	g.title = "FERMENTACIÓN"
	g.instruction = "La levadura produce gas y la masa crece. Mantenla tibia y avísale al maestro cuando haya DOBLADO su tamaño."
	if await run_game(g):
		step_done(3)


func _on_shape(b: String) -> void:
	if not is_done(3):
		toast("La masa necesita fermentar antes de formar el pan.", UiKit.C_INFO)
		return
	if is_done(4):
		toast("Ya formaste tus %s. ¡Al horno!" % bread, UiKit.C_INFO)
		return
	var d: Dictionary = BREADS[b]
	var g = CutGame.new()
	g.title = "DIVIDIR LA MASA"
	g.instruction = "Corta la masa en porciones iguales para que todas las piezas se horneen parejo."
	g.rounds = [{"tex": "masa", "name": "Masa", "color": "#f2dcb0", "cut": "porciones"}]
	if not await run_game(g):
		return
	var s = SequenceGame.new()
	s.title = "DAR FORMA: " + b.to_upper()
	s.instruction = "Sigue el ritmo: presiona cada flecha cuando llegue al círculo para formar tus %s." % b
	s.to_tex = str(d["tex"])
	s.piece_name = b
	s.steps_text = d["steps"]
	s.pieces = 3
	s.per_piece = 4
	if await run_game(s):
		bread = b
		step_done(4)
		toast("¡%s formados! Recuerda: %d °C por %d minutos." % [b.capitalize(), int(d["temp"]), int(d["time"])], UiKit.C_GOOD)


func _on_oven() -> void:
	if not is_done(4):
		toast("Primero forma tu pan.", UiKit.C_INFO)
		return
	if is_done(6):
		toast("El pan ya salió del horno.", UiKit.C_INFO)
		return
	var d: Dictionary = BREADS[bread]
	var g = OvenGame.new()
	g.title = "HORNO DE LADRILLO"
	g.instruction = "Programa la temperatura y el tiempo exactos de la receta. Luego saca el pan cuando suene el temporizador y esté dorado."
	g.bread_tex = str(d["tex"])
	g.bread_name = bread
	g.target_temp = int(d["temp"])
	g.target_time = int(d["time"])
	var ok: bool = await run_game(g, func(_stage): step_done(5))
	if ok:
		step_done(5)
		step_done(6)
		basket_node = add_item("canasta", cpos(22, 4), "Tomar la canasta de pan", "Canasta", _on_basket)
		hud.set_hint("Lleva la canasta de pan a la vitrina (abajo a la derecha).")


func _on_basket() -> void:
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	pickup_item(basket_node, "canasta", "canasta")


func _on_showcase() -> void:
	if player.carrying == "canasta":
		consume_carried()
		var b: Dictionary = BREADS[bread]
		for k in range(4):
			var s = add_decor(str(b["tex"]), Vector2(25 * TILE - 30 + k * 20, 18 * TILE - 14), Vector2.ZERO, 3)
			s.scale = Vector2(0.6, 0.6) * OBJ_SCALE
		await say([
			"Maestro Tomás|¡Mira nada más esa canasta! %s doraditos y uniformes." % bread.capitalize(),
			"Maestro Tomás|Medir, amasar, fermentar y hornear con precisión: eso es panadería. Para cerrar, ¡te espera la barra de Coctelería!",
		])
		complete_mission()
	elif is_done(6):
		toast("Trae la canasta de pan.", UiKit.C_INFO)
	else:
		toast("Aquí se exhibe el pan recién horneado.", UiKit.C_INFO)


func _on_chef() -> void:
	await say(_professor_lines())
