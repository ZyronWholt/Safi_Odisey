extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Horno en dos fases:
## 1) Programar temperatura y tiempo exactos (perillas). Emite progress(1) al encenderlo bien.
## 2) Hornear: el pan se dora; sácalo cuando suene la alarma y esté dorado (ni crudo ni quemado).

var bread_tex: String = "b_concha"
var bread_name: String = "conchas"
var target_temp: int = 180
var target_time: int = 20
var count: int = 6

const OVEN: Rect2 = Rect2(330, 200, 460, 300)
const BTN_MAIN: Rect2 = Rect2(880, 480, 220, 64)

var _phase: int = 0
var _temp: int = 150
var _time: int = 10
var _sel: int = 0
var _bake: float = 0.0
var _left: float = 0.0
var _alarm: bool = false


func _setup() -> void:
	if controls == "":
		controls = "← →: elegir perilla  -  ↑ ↓ o clic en + / −: ajustar  -  E: confirmar / sacar"


func _btn(dial: int, plus: bool) -> Rect2:
	var y: float = 230.0 + float(dial) * 130.0
	return Rect2(Vector2(1030 if plus else 870, y + 30), Vector2(60, 50))


func _tick(delta: float) -> void:
	if _phase == 1:
		var rate: float = 1.0 / (float(target_time) * 0.4)
		_bake += rate * delta
		_left = maxf(0.0, float(target_time) * (1.0 - _bake))
		if not _alarm and _bake >= 0.93:
			_alarm = true
			GastroSfx.play("ding")
			say("¡RIIING! Suena el temporizador: saca el pan ya.", UiKit.C_ACCENT)
		if _bake > 1.25:
			fail("¡Se quemó el pan! Hay que hornear otra charola.", OVEN.get_center() + Vector2(0, -170))
			_bake = 0.0
			_alarm = false


func _game_input(event: InputEvent) -> void:
	if is_click(event):
		var m: Vector2 = mouse()
		if _phase == 0:
			for d in range(2):
				if _btn(d, true).has_point(m):
					_sel = d
					_adjust(1)
				elif _btn(d, false).has_point(m):
					_sel = d
					_adjust(-1)
		if BTN_MAIN.has_point(m):
			_confirm()
		return
	if _phase == 0:
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
			_sel = 1 - _sel
			GastroSfx.play("click")
		elif event.is_action_pressed("move_up"):
			_adjust(1)
		elif event.is_action_pressed("move_down"):
			_adjust(-1)
	if event.is_action_pressed("interact"):
		_confirm()


func _adjust(d: int) -> void:
	GastroSfx.play("click")
	if _sel == 0:
		_temp = clampi(_temp + d * 10, 100, 250)
	else:
		_time = clampi(_time + d, 5, 45)


func _confirm() -> void:
	if _phase == 0:
		if _temp != target_temp:
			if _temp > target_temp:
				fail("Muy caliente: se dora por fuera y queda crudo por dentro.")
			else:
				fail("Muy poca temperatura: el pan queda pálido, seco y no crece bien.")
			return
		if _time != target_time:
			fail("Tiempo incorrecto: revisa la receta de %s." % bread_name)
			return
		good("Horno a %d °C por %d min. ¡Adentro las %s!" % [_temp, _time, bread_name])
		_phase = 1
		_bake = 0.0
		progress.emit(1)
	elif _phase == 1:
		if _bake < 0.85:
			fail("¡Todavía está crudo! Espera al temporizador.", OVEN.get_center() + Vector2(0, -170))
		elif _bake <= 1.1:
			_phase = 2
			win("¡Pan dorado y en su punto! Sale del horno.")
		else:
			fail("Se pasó de horno: quedó muy oscuro.", OVEN.get_center() + Vector2(0, -170))


func _bread_color() -> Color:
	var pale: Color = Color(1.0, 0.97, 0.88)
	var gold: Color = Color(1, 1, 1)
	var burnt: Color = Color(0.3, 0.2, 0.14)
	if _phase == 0:
		return pale
	if _bake < 1.0:
		return pale.lerp(gold, clampf(_bake, 0.0, 1.0)) * Color(1.0, 1.0 - 0.25 * (1.0 - _bake), 1.0 - 0.45 * (1.0 - _bake))
	return gold.lerp(burnt, clampf((_bake - 1.0) / 0.25, 0.0, 1.0))


