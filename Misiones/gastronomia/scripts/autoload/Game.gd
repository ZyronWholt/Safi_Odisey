extends Node
const MisionProgress = preload("res://Scripts/mision_progress.gd")


const MENU_SCENE: String = "res://Misiones/gastronomia/scenes/main_menu.tscn"
const SELECT_SCENE: String = "res://Misiones/gastronomia/scenes/level_select.tscn"
const ENDING_SCENE: String = "res://Misiones/gastronomia/scenes/ending.tscn"
const MISSION_CODE := "gastronomia"

const LEVELS: Array = [
	{
		"semester": "Semestre 1", "subject": "Microbiología de alimentos", "code": "Inocuidad",
		"place": "Almacén y cámara de inspección", "goal": "Separa los alimentos contaminados",
		"scene": "res://Misiones/gastronomia/scenes/levels/level1.tscn", "icon": "f_manzana_mal", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 2", "subject": "Bases culinarias", "code": "Técnicas básicas",
		"place": "Cocina profesional", "goal": "Cortes, cocción y un platillo sencillo",
		"scene": "res://Misiones/gastronomia/scenes/levels/level2.tscn", "icon": "u_cuchillo_chef", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 3", "subject": "Cocina mexicana", "code": "Cocina tradicional",
		"place": "Fogón de la cocina mexicana", "goal": "Identifica y elabora un mole",
		"scene": "res://Misiones/gastronomia/scenes/levels/level3.tscn", "icon": "pot_mole", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 4", "subject": "Panadería", "code": "Panificación",
		"place": "Panadería con horno de ladrillo", "goal": "Hornea una canasta de panes",
		"scene": "res://Misiones/gastronomia/scenes/levels/level4.tscn", "icon": "b_concha", "icon_scale": 3.0,
	},
	{
		"semester": "Semestre 5", "subject": "Coctelería", "code": "Bebidas",
		"place": "Barra de coctelería", "goal": "Crea y decora una bebida",
		"scene": "res://Misiones/gastronomia/scenes/levels/level5.tscn", "icon": "u_shaker", "icon_scale": 3.0,
	},
]

var unlocked: int = 1
var stars: Dictionary = {}
var best_scores: Dictionary = {}
var current_level: int = 1
var _progress_loaded: bool = false
var chef_name: String = ""

var _fade: ColorRect = null
var _busy: bool = false

# ------------------------------------------------- modo misión (integración)
# Cuando el minijuego se abre desde el juego principal (por ejemplo al entrar
# a un salón), mission_mode = true y al terminar se regresa a return_scene.
signal mision_terminada(nivel: int, completada: bool, estrellas: int)

var mission_mode: bool = false
var return_scene: String = ""
var return_position: Variant = null   # Vector2 donde reaparece el jugador
var mission_level: int = 0
var last_result: Dictionary = {}      # {"nivel", "completada", "estrellas", "puntos"}

# El minijuego está diseñado a 1280x720. Si el juego principal usa otra
# resolución (por ejemplo 960x540), se cambia solo mientras dura la misión.
const GAME_SIZE: Vector2i = Vector2i(1280, 720)
var _host_view: Dictionary = {}


func _use_game_view() -> void:
	var w: Window = get_tree().root
	if _host_view.is_empty():
		_host_view = {"size": w.content_scale_size, "mode": w.content_scale_mode, "aspect": w.content_scale_aspect}
	w.content_scale_size = GAME_SIZE
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _restore_host_view() -> void:
	if _host_view.is_empty():
		return
	var w: Window = get_tree().root
	w.content_scale_size = _host_view["size"]
	w.content_scale_mode = _host_view["mode"]
	w.content_scale_aspect = _host_view["aspect"]
	_host_view = {}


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
	mission_mode = false
	last_result.clear()
	chef_name = ""


# ------------------------------------------------------------------ entrada
func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("interact", [KEY_E, KEY_SPACE])
	_add_action("drop", [KEY_Q])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	_add_action("stir", [KEY_R])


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
	_fade.color = Color(0.1, 0.05, 0.03, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	if mission_mode:
		_use_game_view()
	else:
		_restore_host_view()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	var t2: Tween = create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.3)
	await t2.finished
	_busy = false


