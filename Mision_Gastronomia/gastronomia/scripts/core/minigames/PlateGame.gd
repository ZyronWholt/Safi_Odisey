extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Emplatar / decorar: toma cada elemento de la charola y colócalo sobre su silueta.
## Hay elementos que NO van (distractores). El tiempo corre: el cliente espera.
## slots: [{tex, pos(Vector2 relativo al centro), name, scale}]   extras: [{tex, name}]
## base: "plato" | "vaso"   glass_tex: textura del vaso   base_fill: color de la salsa/bebida

var slots: Array = []
var extras: Array = []
var base: String = "plato"
var glass_tex: String = "g_highball"
var base_fill: Color = Color(0, 0, 0, 0)
var time_limit: float = 40.0

const C: Vector2 = Vector2(560, 345)

var _tray: Array = []
var _held: int = -1
var _filled: Array = []
var _left: float = 0.0


func _setup() -> void:
	if controls == "":
		controls = "Clic para tomar y clic sobre la silueta para colocar  -  o teclas 1-9"
	for s in slots:
		_filled.append(false)
		_tray.append({"tex": s["tex"], "name": s["name"], "used": false})
	for e in extras:
		_tray.append({"tex": e["tex"], "name": e["name"], "used": false})
	_tray.shuffle()
	_left = time_limit


func _tray_pos(i: int) -> Vector2:
	var n: int = _tray.size()
	var w: float = minf(110.0, (AREA.size.x - 40.0) / float(n))
	return Vector2(AREA.get_center().x - w * float(n) / 2.0 + w * (float(i) + 0.5), AREA.end.y - 52.0)


func _slot_pos(k: int) -> Vector2:
	return C + Vector2(slots[k]["pos"])


func _tick(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		fail("¡El cliente se está desesperando! Emplata más rápido.")
		_left = time_limit * 0.6


func _game_input(event: InputEvent) -> void:
	if is_click(event):
		var m: Vector2 = mouse()
		if _held < 0:
			for i in range(_tray.size()):
				if not _tray[i]["used"] and _tray_pos(i).distance_to(m) < 45.0:
					_held = i
					GastroSfx.play("click")
					return
		else:
			if m.y > AREA.end.y - 100.0:
				_held = -1
				return
			_place(_held, m, false)
		return
	var ke: InputEventKey = event as InputEventKey
	if ke != null and ke.pressed and not ke.echo:
		var idx: int = int(ke.keycode) - int(KEY_1)
		if idx >= 0 and idx < _tray.size() and not _tray[idx]["used"]:
			_place(idx, Vector2.ZERO, true)


func _place(i: int, at: Vector2, auto: bool) -> void:
	var t: String = str(_tray[i]["tex"])
	var best: int = -1
	var bd: float = 1.0e9
	var exists: bool = false
	for k in range(slots.size()):
		if str(slots[k]["tex"]) == t and not _filled[k]:
			exists = true
			var d: float = _slot_pos(k).distance_to(at)
			if auto:
				d = 0.0
			if d < bd:
				bd = d
				best = k
	if not exists:
		fail("%s no va en esta presentación." % str(_tray[i]["name"]), at if not auto else C + Vector2(0, -150))
		_tray[i]["used"] = true
		_held = -1
		return
	if bd > 70.0:
		say("Acércalo a su silueta.", UiKit.C_INFO)
		return
	_filled[best] = true
	_tray[i]["used"] = true
	_held = -1
	good("%s colocado." % str(_tray[i]["name"]), _slot_pos(best) + Vector2(0, -50), "pop")
	if not _filled.has(false):
		win("¡Presentación impecable!")


func _paint(c: Control) -> void:
	bar(c, Rect2(AREA.position + Vector2(640, 12), Vector2(340, 24)), _left / time_limit, Color(0.95, 0.6, 0.2), "Tiempo: %d s" % int(ceil(_left)))
	var placed: int = 0
	for f in _filled:
		if f:
			placed += 1
	text(c, "Elementos colocados: %d / %d" % [placed, slots.size()], AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	if base == "plato":
		c.draw_circle(C + Vector2(6, 10), 152.0, Color(0, 0, 0, 0.15))
		c.draw_circle(C, 150.0, Color(0.98, 0.98, 0.97))
		c.draw_arc(C, 150.0, 0, TAU, 64, Color(0.6, 0.6, 0.62), 3.0)
		c.draw_arc(C, 118.0, 0, TAU, 64, Color(0.85, 0.85, 0.86), 2.0)
		c.draw_arc(C, 138.0, 0, TAU, 64, Color(0.62, 0.17, 0.14), 3.0)
		if base_fill.a > 0.0:
			c.draw_circle(C + Vector2(-8, 0), 92.0, base_fill)
			c.draw_circle(C + Vector2(-40, -30), 26.0, base_fill.lightened(0.12))
	else:
		draw_tex(c, glass_tex, C + Vector2(0, 0), 8.0)
		if base_fill.a > 0.0:
			c.draw_rect(Rect2(C + Vector2(-42, -60), Vector2(84, 150)), base_fill)
	for k in range(slots.size()):
		var sc: float = float(slots[k].get("scale", 2.5))
		if _filled[k]:
			draw_tex(c, str(slots[k]["tex"]), _slot_pos(k), sc)
		else:
			draw_tex(c, str(slots[k]["tex"]), _slot_pos(k), sc, Color(0.2, 0.15, 0.1, 0.25 + 0.1 * sin(elapsed * 4.0)))
			c.draw_arc(_slot_pos(k), 34.0, 0, TAU, 24, Color(0.4, 0.25, 0.1, 0.5), 2.0)
	# charola
	c.draw_rect(Rect2(Vector2(AREA.position.x + 10, AREA.end.y - 100), Vector2(AREA.size.x - 20, 92)), Color(0.55, 0.36, 0.2))
	for i in range(_tray.size()):
		if _tray[i]["used"] or i == _held:
			continue
		var p: Vector2 = _tray_pos(i)
		draw_tex(c, str(_tray[i]["tex"]), p + Vector2(0, -6), 2.2)
		text_c(c, "%d" % (i + 1), p.x - 34, p.y - 22, 14, Color(1, 0.9, 0.7))
		text_c(c, str(_tray[i]["name"]), p.x, p.y + 38, 12, Color(1, 0.95, 0.85))
	if _held >= 0:
		draw_tex(c, str(_tray[_held]["tex"]), mouse(), 2.6)
