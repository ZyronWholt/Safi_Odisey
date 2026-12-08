extends Node
const MisionProgress = preload("res://Scripts/mision_progress.gd")


const UiKit = preload("res://Misiones/Sistemas/scripts/core/UiKit.gd")
const MENU_SCENE: String = "res://Misiones/Sistemas/scenes/main_menu.tscn"
const SELECT_SCENE: String = "res://Misiones/Sistemas/scenes/level_select.tscn"
const ENDING_SCENE: String = "res://Misiones/Sistemas/scenes/ending.tscn"
const MISSION_CODE := "sistemas"

const LEVELS: Array = [
	{
		"semester": "Semestre 1", "subject": "Fundamentos de Programación", "code": "ISC-101",
		"place": "Laboratorio de cómputo", "goal": "Crea y ejecuta tu primer Hola mundo",
		"scene": "res://Misiones/Sistemas/scenes/levels/level1.tscn", "icon": "code_block", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 2", "subject": "Programación Orientada a Objetos", "code": "ISC-202",
		"place": "Cámara de objetos", "goal": "Identifica clases, objetos, atributos y métodos",
		"scene": "res://Misiones/Sistemas/scenes/levels/level2.tscn", "icon": "monitor_big", "icon_scale": 1.3,
	},
	{
		"semester": "Semestre 3", "subject": "Estructura de Datos", "code": "ISC-301",
		"place": "Laberinto de memoria", "goal": "Encuentra datos dentro de un arreglo",
		"scene": "res://Misiones/Sistemas/scenes/levels/level3.tscn", "icon": "terminal", "icon_scale": 2.0,
	},
]

var unlocked: int = 1
var stars: Dictionary = {}
var best_scores: Dictionary = {}
var current_level: int = 1
var _progress_loaded := false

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


# ------------------------------------------------------------------ entrada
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


# ------------------------------------------------------------------- escenas
func _build_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	layer.scale = Vector2.ONE * UiKit.design_scale(get_viewport().get_visible_rect().size)
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = Vector2(1280, 720)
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
	var t1: Tween = create_tween()
	t1.tween_property(_fade, "color:a", 1.0, 0.25)
	await t1.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2: Tween = create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.3)
	await t2.finished
	_busy = false


func start_level(index: int) -> void:
	current_level = clampi(index, 1, LEVELS.size())
	goto(LEVELS[current_level - 1]["scene"])


func next_level() -> void:
	if current_level >= LEVELS.size():
		goto(ENDING_SCENE)
	else:
		start_level(current_level + 1)


func go_menu() -> void:
	goto(MENU_SCENE)


func go_select() -> void:
	goto(SELECT_SCENE)


# ------------------------------------------------------------------ progreso
func _load_progress() -> bool:
	var response: Dictionary = await MisionProgress.cargar(MISSION_CODE, LEVELS.size())
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Sistemas: no se pudo cargar el progreso: " + str(response.get("error", "Error desconocido.")))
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
		SupabaseManager.report_progress_error("Sistemas: no se pudo guardar el resultado: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = maxi(unlocked, mini(index + 1, LEVELS.size()))
	stars[index] = maxi(int(stars.get(index, 0)), star_count)
	best_scores[index] = maxi(int(best_scores.get(index, 0)), score)
	return true


func total_stars() -> int:
	var n: int = 0
	for k in stars:
		n += int(stars[k])
	return n


func total_score() -> int:
	var n: int = 0
	for k in best_scores:
		n += int(best_scores[k])
	return n


func has_progress() -> bool:
	return unlocked > 1 or not stars.is_empty()


func unlock_all() -> void:
	unlocked = LEVELS.size()


func reset_progress() -> bool:
	var response: Dictionary = await MisionProgress.reiniciar(MISSION_CODE)
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Sistemas: no se pudo reiniciar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = 1
	stars = {}
	best_scores = {}
	_progress_loaded = true
	return true
