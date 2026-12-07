extends "res://Misiones/Biologia/scripts/core/LevelBase.gd"
## SEMESTRE 3 - Biología Celular (LBG-1006): armar una célula vegetal funcional.

const ORGS: Array = [
	{"id": "centriole", "tex": "org_centriole", "name": "Centriolo"},
	{"id": "mito", "tex": "org_mito", "name": "Mitocondria"},
	{"id": "chloro", "tex": "org_chloro", "name": "Cloroplasto"},
	{"id": "nucleus", "tex": "org_nucleus", "name": "Núcleo"},
	{"id": "flag", "tex": "org_flag", "name": "Flagelo"},
	{"id": "ribo", "tex": "org_ribo", "name": "Ribosoma"},
]
const SLOT_ORG: Array = ["nucleus", "mito", "ribo", "chloro"]
const SLOT_FUNC: Array = ["Guarda el ADN", "Produce energía (ATP)", "Fabrica proteínas", "Hace fotosíntesis"]
const SLOT_TEX: Array = ["org_nucleus", "org_mito", "org_ribo", "org_chloro"]
const SLOT_COL: Array = [5, 11, 18, 24]
const SLOT_ROW: int = 15

var scheme_done: bool = false
var collected: Array = []
var placed: Array = [false, false, false, false]
var active_cell: bool = false
var _items: Dictionary = {}
var _slots: Array = []
var _glows: Array = []
var _dots: Array = []
var _t: float = 0.0


func _define() -> void:
	level_index = 3
	theme = "celula"
	semester_text = "Semestre 3"
	subject_text = "Biología Celular"
	code_text = "LBG-1006"
	professor_name = "Dra. Ibarra"
	mission_title = "Armar una célula vegetal funcional"
	mission_text = "Estás dentro de una célula. Reúne los organelos de una célula vegetal y colócalos donde cumplan su función. ¡Cuidado con los virus y el peróxido!"
	steps = [
		"Estudiar el esquema celular y responder",
		"Reunir los 4 organelos correctos de una célula vegetal",
		"Colocar cada organelo en la casilla de su función",
		"Activar la célula",
	]
	step_hints = [
		"Lee el esquema celular (pizarra de arriba a la izquierda) y responde.",
		"Toma de la parte alta los 4 organelos que tiene una célula vegetal. Cuidado con los distractores.",
		"Coloca cada organelo en la casilla amarilla que describe su función (abajo).",
		"Con todo en su lugar, interactúa con la casilla del ADN para activar la célula.",
	]
	par_time = 300.0
	start_cell = Vector2i(2, 17)
	blank_map()
	wall_rect(11, 8, 18, 11)


func _intro_lines() -> Array:
	return [
		"Dra. Ibarra|¡Bienvenido a Biología Celular! La célula es la unidad básica de todos los seres vivos y hoy estás dentro de una.",
		"Dra. Ibarra|Cada organelo tiene una función específica. Tu misión: armar una célula vegetal reuniendo sus organelos y colocándolos en el lugar de su función.",
		"Dra. Ibarra|Cuidado: virus intrusos recorren el citoplasma y zonas de peróxido de hidrógeno se encienden por turnos. Espera a que se apaguen.",
	]


func _build_level() -> void:
	add_professor(cpos(8, 17), _on_professor_talk)
	var bd = add_station("board_cell", Vector2(3 * TILE + 16, 52), "Estudiar el esquema celular", _on_board, Vector2(60, 24), 56.0)
	bd.set_caption("Esquema celular", 12, Color(1, 1, 1), 22.0)
	# organelos en la parte alta
	for i in range(ORGS.size()):
		var d: Dictionary = ORGS[i]
		var id: String = d["id"]
		var it = add_item(str(d["tex"]), cpos(7 + i * 4, 1), "Tomar: " + str(d["name"]), str(d["name"]), _on_item.bind(id))
		_items[id] = it
	# casillas de función
	for i in range(4):
		var s = add_station("slot", cpos(SLOT_COL[i], SLOT_ROW), "Colocar organelo: " + str(SLOT_FUNC[i]), _on_slot.bind(i), Vector2.ZERO, 36.0)
		s.set_caption(str(SLOT_FUNC[i]), 11, Color(1, 1, 0.7), 14.0)
		_slots.append(s)
	# peligros
	add_patrol("virus", [cpos(2, 5), cpos(27, 5)], 75.0, Vector2(12, 12), false, 3.0)
	add_patrol("virus", [cpos(2, 13), cpos(27, 13)], 65.0, Vector2(12, 12), false, -3.0)
	add_patrol("virus", [cpos(4, 2), cpos(4, 13)], 60.0, Vector2(12, 12), false, 3.0)
	add_patrol("virus", [cpos(25, 13), cpos(25, 2)], 60.0, Vector2(12, 12), false, -3.0)
	add_zone(cpos(6, 9), Vector2(160, 64), 1.3, 2.4, 0.8, 0.0)
	add_zone(cpos(23, 9), Vector2(160, 64), 1.3, 2.4, 0.8, 1.7)