func _paint(c: Control) -> void:
	# receta
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(160, 150)), Color(0.99, 0.97, 0.9))
	c.draw_rect(Rect2(AREA.position + Vector2(10, 10), Vector2(160, 150)), Color(0.6, 0.4, 0.2), false, 2.0)
	text(c, "RECETA", AREA.position + Vector2(22, 36), 16, Color(0.62, 0.17, 0.14))
	text(c, bread_name.capitalize(), AREA.position + Vector2(22, 62), 16, Color(0.3, 0.15, 0.05))
	text(c, "%d °C" % target_temp, AREA.position + Vector2(22, 92), 22, Color(0.3, 0.15, 0.05))
	text(c, "%d min" % target_time, AREA.position + Vector2(22, 124), 22, Color(0.3, 0.15, 0.05))
	# horno
	c.draw_rect(OVEN.grow(30), Color(0.62, 0.27, 0.18))
	for k in range(9):
		c.draw_line(Vector2(OVEN.position.x - 30, OVEN.position.y - 30 + k * 40), Vector2(OVEN.end.x + 30, OVEN.position.y - 30 + k * 40), Color(0.4, 0.15, 0.1), 2.0)
	c.draw_rect(OVEN, Color(0.12, 0.07, 0.05))
	var glow: float = 0.0 if _phase == 0 else 0.35 + 0.1 * sin(elapsed * 3.0)
	c.draw_rect(OVEN.grow(-8), Color(1.0, 0.45, 0.15, glow))
	c.draw_line(Vector2(OVEN.position.x + 10, OVEN.end.y - 70), Vector2(OVEN.end.x - 10, OVEN.end.y - 70), Color(0.6, 0.6, 0.62), 4.0)
	var bc: Color = _bread_color()
	for i in range(count):
		var p: Vector2 = Vector2(OVEN.position.x + 60 + (i % 3) * 170, OVEN.position.y + 90 + int(i / 3.0) * 110)
		if _phase == 1:
			p.y -= minf(_bake, 1.0) * 8.0
		draw_tex(c, bread_tex, p, 3.2, bc)
	if _phase == 1 and _bake > 0.5:
		for k in range(3):
			var sp: Vector2 = Vector2(OVEN.position.x + 100 + k * 130, OVEN.position.y + 40 - fmod(elapsed * 30.0 + k * 20.0, 40.0))
			c.draw_circle(sp, 10.0, Color(1, 1, 1, 0.2))
	# perillas o temporizador
	if _phase == 0:
		var labels: Array = ["TEMPERATURA", "TIEMPO"]
		var vals: Array = ["%d °C" % _temp, "%d min" % _time]
		for d in range(2):
			var y: float = 230.0 + float(d) * 130.0
			var r: Rect2 = Rect2(Vector2(860, y - 10), Vector2(240, 104))
			c.draw_rect(r, Color(0.98, 0.95, 0.88) if _sel != d else Color(1.0, 0.92, 0.7))
			c.draw_rect(r, Color(0.95, 0.55, 0.1) if _sel == d else Color(0.6, 0.4, 0.2), false, 4.0 if _sel == d else 2.0)
			text_c(c, str(labels[d]), r.get_center().x, y + 14, 16, Color(0.4, 0.2, 0.05))
			for plus in [false, true]:
				var b: Rect2 = _btn(d, plus)
				c.draw_rect(b, Color(0.62, 0.17, 0.14))
				text_c(c, "+" if plus else "−", b.get_center().x, b.get_center().y + 11, 30, Color(1, 1, 1))
			text_c(c, str(vals[d]), r.get_center().x, y + 66, 24, Color(0.2, 0.1, 0.05))
	else:
		c.draw_rect(Rect2(Vector2(860, 250), Vector2(240, 120)), Color(0.15, 0.1, 0.08))
		var col: Color = Color(1.0, 0.35, 0.25) if _alarm and int(elapsed * 6.0) % 2 == 0 else Color(1.0, 0.8, 0.3)
		text_c(c, "%02d:%02d" % [int(_left), int(fmod(_left, 1.0) * 60.0)], 980, 330, 44, col)
		text_c(c, "Temporizador", 980, 395, 16, Color(0.4, 0.2, 0.05))
		bar(c, Rect2(Vector2(330, 560), Vector2(460, 24)), _bake / 1.25, Color(0.85, 0.55, 0.2), "Dorado")
		c.draw_line(Vector2(330 + 460 * 0.85 / 1.25, 554), Vector2(330 + 460 * 0.85 / 1.25, 590), Color(0.2, 0.5, 0.15), 3.0)
		c.draw_line(Vector2(330 + 460 * 1.1 / 1.25, 554), Vector2(330 + 460 * 1.1 / 1.25, 590), Color(0.7, 0.15, 0.1), 3.0)
	c.draw_rect(BTN_MAIN, Color(0.3, 0.55, 0.25) if _phase == 0 else Color(0.62, 0.17, 0.14))
	c.draw_rect(BTN_MAIN, Color(0.15, 0.1, 0.05), false, 3.0)
	text_c(c, "ENCENDER (E)" if _phase == 0 else "SACAR PAN (E)", BTN_MAIN.get_center().x, BTN_MAIN.get_center().y + 9, 22, Color(1, 1, 1), true)
