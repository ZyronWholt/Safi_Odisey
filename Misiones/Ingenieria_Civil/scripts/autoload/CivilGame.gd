
extends Node
const MisionProgress = preload("res://Scripts/mision_progress.gd")


const MENU_SCENE: String = "res://Misiones/Ingenieria_Civil/scenes/main_menu.tscn"
const SELECT_SCENE: String = "res://Misiones/Ingenieria_Civil/scenes/level_select.tscn"
const ENDING_SCENE: String = "res://Misiones/Ingenieria_Civil/scenes/ending.tscn"
const MISSION_CODE := "ingenieria_civil"

const SCREEN_SIZE: Vector2 = Vector2(960, 540)

const LEVELS: Array = [
	{
		"semester": "Primer semestre",
		"subject": "Dibujo en Ingeniería Civil",
		"code": "CIV-101",
		"place": "Obra de vivienda en construcción",
		"goal": "Elabora el plano básico de una habitación",
		"scene": "res://Misiones/Ingenieria_Civil/scenes/levels/level1.tscn",
		"icon": "civil_blueprint",
		"icon_scale": 2.0
	},
	{
		"semester": "Segundo semestre",
		"subject": "Topografía",
		"code": "CIV-202",
		"place": "Frente de movimiento de tierras",
		"goal": "Mide y registra un terreno pequeño",
		"scene": "res://Misiones/Ingenieria_Civil/scenes/levels/level2.tscn",
		"icon": "civil_level",
		"icon_scale": 2.0
	},
	{
		"semester": "Tercer semestre",
		"subject": "Tecnología del Concreto",
		"code": "CIV-303",
		"place": "Zona de colado y cimentación",
		"goal": "Prepara y controla una mezcla de concreto",
		"scene": "res://Misiones/Ingenieria_Civil/scenes/levels/level3.tscn",
		"icon": "civil_cube",
		"icon_scale": 2.0
	}
]


var unlocked: int = 1
var stars: Dictionary = {}
var best_scores: Dictionary = {}
var current_level: int = 1
var _progress_loaded := false

# Estado temporal del modo prueba.
var test_mode_active: bool = false

var _fade: ColorRect = null
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_build_fade()
	SupabaseManager.logged_out.connect(_on_logged_out)


func _on_logged_out() -> void:
	_progress_loaded = false
	unlocked = 1
	stars.clear()
	best_scores.clear()
	current_level = 1
	disable_test_mode()


# ------------------------------------------------------------------
# ENTRADA
# ------------------------------------------------------------------

func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("interact", [KEY_E, KEY_SPACE])
	_add_action("drop", [KEY_Q])
	_add_action("pause", [KEY_ESCAPE, KEY_P])


func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)

	for k in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = int(k) as Key
		InputMap.action_add_event(action, ev)


# ------------------------------------------------------------------
# TRANSICIONES
# ------------------------------------------------------------------

func _build_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = SCREEN_SIZE
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


func goto(path: String) -> void:
	if _busy:
		return

	_busy = true
	if not _progress_loaded:
		if not await _load_progress():
			_busy = false
			return
	get_tree().paused = false

	if not ResourceLoader.exists(path):
		push_error("Civil Quest: no existe la escena: " + path)
		_busy = false
		return

	var t1: Tween = create_tween()
	t1.tween_property(_fade, "color:a", 1.0, 0.25)
	await t1.finished

	var error: Error = get_tree().change_scene_to_file(path)

	if error != OK:
		push_error("Civil Quest: error al cargar escena: " + path)
		push_error("Código de error: " + str(error))

		var t_error: Tween = create_tween()
		t_error.tween_property(_fade, "color:a", 0.0, 0.3)
		await t_error.finished
		_busy = false
		return

	await get_tree().process_frame
	await get_tree().process_frame

	var t2: Tween = create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.3)
	await t2.finished

	_busy = false


# ------------------------------------------------------------------
# MODO PRUEBA
# ------------------------------------------------------------------

func unlock_all() -> void:
	# El desbloqueo solo dura mientras corre esta sesión.
	test_mode_active = true


func disable_test_mode() -> void:
	test_mode_active = false


# ------------------------------------------------------------------
# NAVEGACIÓN
# ------------------------------------------------------------------

func start_level(index: int) -> void:
	# Desactivar modo prueba al comenzar una misión.
	disable_test_mode()

	current_level = clampi(index, 1, LEVELS.size())

	goto(LEVELS[current_level - 1]["scene"])


func next_level() -> void:
	if current_level >= LEVELS.size():
		disable_test_mode()
		goto(ENDING_SCENE)
	else:
		start_level(current_level + 1)


func go_menu() -> void:
	# Desactivar modo prueba al regresar al menú.
	disable_test_mode()

	goto(MENU_SCENE)


func go_select() -> void:
	# No desactivar aquí, porque se utiliza
	# para actualizar la selección al activar el modo prueba.
	goto(SELECT_SCENE)


# ------------------------------------------------------------------
# PROGRESO
# ------------------------------------------------------------------

func _load_progress() -> bool:
	var response: Dictionary = await MisionProgress.cargar(MISSION_CODE, LEVELS.size())
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Ingeniería Civil: no se pudo cargar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = int(response.get("nivel_desbloqueado", 1))
	stars = response.get("estrellas", {})
	best_scores = response.get("puntuaciones", {})
	_progress_loaded = true
	return true

func complete_level(index: int, star_count: int, score: int, errors: int = -1, duration_seconds: int = -1) -> bool:
	if index < 1 or index > LEVELS.size():
		return false
	var response: Dictionary = await MisionProgress.guardar(MISSION_CODE, index, star_count, score, errors, duration_seconds)
	if not bool(response.get("ok", false)):
		_progress_loaded = false
		SupabaseManager.report_progress_error("Ingeniería Civil: no se pudo guardar el resultado: " + str(response.get("error", "Error desconocido.")))
		return false

	unlocked = maxi(
		unlocked,
		mini(index + 1, LEVELS.size())
	)

	stars[index] = clampi(
		maxi(int(stars.get(index, 0)), star_count),
		0,
		3
	)

	best_scores[index] = maxi(
		int(best_scores.get(index, 0)),
		score
	)
	return true

func total_stars() -> int:
	var n: int = 0

	for i in range(1, LEVELS.size() + 1):
		n += clampi(int(stars.get(i, 0)), 0, 3)

	return n


func total_score() -> int:
	var n: int = 0

	for i in range(1, LEVELS.size() + 1):
		n += maxi(0, int(best_scores.get(i, 0)))

	return n


func has_progress() -> bool:
	return unlocked > 1 or not stars.is_empty()


func reset_progress() -> bool:
	var response: Dictionary = await MisionProgress.reiniciar(MISSION_CODE)
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Ingeniería Civil: no se pudo reiniciar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = 1
	stars.clear()
	best_scores.clear()
	_progress_loaded = true

	disable_test_mode()
	return true
