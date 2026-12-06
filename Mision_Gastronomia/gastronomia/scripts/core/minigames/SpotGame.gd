extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Identificar: encuentra con la lupa los elementos objetivo (p. ej. alimentos contaminados
## o ingredientes del mole) entre varios. Los elementos se reacomodan cada cierto tiempo.
## items: [{tex, target(bool), info(String)}]

var items: Array = []
var time_limit: float = 45.0
var shuffle_every: float = 0.0
var target_word: String = "objetivos"
var show_flies: bool = false
var cols: int = 5

var _cells: Array = []
var _sel: int = 0
var _left: float = 0.0
var _shuffle_t: float = 0.0
var _found: int = 0
var _total: int = 0


func _setup() -> void:
	if controls == "":
		controls = "Clic o flechas + E: marcar"
	items.shuffle()
	var rows: int = int(ceil(float(items.size()) / float(cols)))
	var cw: float = AREA.size.x / float(cols)
	var ch: float = (AREA.size.y - 50.0) / float(rows)
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var home: Vector2 = AREA.position + Vector2(cw * (float(i % cols) + 0.5), 50.0 + ch * (floorf(float(i) / float(cols)) + 0.5))
		_cells.append({"tex": it["tex"], "target": bool(it.get("target", false)), "info": str(it.get("info", "")),
			"pos": home, "home": home, "marked": false, "wrong_t": 0.0, "ph": randf() * TAU})
		if bool(it.get("target", false)):
			_total += 1
	_left = time_limit


func _tick(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		fail("¡Se acabó el tiempo! Revisa con más atención (el reloj se reinicia).")
		_left = time_limit * 0.7
	for c in _cells:
		c["pos"] = c["pos"].lerp(c["home"], minf(1.0, delta * 5.0))
		c["wrong_t"] = maxf(0.0, float(c["wrong_t"]) - delta)
	if shuffle_every > 0.0:
		_shuffle_t += delta
		if _shuffle_t >= shuffle_every:
			_shuffle_t = 0.0
			_shuffle()


func _shuffle() -> void:
	var homes: Array = []
	for c in _cells:
		if not c["marked"]:
			homes.append(c["home"])
	homes.shuffle()
	var k: int = 0
	for c in _cells:
		if not c["marked"]:
			c["home"] = homes[k]
			k += 1
	GastroSfx.play("pop")
	say("¡Se movieron los alimentos de la mesa!", UiKit.C_INFO)


func _game_input(event: InputEvent) -> void:
	if is_click(event):
		var m: Vector2 = mouse()
		for i in range(_cells.size()):
			if _cells[i]["pos"].distance_to(m) < 52.0:
				_sel = i
				_pick(i)
				return
	elif event.is_action_pressed("move_right"):
		_sel = (_sel + 1) % _cells.size()
	elif event.is_action_pressed("move_left"):
		_sel = (_sel - 1 + _cells.size()) % _cells.size()
	elif event.is_action_pressed("move_down"):
		_sel = (_sel + cols) % _cells.size()
	elif event.is_action_pressed("move_up"):
		_sel = (_sel - cols + _cells.size()) % _cells.size()
	elif event.is_action_pressed("interact"):
		_pick(_sel)


func _pick(i: int) -> void:
	var c: Dictionary = _cells[i]
	if c["marked"]:
		return
	if c["target"]:
		c["marked"] = true
		_found += 1
		good(c["info"] if c["info"] != "" else "¡Encontrado!", c["pos"] + Vector2(0, -50))
		if _found >= _total:
			win("¡Identificaste todos los %s!" % target_word)
	else:
		c["wrong_t"] = 0.6
		fail(("No: " + c["info"]) if c["info"] != "" else "Ese no es correcto.", c["pos"] + Vector2(0, -50))


func _paint(c: Control) -> void:
	text(c, "Encontrados: %d / %d" % [_found, _total], AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	bar(c, Rect2(AREA.position + Vector2(620, 12), Vector2(360, 24)), _left / time_limit, Color(0.95, 0.6, 0.2), "Tiempo: %d s" % int(ceil(_left)))
	var m: Vector2 = mouse()
	for i in range(_cells.size()):
		var cell: Dictionary = _cells[i]
		var p: Vector2 = cell["pos"] + Vector2(0, sin(elapsed * 2.0 + float(cell["ph"])) * 3.0)
		c.draw_rect(Rect2(p + Vector2(-30, 40), Vector2(60, 8)), Color(0, 0, 0, 0.1))
		var mod: Color = Color(1, 1, 1)
		if cell["wrong_t"] > 0.0:
			mod = Color(1, 0.5, 0.5)
			p.x += sin(elapsed * 60.0) * 4.0
		draw_tex(c, cell["tex"], p, 3.0, mod)
		if show_flies and cell["target"] and not cell["marked"]:
			for k in range(2):
				var a: float = elapsed * (4.0 + k) + float(cell["ph"]) + k * PI
				var fp: Vector2 = p + Vector2(cos(a) * 40.0, sin(a * 1.3) * 26.0 - 20.0)
				c.draw_circle(fp, 3.0, Color(0.1, 0.1, 0.12))
				c.draw_circle(fp + Vector2(-3, -3), 2.5, Color(0.85, 0.95, 1.0, 0.7))
				c.draw_circle(fp + Vector2(3, -3), 2.5, Color(0.85, 0.95, 1.0, 0.7))
		if cell["marked"]:
			c.draw_arc(p, 50.0, 0, TAU, 32, UiKit.C_GOOD, 4.0)
			draw_tex(c, "check_on", p + Vector2(38, -38), 1.5)
		if i == _sel:
			c.draw_arc(p, 56.0, 0, TAU, 32, Color(0.95, 0.55, 0.1), 3.0)
	# lupa
	if AREA.has_point(m):
		c.draw_circle(m, 46.0, Color(0.85, 0.95, 1.0, 0.18))
		c.draw_arc(m, 46.0, 0, TAU, 40, Color(0.3, 0.2, 0.1), 5.0)
		c.draw_line(m + Vector2(33, 33), m + Vector2(62, 62), Color(0.4, 0.22, 0.1), 9.0)
