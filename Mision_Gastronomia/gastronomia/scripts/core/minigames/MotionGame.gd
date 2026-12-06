extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Movimiento: moler en molcajete (círculos con el ratón), amasar o agitar el shaker
## (alternar teclas o mover el ratón de lado a lado). El ritmo debe mantenerse: si paras,
## el avance se enfría un poco.
## mode: "circle" | "alternate"   look: "molcajete" | "masa" | "shaker"

var mode: String = "circle"
var look: String = "molcajete"
var work: float = 10.0          # vueltas (circle) o golpes (alternate)
var par_time: float = 25.0
var axis_vertical: bool = false # alternate: W/S en vez de A/D
var pieces: Array = []          # texturas que se muelen/mezclan
var paste: Color = Color(0.42, 0.14, 0.08)

const C: Vector2 = Vector2(560, 380)

var _p: float = 0.0
var _last_ang: float = 0.0
var _has_ang: bool = false
var _last_key: int = 0
var _last_dir: float = 0.0
var _anchor: float = 0.0
var _anim: float = 0.0
var _pace: float = 0.0
var _seq: int = 0
var _late: bool = false


func _setup() -> void:
	if controls == "":
		if mode == "circle":
			controls = "Gira el ratón en círculos alrededor del centro  (o ↑ → ↓ ← en orden)"
		elif axis_vertical:
			controls = "Alterna W y S (o ↑ ↓)  -  o mueve el ratón arriba y abajo"
		else:
			controls = "Alterna A y D (o ← →)  -  o mueve el ratón de lado a lado"
	_anchor = mouse().y if axis_vertical else mouse().x


func _add(amount: float) -> void:
	_p = minf(1.0, _p + amount / work)
	_pace = minf(1.0, _pace + 0.18)
	_anim = 1.0
	if look == "shaker" and randf() < 0.5:
		GastroSfx.play("shake")
	if _p >= 1.0:
		if elapsed > par_time:
			mistakes += 1
			win("Listo, pero tardaste: en cocina el ritmo también cuenta.")
		else:
			win("¡Perfecto! Textura uniforme.")


func _tick(delta: float) -> void:
	_pace = maxf(0.0, _pace - delta * 0.6)
	_anim = maxf(0.0, _anim - delta * 3.0)
	if _pace <= 0.0 and _p > 0.0 and _p < 1.0:
		_p = maxf(0.0, _p - delta * 0.01)
	if not _late and elapsed > par_time:
		_late = true
		say("¡Apúrate! Ya pasó el tiempo recomendado.", UiKit.C_BAD)
	var m: Vector2 = mouse()
	if mode == "circle":
		var d: Vector2 = m - C
		if d.length() > 40.0 and AREA.has_point(m):
			var a: float = d.angle()
			if _has_ang:
				var da: float = wrapf(a - _last_ang, -PI, PI)
				if absf(da) < 1.2:
					_add(absf(da) / TAU)
			_last_ang = a
			_has_ang = true
		else:
			_has_ang = false
	else:
		var v: float = m.y if axis_vertical else m.x
		var dv: float = v - _anchor
		if absf(dv) > 70.0:
			var dir: float = signf(dv)
			if dir != _last_dir:
				_last_dir = dir
				_add(1.0)
			_anchor = v


func _game_input(event: InputEvent) -> void:
	var ke: InputEventKey = event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	if mode == "circle":
		var order: Array = ["move_up", "move_right", "move_down", "move_left"]
		if event.is_action_pressed(order[_seq % 4]):
			_seq += 1
			_add(0.25)
		elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
			say("Sigue el orden: ↑ → ↓ ← (en círculo)", UiKit.C_INFO)
	else:
		var a: String = "move_up" if axis_vertical else "move_left"
		var b: String = "move_down" if axis_vertical else "move_right"
		var k: int = 0
		if event.is_action_pressed(a):
			k = 1
		elif event.is_action_pressed(b):
			k = 2
		if k == 0:
			return
		if k != _last_key:
			_last_key = k
			_add(1.0)
		else:
			say("¡Alterna las teclas!", UiKit.C_INFO)


func _paint(c: Control) -> void:
	bar(c, Rect2(AREA.position + Vector2(16, 14), Vector2(560, 26)), _p, Color(0.45, 0.8, 0.35), "Avance %d%%" % int(_p * 100.0))
	bar(c, Rect2(AREA.position + Vector2(620, 14), Vector2(220, 26)), _pace, Color(0.95, 0.65, 0.2), "Ritmo")
	text(c, "%d s" % int(elapsed), AREA.position + Vector2(860, 34), 20, Color(0.7, 0.2, 0.1) if elapsed > par_time else Color(0.3, 0.15, 0.05))
	match look:
		"molcajete":
			_paint_molcajete(c)
		"masa":
			_paint_masa(c)
		"shaker":
			_paint_shaker(c)
	if mode == "circle":
		var m: Vector2 = mouse()
		c.draw_arc(C, 150.0, 0, TAU, 48, Color(0.3, 0.15, 0.05, 0.25), 2.0)
		for k in range(4):
			var a: float = elapsed * 1.5 + float(k) * PI / 2.0
			var p: Vector2 = C + Vector2(cos(a), sin(a)) * 150.0
			c.draw_circle(p, 6.0, Color(0.95, 0.55, 0.1, 0.7))
		if AREA.has_point(m):
			c.draw_line(C, m, Color(0.3, 0.15, 0.05, 0.2), 2.0)


