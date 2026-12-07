extends Node2D
## Base de todos los niveles.
## Construye mundo, jugador, HUD y ofrece utilidades:
## estaciones, objetos, peligros, diálogos, quizzes y minijuegos.

const Player = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Player.gd")
const Hud = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Hud.gd")
const Interactable = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Interactable.gd")
const Hazard = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Hazard.gd")
const Conveyor = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Conveyor.gd")
const FloorLayer = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/FloorLayer.gd")
const Quiz = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Quiz.gd")
const Timing = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Timing.gd")
const Mash = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Mash.gd")
const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")

# ============================================================
# CONFIGURACIÓN DE PANTALLA
# ============================================================

const SCREEN_WIDTH: int = 960
const SCREEN_HEIGHT: int = 540

const TILE: int = 32
const COLS: int = 30
const ROWS: int = 20

# Espacio reservado para el HUD
const FIELD_Y: int = 80

# Altura disponible para el escenario
const FIELD_HEIGHT: int = SCREEN_HEIGHT - FIELD_Y

# Escala vertical para ajustar el mapa
const WORLD_SCALE_Y: float = 0.71875

const STEP_POINTS: int = 100


# ============================================================
# CONFIGURAR VENTANA Y RESOLUCIÓN LÓGICA
# ============================================================

func _configure_screen() -> void:
	var window: Window = get_window()

	if window == null:
		return

	# Resolución lógica usada por el juego y la interfaz.
	window.content_scale_size = Vector2i(SCREEN_WIDTH, SCREEN_HEIGHT)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	# Tamaño físico de la ventana.
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(SCREEN_WIDTH, SCREEN_HEIGHT)

	# Centrar la ventana.
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	window.position = (screen_size - window.size) / 2


# ============================================================
# DATOS QUE DEFINE CADA NIVEL
# ============================================================

var level_index: int = 1
var theme: String = "lab"

var semester_text: String = ""
var subject_text: String = ""
var code_text: String = ""

var professor_name: String = "Profesor"

var mission_title: String = ""
var mission_text: String = ""

var steps: Array = []
var step_hints: Array = []

var par_time: float = 240.0
var max_lives: int = 3

var start_cell: Vector2i = Vector2i(2, 17)

var grid: Array = []


# ============================================================
# ESTADO DE EJECUCIÓN
# ============================================================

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


# ============================================================
# CICLO DE VIDA
# ============================================================

func _ready() -> void:
	_configure_screen()
	_define()

	lives = max_lives

	_build_world()
	_build_hud()
	_build_level()

	refresh_hint()

	await get_tree().process_frame

	set_ui_locked(true)

	await say(_intro_lines())

	set_ui_locked(false)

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


# ============================================================
# MÉTODOS QUE SOBRESCRIBEN LOS NIVELES
# ============================================================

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


# ============================================================
# CONSTRUCCIÓN DEL MUNDO
# ============================================================

func _build_world() -> void:

	if grid.is_empty():
		blank_map()

	world = Node2D.new()
	world.name = "World"

	# Posicionar el escenario debajo del HUD
	world.position = Vector2(0, FIELD_Y)

	# Ajustar el escenario al área de juego (720 x 460 dentro de 960 x 540).
	# El HUD ocupa los 240 px derechos para mostrar misión e instrucciones.
	world.scale = Vector2(0.75, WORLD_SCALE_Y)

	world.y_sort_enabled = true

	add_child(world)

	# Construir suelo
	var fl: Node2D = FloorLayer.new()

	fl.grid = grid
	fl.theme = theme
	fl.z_index = -20

	world.add_child(fl)

	# Construir colisiones del mapa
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

				shape.size = Vector2(
					(c - start) * TILE,
					TILE
				)

				var cs: CollisionShape2D = CollisionShape2D.new()

				cs.shape = shape

				cs.position = Vector2(
					start * TILE + shape.size.x / 2.0,
					r * TILE + TILE / 2.0
				)

				body.add_child(cs)

			else:
				c += 1

	# Crear jugador
	player = Player.new()

	player.level = self
	player.position = cell_center(start_cell)

	world.add_child(player)


# ============================================================
# CONSTRUCCIÓN DEL HUD
# ============================================================

func _build_hud() -> void:

	hud = Hud.new()

	add_child(hud)

	hud.build(self)

	hud.set_steps(steps)
	hud.set_lives(lives)
	hud.set_score(0)


# ============================================================
# MAPA
# ============================================================

func blank_map() -> void:

	grid = []

	for r in range(ROWS):

		var row: Array = []

		for c in range(COLS):

			var wall: bool = (
				r == 0
				or r == ROWS - 1
				or c == 0
				or c == COLS - 1
			)

			row.append("#" if wall else ".")

		grid.append(row)


