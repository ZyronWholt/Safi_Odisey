
extends Node2D

const Player = preload("res://Misiones/Ingenieria_Civil/scripts/core/Player.gd")
const Hud = preload("res://Misiones/Ingenieria_Civil/scripts/core/Hud.gd")
const Interactable = preload("res://Misiones/Ingenieria_Civil/scripts/core/Interactable.gd")
const Hazard = preload("res://Misiones/Ingenieria_Civil/scripts/core/Hazard.gd")
const Conveyor = preload("res://Misiones/Ingenieria_Civil/scripts/core/Conveyor.gd")
const FloorLayer = preload("res://Misiones/Ingenieria_Civil/scripts/core/FloorLayer.gd")
const Quiz = preload("res://Misiones/Ingenieria_Civil/scripts/core/Quiz.gd")
const Timing = preload("res://Misiones/Ingenieria_Civil/scripts/core/Timing.gd")
const Mash = preload("res://Misiones/Ingenieria_Civil/scripts/core/Mash.gd")
const UiKit = preload("res://Misiones/Ingenieria_Civil/scripts/core/UiKit.gd")

const TILE: int = 32
const COLS: int = 30
const ROWS: int = 20
const FIELD_Y: int = 80
const STEP_POINTS: int = 100

const SCREEN_WIDTH: int = 960
const SCREEN_HEIGHT: int = 540
const WORLD_SCALE: float = 0.6875

# Datos del nivel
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

# Estado de ejecución
var world: Node2D = null
var player = null
var hud = null
var lives: int = 3
var score: int = 0
var mistakes: int = 0
var lives_lost: int = 0
var elapsed: float = 0.0
var running: bool = false
var ui_locked: bool = true
var finished_level: bool = false
var steps_done: Array = []
var conveyors: Array = []
var _carry_origin = null

var _previous_window_size: Vector2i = Vector2i.ZERO
var _previous_viewport_size: Vector2i = Vector2i.ZERO
var _previous_scale: Vector2 = Vector2.ONE


# ==============================================================
# CICLO DE VIDA

func _ready() -> void:
	ui_locked = true

	_previous_window_size = DisplayServer.window_get_size()
	_previous_scale = scale

	scale = Vector2.ONE
	DisplayServer.window_set_size(Vector2i(960, 540))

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

	# Mostrar diálogo inicial si existe.
	var intro: Array = _intro_lines()

	if not intro.is_empty() and hud != null and hud.dialogue != null:
		hud.dialogue.start(intro)
		await hud.dialogue.finished

	# Desbloquear al jugador al terminar la introducción.
	set_ui_locked(false)
	running = true

	if player != null:
		player.cooldown = 0.25
		player.set_physics_process(true)

	print("DIAGNOSTICO CIVIL")
	print("ui_locked: ", ui_locked)
	print("running: ", running)
	print("player existe: ", player != null)

	if player != null:
		print("jugador desbloqueado: ", not player._is_locked())


func _exit_tree() -> void:
	if _previous_viewport_size != Vector2i.ZERO and is_instance_valid(get_viewport()):
		get_viewport().size = _previous_viewport_size

	if _previous_window_size != Vector2i.ZERO:
		DisplayServer.window_set_size(_previous_window_size)

	scale = _previous_scale


func _process(delta: float) -> void:
	if running and not finished_level and hud != null:
		elapsed += delta
		hud.set_time(elapsed)


func _physics_process(_delta: float) -> void:
	if finished_level or not running or player == null:
		return

	var push: Vector2 = Vector2.ZERO

	for cv in conveyors:
		if is_instance_valid(cv) and cv.contains(player.global_position):
			push += cv.dir * cv.push_speed

	player.push = push

	if ui_locked or player.invuln > 0.0:
		return

	var pc: Vector2 = player.global_position + Vector2(0, 6)

	for h in get_tree().get_nodes_in_group("hazard"):
		if is_instance_valid(h) and h.hits(pc):
			damage_player(h.global_position)
			break


func _unhandled_input(event: InputEvent) -> void:
	if finished_level or not running or ui_locked:
		return

	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()

		if hud != null:
			hud.show_pause()

	elif event.is_action_pressed("drop"):
		drop_carried()


# ==============================================================
# MÉTODOS QUE SOBRESCRIBEN LOS NIVELES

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


# ==============================================================
# CONSTRUCCIÓN DEL MUNDO

func _build_world() -> void:
	if grid.is_empty():
		blank_map()

	world = Node2D.new()
	world.name = "World"
	world.position = Vector2(0, FIELD_Y)
	world.scale = Vector2(WORLD_SCALE, WORLD_SCALE)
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
				cs.position = Vector2(
					start * TILE + shape.size.x / 2.0,
					r * TILE + TILE / 2.0
				)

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


# ==============================================================
# MAPA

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


func wall_rect(c0: int, r0: int, c1: int, r1: int, ch: String = "#") -> void:
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			if r >= 0 and r < ROWS and c >= 0 and c < COLS:
				grid[r][c] = ch


