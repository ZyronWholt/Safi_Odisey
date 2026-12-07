extends Node
## Estado global: progreso guardado, estrellas, teclas y cambio de escena con fundido.

const SAVE_PATH: String = "user://progreso_mecatronica.cfg"
const MENU_SCENE: String = "res://Misiones/Ingenieria_Mecatronica/scenes/main_menu.tscn"
const SELECT_SCENE: String = "res://Misiones/Ingenieria_Mecatronica/scenes/level_select.tscn"
const ENDING_SCENE: String = "res://Misiones/Ingenieria_Mecatronica/scenes/ending.tscn"

const LEVELS: Array = [
	{
		"semester": "Semestre 1", "subject": "Química", "code": "AEC-1058",
		"place": "Laboratorio de reactivos", "goal": "Prepara una solución de forma segura",
		"scene": "res://Misiones/Ingenieria_Mecatronica/scenes/levels/level1.tscn", "icon": "bottle_cyan", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 2", "subject": "Programación Básica", "code": "MTD-1024",
		"place": "Sala de servidores", "goal": "Ordena el código y esquiva los bugs",
		"scene": "res://Misiones/Ingenieria_Mecatronica/scenes/levels/level2.tscn", "icon": "code_block", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 3", "subject": "Procesos de Fabricación", "code": "MTC-1022",
		"place": "Taller de manufactura", "goal": "Fabrica un eje en el torno",
		"scene": "res://Misiones/Ingenieria_Mecatronica/scenes/levels/level3.tscn", "icon": "lathe", "icon_scale": 2.0,
	},
]
var unlocked: int = 1
var stars: Dictionary = {}
var best_scores: Dictionary = {}
var current_level: int = 1

var _fade: ColorRect = null
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_build_fade()
	load_progress()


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
func complete_level(index: int, star_count: int, score: int) -> void:
	unlocked = maxi(unlocked, mini(index + 1, LEVELS.size()))
	stars[index] = maxi(int(stars.get(index, 0)), star_count)
	best_scores[index] = maxi(int(best_scores.get(index, 0)), score)
	save_progress()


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


func reset_progress() -> void:
	unlocked = 1
	stars = {}
	best_scores = {}
	save_progress()


func save_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progreso", "unlocked", unlocked)
	cfg.set_value("progreso", "stars", stars)
	cfg.set_value("progreso", "scores", best_scores)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progreso", "unlocked", 1)), 1, LEVELS.size())
	var s: Variant = cfg.get_value("progreso", "stars", {})
	if s is Dictionary:
		stars = s
	var b: Variant = cfg.get_value("progreso", "scores", {})
	if b is Dictionary:
		best_scores = b
