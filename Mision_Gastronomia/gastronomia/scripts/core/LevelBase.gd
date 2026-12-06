extends Node2D
const Player = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Player.gd")
const Hud = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Hud.gd")
const Interactable = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Interactable.gd")
const Hazard = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Hazard.gd")
const Conveyor = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Conveyor.gd")
const FloorLayer = preload("res://Mision_Gastronomia/gastronomia/scripts/core/FloorLayer.gd")
const Quiz = preload("res://Mision_Gastronomia/gastronomia/scripts/core/Quiz.gd")
const UiKit = preload("res://Mision_Gastronomia/gastronomia/scripts/core/UiKit.gd")
const SpotGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/SpotGame.gd")
const SortGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/SortGame.gd")
const ScrubGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/ScrubGame.gd")
const PickGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/PickGame.gd")
const CutGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/CutGame.gd")
const HeatGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/HeatGame.gd")
const ToastGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/ToastGame.gd")
const MotionGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MotionGame.gd")
const CatchGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/CatchGame.gd")
const PourGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/PourGame.gd")
const ProofGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/ProofGame.gd")
const SequenceGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/SequenceGame.gd")
const PlateGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/PlateGame.gd")
const OvenGame = preload("res://Mision_Gastronomia/gastronomia/scripts/core/minigames/OvenGame.gd")

const TILE: int = 32
## Escala visual de estaciones, ingredientes y objetos del mapa (antes se veían muy pequeños).
const OBJ_SCALE: float = 1.6
const SOLID_SCALE: float = 1.3
const COLS: int = 30
const ROWS: int = 20
const FIELD_Y: int = 80
const STEP_POINTS: int = 100

# ---- datos que define cada nivel
var level_index: int = 1
var theme: String = "cocina"
var semester_text: String = ""
var subject_text: String = ""
var code_text: String = ""
var professor_name: String = "Chef"
var chef_tex: String = "npc_chef1"
var mission_title: String = ""
var mission_text: String = ""
var steps: Array = []
var step_hints: Array = []
var par_time: float = 240.0
var max_lives: int = 3
var start_cell: Vector2i = Vector2i(2, 17)
var grid: Array = []

# ---- estado de ejecución
var world: Node2D = null
var player = null
var hud = null
var lives: int = 3
var score: int = 0
var mistakes: int = 0
var lives_lost: int = 0
var elapsed: float = 0.0
var running: bool = false
var ui_locked: bool = false
var finished_level: bool = false
var steps_done: Array = []
var conveyors: Array = []
var _carry_origin = null


# ============================================================== ciclo de vida
func _ready() -> void:
	_define()
	lives = max_lives
	_build_world()
	_build_hud()
	_build_level()
	refresh_hint()
	await get_tree().process_frame
	get_tree().paused = false
	set_ui_locked(true)
	await say(_intro_lines())
	set_ui_locked(false)
	get_tree().paused = false
	running = true


func _process(delta: float) -> void:
	if running and not finished_level and hud != null:
		elapsed += delta
		hud.set_time(elapsed)


func _physics_process(_delta: float) -> void:
	if finished_level or not running or player == null:
		return
	var push: Vector2 = Vector2.ZERO
	for cv in conveyors:
		if cv.contains(player.global_position):
			push += cv.dir * cv.push_speed
	player.push = push
	if ui_locked or player.invuln > 0.0:
		return
	var pc: Vector2 = player.global_position + Vector2(0, 6)
	for h in get_tree().get_nodes_in_group("hazard"):
		if h.hits(pc):
			damage_player(h.global_position)
			break


func _unhandled_input(event: InputEvent) -> void:
	if finished_level or not running or ui_locked:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hud.show_pause()
	elif event.is_action_pressed("drop"):
		drop_carried()


# ============================================== métodos que sobrescriben niveles
func _define() -> void:
	pass


func _build_level() -> void:
	pass


func _intro_lines() -> Array:
	return []


func _professor_lines() -> Array:
	var i: int = _first_pending()
	var hint: String = "¡Ya terminaste todo!"
	if i >= 0:
		hint = str(step_hints[i]) if i < step_hints.size() else str(steps[i])
	return [professor_name + "|Recuerda tu objetivo: " + hint]


# ================================================================== construcción
func _build_world() -> void:
	if grid.is_empty():
		blank_map()
	world = Node2D.new()
	world.name = "World"
	world.position = Vector2(0, FIELD_Y)
	world.y_sort_enabled = true
	add_child(world)
	var fl: Node2D = FloorLayer.new()
	fl.grid = grid
	fl.theme = theme
	fl.z_index = -20
	world.add_child(fl)
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	world.add_child(body)
	for r in range(ROWS):
		var c: int = 0
		while c < COLS:
			if grid[r][c] == "#":
				var start: int = c
				while c < COLS and grid[r][c] == "#":
					c += 1
				var shape: RectangleShape2D = RectangleShape2D.new()
				shape.size = Vector2((c - start) * TILE, TILE)
				var cs: CollisionShape2D = CollisionShape2D.new()
				cs.shape = shape
				cs.position = Vector2(start * TILE + shape.size.x / 2.0, r * TILE + TILE / 2.0)
				body.add_child(cs)
			else:
				c += 1
	player = Player.new()
	player.level = self
	player.position = cell_center(start_cell)
	world.add_child(player)


