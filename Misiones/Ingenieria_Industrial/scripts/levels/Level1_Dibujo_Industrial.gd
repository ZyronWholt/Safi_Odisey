extends "res://Misiones/Ingenieria_Industrial/scripts/core/LevelBase.gd"

var collected: Dictionary = {}
var tools: Dictionary = {}
var sample_visual: Node2D = null
var sample_turns: int = 0
var drawing_stage: int = 0
var finished_drawing: bool = false

func _define() -> void:
	level_index = 1
	theme = "taller"
	semester_text = "Misión 1"
	subject_text = "Dibujo Industrial"
	code_text = "II-DI-01"
	professor_name = "Ing. Herrera"
	mission_title = "Diseña el plano de una pieza mecánica"
	mission_text = "Examina una pieza a gran escala, prepara tus herramientas y completa sus vistas y cotas para entregar un plano técnico."
	steps = [
		"Examinar la pieza desde tres perspectivas",
		"Reunir hoja, lápiz, regla, escuadra y compás",
		"Completar las vistas del plano técnico",
		"Colocar las cotas y validar el dibujo"
	]
	step_hints = [
		"Acércate a la pieza grande y presiona E tres veces para revisar sus caras.",
		"Recoge las cuatro herramientas y llévalas a la mesa de dibujo.",
		"En la mesa, responde el reto de vistas y completa el trazado.",
		"Ajusta las líneas y medidas con el reto de precisión para entregar el plano."
	]
	par_time = 260.0
	start_cell = Vector2i(3, 16)
	blank_map()
	wall_rect(8, 3, 8, 7)
	wall_rect(20, 12, 20, 17)

func _intro_lines() -> Array:
	return [
		"Ing. Herrera|¡Bienvenido al taller de Dibujo Industrial! Hoy trabajarás como dibujante técnico.",
		"Ing. Herrera|La pieza de muestra ahora es más grande. Acércate y examina sus tres perspectivas: frente, planta y perfil. Cada vez que presiones E cambiará la vista.",
		"Ing. Herrera|Después reúne la hoja y las herramientas. En la mesa completarás un plano con vistas, líneas y cotas. ¡Safi, manos a la obra!"
	]

func _build_level() -> void:
	add_professor(cpos(4, 15), _on_professor)

	# Pieza de muestra ampliada y dibujada por caras para que destaque en el escenario.
	var sample = add_station("shaft", cpos(13, 5), "Examinar pieza grande", _on_sample, Vector2.ZERO, 76.0)
	sample.sprite.visible = false
	sample.set_caption("PIEZA MECÁNICA · EXAMÍNALA", 14, Color(1.0, 0.88, 0.35), 48.0)
	_make_sample_visual(sample)
	add_decor("inspect_bench", cpos(13, 6), Vector2(70, 24))

	var specs = [
		["manual", "Hoja blanca", "hoja"],
		["drill", "Lápiz y borrador", "lapiz"],
		["spec_sheet", "Regla y escuadra", "regla"],
		["gear_20", "Compás", "compas"]
	]
	for i in range(specs.size()):
		var id = str(specs[i][2])
		var item = add_item(str(specs[i][0]), cpos(7 + i * 4, 16), "Tomar: " + str(specs[i][1]), id, _on_tool.bind(id))
		item.set_caption(str(specs[i][1]), 11, Color.WHITE, 15.0)
		tools[id] = item

	var desk = add_station("board_white", cpos(23, 6), "Trabajar en el plano", _on_drawing, Vector2(48, 26), 62.0)
	desk.sprite.scale = Vector2(1.65, 1.65)
	desk.set_caption("MESA DE DIBUJO", 14, Color(1.0, 0.88, 0.35), 34.0)
	add_decor("locker", cpos(2, 2), Vector2(24, 24))
	add_decor("crate", cpos(27, 17), Vector2(24, 24))
	add_decor("plant", cpos(27, 3))
	add_world_label("OBSERVACIÓN", cpos(10, 2), 12, Color(0.65, 0.85, 1.0))
	add_world_label("TRAZADO Y ACOTACIÓN", cpos(21, 3), 12, Color(0.65, 0.85, 1.0))

func _make_sample_visual(sample: Node2D) -> void:
	sample_visual = Node2D.new()
	sample_visual.name = "LargeMechanicalSample"
	sample_visual.position = Vector2(0, -4)
	sample_visual.scale = Vector2(1.65, 1.65)
	sample_visual.z_index = 5
	sample.add_child(sample_visual)
	# Bloque escalonado isométrico: cara superior, frontal y lateral.
	_add_face(sample_visual, [Vector2(-25, -12), Vector2(0, -27), Vector2(27, -12), Vector2(1, 4)], Color(0.72, 0.79, 0.88))
	_add_face(sample_visual, [Vector2(-25, -12), Vector2(1, 4), Vector2(1, 28), Vector2(-25, 12)], Color(0.31, 0.42, 0.57))
	_add_face(sample_visual, [Vector2(1, 4), Vector2(27, -12), Vector2(27, 12), Vector2(1, 28)], Color(0.19, 0.29, 0.43))
	_add_face(sample_visual, [Vector2(-12, -19), Vector2(0, -26), Vector2(13, -19), Vector2(0, -12)], Color(0.91, 0.69, 0.25))
	var top_label = Label.new()
	top_label.text = "A"
	top_label.position = Vector2(-5, -24)
	top_label.add_theme_font_size_override("font_size", 10)
	top_label.add_theme_color_override("font_color", Color(0.12, 0.17, 0.25))
	sample_visual.add_child(top_label)