func wall_rect(
	c0: int,
	r0: int,
	c1: int,
	r1: int,
	ch: String = "#"
) -> void:

	for r in range(r0, r1 + 1):

		for c in range(c0, c1 + 1):

			if r >= 0 and r < ROWS and c >= 0 and c < COLS:
				grid[r][c] = ch


func stripe_rect(
	c0: int,
	r0: int,
	c1: int,
	r1: int
) -> void:

	wall_rect(c0, r0, c1, r1, ":")


func cell_center(c: Vector2i) -> Vector2:

	return Vector2(
		c.x * TILE + TILE / 2.0,
		c.y * TILE + TILE / 2.0
	)


func cpos(c: int, r: int) -> Vector2:

	return Vector2(
		c * TILE + TILE / 2.0,
		r * TILE + TILE / 2.0
	)


# ============================================================
# CONSTRUCTORES
# ============================================================

func add_station(
	tex_name: String,
	pos: Vector2,
	prompt: String,
	callback: Callable,
	solid: Vector2 = Vector2.ZERO,
	radius: float = 48.0
):

	var it = Interactable.new()

	it.position = pos

	world.add_child(it)

	it.setup(tex_name, prompt, radius)

	if solid != Vector2.ZERO:
		it.make_solid(solid)

	it.interacted.connect(func(_p):

		if not callback.is_null():
			callback.call()
	)

	return it


func add_item(
	tex_name: String,
	pos: Vector2,
	prompt: String,
	caption: String,
	callback: Callable
):

	var it = add_station(
		tex_name,
		pos,
		prompt,
		callback,
		Vector2.ZERO,
		40.0
	)

	it.bob = true

	if caption != "":
		it.set_caption(caption)

	return it


func add_decor(
	tex_name: String,
	pos: Vector2,
	solid: Vector2 = Vector2.ZERO,
	z: int = 0
):

	var s: Sprite2D = Sprite2D.new()

	s.texture = MecatronicaAssets.tex(tex_name)
	s.position = pos
	s.z_index = z

	world.add_child(s)

	if solid != Vector2.ZERO:

		var body: StaticBody2D = StaticBody2D.new()

		body.collision_layer = 1
		body.collision_mask = 0

		var cs: CollisionShape2D = CollisionShape2D.new()

		var rs: RectangleShape2D = RectangleShape2D.new()

		rs.size = solid

		cs.shape = rs

		body.add_child(cs)
		s.add_child(body)

	return s


func add_world_label(
	text: String,
	pos: Vector2,
	font_size: int,
	color: Color = Color(1, 1, 1)
) -> Label:

	var l: Label = UiKit.label(text, font_size, color)

	l.position = pos
	l.z_index = 40

	world.add_child(l)

	return l


func add_professor(
	pos: Vector2,
	callback: Callable = Callable()
):

	var cb: Callable = callback

	if cb.is_null():
		cb = _talk_professor

	return add_station(
		"npc_prof",
		pos,
		"Hablar con %s" % professor_name,
		cb,
		Vector2(18, 16),
		52.0
	)


func _talk_professor() -> void:

	await say(_professor_lines())


func add_patrol(
	tex_name: String,
	pts: Array,
	spd: float,
	half: Vector2,
	flip: bool = false,
	spin: float = 0.0,
	pulse: bool = false
):

	var h = Hazard.new()

	world.add_child(h)

	h.setup_patrol(
		tex_name,
		pts,
		spd,
		half,
		flip,
		spin,
		pulse
	)

	return h


func add_static_hazard(
	tex_name: String,
	pos: Vector2,
	half: Vector2
):

	return add_patrol(
		tex_name,
		[pos],
		0.0,
		half,
		false,
		0.0,
		true
	)


func add_arc(
	a: Vector2,
	b: Vector2,
	on_t: float,
	off_t: float,
	warn_t: float,
	ph: float
):

	var h = Hazard.new()

	h.z_index = 6

	world.add_child(h)

	h.setup_arc(a, b, on_t, off_t, warn_t, ph)

	return h


func add_zone(
	center: Vector2,
	zsize: Vector2,
	on_t: float,
	off_t: float,
	warn_t: float,
	ph: float
):

	var h = Hazard.new()

	h.z_index = -5

	world.add_child(h)

	h.setup_zone(
		center,
		zsize,
		on_t,
		off_t,
		warn_t,
		ph
	)

	return h


func add_conveyor(
	top_left: Vector2,
	sz: Vector2,
	dir: Vector2,
	spd: float
):

	var cv = Conveyor.new()

	cv.z_index = -10

	world.add_child(cv)

	cv.setup(top_left, sz, dir, spd)

	if spd > 0.0:
		conveyors.append(cv)

	return cv


# ============================================================
# OBJETIVOS Y ESTADO
# ============================================================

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


