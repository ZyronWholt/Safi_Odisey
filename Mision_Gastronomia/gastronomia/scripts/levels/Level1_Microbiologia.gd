extends "res://Mision_Gastronomia/gastronomia/scripts/core/LevelBase.gd"
## Semestre 1 - Microbiología de alimentos
## Misión: Separar los alimentos que presentan problemas de conservación y contaminación.

const PRODUCE: Array = ["manzana", "jitomate", "zanahoria", "lechuga", "platano", "naranja", "limon", "fresa",
	"cebolla", "papa", "pepino", "calabacita", "aguacate", "brocoli"]
const BAD_INFO: Array = [
	"Moho: hongos que forman manchas verdes y blancas.",
	"Pudrición: bacterias que ablandan y oscurecen.",
	"Manchas y golpes: entrada de microorganismos.",
	"Mal olor y zonas blandas: descomposición.",
]

var crates_in: int = 0
var crate_nodes: Array = []
var bag_node = null
var table = null


func _define() -> void:
	level_index = 1
	theme = "almacen"
	semester_text = "Semestre 1"
	subject_text = "Microbiología de alimentos"
	code_text = "Inocuidad alimentaria"
	professor_name = "Dra. Márquez"
	chef_tex = "npc_chef1"
	mission_title = "Separar alimentos contaminados"
	mission_text = "Llegó el pedido de frutas y verduras. Detecta las que tienen problemas de conservación o contaminación, sepáralas y deja limpias las que sí sirven."
	steps = [
		"Identificar frutas y verduras contaminadas",
		"Separarlas en buen y mal estado",
		"Limpiar las frutas y verduras en buen estado",
	]
	step_hints = [
		"Lleva las 2 cajas de la recepción (abajo a la izquierda) a la mesa de inspección y revísalas con la lupa.",
		"Usa la banda clasificadora (arriba a la derecha). Después tira la bolsa de desechos en el contenedor rojo.",
		"Ve a la tarja (abajo) y lava y desinfecta lo que está en buen estado.",
	]
	par_time = 300.0
	start_cell = Vector2i(5, 13)
	blank_map()
	wall_rect(9, 1, 9, 5)
	wall_rect(17, 9, 17, 13)
	wall_rect(18, 9, 23, 9)
	stripe_rect(1, 15, 7, 18)


func _intro_lines() -> Array:
	return [
		"Dra. Márquez|¡Bienvenido a la cocina-escuela, %s! Empiezas en Microbiología de alimentos." % GastroGame.display_name(),
		"Dra. Márquez|Los alimentos pueden traer bacterias, hongos (moho) y virus. Algunos, como Salmonella o E. coli, causan enfermedades.",
		"Dra. Márquez|Tu misión: identifica lo contaminado, sepáralo y limpia lo que está bien. ¡Cuidado con las cucarachas, los ratones y los charcos!",
		"Dra. Márquez|Muévete con WASD o flechas, interactúa con E y suelta lo que cargas con Q. En los minijuegos usa el ratón o el teclado.",
	]


func _build_level() -> void:
	add_professor(cpos(2, 9), _on_chef)
	# recepción con las cajas del pedido
	add_world_label("RECEPCIÓN", cpos(1, 14) + Vector2(-12, -10), 14, Color(1, 0.95, 0.8))
	for i in range(2):
		var n = add_item("caja_verdura", cpos(3 + i * 3, 17), "Cargar caja de verduras", "Pedido", _on_crate.bind(i))
		crate_nodes.append(n)
	add_decor("costales", cpos(1, 12), Vector2(26, 20))
	# estantería y refrigeración
	add_decor("estante", cpos(3, 1) + Vector2(16, 0), Vector2(60, 24))
	add_decor("estante", cpos(12, 1) + Vector2(16, 0), Vector2(60, 24))
	add_decor("refri", cpos(27, 1), Vector2(26, 24))
	add_decor("refri", cpos(28, 1), Vector2(26, 24))
	add_decor("planta", cpos(7, 2), Vector2(16, 14))
	# mesa de inspección
	table = add_station("mesa_acero", Vector2(12 * TILE, 9 * TILE + 16), "Mesa de inspección", _on_table, Vector2(62, 24), 60.0)
	table.set_caption("Mesa de inspección", 13, Color(1, 1, 1), 22.0)
	# banda clasificadora (solo visual) y su panel
	add_conveyor(Vector2(19 * TILE, 4 * TILE), Vector2(8 * TILE, 2 * TILE), Vector2.RIGHT, 0.0)
	var belt = add_station("caja_fruta", cpos(18, 5), "Usar la banda clasificadora", _on_belt, Vector2(26, 22), 50.0)
	belt.set_caption("Banda clasificadora", 13, Color(1, 1, 1), 18.0)
	# contenedor de desechos
	var bin = add_station("basura_roja", cpos(27, 17), "Contenedor de desechos", _on_bin, Vector2(24, 22), 48.0)
	bin.set_caption("Desechos", 13, Color(1, 1, 1), 18.0)
	add_decor("basura", cpos(28, 17), Vector2(24, 22))
	# tarja
	var sink = add_station("tarja", Vector2(14 * TILE, 17 * TILE + 16), "Lavar y desinfectar en la tarja", _on_sink, Vector2(62, 24), 58.0)
	sink.set_caption("Tarja", 13, Color(1, 1, 1), 22.0)
	# peligros: plagas y charcos
	add_patrol("cucaracha", [cpos(8, 13), cpos(8, 7), cpos(14, 7), cpos(14, 13)], 70.0, Vector2(12, 12), false, 0.0)
	add_patrol("cucaracha", [cpos(19, 7), cpos(28, 7)], 85.0, Vector2(12, 12))
	add_patrol("raton", [cpos(10, 15), cpos(26, 15)], 95.0, Vector2(14, 10), true)
	add_patrol("mosca", [cpos(20, 11), cpos(26, 11), cpos(26, 14), cpos(20, 14)], 60.0, Vector2(10, 10))
	for c in [Vector2i(11, 16), Vector2i(17, 17), Vector2i(23, 6)]:
		add_static_hazard("charco", cpos(c.x, c.y), Vector2(13, 8))