func _add_face(parent: Node2D, points: Array, color: Color) -> void:
	var face = Polygon2D.new()
	face.polygon = PackedVector2Array(points)
	face.color = color
	parent.add_child(face)
	var outline = Line2D.new()
	outline.points = PackedVector2Array(points + [points[0]])
	outline.width = 1.8
	outline.default_color = Color(0.07, 0.12, 0.2)
	parent.add_child(outline)

func _on_sample() -> void:
	if is_done(0):
		toast("Ya revisaste frente, planta y perfil. ¡Continúa con tus herramientas!", UiKit.C_GOOD)
		return
	sample_turns += 1
	if sample_visual != null:
		sample_visual.rotation_degrees = float((sample_turns % 4) * 90)
	var views = [
		"Vista frontal: identifica la altura y el ancho del cuerpo escalonado.",
		"Vista superior (planta): observa la base y la posición del resalte.",
		"Vista lateral: compara la profundidad y los cambios de nivel."
	]
	if sample_turns < 3:
		await say(["Ing. Herrera|" + views[sample_turns - 1], "Ing. Herrera|Presiona E otra vez para cambiar a la siguiente perspectiva."])
	else:
		step_done(0, 150)
		await say(["Ing. Herrera|¡Excelente observación! Ya identificaste frente, planta y perfil. Esta revisión evita errores cuando el plano llegue a producción."])

func _on_tool(id: String) -> void:
	if collected.has(id):
		toast("Esa herramienta ya está preparada en la mesa.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Lleva una herramienta a la vez y colócala en la mesa de dibujo.", UiKit.C_INFO)
		return
	var tex_name = {"hoja": "manual", "lapiz": "drill", "regla": "spec_sheet", "compas": "gear_20"}[id]
	pickup_item(tools[id], id, tex_name)
	toast("Herramienta recogida. Llévala a la mesa de dibujo.", UiKit.C_INFO)

func _on_drawing() -> void:
	if player.carrying != "":
		var id = player.carrying
		if not ["hoja", "lapiz", "regla", "compas"].has(id):
			return
		collected[id] = true
		consume_carried()
		toast("Material colocado (%d/4)." % collected.size(), UiKit.C_GOOD)
		if collected.size() == 4:
			step_done(1, 150)
			await say(["Ing. Herrera|¡Mesa lista! Ahora vamos a construir el plano por partes. Primero selecciona las vistas que describen toda la pieza."])
		return
	if not is_done(0):
		toast("Primero examina las tres perspectivas de la pieza grande.", UiKit.C_INFO)
		return
	if not is_done(1):
		toast("Te faltan herramientas. Recógelas y colócalas aquí.", UiKit.C_INFO)
		return
	if finished_drawing:
		toast("El plano ya está terminado. ¡Buen trabajo!", UiKit.C_GOOD)
		return

	if drawing_stage == 0:
		var views_ok = await run_quiz("ETAPA 1 · VISTAS", "¿Qué vistas representan mejor la pieza escalonada?", ["Frontal, superior y lateral", "Solo una vista frontal", "Una fotografía sin medidas", "Únicamente la vista inferior"], 0, "Las tres vistas ortogonales permiten interpretar ancho, altura y profundidad.")
		if views_ok:
			drawing_stage = 1
			step_done(2, 100)
			await say(["Ing. Herrera|¡Correcto! Ya definiste las vistas. Ahora elige cómo mantener las líneas rectas y perpendiculares."])
	elif drawing_stage == 1:
		var tools_ok = await run_quiz("ETAPA 2 · TRAZADO", "¿Qué herramientas ayudan a trazar líneas rectas y ángulos de 90°?", ["Regla y escuadra", "Compás solamente", "Borrador y hoja", "Lápiz sin apoyo"], 0, "La regla guía las rectas y la escuadra ayuda a construir perpendiculares.")
		if tools_ok:
			drawing_stage = 2
			await say(["Ing. Herrera|Ahora viene el trazado de precisión. Detén el indicador dentro de la zona para completar tres líneas del plano."])
	elif drawing_stage == 2:
		var precision_ok = await run_timing("ETAPA 3 · TRAZADO DE PRECISIÓN", "Presiona E o Espacio cuando el indicador entre en la franja verde.", 3)
		if precision_ok:
			drawing_stage = 3
			await say(["Ing. Herrera|¡Buen pulso! El contorno está listo. Falta acotar para que producción conozca las dimensiones exactas."])
		else:
			toast("Puedes volver a intentarlo para terminar las líneas.", UiKit.C_INFO)
	elif drawing_stage == 3:
		var dims_ok = await run_quiz("ETAPA 4 · ACOTACIÓN", "¿Qué información debe acompañar a las vistas para fabricar la pieza?", ["Medidas claras de cada parte", "Solo el nombre del dibujante", "Colores decorativos", "Una descripción sin números"], 0, "Las cotas comunican dimensiones y permiten fabricar o verificar la pieza.")
		if dims_ok:
			drawing_stage = 4
			finished_drawing = true
			step_done(3, 150)
			await say(["Ing. Herrera|¡Plano terminado! Representaste la pieza con vistas, trazos y medidas claras. El área de producción ya puede interpretar tu diseño."])
			complete_mission()

func _on_professor() -> void:
	if finished_level:
		return
	await say(_professor_lines())
