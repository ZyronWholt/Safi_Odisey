extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Lavar y desinfectar: talla con la esponja las manchas de tierra y las bacterias de cada
## alimento. Si tardas, las bacterias se multiplican (aparecen nuevas manchas).
## items: [tex, tex, ...]

var items: Array = []
var spots_per_item: int = 6
var germ_every: float = 3.5
var tool_tex: String = ""
var word: String = "Lavado"

const CENTER: Vector2 = Vector2(560, 390)
const RADIUS: float = 120.0

var _idx: int = 0
var _spots: Array = []
var _sponge: Vector2 = CENTER
var _last_mouse: Vector2 = Vector2.ZERO
var _use_keys: bool = false
var _bubbles: Array = []
var _germ_t: float = 0.0
var _slide: float = 0.0
var _clean_items: Array = []


func _setup() -> void:
	if controls == "":
		controls = "Mueve el ratón (o WASD / flechas) para tallar las manchas"
	_last_mouse = mouse()
	_new_item()


func _new_item() -> void:
	_spots.clear()
	for i in range(spots_per_item):
		_add_spot(i % 3 == 0)
	_slide = 1.0
	_germ_t = 0.0


func _add_spot(germ: bool) -> void:
	var a: float = randf() * TAU
	var r: float = sqrt(randf()) * RADIUS * 0.8
	_spots.append({"pos": CENTER + Vector2(cos(a), sin(a)) * r, "hp": 1.0, "germ": germ,
		"size": randf_range(14.0, 24.0), "ph": randf() * TAU})


func _tick(delta: float) -> void:
	_slide = maxf(0.0, _slide - delta * 3.0)
	var move: Vector2 = Vector2.ZERO
	var m: Vector2 = mouse()
	if m.distance_to(_last_mouse) > 0.5:
		_use_keys = false
	var kv: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kv.length() > 0.1:
		_use_keys = true
	var prev: Vector2 = _sponge
	if _use_keys:
		_sponge += kv * 420.0 * delta
	else:
		_sponge = m
	_sponge = _sponge.clamp(AREA.position + Vector2(30, 30), AREA.end - Vector2(30, 30))
	_last_mouse = m
	move = _sponge - prev
	var dist: float = move.length()
	if dist > 0.5 and _slide <= 0.0:
		for s in _spots:
			if float(s["hp"]) > 0.0 and Vector2(s["pos"]).distance_to(_sponge) < float(s["size"]) + 34.0:
				s["hp"] = float(s["hp"]) - dist * 0.0045
				if randf() < 0.4:
					_bubbles.append({"pos": _sponge + Vector2(randf_range(-30, 30), randf_range(-20, 20)), "t": 0.0, "r": randf_range(5, 12)})
				if float(s["hp"]) <= 0.0:
					GastroSfx.play("splash")
					floater("¡Limpio!" if not s["germ"] else "¡Bacteria eliminada!", Vector2(s["pos"]) + Vector2(0, -20), UiKit.C_GOOD)
		_spots = _spots.filter(func(s): return float(s["hp"]) > 0.0)
	for b in _bubbles:
		b["t"] = float(b["t"]) + delta
		b["pos"] = Vector2(b["pos"]) + Vector2(0, -30.0 * delta)
	_bubbles = _bubbles.filter(func(b): return float(b["t"]) < 0.9)
	# las bacterias se multiplican si no se eliminan
	_germ_t += delta
	var germs: int = 0
	for s in _spots:
		if s["germ"]:
			germs += 1
	if germs > 0 and _germ_t >= germ_every and _spots.size() < spots_per_item + 4:
		_germ_t = 0.0
		_add_spot(true)
		say("¡Las bacterias se multiplican! Tállalas primero.", UiKit.C_BAD)
	if _spots.is_empty() and _slide <= 0.0:
		_clean_items.append(items[_idx])
		_idx += 1
		GastroSfx.play("ok")
		if _idx >= items.size():
			if elapsed > 22.0 * items.size():
				mistakes += 1
				win("%s completo, pero tardaste mucho: las bacterias se reproducen rápido." % word)
			else:
				win("¡%s completo! Alimentos limpios y desinfectados." % word)
		else:
			_new_item()