func _paint_molcajete(c: Control) -> void:
	c.draw_circle(C + Vector2(0, 20), 150.0, Color(0, 0, 0, 0.15))
	c.draw_circle(C, 145.0, Color(0.33, 0.31, 0.3))
	c.draw_circle(C, 118.0, Color(0.25, 0.23, 0.22))
	c.draw_circle(C, 112.0, Color(0.28, 0.26, 0.25).lerp(paste, _p))
	for i in range(pieces.size()):
		var a: float = float(i) * 1.9 + _p * 3.0
		var r: float = 40.0 + float(i % 3) * 22.0
		var sc: float = 2.2 * (1.0 - _p * 0.85)
		if sc > 0.3:
			draw_tex(c, str(pieces[i]), C + Vector2(cos(a), sin(a)) * r, sc, Color(1, 1, 1).lerp(paste, _p * 0.7))
	# mano del molcajete (tejolote) sigue el ratón
	var m: Vector2 = mouse()
	var d: Vector2 = m - C
	var hp: Vector2 = C + d.limit_length(80.0)
	c.draw_circle(hp + Vector2(4, 6), 30.0, Color(0, 0, 0, 0.25))
	c.draw_circle(hp, 30.0, Color(0.45, 0.42, 0.4))
	c.draw_circle(hp + Vector2(-8, -8), 10.0, Color(0.55, 0.52, 0.5))


func _paint_masa(c: Control) -> void:
	c.draw_rect(Rect2(C + Vector2(-330, -160), Vector2(660, 330)), Color(0.85, 0.65, 0.4))
	c.draw_rect(Rect2(C + Vector2(-330, -160), Vector2(660, 330)), Color(0.45, 0.28, 0.12), false, 4.0)
	for k in range(30):
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = k
		c.draw_circle(C + Vector2(r.randf_range(-300, 300), r.randf_range(-140, 140)), 2.0, Color(1, 1, 1, 0.6))
	var stretch: float = 1.0 + _anim * 0.35
	var w: float = 150.0 * stretch
	var h: float = 95.0 / stretch
	var off: float = _last_dir * _anim * 40.0
	var col: Color = Color(0.93, 0.85, 0.65).lerp(Color(0.96, 0.88, 0.7), _p)
	var pts: PackedVector2Array = PackedVector2Array()
	for k in range(40):
		var a: float = float(k) / 40.0 * TAU
		var bump: float = 1.0 + (1.0 - _p) * 0.12 * sin(a * 5.0 + 1.3)
		pts.append(C + Vector2(off, 0) + Vector2(cos(a) * w, sin(a) * h) * bump)
	c.draw_colored_polygon(pts, col)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.3), 3.0)
	c.draw_arc(C + Vector2(off - 30, -10), 50.0, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.5), 3.0)
	# grumos que desaparecen al amasar
	for i in range(pieces.size()):
		var a2: float = float(i) * 2.3
		if _p < 0.85:
			draw_tex(c, str(pieces[i]), C + Vector2(off, 0) + Vector2(cos(a2) * 80.0, sin(a2) * 40.0), 1.6 * (1.0 - _p), Color(1, 1, 1, 1.0 - _p))
	# manos
	for sgn in [-1.0, 1.0]:
		var hp: Vector2 = C + Vector2(off + sgn * (w * 0.75), -30)
		c.draw_circle(hp, 34.0, Color(0.9, 0.7, 0.55))
		c.draw_circle(hp, 34.0, Color(0.45, 0.3, 0.2, 0.6), false, 2.0)


func _paint_shaker(c: Control) -> void:
	var shake: float = sin(elapsed * 40.0) * 22.0 * _anim
	var base: Vector2 = C + Vector2(0, shake)
	# frasco
	var body: PackedVector2Array = PackedVector2Array([base + Vector2(-70, -110), base + Vector2(70, -110), base + Vector2(55, 150), base + Vector2(-55, 150)])
	c.draw_colored_polygon(body, Color(0.82, 0.85, 0.87))
	var frost: Color = Color(1, 1, 1, 0.15 + 0.6 * _p)
	c.draw_colored_polygon(body, frost)
	c.draw_polyline(body + PackedVector2Array([body[0]]), Color(0.35, 0.38, 0.4), 3.0)
	c.draw_rect(Rect2(base + Vector2(-80, -150), Vector2(160, 44)), Color(0.75, 0.78, 0.8))
	c.draw_rect(Rect2(base + Vector2(-30, -190), Vector2(60, 42)), Color(0.68, 0.7, 0.72))
	c.draw_line(base + Vector2(-50, -90), base + Vector2(-40, 130), Color(1, 1, 1, 0.7), 4.0)
	# gotas de condensación
	for k in range(int(_p * 14.0)):
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = k * 7 + 3
		c.draw_circle(base + Vector2(r.randf_range(-55, 55), r.randf_range(-90, 130)), 4.0, Color(0.85, 0.95, 1.0, 0.85))
	# hielo y fruta que saltan alrededor
	for i in range(pieces.size()):
		var a: float = float(i) * 1.7 + elapsed * 3.0
		draw_tex(c, str(pieces[i]), base + Vector2(cos(a) * 160.0, sin(a) * 60.0), 1.6, Color(1, 1, 1, 0.5 + 0.5 * _anim))
	text_c(c, "¡Agita fuerte!" if _p < 1.0 else "¡Bien frío!", C.x, C.y + 200, 22, Color(0.3, 0.15, 0.05))
