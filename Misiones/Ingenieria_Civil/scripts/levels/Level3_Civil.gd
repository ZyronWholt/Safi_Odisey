
extends "res://Misiones/Ingenieria_Civil/scripts/core/LevelBase.gd"

var ingredients := []
var delivered_ingredients := []
var measured := false
var mixed := false
var tested := false
var placed := false
var _items := {}

const DATA = {
	"cement": {"tex": "civil_cement", "name": "Cemento"},
	"sand": {"tex": "civil_sand", "name": "Arena"},
	"gravel": {"tex": "civil_gravel", "name": "Grava"},
	"water": {"tex": "civil_water", "name": "Agua"}
}


func _define() -> void:
	level_index = 3
	theme = "concrete"
	semester_text = "Tercer semestre"
	subject_text = "Tecnología del Concreto"
	code_text = "CIV-303"
	professor_name = "Ing. Castillo"

	mission_title = "Preparación y control de una mezcla de concreto"
	mission_text = "Identifica cemento, agua, arena y grava; mide sus cantidades, prepara una mezcla uniforme, realiza pruebas básicas y coloca y cura el concreto."

	steps = [
		"Identificar cemento, agua, arena y grava",
		"Medir las cantidades de cada material",
		"Mezclar hasta obtener consistencia uniforme",
		"Realizar pruebas básicas de calidad",
		"Colocar y curar el concreto correctamente"
	]

	step_hints = [
		"Identifica los cuatro ingredientes en el almacén de materiales.",
		"Recoge un material a la vez y entrégalo en la báscula; repite hasta registrar los cuatro.",
		"Usa la mezcladora para integrar los materiales hasta lograr uniformidad.",
		"Evalúa la consistencia y calidad de la mezcla con la prueba indicada.",
		"Coloca la mezcla en el molde y completa el proceso de curado."
	]

	par_time = 320.0
	start_cell = Vector2i(3, 16)
	blank_map()


func _intro_lines() -> Array:
	return [
		"Ing. Castillo|Bienvenido a la zona de colado de una obra. Aquí se prepara el concreto que llenará la cimbra y trabajará junto con el acero de refuerzo. La calidad depende de los materiales, sus proporciones, el mezclado y el curado.",
		"Ing. Castillo|Identifica cemento, agua, arena y grava; dosifica cada uno antes de mezclar.",
		"Ing. Castillo|Al final revisarás la consistencia, colocarás la mezcla y cuidarás su curado."
	]


func _build_level() -> void:
	add_professor(cpos(3, 16))

	var ids = ["cement", "sand", "gravel", "water"]

	for i in range(ids.size()):
		var id = ids[i]
		var dat = DATA[id]

		var it = add_item(
			dat.tex,
			cpos(5 + i * 5, 3),
			"Tomar: " + dat.name,
			dat.name,
			_on_ingredient.bind(id)
		)

		_items[id] = it

	var scale = add_station(
		"civil_level",
		cpos(8, 10),
		"Zona de dosificación",
		_on_measure,
		Vector2(28, 20),
		58
	)
	scale.set_caption("ZONA DE DOSIFICACIÓN")

	var mixer = add_station(
		"civil_mixer",
		cpos(16, 10),
		"Mezclar concreto",
		_on_mix,
		Vector2(30, 24),
		52
	)
	mixer.set_caption("Mezcladora")

	var lab = add_station(
		"civil_blueprint",
		cpos(24, 10),
		"Probar calidad de la mezcla",
		_on_test,
		Vector2(28, 20),
		50
	)
	lab.set_caption("Control de calidad")

	var mold = add_station(
		"civil_cube",
		cpos(24, 16),
		"Colocar y curar concreto",
		_on_place,
		Vector2(28, 24),
		52
	)
	mold.set_caption("Molde / curado")

	# Decoración de la zona de colado.
	add_decor("civil_rebar", cpos(11, 5), Vector2(34, 22))
	add_decor("civil_formwork", cpos(22, 15), Vector2(30, 20))
	add_decor("civil_concrete_mixer", cpos(4, 5), Vector2(32, 28))
	add_decor("civil_bricks", cpos(27, 4), Vector2(25, 18))
	add_decor("civil_cones", cpos(15, 17))


