extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Clasificar en banda transportadora: cada alimento avanza por la banda y el jugador lo manda
## arriba (buen estado) o abajo (desechar). Si llega al final sin clasificar, cuenta como error.
## items: [{tex, good(bool)}]

var items: Array = []
var top_label: String = "BUEN ESTADO"
var bottom_label: String = "DESECHAR"
var top_tex: String = "refri"
var bottom_tex: String = "basura"
var speed: float = 110.0
var spawn_gap: float = 1.7

const BELT_Y: float = 375.0
const BELT_X0: float = 170.0
const BELT_X1: float = 1110.0

var _queue: Array = []
var _belt: Array = []
var _flying: Array = []
var _spawn_t: float = 0.0
var _sorted: int = 0
var _total: int = 0
var _scroll: float = 0.0
var _flash_top: float = 0.0
var _flash_bottom: float = 0.0


func _setup() -> void:
	if controls == "":
		controls = "W / ↑ o clic arriba: buen estado  -  S / ↓ o clic abajo: desechar"
	_queue = items.duplicate(true)
	_queue.shuffle()
	_total = _queue.size()
	_spawn_t = spawn_gap


func _tick(delta: float) -> void:
	var sp: float = speed * (1.0 + 0.6 * float(_sorted) / float(maxi(_total, 1)))
	_scroll = fmod(_scroll + sp * delta, 40.0)
	_spawn_t += delta
	if _spawn_t >= spawn_gap and not _queue.is_empty():
		var lead_ok: bool = _belt.is_empty() or float(_belt.back()["x"]) > BELT_X0 + 110.0
		if lead_ok:
			_spawn_t = 0.0
			var it: Dictionary = _queue.pop_front()
			_belt.append({"tex": it["tex"], "good": bool(it["good"]), "x": BELT_X0})
	for b in _belt:
		b["x"] = float(b["x"]) + sp * delta
	if not _belt.is_empty() and float(_belt[0]["x"]) > BELT_X1:
		var lost: Dictionary = _belt.pop_front()
		fail("¡Se te pasó un alimento sin clasificar! Regresa a la banda.", Vector2(BELT_X1 - 40, BELT_Y - 60))
		_queue.append({"tex": lost["tex"], "good": lost["good"]})
	for f in _flying:
		f["t"] = float(f["t"]) + delta * 2.6
	_flying = _flying.filter(func(f): return float(f["t"]) < 1.0)
	_flash_top = maxf(0.0, _flash_top - delta)
	_flash_bottom = maxf(0.0, _flash_bottom - delta)


func _game_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_up"):
		_send(true)
	elif event.is_action_pressed("move_down"):
		_send(false)
	elif is_click(event):
		_send(mouse().y < BELT_Y)


func _send(to_top: bool) -> void:
	if _belt.is_empty():
		return
	var b: Dictionary = _belt.pop_front()
	var target: Vector2 = Vector2(float(b["x"]), BELT_Y - 150.0 if to_top else BELT_Y + 150.0)
	_flying.append({"tex": b["tex"], "from": Vector2(float(b["x"]), BELT_Y - 20.0), "to": target, "t": 0.0})
	if bool(b["good"]) == to_top:
		_sorted += 1
		if to_top:
			_flash_top = 0.4
		else:
			_flash_bottom = 0.4
		good("¡Bien clasificado!" if to_top else "¡A la basura! Así evitas la contaminación cruzada.", target, "pop")
		if _sorted >= _total:
			win("¡Clasificaste todo correctamente!")
	else:
		fail("¡Ese alimento no va ahí! Míralo bien: busca moho, manchas y golpes.", target)
		_queue.append({"tex": b["tex"], "good": b["good"]})


func _paint(c: Control) -> void:
	text(c, "Clasificados: %d / %d" % [_sorted, _total], AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	# zonas destino
	var top_r: Rect2 = Rect2(Vector2(BELT_X0, BELT_Y - 215), Vector2(BELT_X1 - BELT_X0, 120))
	var bot_r: Rect2 = Rect2(Vector2(BELT_X0, BELT_Y + 95), Vector2(BELT_X1 - BELT_X0, 120))
	c.draw_rect(top_r, Color(0.35, 0.7, 0.35, 0.22 + _flash_top))
	c.draw_rect(top_r, Color(0.25, 0.55, 0.2), false, 3.0)
	c.draw_rect(bot_r, Color(0.85, 0.3, 0.25, 0.2 + _flash_bottom))
	c.draw_rect(bot_r, Color(0.65, 0.2, 0.15), false, 3.0)
	draw_tex(c, top_tex, top_r.position + Vector2(60, 60), 2.5)
	draw_tex(c, bottom_tex, bot_r.position + Vector2(60, 60), 2.5)
	text(c, "↑  " + top_label, top_r.position + Vector2(120, 70), 24, Color(0.15, 0.4, 0.12))
	text(c, "↓  " + bottom_label, bot_r.position + Vector2(120, 70), 24, Color(0.6, 0.15, 0.1))
	# banda
	var belt: Rect2 = Rect2(Vector2(BELT_X0 - 20, BELT_Y - 45), Vector2(BELT_X1 - BELT_X0 + 40, 90))
	c.draw_rect(belt, Color(0.25, 0.25, 0.27))
	var x: float = BELT_X0 - 20 + _scroll
	while x < belt.end.x:
		c.draw_line(Vector2(x, belt.position.y + 6), Vector2(x, belt.end.y - 6), Color(0.38, 0.38, 0.4), 3.0)
		x += 40.0
	c.draw_rect(Rect2(belt.position, Vector2(belt.size.x, 6)), Color(0.86, 0.52, 0.26))
	c.draw_rect(Rect2(Vector2(belt.position.x, belt.end.y - 6), Vector2(belt.size.x, 6)), Color(0.86, 0.52, 0.26))
	c.draw_rect(Rect2(Vector2(BELT_X1 - 10, belt.position.y), Vector2(30, belt.size.y)), Color(0.85, 0.25, 0.2, 0.5))
	for i in range(_belt.size()):
		var b: Dictionary = _belt[i]
		var p: Vector2 = Vector2(float(b["x"]), BELT_Y - 6.0 + sin(elapsed * 8.0 + float(b["x"]) * 0.05) * 2.0)
		draw_tex(c, b["tex"], p, 2.6)
		if i == 0:
			c.draw_arc(p, 48.0, 0, TAU, 32, Color(1.0, 0.8, 0.2), 4.0)
	for f in _flying:
		var t: float = float(f["t"])
		var p2: Vector2 = Vector2(f["from"]).lerp(Vector2(f["to"]), t) + Vector2(0, -sin(t * PI) * 50.0)
		draw_tex(c, f["tex"], p2, 2.6 * (1.0 - t * 0.5), Color(1, 1, 1, 1.0 - t * 0.6))
