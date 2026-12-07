
extends "res://Misiones/Ingenieria_Mecatronica/scripts/core/LevelBase.gd"
## SEMESTRE 1 - Química (AEC-1058)
## Preparar una solución de NaCl 1 M de forma segura.

const BOTTLE_TEX: Dictionary = {
	"HCl": "bottle_yellow",
	"NaCl": "bottle_white",
	"C2H5OH": "bottle_orange",
	"H2O": "bottle_cyan",
	"NaOH": "bottle_purple",
	"CuSO4": "bottle_blue",
}

const NAMES: Dictionary = {
	"HCl": "Ácido clorhídrico (HCl)",
	"NaCl": "Cloruro de sodio (NaCl)",
	"C2H5OH": "Etanol (C2H5OH)",
	"H2O": "Agua destilada (H2O)",
	"NaOH": "Hidróxido de sodio (NaOH)",
	"CuSO4": "Sulfato de cobre (CuSO4)",
}

var ppe: bool = false
var reagents_ok: Array = []
var weighed: bool = false
var mixed: bool = false

var bench = null
var flask_node = null
var _bottles: Dictionary = {}


func _define() -> void:
	level_index = 1
	theme = "lab"

	semester_text = "Semestre 1"
	subject_text = "Química"
	code_text = "AEC-1058"

	professor_name = "Dra. Valdés"
	mission_title = "Preparar una solución en el laboratorio"
	mission_text = "Estudia la materia y la seguridad: prepara 1 litro de solución 1 M de cloruro de sodio (sal común) con el equipo correcto."

	steps = [
		"Ponerte la bata y los goggles",
		"Identificar y reunir los reactivos correctos (NaCl y agua destilada)",
		"Calcular y pesar la masa de NaCl en la balanza",
		"Mezclar y agitar la solución",
		"Entregar la solución a la profesora",
	]

	step_hints = [
		"Abre tu casillero (arriba a la izquierda) para ponerte el equipo de protección.",
		"Toma del estante superior el frasco de NaCl y el de H2O y llévalos, uno por uno, a la mesa de trabajo.",
		"Ve a la balanza (junto a la mesa) y calcula cuántos gramos de NaCl necesitas.",
		"Entra al cuarto de la derecha y usa el agitador magnético. ¡Cuidado con los vapores!",
		"Toma el matraz con la solución y llévaselo a la Dra. Valdés.",
	]

	par_time = 240.0
	start_cell = Vector2i(3, 17)

	blank_map()

	wall_rect(9, 1, 9, 6)
	wall_rect(20, 12, 20, 18)


func _intro_lines() -> Array:
	return [
		"Dra. Valdés|¡Bienvenido a tu primer semestre de Ingeniería Mecatrónica! Hoy empiezas en el laboratorio de Química.",
		"Dra. Valdés|En ingeniería los materiales lo son todo, y la seguridad va primero: sin bata y goggles no se toca ningún reactivo.",
		"Dra. Valdés|Tu misión: preparar 1 litro de solución 1 M de cloruro de sodio. Evita los vapores verdes y los derrames del piso.",
		"Dra. Valdés|Muévete con WASD o flechas, interactúa con E y suelta lo que cargas con Q. Sigue los objetivos del panel derecho. ¡Suerte!",
	]


func _build_level() -> void:
	# Profesora
	add_professor(cpos(5, 16), _on_professor)

	# Casilleros
	add_decor("locker", cpos(2, 1), Vector2(28, 28))
	add_decor("locker", cpos(4, 1), Vector2(28, 28))

	add_station(
		"locker",
		cpos(3, 1),
		"Abrir casillero",
		_on_locker,
		Vector2(28, 28),
		52.0
	)

	add_decor("plant", cpos(7, 2), Vector2(18, 16))
	add_decor("plant", cpos(1, 18), Vector2(18, 16))

	# Frascos de reactivos
	var order: Array = [
		"HCl",
		"NaCl",
		"C2H5OH",
		"H2O",
		"NaOH",
		"CuSO4",
	]

	for i in range(order.size()):
		var id: String = order[i]

		var item = add_item(
			BOTTLE_TEX[id],
			cpos(13 + i * 2, 1),
			"Tomar: " + str(NAMES[id]),
			id,
			_on_bottle.bind(id)
		)

		_bottles[id] = item

	# Mesa de trabajo
	bench = add_station(
		"bench_lab",
		Vector2(14 * TILE, 9 * TILE + 16),
		"Colocar reactivo en la mesa",
		_on_bench,
		Vector2(64, 26),
		58.0
	)

	bench.set_caption(
		"Mesa de trabajo",
		13,
		Color(1, 1, 1),
		22.0
	)

	# Balanza
	var scale_station = add_station(
		"scale_lab",
		cpos(18, 9),
		"Usar la balanza",
		_on_scale,
		Vector2(26, 22),
		46.0
	)

	scale_station.set_caption(
		"Balanza",
		13,
		Color(1, 1, 1),
		18.0
	)

	# Agitador magnético
	var mixer_station = add_station(
		"mixer",
		cpos(25, 16),
		"Usar el agitador magnético",
		_on_mixer,
		Vector2(26, 22),
		46.0
	)

	mixer_station.set_caption(
		"Agitador",
		13,
		Color(1, 1, 1),
		18.0
	)

	# Peligros: vapores
	add_patrol(
		"gas",
		[cpos(11, 5), cpos(27, 5)],
		70.0,
		Vector2(14, 14)
	)

	add_patrol(
		"gas",
		[cpos(11, 7), cpos(11, 17)],
		62.0,
		Vector2(14, 14)
	)

	add_patrol(
		"gas",
		[cpos(21, 13), cpos(28, 13)],
		60.0,
		Vector2(14, 14)
	)

	# Derrames
	for cell in [
		Vector2i(7, 12),
		Vector2i(16, 13),
		Vector2i(26, 9)
	]:
		add_static_hazard(
			"spill",
			cpos(cell.x, cell.y),
			Vector2(14, 10)
		)