func _on_ingredient(id: String) -> void:
	if player.carrying != "":
		toast(
			"Lleva un material a la vez a la zona de dosificación.",
			UiKit.C_INFO
		)
		return

	var node = _items[id]

	if id in ingredients:
		toast("Ese ingrediente ya fue identificado.", UiKit.C_INFO)
		return

	pickup_item(node, id, str(DATA[id].tex))
	ingredients.append(id)

	toast(
		"Identificaste " + str(DATA[id].name) + ". Llévalo a la báscula.",
		UiKit.C_GOOD
	)

	if ingredients.size() == 4:
		step_done(0)


func _on_measure() -> void:
	# Entregar físicamente los materiales en la báscula.
	if player.carrying != "":
		var carried_id: String = str(player.carrying)

		if not DATA.has(carried_id):
			toast("Este no es un material de la mezcla.", UiKit.C_BAD)
			return

		if carried_id in delivered_ingredients:
			consume_carried()
			toast(
				"Ese material ya estaba registrado en la báscula.",
				UiKit.C_INFO
			)
			return

		consume_carried()
		delivered_ingredients.append(carried_id)

		toast(
			"Material entregado: " + str(DATA[carried_id].name) + " (" + str(delivered_ingredients.size()) + "/4).",
			UiKit.C_GOOD
		)

		if delivered_ingredients.size() == 4 and not is_done(0):
			step_done(0)
			toast(
				"¡Los cuatro materiales están en la zona de dosificación!",
				UiKit.C_GOOD
			)

		return

	if delivered_ingredients.size() < 4:
		var faltantes: Array = []

		for id in ["cement", "sand", "gravel", "water"]:
			if id not in delivered_ingredients:
				faltantes.append(str(DATA[id].name))

		toast(
			"Aún faltan por entregar: " + ", ".join(faltantes) + ". Ve al almacén, recoge uno y tráelo aquí.",
			UiKit.C_INFO
		)
		return

	if not is_done(0):
		step_done(0)

	if measured:
		toast("La dosificación ya fue completada.", UiKit.C_INFO)
		return

	var ok: bool = await run_quiz(
		"DOSIFICACIÓN",
		"¿Por qué es importante medir las cantidades de cemento, agua, arena y grava?",
		[
			"Para controlar la proporción y las propiedades de la mezcla",
			"Para que todos los materiales tengan el mismo volumen siempre",
			"Para omitir el mezclado",
			"Solo para reducir el tiempo de trabajo"
		],
		0,
		"Las proporciones influyen en trabajabilidad, resistencia y durabilidad; por eso deben medirse."
	)

	if ok:
		measured = true
		step_done(1)


func _on_mix() -> void:
	if not measured:
		toast("Primero dosifica los cuatro materiales.", UiKit.C_INFO)
		return

	if mixed:
		return

	var ok: bool = await run_mash(
		"MEZCLADORA DE CONCRETO",
		"Integra cemento, agua, arena y grava. Presiona E repetidamente hasta conseguir una mezcla uniforme."
	)

	if ok:
		mixed = true
		step_done(2)


func _on_test() -> void:
	if not mixed:
		toast("Primero prepara una mezcla uniforme.", UiKit.C_INFO)
		return

	if tested:
		return

	var ok: bool = await run_quiz(
		"CONTROL DE CALIDAD",
		"¿Qué permite evaluar una prueba de revenimiento (slump) en el concreto fresco?",
		[
			"La consistencia y trabajabilidad",
			"La resistencia final a 28 días directamente",
			"El peso del acero de refuerzo",
			"La profundidad de la cimentación"
		],
		0,
		"El revenimiento es una prueba de consistencia del concreto fresco; no sustituye ensayos de resistencia."
	)

	if ok:
		tested = true
		step_done(3)


func _on_place() -> void:
	if not tested:
		toast("Realiza primero la prueba básica de calidad.", UiKit.C_INFO)
		return

	if placed:
		return

	var ok: bool = await run_timing(
		"COLOCACIÓN Y CURADO",
		"Llena el molde de manera uniforme y completa la secuencia de colocación y curado en el momento indicado.",
		3
	)

	if ok:
		placed = true
		step_done(4)

		await say([
			"Ing. Castillo|¡Mezcla preparada y controlada! Identificaste y dosificaste los ingredientes, mezclaste, evaluaste la consistencia y colocaste y curaste el concreto.",
			"Ing. Castillo|Has completado las tres misiones introductorias de Ingeniería Civil. ¡Tu trabajo convierte planos y mediciones en obras reales!"
		])

		complete_mission()