func _build_hud() -> void:
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	hud.set_steps(steps)
	hud.set_lives(lives)
	hud.set_score(0)


# ======================================================================== mapa
func blank_map() -> void:
	grid = []
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			var wall: bool = (r == 0 or r == ROWS - 1 or c == 0 or c == COLS - 1)
			row.append("#" if wall else ".")
		grid.append(row)


func wall_rect(c0: int, r0: int, c1: int, r1: int, ch: String = "#") -> void:
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			if r >= 0 and r < ROWS and c >= 0 and c < COLS:
				grid[r][c] = ch


func stripe_rect(c0: int, r0: int, c1: int, r1: int) -> void:
	wall_rect(c0, r0, c1, r1, ":")


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE / 2.0)


func cpos(c: int, r: int) -> Vector2:
	return Vector2(c * TILE + TILE / 2.0, r * TILE + TILE / 2.0)


# ================================================================ constructores
func add_station(tex_name: String, pos: Vector2, prompt: String, callback: Callable, solid: Vector2 = Vector2.ZERO, radius: float = 48.0):
	var it = Interactable.new()
	it.position = pos
	world.add_child(it)
	it.setup(tex_name, prompt, radius * 1.25)
	it.sprite.scale = Vector2.ONE * OBJ_SCALE
	if solid != Vector2.ZERO:
		it.make_solid(solid * SOLID_SCALE)
	it.interacted.connect(func(_p):
		if not callback.is_null():
			callback.call())
	return it


func add_item(tex_name: String, pos: Vector2, prompt: String, caption: String, callback: Callable):
	var it = add_station(tex_name, pos, prompt, callback, Vector2.ZERO, 40.0)
	it.bob = true
	if caption != "":
		it.set_caption(caption)
	return it


func add_decor(tex_name: String, pos: Vector2, solid: Vector2 = Vector2.ZERO, z: int = 0):
	var s: Sprite2D = Sprite2D.new()
	s.texture = GastroAssets.tex(tex_name)
	s.position = pos
	s.scale = Vector2.ONE * OBJ_SCALE
	s.z_index = z
	world.add_child(s)
	if solid != Vector2.ZERO:
		var body: StaticBody2D = StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs: CollisionShape2D = CollisionShape2D.new()
		var rs: RectangleShape2D = RectangleShape2D.new()
		rs.size = solid * SOLID_SCALE / OBJ_SCALE
		cs.shape = rs
		body.add_child(cs)
		s.add_child(body)
	return s


func add_world_label(text: String, pos: Vector2, font_size: int, color: Color = Color(1, 1, 1)) -> Label:
	var l: Label = UiKit.label(text, font_size, color)
	l.position = pos
	l.z_index = 40
	world.add_child(l)
	return l


func add_professor(pos: Vector2, callback: Callable = Callable()):
	var cb: Callable = callback
	if cb.is_null():
		cb = _talk_professor
	return add_station(chef_tex, pos, "Hablar con %s" % professor_name, cb, Vector2(18, 16), 52.0)


func _talk_professor() -> void:
	await say(_professor_lines())


func add_patrol(tex_name: String, pts: Array, spd: float, half: Vector2, flip: bool = false, spin: float = 0.0, pulse: bool = false):
	var h = Hazard.new()
	world.add_child(h)
	h.setup_patrol(tex_name, pts, spd, half * SOLID_SCALE, flip, spin, pulse)
	h._sprite.scale = Vector2.ONE * OBJ_SCALE
	return h


func add_static_hazard(tex_name: String, pos: Vector2, half: Vector2):
	return add_patrol(tex_name, [pos], 0.0, half, false, 0.0, true)


func add_arc(a: Vector2, b: Vector2, on_t: float, off_t: float, warn_t: float, ph: float):
	var h = Hazard.new()
	h.z_index = 6
	world.add_child(h)
	h.setup_arc(a, b, on_t, off_t, warn_t, ph)
	return h


func add_zone(center: Vector2, zsize: Vector2, on_t: float, off_t: float, warn_t: float, ph: float, style: String = "fire"):
	var h = Hazard.new()
	h.z_index = -5
	h.zone_style = style
	world.add_child(h)
	h.setup_zone(center, zsize, on_t, off_t, warn_t, ph)
	return h


func add_conveyor(top_left: Vector2, sz: Vector2, dir: Vector2, spd: float):
	var cv = Conveyor.new()
	cv.z_index = -10
	world.add_child(cv)
	cv.setup(top_left, sz, dir, spd)
	if spd > 0.0:
		conveyors.append(cv)
	return cv


# ================================================================ objetivos/estado
func is_done(i: int) -> bool:
	return i in steps_done


func _first_pending() -> int:
	for i in range(steps.size()):
		if not is_done(i):
			return i
	return -1


