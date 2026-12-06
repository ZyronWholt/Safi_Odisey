extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Atrapar ingredientes: caen de la alacena; mueve el recipiente para atrapar solo los de la
## receta. Atrapar uno que no va cuenta como error.
## needed: [{tex, name}]   wrong: [{tex, name}]

var needed: Array = []
var wrong: Array = []
var basket_tex: String = "bowl_masa"
var fall_speed: float = 150.0
var spawn_gap: float = 0.85

const FLOOR_Y: float = 560.0
const PLAY_X0: float = 380.0
const PLAY_X1: float = 1110.0

var _bx: float = 745.0
var _falling: Array = []
var _got: Dictionary = {}
var _spawn_t: float = 0.0
var _last_mouse: Vector2 = Vector2.ZERO
var _use_keys: bool = false


func _setup() -> void:
	if controls == "":
		controls = "Mueve el ratón o A / D (← →) para atrapar"
	_last_mouse = mouse()


func _missing() -> Array:
	var out: Array = []
	for n in needed:
		if not _got.has(str(n["tex"])):
			out.append(n)
	return out


func _tick(delta: float) -> void:
	var kv: float = Input.get_axis("move_left", "move_right")
	var m: Vector2 = mouse()
	if absf(kv) > 0.1:
		_use_keys = true
	elif m.distance_to(_last_mouse) > 1.0:
		_use_keys = false
	_last_mouse = m
	if _use_keys:
		_bx += kv * 520.0 * delta
	else:
		_bx = lerpf(_bx, m.x, minf(1.0, delta * 14.0))
	_bx = clampf(_bx, PLAY_X0 + 40.0, PLAY_X1 - 40.0)
	_spawn_t += delta
	var gap: float = spawn_gap * (1.0 - 0.3 * float(_got.size()) / float(maxi(needed.size(), 1)))
	if _spawn_t >= gap:
		_spawn_t = 0.0
		var miss: Array = _missing()
		var pick: Dictionary
		var is_good: bool = randf() < 0.5 and not miss.is_empty()
		if is_good:
			pick = miss[randi() % miss.size()]
		else:
			pick = wrong[randi() % wrong.size()]
		_falling.append({"tex": pick["tex"], "name": pick["name"], "good": is_good,
			"pos": Vector2(randf_range(PLAY_X0 + 40, PLAY_X1 - 40), AREA.position.y + 20),
			"vy": fall_speed * randf_range(0.85, 1.25) * (1.0 + 0.4 * float(_got.size()) / float(maxi(needed.size(), 1))),
			"rot": randf_range(-2, 2)})
	for f in _falling:
		f["pos"] = Vector2(f["pos"]) + Vector2(0, float(f["vy"]) * delta)
	var keep: Array = []
	for f in _falling:
		var p: Vector2 = f["pos"]
		if p.y >= FLOOR_Y - 40.0 and absf(p.x - _bx) < 70.0:
			_catch(f)
		elif p.y < FLOOR_Y + 20.0:
			keep.append(f)
	_falling = keep


func _catch(f: Dictionary) -> void:
	var t: String = str(f["tex"])
	var is_needed: bool = false
	for n in needed:
		if str(n["tex"]) == t:
			is_needed = true
	if is_needed:
		if _got.has(t):
			floater("Ya lo tienes", Vector2(_bx, FLOOR_Y - 80), UiKit.C_INFO)
			return
		_got[t] = true
		good("¡%s a la receta!" % str(f["name"]), Vector2(_bx, FLOOR_Y - 80), "pop")
		if _missing().is_empty():
			win("¡Tienes todos los ingredientes!")
	else:
		fail("%s no va en esta receta." % str(f["name"]), Vector2(_bx, FLOOR_Y - 80))


func _paint(c: Control) -> void:
	# lista de la receta
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(220, AREA.size.y - 20)), Color(0.99, 0.97, 0.9))
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(220, AREA.size.y - 20)), Color(0.6, 0.4, 0.2), false, 2.0)
	text(c, "RECETA", AREA.position + Vector2(24, 40), 20, Color(0.62, 0.17, 0.14))
	for i in range(needed.size()):
		var n: Dictionary = needed[i]
		var y: float = AREA.position.y + 70.0 + float(i) * 40.0
		var have: bool = _got.has(str(n["tex"]))
		draw_tex(c, "check_on" if have else "check_off", Vector2(AREA.position.x + 36, y), 1.0)
		draw_tex(c, str(n["tex"]), Vector2(AREA.position.x + 70, y), 1.0)
		text(c, str(n["name"]), Vector2(AREA.position.x + 92, y + 6), 16, Color(0.2, 0.5, 0.15) if have else Color(0.3, 0.15, 0.05))
	# alacena arriba
	c.draw_rect(Rect2(Vector2(PLAY_X0, AREA.position.y), Vector2(PLAY_X1 - PLAY_X0, 22)), Color(0.48, 0.31, 0.15))
	for f in _falling:
		draw_tex(c, str(f["tex"]), Vector2(f["pos"]), 2.4, Color(1, 1, 1), sin(elapsed * float(f["rot"])) * 0.4)
	# mesa y recipiente
	c.draw_rect(Rect2(Vector2(PLAY_X0, FLOOR_Y + 10), Vector2(PLAY_X1 - PLAY_X0, AREA.end.y - FLOOR_Y - 10)), Color(0.62, 0.4, 0.2))
	draw_tex(c, basket_tex, Vector2(_bx, FLOOR_Y - 14), 4.5)