func start_level(index: int) -> void:
	current_level = clampi(index, 1, LEVELS.size())
	goto(LEVELS[current_level - 1]["scene"])


func next_level() -> void:
	if mission_mode:
		finish_mission()
		return
	if current_level >= LEVELS.size():
		goto(ENDING_SCENE)
	else:
		# después de cada nivel se regresa al mapa de la cocina para ver el avance
		go_select()


func go_menu() -> void:
	if mission_mode:
		finish_mission()
		return
	goto(MENU_SCENE)


func go_select() -> void:
	if mission_mode:
		finish_mission()
		return
	goto(SELECT_SCENE)


# Llamar desde el juego principal para abrir la misión.
#   nivel: 1..5 abre ese semestre directo; 0 abre el mapa de la cocina-escuela.
#   escena_regreso: escena del juego principal a la que se vuelve al terminar.
#   posicion_regreso: donde reaparece el jugador (null = posición por defecto).
func start_mission(nivel: int, escena_regreso: String, posicion_regreso: Variant = null, nombre_jugador: String = "") -> void:
	mission_mode = true
	mission_level = nivel
	return_scene = escena_regreso
	return_position = posicion_regreso
	last_result = {}
	if nombre_jugador.strip_edges() != "":
		chef_name = nombre_jugador
	if nivel <= 0:
		goto(SELECT_SCENE)
	else:
		start_level(nivel)


# Termina la misión y regresa al juego principal.
func finish_mission() -> void:
	if not mission_mode:
		return
	if last_result.is_empty():
		last_result = {"nivel": mission_level, "completada": false, "estrellas": 0, "puntos": 0}
	mission_mode = false
	var r: Dictionary = last_result.duplicate()
	await goto(return_scene)
	mision_terminada.emit(int(r["nivel"]), bool(r["completada"]), int(r["estrellas"]))


# El juego principal la llama en su _ready() para recolocar al jugador.
func take_return_position() -> Variant:
	var p: Variant = return_position
	return_position = null
	return p


# El juego principal la llama para saber si ya completó un semestre.
func is_level_completed(nivel: int) -> bool:
	return int(stars.get(nivel, 0)) > 0


# Devuelve y borra el resultado de la última misión ({} si no hay).
func take_last_result() -> Dictionary:
	var r: Dictionary = last_result
	last_result = {}
	return r


func display_name() -> String:
	return chef_name if chef_name.strip_edges() != "" else "Chef"


# ------------------------------------------------------------------ progreso
func _load_progress() -> bool:
	var response: Dictionary = await MisionProgress.cargar(MISSION_CODE, LEVELS.size())
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Gastronomía: no se pudo cargar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = int(response.get("nivel_desbloqueado", 1))
	stars = response.get("estrellas", {})
	best_scores = response.get("puntuaciones", {})
	_progress_loaded = true
	return true

func complete_level(index: int, star_count: int, score: int, errors: int = -1, duration_seconds: int = -1) -> bool:
	if index < 1 or index > LEVELS.size():
		return false
	var response: Dictionary = await MisionProgress.guardar(
		MISSION_CODE,
		index,
		star_count,
		score,
		errors,
		duration_seconds
	)
	if not bool(response.get("ok", false)):
		_progress_loaded = false
		SupabaseManager.report_progress_error("Gastronomía: no se pudo guardar el resultado: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = maxi(unlocked, mini(index + 1, LEVELS.size()))
	stars[index] = maxi(int(stars.get(index, 0)), star_count)
	best_scores[index] = maxi(int(best_scores.get(index, 0)), score)
	last_result = {"nivel": index, "completada": true, "estrellas": star_count, "puntos": score}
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
		SupabaseManager.report_progress_error("Gastronomía: no se pudo reiniciar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	unlocked = 1
	stars = {}
	best_scores = {}
	_progress_loaded = true
	return true