func refresh_hint() -> void:
	var i: int = _first_pending()
	if i < 0:
		hud.set_hint("¡Misión completa!")
	elif i < step_hints.size():
		hud.set_hint(str(step_hints[i]))
	else:
		hud.set_hint(str(steps[i]))


func step_done(i: int, points: int = STEP_POINTS) -> void:
	if is_done(i):
		return
	steps_done.append(i)
	hud.complete_step(i)
	add_score(points)
	GastroSfx.play("ok")
	toast("Objetivo cumplido: " + str(steps[i]), UiKit.C_GOOD)
	refresh_hint()


func add_score(n: int) -> void:
	score = maxi(0, score + n)
	hud.set_score(score)


func mistake(msg: String, penalty: int = 25) -> void:
	mistakes += 1
	add_score(-penalty)
	GastroSfx.play("wrong")
	toast(msg, UiKit.C_BAD)


func toast(text: String, color: Color = Color(0.91, 0.95, 1.0)) -> void:
	hud.toast(text, color)


func damage_player(from_pos: Vector2, reason: String = "¡Cuidado! Perdiste una vida.") -> void:
	if finished_level:
		return
	lives -= 1
	lives_lost += 1
	add_score(-50)
	GastroSfx.play("hit")
	player.hurt(from_pos)
	hud.set_lives(lives)
	if lives <= 0:
		_game_over()
	else:
		toast(reason, UiKit.C_BAD)


# ===================================================================== bloqueo UI
func set_ui_locked(value: bool) -> void:
	ui_locked = value
	if is_inside_tree():
		get_tree().call_group("hazard", "set_frozen", value)
	if not value and player != null:
		player.cooldown = 0.25


# ================================================================ objeto cargado
func pickup_item(node, item_id: String, tex_name: String) -> void:
	_carry_origin = node
	node.visible = false
	node.set_enabled(false)
	player.pickup(item_id, tex_name)
	GastroSfx.play("pickup")


func consume_carried() -> void:
	_carry_origin = null
	player.drop()


func transform_carried(item_id: String, tex_name: String) -> void:
	_carry_origin = null
	player.pickup(item_id, tex_name)


func drop_carried() -> void:
	if player.carrying == "":
		return
	if is_instance_valid(_carry_origin):
		_carry_origin.visible = true
		_carry_origin.set_enabled(true)
		_carry_origin = null
		player.drop()
		toast("Devolviste el objeto a su lugar.", UiKit.C_INFO)
	else:
		toast("Este objeto ya es parte de tu trabajo: no se puede soltar.", UiKit.C_INFO)


# ============================================================= diálogos y retos
func say(lines: Array) -> void:
	if lines.is_empty():
		return
	set_ui_locked(true)
	hud.dialogue.start(lines)
	await hud.dialogue.finished
	set_ui_locked(false)


func run_quiz(title: String, question: String, options: Array, correct: int, explanation: String) -> bool:
	set_ui_locked(true)
	var q = Quiz.new()
	q.setup(title, question, options, correct, explanation)
	hud.overlay.add_child(q)
	var r: int = await q.finished
	q.queue_free()
	set_ui_locked(false)
	if r == 0:
		mistake("Respuesta incorrecta (-25 pts). ¡Inténtalo de nuevo!")
	return r == 1


# Lanza un minijuego (scripts/core/minigames). Devuelve true si se completó.
# Cada error dentro del minijuego cuenta como error del nivel (-15 pts).
func run_game(game: Control, on_progress: Callable = Callable()) -> bool:
	set_ui_locked(true)
	if not on_progress.is_null() and game.has_signal("progress"):
		game.progress.connect(on_progress)
	hud.overlay.add_child(game)
	var r: int = await game.finished
	game.queue_free()
	set_ui_locked(false)
	if r < 0:
		toast("Saliste del minijuego. Vuelve cuando estés listo.", UiKit.C_INFO)
		return false
	if r > 0:
		mistakes += r
		add_score(-15 * r)
	add_score(maxi(0, 60 - 15 * r))
	return true


# ===================================================================== fin de nivel
func _game_over() -> void:
	finished_level = true
	running = false
	set_ui_locked(true)
	await get_tree().create_timer(0.5).timeout
	hud.show_result(false, {})


func complete_mission() -> void:
	if finished_level:
		return
	finished_level = true
	running = false
	set_ui_locked(true)
	GastroSfx.play("win")
	var time_bonus: int = maxi(0, int((par_time - elapsed) * 3.0))
	var life_bonus: int = lives * 100
	var total: int = score + time_bonus + life_bonus
	var st: int = 1
	if mistakes <= 8 and lives_lost <= 1:
		st = 2
	if mistakes <= 3 and lives_lost == 0:
		st = 3
	GastroGame.complete_level(level_index, st, total)
	await get_tree().create_timer(0.8).timeout
	hud.show_result(true, {
		"stars": st, "base": score, "time_bonus": time_bonus, "life_bonus": life_bonus,
		"total": total, "time_str": "%02d:%02d" % [floori(elapsed / 60.0), int(elapsed) % 60],
		"mistakes": mistakes, "lives": lives, "final": level_index >= GastroGame.LEVELS.size(),
	})