func step_done(
	i: int,
	points: int = STEP_POINTS
) -> void:

	if is_done(i):
		return

	steps_done.append(i)

	hud.complete_step(i)

	add_score(points)

	MecatronicaSfx.play("ok")

	toast(
		"Objetivo cumplido: " + str(steps[i]),
		UiKit.C_GOOD
	)

	refresh_hint()


func add_score(n: int) -> void:

	score = maxi(0, score + n)

	hud.set_score(score)


func mistake(
	msg: String,
	penalty: int = 25
) -> void:

	mistakes += 1

	add_score(-penalty)

	MecatronicaSfx.play("wrong")

	toast(msg, UiKit.C_BAD)


func toast(
	text: String,
	color: Color = Color(0.91, 0.95, 1.0)
) -> void:

	hud.toast(text, color)


func damage_player(
	from_pos: Vector2,
	reason: String = "¡Cuidado! Perdiste una vida."
) -> void:

	if finished_level:
		return

	lives -= 1
	lives_lost += 1

	add_score(-50)

	MecatronicaSfx.play("hit")

	player.hurt(from_pos)

	hud.set_lives(lives)

	if lives <= 0:

		_game_over()

	else:

		toast(reason, UiKit.C_BAD)


# ============================================================
# BLOQUEO DE INTERFAZ
# ============================================================

func set_ui_locked(value: bool) -> void:

	ui_locked = value

	if is_inside_tree():
		get_tree().call_group("hazard", "set_frozen", value)

	if not value and player != null:
		player.cooldown = 0.25


# ============================================================
# OBJETO CARGADO
# ============================================================

func pickup_item(
	node,
	item_id: String,
	tex_name: String
) -> void:

	_carry_origin = node

	node.visible = false
	node.set_enabled(false)

	player.pickup(item_id, tex_name)

	MecatronicaSfx.play("pickup")


func consume_carried() -> void:

	_carry_origin = null

	player.drop()


func transform_carried(
	item_id: String,
	tex_name: String
) -> void:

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

		toast(
			"Devolviste el objeto a su lugar.",
			UiKit.C_INFO
		)

	else:

		toast(
			"Este objeto ya es parte de tu trabajo: no se puede soltar.",
			UiKit.C_INFO
		)


# ============================================================
# DIÁLOGOS Y RETOS
# ============================================================

func say(lines: Array) -> void:

	if lines.is_empty():
		return

	set_ui_locked(true)

	hud.dialogue.start(lines)

	await hud.dialogue.finished

	set_ui_locked(false)


func run_quiz(
	title: String,
	question: String,
	options: Array,
	correct: int,
	explanation: String
) -> bool:

	set_ui_locked(true)

	var q = Quiz.new()

	q.setup(
		title,
		question,
		options,
		correct,
		explanation
	)

	hud.overlay.add_child(q)

	var r: int = await q.finished

	q.queue_free()

	set_ui_locked(false)

	if r == 0:
		mistake("Respuesta incorrecta (-25 pts). ¡Inténtalo de nuevo!")

	return r == 1


func run_timing(
	title: String,
	instruction: String,
	rounds: int = 3
) -> bool:

	set_ui_locked(true)

	var t = Timing.new()

	t.title = title
	t.instruction = instruction
	t.rounds = rounds

	hud.overlay.add_child(t)

	var r: int = await t.finished

	t.queue_free()

	set_ui_locked(false)

	if r < 0:
		return false

	if r > 0:

		mistakes += r

		add_score(-10 * r)

	return true


func run_mash(
	title: String,
	instruction: String,
	gain: float = 0.075
) -> bool:

	set_ui_locked(true)

	var m = Mash.new()

	m.title = title
	m.instruction = instruction
	m.gain = gain

	hud.overlay.add_child(m)

	var r: int = await m.finished

	m.queue_free()

	set_ui_locked(false)

	return r == 1


# ============================================================
# FIN DEL NIVEL
# ============================================================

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

	MecatronicaSfx.play("win")

	var time_bonus: int = maxi(
		0,
		int((par_time - elapsed) * 3.0)
	)

	var life_bonus: int = lives * 100

	var total: int = score + time_bonus + life_bonus

	var st: int = 1

	if mistakes <= 4 and lives_lost <= 1:
		st = 2

	if mistakes <= 1 and lives_lost == 0:
		st = 3

	MecatronicaGame.complete_level(
		level_index,
		st,
		total
	)

	await get_tree().create_timer(0.8).timeout

	hud.show_result(true, {
		"stars": st,
		"base": score,
		"time_bonus": time_bonus,
		"life_bonus": life_bonus,
		"total": total,
		"time_str": "%02d:%02d" % [
			floori(elapsed / 60.0),
			int(elapsed) % 60
		],
		"mistakes": mistakes,
		"lives": lives,
		"final": level_index >= MecatronicaGame.LEVELS.size(),
	})
