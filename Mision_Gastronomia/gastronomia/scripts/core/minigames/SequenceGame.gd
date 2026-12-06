extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Dar forma (ritmo): las flechas avanzan hacia la zona de golpe; presiona la flecha correcta
## justo cuando pase por la zona. Cada acierto va formando la pieza (bolear, estirar, decorar).
## pieces: número de piezas   per_piece: flechas por pieza   from_tex -> to_tex: aspecto inicial y final

var pieces: int = 3
var per_piece: int = 5
var from_tex: String = "masa"
var to_tex: String = "b_concha"
var piece_name: String = "pieza"
var steps_text: Array = ["Bolear", "Aplanar", "Decorar"]
var speed: float = 260.0

const HIT_X: float = 330.0
const LANE_Y: float = 250.0
const ARROWS: Array = ["move_up", "move_right", "move_down", "move_left"]
const ARROW_ROT: Array = [-PI / 2.0, 0.0, PI / 2.0, PI]

var _notes: Array = []
var _spawned: int = 0
var _hits: int = 0
var _spawn_t: float = 0.0
var _formed: int = 0
var _flash: float = 0.0


func _setup() -> void:
	if controls == "":
		controls = "Flechas o WASD cuando la flecha esté en el círculo"


func _total() -> int:
	return pieces * per_piece


func _tick(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _spawned < _total() and _notes.size() < 4:
		_spawn_t = randf_range(0.7, 1.1)
		_notes.append({"dir": randi() % 4, "x": AREA.end.x - 30.0})
		_spawned += 1
	var sp: float = speed * (1.0 + 0.25 * float(_formed) / float(maxi(pieces, 1)))
	for n in _notes:
		n["x"] = float(n["x"]) - sp * delta
	if not _notes.is_empty() and float(_notes[0]["x"]) < HIT_X - 50.0:
		_notes.pop_front()
		fail("¡Se te pasó el movimiento!", Vector2(HIT_X, LANE_Y - 60))
		_spawned -= 1


func _game_input(event: InputEvent) -> void:
	var k: int = -1
	for i in range(4):
		if event.is_action_pressed(ARROWS[i]):
			k = i
	if k < 0 or _notes.is_empty():
		return
	var n: Dictionary = _notes[0]
	var dx: float = absf(float(n["x"]) - HIT_X)
	if dx > 70.0:
		fail("Muy pronto: espera a que llegue al círculo.", Vector2(HIT_X, LANE_Y - 60))
		return
	_notes.pop_front()
	if int(n["dir"]) == k and dx <= 45.0:
		_hits += 1
		_flash = 1.0
		GastroSfx.play("pop")
		floater("¡Bien!", Vector2(HIT_X, LANE_Y - 60), UiKit.C_GOOD)
		if _hits % per_piece == 0:
			_formed += 1
			good("¡%s %d formada!" % [piece_name.capitalize(), _formed])
			if _formed >= pieces:
				win("¡Todas las piezas tienen forma!")
	else:
		fail("Movimiento equivocado.", Vector2(HIT_X, LANE_Y - 60))
		_spawned -= 1


func _draw_arrow(c: Control, center: Vector2, dir: int, col: Color, s: float = 1.0) -> void:
	var pts: PackedVector2Array = PackedVector2Array([Vector2(26, 0), Vector2(-4, -24), Vector2(-4, -10), Vector2(-24, -10), Vector2(-24, 10), Vector2(-4, 10), Vector2(-4, 24)])
	var out: PackedVector2Array = PackedVector2Array()
	for p in pts:
		out.append(center + (p * s).rotated(ARROW_ROT[dir]))
	c.draw_colored_polygon(out, col)
	c.draw_polyline(out + PackedVector2Array([out[0]]), Color(0.2, 0.1, 0.05), 2.0)


func _paint(c: Control) -> void:
	text(c, "Piezas formadas: %d / %d" % [_formed, pieces], AREA.position + Vector2(16, 32), 22, Color(0.3, 0.15, 0.05))
	# carril
	c.draw_rect(Rect2(Vector2(AREA.position.x + 120, LANE_Y - 50), Vector2(AREA.size.x - 140, 100)), Color(0.85, 0.65, 0.4, 0.6))
	c.draw_circle(Vector2(HIT_X, LANE_Y), 48.0, Color(1.0, 0.85, 0.3, 0.35 + 0.5 * _flash))
	c.draw_arc(Vector2(HIT_X, LANE_Y), 48.0, 0, TAU, 40, Color(0.62, 0.17, 0.14), 5.0)
	var cols: Array = [Color(0.95, 0.45, 0.35), Color(0.45, 0.75, 0.35), Color(0.4, 0.6, 0.95), Color(0.95, 0.75, 0.25)]
	for n in _notes:
		_draw_arrow(c, Vector2(float(n["x"]), LANE_Y), int(n["dir"]), cols[int(n["dir"])])
	# pieza actual tomando forma
	var p: float = float(_hits % per_piece) / float(per_piece)
	if _formed >= pieces:
		p = 1.0
	var center: Vector2 = Vector2(560, 450)
	c.draw_circle(center + Vector2(0, 20), 90.0, Color(0, 0, 0, 0.1))
	draw_tex(c, from_tex, center, 6.0 * (1.0 - 0.3 * p), Color(1, 1, 1, 1.0 - p))
	draw_tex(c, to_tex, center, 5.0, Color(1, 1, 1, p))
	var st: int = mini(int(p * float(steps_text.size())), steps_text.size() - 1)
	text_c(c, str(steps_text[st]), center.x, center.y + 110, 20, Color(0.45, 0.25, 0.1))
	# charola con piezas terminadas
	c.draw_rect(Rect2(Vector2(800, 380), Vector2(300, 190)), Color(0.55, 0.56, 0.58))
	c.draw_rect(Rect2(Vector2(800, 380), Vector2(300, 190)), Color(0.3, 0.3, 0.32), false, 3.0)
	for i in range(_formed):
		draw_tex(c, to_tex, Vector2(850 + (i % 3) * 100, 430 + int(i / 3.0) * 80), 2.4)
	text_c(c, "Charola", 950, 595, 16, Color(0.3, 0.15, 0.05))
