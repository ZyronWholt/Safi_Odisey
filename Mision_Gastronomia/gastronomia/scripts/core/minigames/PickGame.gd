extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Elegir el utensilio correcto: en cada ronda las opciones flotan y rebotan por la mesa;
## atrapa con un clic la que responde a la petición.
## rounds: [{prompt, options:[{tex, name}], correct:int, explain}]

var rounds: Array = []
var show_names: bool = true
var speed: float = 90.0

var _round: int = 0
var _objs: Array = []
var _sel: int = 0
var _wait: float = 0.0


func _setup() -> void:
	if controls == "":
		controls = "Clic sobre la opción  -  ← → para elegir y E para confirmar"
	_start_round()


func _start_round() -> void:
	_objs.clear()
	var r: Dictionary = rounds[_round]
	var opts: Array = r["options"]
	for i in range(opts.size()):
		var o: Dictionary = opts[i]
		var ang: float = randf() * TAU
		_objs.append({"tex": o["tex"], "name": str(o.get("name", "")), "ok": i == int(r["correct"]),
			"pos": AREA.position + Vector2(140 + (i % 4) * 240, 190 + int(i / 4.0) * 150),
			"vel": Vector2(cos(ang), sin(ang)) * speed * (1.0 + 0.2 * float(_round)), "wrong_t": 0.0, "spin": randf_range(-0.6, 0.6)})
	_sel = 0


func _tick(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_round += 1
			if _round >= rounds.size():
				win("¡Elegiste todo correctamente!")
			else:
				_start_round()
		return
	var lo: Vector2 = AREA.position + Vector2(60, 120)
	var hi: Vector2 = AREA.end - Vector2(60, 50)
	for o in _objs:
		var p: Vector2 = Vector2(o["pos"]) + Vector2(o["vel"]) * delta
		var v: Vector2 = o["vel"]
		if p.x < lo.x or p.x > hi.x:
			v.x = -v.x
		if p.y < lo.y or p.y > hi.y:
			v.y = -v.y
		o["vel"] = v
		o["pos"] = p.clamp(lo, hi)
		o["wrong_t"] = maxf(0.0, float(o["wrong_t"]) - delta)


func _game_input(event: InputEvent) -> void:
	if _wait > 0.0:
		return
	if is_click(event):
		var m: Vector2 = mouse()
		for i in range(_objs.size()):
			if Vector2(_objs[i]["pos"]).distance_to(m) < 55.0:
				_choose(i)
				return
	elif event.is_action_pressed("move_right") or event.is_action_pressed("move_down"):
		_sel = (_sel + 1) % _objs.size()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_up"):
		_sel = (_sel - 1 + _objs.size()) % _objs.size()
	elif event.is_action_pressed("interact"):
		_choose(_sel)


func _choose(i: int) -> void:
	var o: Dictionary = _objs[i]
	var r: Dictionary = rounds[_round]
	if o["ok"]:
		good("¡Correcto! " + str(r.get("explain", "")), Vector2(o["pos"]) + Vector2(0, -60))
		_wait = 1.8
		for k in _objs:
			k["vel"] = Vector2.ZERO
	else:
		o["wrong_t"] = 0.8
		var why: String = str(r.get("wrong", "Ese no es. Piensa en para qué sirve cada uno."))
		fail(why, Vector2(o["pos"]) + Vector2(0, -60))


func _paint(c: Control) -> void:
	var r: Dictionary = rounds[mini(_round, rounds.size() - 1)]
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(AREA.size.x - 20, 70)), Color(0.98, 0.95, 0.88))
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(AREA.size.x - 20, 70)), Color(0.6, 0.4, 0.2), false, 2.0)
	text(c, "Pedido %d de %d:" % [mini(_round + 1, rounds.size()), rounds.size()], AREA.position + Vector2(26, 38), 16, Color(0.6, 0.25, 0.1))
	text(c, str(r["prompt"]), AREA.position + Vector2(26, 66), 22, Color(0.2, 0.1, 0.05), AREA.size.x - 50)
	for i in range(_objs.size()):
		var o: Dictionary = _objs[i]
		var p: Vector2 = o["pos"]
		var mod: Color = Color(1, 1, 1)
		if float(o["wrong_t"]) > 0.0:
			mod = Color(1, 0.4, 0.4)
		if _wait > 0.0 and not o["ok"]:
			mod = Color(1, 1, 1, 0.3)
		c.draw_circle(p, 50.0, Color(1, 1, 1, 0.55 * mod.a))
		c.draw_arc(p, 50.0, 0, TAU, 32, Color(0.6, 0.4, 0.2, mod.a), 2.0)
		draw_tex(c, str(o["tex"]), p, 3.0, mod, sin(elapsed * float(o["spin"]) * 3.0) * 0.25)
		if show_names and str(o["name"]) != "":
			text_c(c, str(o["name"]), p.x, p.y + 72, 16, Color(0.25, 0.12, 0.05, mod.a))
		if i == _sel:
			c.draw_arc(p, 58.0, 0, TAU, 32, Color(0.95, 0.55, 0.1), 3.0)
		if _wait > 0.0 and o["ok"]:
			c.draw_arc(p, 60.0, 0, TAU, 32, UiKit.C_GOOD, 5.0)