func _paint(c: Control) -> void:
	text(c, "%s: %d / %d" % [word, _clean_items.size(), items.size()], AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	# tarja con agua
	c.draw_rect(Rect2(CENTER - Vector2(220, 170), Vector2(440, 340)), Color(0.72, 0.78, 0.82))
	c.draw_rect(Rect2(CENTER - Vector2(205, 155), Vector2(410, 310)), Color(0.55, 0.78, 0.9))
	c.draw_rect(Rect2(CENTER - Vector2(220, 170), Vector2(440, 340)), Color(0.35, 0.4, 0.45), false, 4.0)
	# chorro de agua
	var wy: float = CENTER.y - 210.0
	c.draw_rect(Rect2(Vector2(CENTER.x - 30, wy - 20), Vector2(60, 24)), Color(0.6, 0.62, 0.65))
	for k in range(5):
		c.draw_line(Vector2(CENTER.x - 10 + k * 5, wy), Vector2(CENTER.x - 12 + k * 6 + sin(elapsed * 20.0 + k) * 2.0, CENTER.y - 120), Color(0.75, 0.9, 1.0, 0.7), 2.0)
	if _idx < items.size():
		var off: Vector2 = Vector2(-_slide * 500.0, 0)
		draw_tex(c, str(items[_idx]), CENTER + off, 8.0)
		for s in _spots:
			var p: Vector2 = Vector2(s["pos"]) + off
			var a: float = clampf(float(s["hp"]), 0.0, 1.0)
			if s["germ"]:
				var wob: Vector2 = Vector2(sin(elapsed * 3.0 + float(s["ph"])), cos(elapsed * 2.4 + float(s["ph"]))) * 3.0
				c.draw_circle(p + wob, float(s["size"]) * 0.8, Color(0.35, 0.75, 0.25, 0.85 * a))
				c.draw_circle(p + wob + Vector2(-5, -4), 3.0, Color(0.1, 0.2, 0.05, a))
				c.draw_circle(p + wob + Vector2(5, -4), 3.0, Color(0.1, 0.2, 0.05, a))
				for k in range(6):
					var ang: float = float(k) * TAU / 6.0 + elapsed
					c.draw_line(p + wob + Vector2(cos(ang), sin(ang)) * float(s["size"]) * 0.8, p + wob + Vector2(cos(ang), sin(ang)) * (float(s["size"]) * 0.8 + 6.0), Color(0.3, 0.6, 0.2, a), 2.0)
			else:
				c.draw_circle(p, float(s["size"]), Color(0.42, 0.28, 0.15, 0.85 * a))
				c.draw_circle(p + Vector2(6, -4), float(s["size"]) * 0.5, Color(0.32, 0.2, 0.1, 0.9 * a))
	# alimentos ya limpios
	for i in range(_clean_items.size()):
		draw_tex(c, str(_clean_items[i]), Vector2(910 + (i % 3) * 70, 250 + int(i / 3.0) * 70), 2.0)
	if not _clean_items.is_empty():
		text(c, "Listos:", Vector2(880, 200), 18, Color(0.15, 0.4, 0.12))
	for b in _bubbles:
		c.draw_arc(Vector2(b["pos"]), float(b["r"]), 0, TAU, 16, Color(1, 1, 1, 1.0 - float(b["t"])), 2.0)
	# esponja / cepillo
	if tool_tex != "":
		draw_tex(c, tool_tex, _sponge, 2.5)
	else:
		c.draw_rect(Rect2(_sponge - Vector2(32, 20), Vector2(64, 40)), Color(1.0, 0.85, 0.2))
		c.draw_rect(Rect2(_sponge - Vector2(32, 20), Vector2(64, 14)), Color(0.3, 0.65, 0.3))
		c.draw_rect(Rect2(_sponge - Vector2(32, 20), Vector2(64, 40)), Color(0.3, 0.2, 0.1), false, 2.0)