# -------------------------------------------------------------------
# EVENTOS DE LA MISIÓN
# -------------------------------------------------------------------

func _on_locker() -> void:
	if ppe:
		toast(
			"Ya llevas puesta tu bata y tus goggles.",
			UiKit.C_INFO
		)
		return

	ppe = true

	MecatronicaSfx.play("pickup")
	step_done(0)


func _on_bottle(id: String) -> void:
	var node = _bottles[id]

	if not ppe:
		mistake(
			"¡Sin bata y goggles no puedes tocar reactivos! Ve al casillero.",
			10
		)
		return

	if player.carrying != "":
		toast(
			"Ya llevas un objeto. Déjalo en la mesa o suéltalo con Q.",
			UiKit.C_INFO
		)
		return

	if id == "NaCl" or id == "H2O":
		pickup_item(
			node,
			id,
			BOTTLE_TEX[id]
		)

		toast(
			"Tomaste %s. Llévalo a la mesa de trabajo." % str(NAMES[id]),
			UiKit.C_GOOD
		)
	else:
		mistake(
			"%s no sirve para esta solución: necesitas NaCl (sal) y agua destilada."
			% str(NAMES[id])
		)


func _on_bench() -> void:
	var carried: String = player.carrying

	if carried == "NaCl" or carried == "H2O":
		if reagents_ok.has(carried):
			toast(
				"Ya colocaste ese reactivo en la mesa.",
				UiKit.C_INFO
			)
			return

		reagents_ok.append(carried)
		consume_carried()

		MecatronicaSfx.play("ok")

		var decoration = add_decor(
			BOTTLE_TEX[carried],
			bench.position + Vector2(
				-14 + 28 * (reagents_ok.size() - 1),
				-6
			),
			Vector2.ZERO,
			2
		)

		decoration.scale = Vector2(0.7, 0.7)

		toast(
			"%s colocado en la mesa (%d/2)."
			% [carried, reagents_ok.size()],
			UiKit.C_GOOD
		)

		if reagents_ok.size() == 2:
			step_done(1)

	elif carried != "":
		toast(
			"Eso no va en la mesa de reactivos.",
			UiKit.C_INFO
		)
	else:
		toast(
			"Aquí colocarás los reactivos correctos: NaCl y H2O.",
			UiKit.C_INFO
		)


func _on_scale() -> void:
	if not is_done(1):
		toast(
			"Primero reúne el NaCl y el agua en la mesa de trabajo.",
			UiKit.C_INFO
		)
		return

	if weighed:
		toast(
			"Ya pesaste la sal.",
			UiKit.C_INFO
		)
		return

	var correct: bool = await run_quiz(
		"BALANZA ANALÍTICA",
		"Vas a preparar 1 litro de solución 1 M de cloruro de sodio (NaCl). Masas atómicas: Na = 23 g/mol y Cl = 35.5 g/mol. ¿Cuántos gramos de NaCl debes pesar?",
		[
			"58.5 g",
			"23 g",
			"35.5 g",
			"585 g"
		],
		0,
		"La masa molar del NaCl es 23 + 35.5 = 58.5 g/mol. Una solución 1 M en 1 L necesita 1 mol, o sea 58.5 g."
	)

	if correct:
		weighed = true
		step_done(2)


func _on_mixer() -> void:
	if not weighed:
		toast(
			"Primero pesa el NaCl en la balanza.",
			UiKit.C_INFO
		)
		return

	if mixed:
		toast(
			"La solución ya está lista. Toma el matraz.",
			UiKit.C_INFO
		)
		return

	var correct: bool = await run_mash(
		"AGITADOR MAGNÉTICO",
		"¡Agita hasta disolver todo el NaCl en el agua! Presiona E rápidamente."
	)

	if correct:
		mixed = true
		step_done(3)

		flask_node = add_item(
			"flask",
			cpos(27, 16),
			"Tomar el matraz con la solución",
			"Solución NaCl 1 M",
			_on_flask
		)


func _on_flask() -> void:
	if player.carrying != "":
		toast(
			"Ya llevas un objeto en las manos.",
			UiKit.C_INFO
		)
		return

	pickup_item(
		flask_node,
		"flask",
		"flask"
	)

	toast(
		"Llévale el matraz a la Dra. Valdés.",
		UiKit.C_GOOD
	)


func _on_professor() -> void:
	if player.carrying == "flask":
		consume_carried()
		step_done(4)

		await say([
			"Dra. Valdés|¡Excelente! 58.5 g de NaCl en 1 litro: una solución 1 M perfecta y trabajaste con seguridad.",
			"Dra. Valdés|Dominar la química de los materiales te servirá para entender conductores, aislantes y aleaciones. Nos vemos en Programación."
		])

		complete_mission()
	else:
		await say(_professor_lines())