# ------------------------------------------------------------------ eventos
func _on_crate(i: int) -> void:
	if player.carrying != "":
		toast("Ya cargas algo. Llévalo a su lugar o suéltalo con Q.", UiKit.C_INFO)
		return
	pickup_item(crate_nodes[i], "caja", "caja_verdura")
	toast("Lleva la caja a la mesa de inspección.", UiKit.C_GOOD)


func _on_table() -> void:
	if player.carrying == "caja":
		consume_carried()
		crates_in += 1
		var s = add_decor("caja_verdura", table.position + Vector2(-24 + 48 * (crates_in - 1), -12), Vector2.ZERO, 2)
		s.scale = Vector2(0.8, 0.8) * OBJ_SCALE
		GastroSfx.play("ok")
		toast("Caja en la mesa (%d/2)." % crates_in, UiKit.C_GOOD)
		if crates_in < 2:
			return
	if crates_in < 2:
		toast("Primero trae las 2 cajas de la recepción.", UiKit.C_INFO)
		return
	if is_done(0):
		toast("Ya inspeccionaste el pedido. Ahora clasifícalo en la banda.", UiKit.C_INFO)
		return
	var items: Array = []
	var pool: Array = PRODUCE.duplicate()
	pool.shuffle()
	for k in range(15):
		var nm: String = pool[k % pool.size()]
		var bad: bool = k < 6
		items.append({"tex": "f_%s_mal" % nm if bad else "f_" + nm, "target": bad,
			"info": str(BAD_INFO[k % BAD_INFO.size()]) if bad else "esa pieza se ve sana."})
	var g = SpotGame.new()
	g.title = "INSPECCIÓN CON LUPA"
	g.instruction = "Encuentra las frutas y verduras contaminadas: moho, manchas, zonas podridas o moscas alrededor. Las sanas déjalas."
	g.items = items
	g.time_limit = 50.0
	g.show_flies = true
	g.target_word = "alimentos contaminados"
	if await run_game(g):
		step_done(0)
		await say(["Dra. Márquez|¡Buen ojo! El moho y la pudrición indican que hay microorganismos creciendo: no se deben consumir."])


func _on_belt() -> void:
	if not is_done(0):
		toast("Primero inspecciona el pedido en la mesa.", UiKit.C_INFO)
		return
	if bag_node != null or is_done(1):
		toast("Ya clasificaste todo. Tira la bolsa de desechos.", UiKit.C_INFO)
		return
	var items: Array = []
	var pool: Array = PRODUCE.duplicate()
	pool.shuffle()
	for k in range(12):
		var nm: String = pool[k % pool.size()]
		var bad: bool = k % 5 == 0 or k % 5 == 3
		items.append({"tex": "f_%s_mal" % nm if bad else "f_" + nm, "good": not bad})
	var g = SortGame.new()
	g.title = "BANDA CLASIFICADORA"
	g.instruction = "Manda arriba lo que está en buen estado (al refrigerador) y abajo lo contaminado (a la basura). ¡La banda acelera!"
	g.items = items
	g.top_label = "BUEN ESTADO → refrigerador"
	g.bottom_label = "MAL ESTADO → desechar"
	if await run_game(g):
		bag_node = add_item("bolsa_basura", cpos(27, 6), "Tomar la bolsa de desechos", "Desechos", _on_bag)
		toast("Lleva la bolsa de desechos al contenedor rojo (abajo a la derecha).", UiKit.C_INFO)


func _on_bag() -> void:
	if player.carrying != "":
		toast("Ya llevas algo en las manos.", UiKit.C_INFO)
		return
	pickup_item(bag_node, "bolsa", "bolsa_basura")


func _on_bin() -> void:
	if player.carrying == "bolsa":
		consume_carried()
		step_done(1)
		await say(["Dra. Márquez|Bien: separar lo contaminado evita la contaminación cruzada con los alimentos sanos."])
	else:
		toast("Aquí van los alimentos contaminados (en bolsa cerrada).", UiKit.C_INFO)


func _on_sink() -> void:
	if not is_done(1):
		toast("Primero separa los alimentos en buen y mal estado.", UiKit.C_INFO)
		return
	if is_done(2):
		toast("Ya están limpios. Habla con la Dra. Márquez.", UiKit.C_INFO)
		return
	var g = ScrubGame.new()
	g.title = "LAVAR Y DESINFECTAR"
	g.instruction = "Talla con la esponja la tierra (manchas cafés) y elimina las bacterias (verdes) antes de que se multipliquen."
	var pool: Array = ["manzana", "zanahoria", "jitomate", "pepino", "naranja"]
	pool.shuffle()
	g.items = ["f_" + pool[0], "f_" + pool[1], "f_" + pool[2]]
	if await run_game(g):
		step_done(2)
		await say([
			"Dra. Márquez|¡Excelente trabajo, %s! Identificaste, separaste y desinfectaste el pedido." % GastroGame.display_name(),
			"Dra. Márquez|Recuerda: lavar, desinfectar y refrigerar (menos de 4 °C) frena el crecimiento de microorganismos. ¡Nos vemos en Bases culinarias!",
		])
		complete_mission()


func _on_chef() -> void:
	await say(_professor_lines())