func stripe_rect(c0: int, r0: int, c1: int, r1: int) -> void:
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


# ==============================================================
# CONSTRUCTORES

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
	s.texture = CivilAssets.tex(tex_name)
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


func add_professor(pos: Vector2, callback: Callable = Callable()):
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
	h.setup_patrol(tex_name, pts, spd, half, flip, spin, pulse)
	return h


func add_static_hazard(tex_name: String, pos: Vector2, half: Vector2):
	return add_patrol(tex_name, [pos], 0.0, half, false, 0.0, true)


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
	h.setup_zone(center, zsize, on_t, off_t, warn_t, ph)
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


# ==============================================================
# OBJETIVOS Y ESTADO

func is_done(i: int) -> bool:
	return i in steps_done


func _first_pending() -> int:
	for i in range(steps.size()):
		if not is_done(i):
			return i

	return -1


func refresh_hint() -> void:
	if hud == null:
		return

	var i: int = _first_pending()

	if i == -1:
		hud.set_hint("¡Misión completa! Has terminado todos los objetivos.")
		return

	if i < step_hints.size():
		hud.set_hint(str(step_hints[i]))
	else:
		hud.set_hint(str(steps[i]))


func step_done(i: int, points: int = STEP_POINTS) -> void:
	if is_done(i):
		return

	steps_done.append(i)

	if hud != null:
		hud.complete_step(i)

	add_score(points)
	CivilSfx.play("ok")
	toast("Objetivo cumplido: " + str(steps[i]), UiKit.C_GOOD)
	refresh_hint()


func add_score(n: int) -> void:
	score = maxi(0, score + n)

	if hud != null:
		hud.set_score(score)


func mistake(msg: String, penalty: int = 25) -> void:
	mistakes += 1
	add_score(-penalty)
	CivilSfx.play("wrong")
	toast(msg, UiKit.C_BAD)


func toast(
	text: String,
	color: Color = Color(0.91, 0.95, 1.0)
) -> void:
	if hud != null:
		hud.toast(text, color)


func damage_player(
	from_pos: Vector2,
	reason: String = "¡Cuidado! Perdiste una vida."
) -> void:
	if finished_level or player == null:
		return

	lives -= 1
	lives_lost += 1
	add_score(-50)
	CivilSfx.play("hit")
	player.hurt(from_pos)

	if hud != null:
		hud.set_lives(lives)

	if lives <= 0:
		_game_over()
	else:
		toast(reason, UiKit.C_BAD)


# ==============================================================
# BLOQUEO DE INTERFAZ

func set_ui_locked(value: bool) -> void:
	ui_locked = value

	if is_inside_tree():
		get_tree().call_group("hazard", "set_frozen", value)

	if not value and player != null:
		player.cooldown = 0.25


# ==============================================================
# OBJETO CARGADO

func pickup_item(node, item_id: String, tex_name: String) -> void:
	if node == null or player == null:
		return

	_carry_origin = node
	node.visible = false
	node.set_enabled(false)
	player.pickup(item_id, tex_name)
	CivilSfx.play("pickup")


func consume_carried() -> void:
	_carry_origin = null

	if player != null:
		player.drop()


func transform_carried(item_id: String, tex_name: String) -> void:
	_carry_origin = null

	if player != null:
		player.pickup(item_id, tex_name)


func drop_carried() -> void:
	if player == null or player.carrying == "":
		return

	if is_instance_valid(_carry_origin):
		_carry_origin.visible = true
		_carry_origin.set_enabled(true)
		_carry_origin = null
		player.drop()
		toast("Devolviste el objeto a su lugar.", UiKit.C_INFO)
	else:
		toast(
			"Este objeto ya es parte de tu trabajo: no se puede soltar.",
			UiKit.C_INFO
		)


# ==============================================================
# DIÁLOGOS Y RETOS

func say(lines: Array) -> void:
	if lines.is_empty():
		return

	if hud == null or not is_instance_valid(hud):
		push_warning("No se puede mostrar el diálogo: HUD inexistente.")
		return

	if hud.dialogue == null or not is_instance_valid(hud.dialogue):
		push_warning("No se puede mostrar el diálogo: Dialogue inexistente.")
		return

	set_ui_locked(true)

	hud.dialogue.visible = true
	hud.dialogue.start(lines)

	await hud.dialogue.finished

	if is_instance_valid(self) and not finished_level:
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
	q.setup(title, question, options, correct, explanation)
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


# ==============================================================
# FIN DEL NIVEL

func _game_over() -> void:
	finished_level = true
	running = false
	set_ui_locked(true)

	await get_tree().create_timer(0.5).timeout

	if hud != null:
		hud.show_result(false, {})


func complete_mission() -> void:
	if finished_level:
		return

	finished_level = true
	running = false
	set_ui_locked(true)

	CivilSfx.play("win")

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

	CivilGame.complete_level(level_index, st, total)

	await get_tree().create_timer(0.8).timeout

	if hud != null:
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
			"final": level_index >= CivilGame.LEVELS.size(),
		})
