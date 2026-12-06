extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Medir: mantén presionado para verter. El chorro se acelera mientras sostienes y sigue
## goteando un instante al soltar. Detente dentro de la marca; si te pasas, se tira y repites.
## steps: [{name, tex, target(float), tol(float), max(float), unit, color}]
## tool: "bascula" | "jigger" | "jarra"

var steps: Array = []
var tool: String = "bascula"

const C: Vector2 = Vector2(600, 420)

var _i: int = 0
var _amount: float = 0.0
var _flow: float = 0.0
var _hold: bool = false
var _stable: float = 0.0
var _wait: float = 0.0
var _done_list: Array = []


func _setup() -> void:
	if controls == "":
		controls = "Mantén E / Espacio / clic: verter  -  suelta a tiempo"


func _st() -> Dictionary:
	return steps[mini(_i, steps.size() - 1)]


func _tick(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_i += 1
			_amount = 0.0
			_flow = 0.0
			if _i >= steps.size():
				win("¡Todas las cantidades medidas con precisión!")
		return
	var s: Dictionary = _st()
	var mx: float = float(s["max"])
	var holding: bool = _hold or Input.is_action_pressed("interact")
	if holding:
		_flow = minf(1.0, _flow + delta * 0.9)
		if randf() < 0.15:
			GastroSfx.play("pour")
	else:
		_flow = maxf(0.0, _flow - delta * 4.0)
	_amount += _flow * mx * 0.28 * delta
	var target: float = float(s["target"])
	var tol: float = float(s["tol"])
	if _amount > target + tol:
		fail("¡Te pasaste! Se tira y vuelves a medir %s." % str(s["name"]), C + Vector2(0, -200))
		_amount = 0.0
		_flow = 0.0
		return
	if not holding and _flow <= 0.01 and absf(_amount - target) <= tol:
		_stable += delta
		if _stable > 0.5:
			_stable = 0.0
			_done_list.append("%s: %s %s" % [str(s["name"]), _fmt(_amount), str(s["unit"])])
			good("¡Exacto! %s %s de %s." % [_fmt(_amount), str(s["unit"]), str(s["name"])], C + Vector2(0, -200))
			_wait = 1.2
	else:
		_stable = 0.0


func _fmt(v: float) -> String:
	if v < 10.0:
		return "%.1f" % v
	return "%d" % int(round(v))


func _game_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_hold = mb.pressed


func _paint(c: Control) -> void:
	var s: Dictionary = _st()
	var target: float = float(s["target"])
	var tol: float = float(s["tol"])
	var mx: float = float(s["max"])
	var col: Color = Color(str(s.get("color", "#f6efe2")))
	text(c, "Ingrediente %d de %d:  %s  →  meta %s %s" % [mini(_i + 1, steps.size()), steps.size(), str(s["name"]).to_upper(), _fmt(target), str(s["unit"])], AREA.position + Vector2(16, 32), 22, Color(0.3, 0.15, 0.05))
	# lista de lo medido
	for k in range(_done_list.size()):
		text(c, "✓ " + str(_done_list[k]), Vector2(900, 220 + k * 28), 16, Color(0.2, 0.5, 0.15))
	# envase que vierte
	var tilt: float = -0.3 - _flow * 1.1
	draw_tex(c, str(s["tex"]), C + Vector2(-150, -150), 3.5, Color(1, 1, 1), tilt)
	if _flow > 0.02:
		var w: float = 3.0 + _flow * 12.0
		var x0: Vector2 = C + Vector2(-110, -140)
		c.draw_line(x0, Vector2(C.x - 10, C.y - 40 if tool != "bascula" else C.y - 20), col, w)
	match tool:
		"jigger":
			_paint_jigger(c, target, tol, mx, col)
		_:
			_paint_scale(c, target, tol, mx, col)


func _paint_scale(c: Control, target: float, tol: float, mx: float, col: Color) -> void:
	# báscula digital con tazón
	c.draw_rect(Rect2(C + Vector2(-170, 60), Vector2(340, 90)), Color(0.85, 0.86, 0.88))
	c.draw_rect(Rect2(C + Vector2(-170, 60), Vector2(340, 90)), Color(0.3, 0.3, 0.32), false, 3.0)
	c.draw_rect(Rect2(C + Vector2(-90, 82), Vector2(180, 50)), Color(0.15, 0.25, 0.15))
	var unit: String = str(_st()["unit"])
	text_c(c, "%s %s" % [_fmt(_amount), unit], C.x, C.y + 118, 30, Color(0.5, 1.0, 0.5))
	var fill: float = clampf(_amount / mx, 0.0, 1.0)
	c.draw_rect(Rect2(C + Vector2(-120, 50), Vector2(240, 14)), Color(0.6, 0.62, 0.65))
	c.draw_colored_polygon(PackedVector2Array([C + Vector2(-130, -40), C + Vector2(130, -40), C + Vector2(95, 50), C + Vector2(-95, 50)]), Color(0.93, 0.9, 0.85))
	var lvl_y: float = 48.0 - 80.0 * sqrt(fill)
	if fill > 0.0:
		c.draw_colored_polygon(PackedVector2Array([C + Vector2(-95 - (48.0 - lvl_y) * 0.39, lvl_y), C + Vector2(95 + (48.0 - lvl_y) * 0.39, lvl_y), C + Vector2(95, 48), C + Vector2(-95, 48)]), col)
	c.draw_polyline(PackedVector2Array([C + Vector2(-130, -40), C + Vector2(-95, 50), C + Vector2(95, 50), C + Vector2(130, -40)]), Color(0.45, 0.4, 0.35), 4.0)
	c.draw_rect(Rect2(C + Vector2(-90, 82), Vector2(180, 50)), Color(0.15, 0.25, 0.15))
	text_c(c, "%s %s" % [_fmt(_amount), unit], C.x, C.y + 118, 30, Color(0.5, 1.0, 0.5))
	# indicador de meta (barra lateral)
	var g: Rect2 = Rect2(C + Vector2(220, -170), Vector2(40, 300))
	c.draw_rect(g, Color(0.25, 0.15, 0.1))
	var y_lo: float = g.end.y - g.size.y * (target - tol) / mx
	var y_hi: float = g.end.y - g.size.y * (target + tol) / mx
	c.draw_rect(Rect2(Vector2(g.position.x, y_hi), Vector2(g.size.x, y_lo - y_hi)), Color(0.35, 0.8, 0.3, 0.8))
	var y: float = g.end.y - g.size.y * clampf(_amount / mx, 0.0, 1.0)
	c.draw_rect(Rect2(Vector2(g.position.x, y), Vector2(g.size.x, g.end.y - y)), Color(col, 0.75))
	c.draw_line(Vector2(g.position.x - 8, y), Vector2(g.end.x + 8, y), Color(1, 1, 1), 3.0)
	c.draw_rect(g, Color(0.1, 0.05, 0.02), false, 3.0)
	text(c, "META", Vector2(g.end.x + 10, (y_lo + y_hi) / 2.0 + 6), 16, Color(0.2, 0.5, 0.15))


func _paint_jigger(c: Control, target: float, tol: float, mx: float, col: Color) -> void:
	# jigger grande en corte: se llena de abajo hacia arriba con marcas de 0.5 oz
	var top: Vector2 = C + Vector2(0, -60)
	var h: float = 240.0
	var w_top: float = 220.0
	var w_bot: float = 90.0
	var cup: PackedVector2Array = PackedVector2Array([top + Vector2(-w_top / 2, 0), top + Vector2(w_top / 2, 0), top + Vector2(w_bot / 2, h), top + Vector2(-w_bot / 2, h)])
	c.draw_colored_polygon(cup, Color(0.88, 0.9, 0.92))
	var f: float = clampf(_amount / mx, 0.0, 1.0)
	var ly: float = top.y + h * (1.0 - f)
	var wl: float = lerpf(w_bot, w_top, 1.0 - (ly - top.y) / h)
	if f > 0.0:
		c.draw_colored_polygon(PackedVector2Array([Vector2(C.x - wl / 2, ly), Vector2(C.x + wl / 2, ly), top + Vector2(w_bot / 2, h), top + Vector2(-w_bot / 2, h)]), col)
	c.draw_polyline(cup + PackedVector2Array([cup[0]]), Color(0.35, 0.38, 0.4), 4.0)
	var steps_n: int = int(round(mx / 0.5))
	for k in range(1, steps_n + 1):
		var v: float = float(k) * 0.5
		var yy: float = top.y + h * (1.0 - v / mx)
		var ww: float = lerpf(w_bot, w_top, 1.0 - (yy - top.y) / h)
		var is_t: bool = absf(v - target) < 0.01
		c.draw_line(Vector2(C.x + ww / 2 - 30, yy), Vector2(C.x + ww / 2, yy), Color(0.2, 0.5, 0.15) if is_t else Color(0.4, 0.4, 0.45), 4.0 if is_t else 2.0)
		text(c, "%.1f oz" % v, Vector2(C.x + ww / 2 + 8, yy + 6), 15, Color(0.2, 0.5, 0.15) if is_t else Color(0.35, 0.3, 0.3))
	var tl_hi: float = top.y + h * (1.0 - (target + tol) / mx)
	var tl_lo: float = top.y + h * (1.0 - (target - tol) / mx)
	c.draw_rect(Rect2(Vector2(C.x - 150, tl_hi), Vector2(30, tl_lo - tl_hi)), Color(0.35, 0.8, 0.3, 0.8))
	text_c(c, "%s oz" % _fmt(_amount), C.x - 220, top.y + 140, 30, Color(0.3, 0.15, 0.05))
	c.draw_rect(Rect2(top + Vector2(-60, h), Vector2(120, 16)), Color(0.75, 0.78, 0.8))