func _process(delta: float) -> void:
	super._process(delta)
	if active_cell:
		_t += delta
		var a: float = float(SLOT_COL[0] * TILE + 16)
		var b: float = float(SLOT_COL[3] * TILE + 16)
		var length: float = b - a
		for k in range(_dots.size()):
			var f: float = fposmod(_t * 90.0 + float(k) * (length / float(_dots.size())), length)
			_dots[k].position = Vector2(a + f, float(SLOT_ROW * TILE + 40))
		for g in _glows:
			g.modulate.a = 0.7 + 0.3 * sin(_t * 5.0)


# ------------------------------------------------------------------ eventos
func _on_board() -> void:
	if scheme_done:
		toast("Núcleo: ADN · Mitocondria: ATP · Ribosoma: proteínas · Cloroplasto: fotosíntesis.", UiKit.C_INFO)
		return
	await say([
		"Esquema celular|Una célula vegetal tiene núcleo (guarda el ADN), mitocondrias (producen energía), ribosomas (fabrican proteínas) y cloroplastos (hacen la fotosíntesis).",
		"Esquema celular|El centriolo es típico de células animales y el flagelo sirve para nadar: no forman parte de una célula vegetal común.",
	])
	var ok: bool = await run_quiz(
		"ESQUEMA CELULAR",
		"¿Qué organelo contiene el material genético (ADN) de una célula eucarionte y controla sus actividades?",
		["El núcleo", "La mitocondria", "El ribosoma", "El cloroplasto"], 0,
		"El núcleo almacena el ADN y dirige la actividad celular. Las mitocondrias producen ATP, los ribosomas sintetizan proteínas y los cloroplastos realizan la fotosíntesis.")
	if ok:
		scheme_done = true
		step_done(0)


func _on_item(id: String) -> void:
	var node = _items[id]
	if not scheme_done:
		toast("Primero estudia el esquema celular para saber qué organelos necesitas.", UiKit.C_INFO)
		return
	if player.carrying != "":
		toast("Ya llevas un organelo. Colócalo en su casilla o suéltalo con Q.", UiKit.C_INFO)
		return
	if id == "centriole":
		mistake("El centriolo es típico de células animales: una célula vegetal común no lo necesita.")
		return
	if id == "flag":
		mistake("El flagelo sirve para nadar; una célula vegetal de tejido no lo necesita.")
		return
	if placed[SLOT_ORG.find(id)]:
		return
	pickup_item(node, id, _tex_of(id))
	if not (id in collected):
		collected.append(id)
		if collected.size() == 4:
			step_done(1)
	toast("Tomaste: " + _name_of(id) + ". Colócalo en la casilla de su función.", UiKit.C_GOOD)


func _tex_of(id: String) -> String:
	for d in ORGS:
		if d["id"] == id:
			return str(d["tex"])
	return "slot"


func _name_of(id: String) -> String:
	for d in ORGS:
		if d["id"] == id:
			return str(d["name"])
	return id


func _on_slot(i: int) -> void:
	if placed[i]:
		if i == 0 and not placed.has(false) and not active_cell:
			_activate()
		else:
			toast("Esa casilla ya tiene su organelo.", UiKit.C_INFO)
		return
	var c: String = player.carrying
	if c == "":
		toast("Trae aquí el organelo que: " + str(SLOT_FUNC[i]).to_lower() + ".", UiKit.C_INFO)
		return
	if c != SLOT_ORG[i]:
		mistake("%s no cumple esa función. Esta casilla es para el organelo que %s." % [_name_of(c), str(SLOT_FUNC[i]).to_lower()])
		return
	placed[i] = true
	consume_carried()
	_slots[i].sprite.texture = BiologiaAssets.tex(str(SLOT_TEX[i]))
	_slots[i].prompt = "Activar la célula" if i == 0 else "Organelo colocado"
	_slots[i].set_caption(_name_of(c) + " OK", 11, UiKit.C_GOOD, 14.0)
	BiologiaSfx.play("ok")
	add_score(15)
	if not placed.has(false):
		step_done(2)
		_slots[0].prompt = "Activar la célula"
		toast("¡Célula completa! Interactúa con el núcleo para activarla.", UiKit.C_GOOD)


func _activate() -> void:
	active_cell = true
	for i in range(4):
		var g: Sprite2D = Sprite2D.new()
		g.texture = BiologiaAssets.tex("glow_green")
		g.position = cpos(SLOT_COL[i], SLOT_ROW)
		g.z_index = 5
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		world.add_child(g)
		_glows.append(g)
	for k in range(8):
		var d: Sprite2D = Sprite2D.new()
		d.texture = BiologiaAssets.tex("dot")
		d.z_index = 5
		d.position = cpos(SLOT_COL[0], SLOT_ROW)
		world.add_child(d)
		_dots.append(d)
	BiologiaSfx.play("win")
	step_done(3)
	set_ui_locked(true)
	await get_tree().create_timer(2.4).timeout
	set_ui_locked(false)
	await say([
		"Dra. Ibarra|¡La célula cobró vida! El núcleo manda las instrucciones, los ribosomas fabrican proteínas, la mitocondria da energía y el cloroplasto transforma la luz en azúcar.",
		"Dra. Ibarra|Completaste los primeros tres semestres: del suelo a los microorganismos y de ahí a la célula. ¡Eso es Biología!",
	])
	complete_mission()


func _on_professor_talk() -> void:
	await say(_professor_lines())
