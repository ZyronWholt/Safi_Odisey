extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Fermentación: la masa crece con el tiempo (el reloj va acelerado). Ciérrale la ventana
## cuando entre aire frío (frena la levadura) y presiona "¡Lista!" cuando haya doblado su tamaño.

const C: Vector2 = Vector2(540, 420)
const WIN_RECT: Rect2 = Rect2(880, 190, 200, 150)
const READY_BTN: Rect2 = Rect2(880, 470, 200, 64)
const LO: float = 1.9
const HI: float = 2.2

var _vol: float = 1.0
var _minutes: float = 0.0
var _cold: bool = false
var _cold_t: float = 5.0
var _rate: float = 0.075


func _setup() -> void:
	if controls == "":
		controls = "Clic en la ventana o W: cerrarla  -  E / clic en \"¡Lista!\": la masa ya dobló su tamaño"


func _tick(delta: float) -> void:
	var r: float = _rate * (0.25 if _cold else 1.0)
	_vol += r * delta * (1.0 + 0.2 * sin(elapsed))
	_minutes += delta * (6.0 if not _cold else 4.0)
	_cold_t -= delta
	if not _cold and _cold_t <= 0.0 and _vol < LO:
		_cold = true
		GastroSfx.play("ding")
		say("¡Se abrió la ventana! El aire frío frena la fermentación.", UiKit.C_INFO)
	if _vol > 2.45:
		fail("¡Se pasó de fermentación y la masa se bajó! Hay que dejarla subir otra vez.", C + Vector2(0, -220))
		_vol = 1.6


func _game_input(event: InputEvent) -> void:
	if is_click(event):
		var m: Vector2 = mouse()
		if WIN_RECT.has_point(m):
			_close_window()
		elif READY_BTN.has_point(m):
			_ready_check()
	elif event.is_action_pressed("move_up"):
		_close_window()
	elif event.is_action_pressed("interact"):
		_ready_check()


func _close_window() -> void:
	if _cold:
		_cold = false
		_cold_t = randf_range(4.0, 7.0)
		good("Ventana cerrada: la levadura trabaja mejor en un lugar tibio (25-30 °C).", Vector2(-1, -1), "click")


func _ready_check() -> void:
	if _vol < LO:
		fail("Aún no dobla su tamaño: le falta fermentar.", C + Vector2(0, -220))
	elif _vol <= HI:
		win("¡Masa en su punto! Dobló su volumen en %d minutos." % int(_minutes))
	else:
		fail("Se pasó un poco...", C + Vector2(0, -220))


func _paint(c: Control) -> void:
	text(c, "Tiempo de reposo: %d min" % int(_minutes), AREA.position + Vector2(16, 32), 22, Color(0.3, 0.15, 0.05))
	text(c, "Volumen: x%.1f" % _vol, AREA.position + Vector2(16, 62), 20, Color(0.5, 0.3, 0.1))
	# tazón de vidrio con marcas
	var bowl_top: float = C.y - 170.0
	c.draw_rect(Rect2(Vector2(C.x - 200, bowl_top), Vector2(400, 260)), Color(0.85, 0.93, 0.97, 0.45))
	var unit: float = 70.0
	var base_y: float = C.y + 90.0
	var y_lo: float = base_y - unit * LO
	var y_hi: float = base_y - unit * HI
	c.draw_rect(Rect2(Vector2(C.x - 200, y_hi), Vector2(400, y_lo - y_hi)), Color(0.35, 0.8, 0.3, 0.25))
	c.draw_dashed_line(Vector2(C.x - 200, y_lo), Vector2(C.x + 200, y_lo), Color(0.2, 0.5, 0.15), 3.0, 10.0)
	c.draw_dashed_line(Vector2(C.x - 200, y_hi), Vector2(C.x + 200, y_hi), Color(0.2, 0.5, 0.15), 3.0, 10.0)
	text(c, "Doble", Vector2(C.x + 210, (y_lo + y_hi) / 2.0 + 6), 18, Color(0.2, 0.5, 0.15))
	c.draw_dashed_line(Vector2(C.x - 200, base_y - unit), Vector2(C.x + 200, base_y - unit), Color(0.5, 0.4, 0.3), 2.0, 6.0)
	text(c, "Inicio", Vector2(C.x + 210, base_y - unit + 6), 16, Color(0.5, 0.4, 0.3))
	# masa (domo)
	var hh: float = unit * _vol
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(C.x - 190, base_y))
	for k in range(21):
		var t: float = float(k) / 20.0
		var x: float = C.x - 190 + 380 * t
		pts.append(Vector2(x, base_y - hh * (0.75 + 0.25 * sin(t * PI))))
	pts.append(Vector2(C.x + 190, base_y))
	c.draw_colored_polygon(pts, Color(0.95, 0.87, 0.68))
	c.draw_polyline(pts, Color(0.7, 0.55, 0.35), 3.0)
	for k in range(8):
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = k
		c.draw_circle(Vector2(C.x + r.randf_range(-150, 150), base_y - r.randf_range(10, hh * 0.7)), 3.0 + _vol, Color(0.85, 0.75, 0.55))
	c.draw_rect(Rect2(Vector2(C.x - 200, bowl_top), Vector2(400, 260)), Color(0.5, 0.6, 0.65), false, 4.0)
	c.draw_rect(Rect2(Vector2(C.x - 220, base_y), Vector2(440, 18)), Color(0.55, 0.36, 0.2))
	# ventana
	c.draw_rect(WIN_RECT, Color(0.45, 0.28, 0.12))
	var glass: Rect2 = WIN_RECT.grow(-10)
	c.draw_rect(glass, Color(0.75, 0.9, 1.0) if not _cold else Color(0.6, 0.8, 1.0))
	if _cold:
		c.draw_rect(Rect2(glass.position, Vector2(glass.size.x * 0.35, glass.size.y)), Color(0.45, 0.28, 0.12))
		for k in range(4):
			var y: float = glass.position.y + 20 + k * 30 + sin(elapsed * 5.0 + k) * 6.0
			var x0: float = glass.position.x + glass.size.x * 0.4 + fmod(elapsed * 120.0 + k * 40.0, glass.size.x * 0.6)
			c.draw_line(Vector2(x0, y), Vector2(x0 - 40, y), Color(1, 1, 1, 0.9), 3.0)
		text_c(c, "¡CIERRA LA VENTANA!", WIN_RECT.get_center().x, WIN_RECT.end.y + 26, 16, Color(0.7, 0.15, 0.1))
	else:
		c.draw_line(Vector2(glass.get_center().x, glass.position.y), Vector2(glass.get_center().x, glass.end.y), Color(0.45, 0.28, 0.12), 6.0)
		text_c(c, "Ventana cerrada", WIN_RECT.get_center().x, WIN_RECT.end.y + 26, 16, Color(0.2, 0.5, 0.15))
	# botón ¡Lista!
	c.draw_rect(READY_BTN, Color(0.3, 0.55, 0.25))
	c.draw_rect(READY_BTN, Color(0.15, 0.3, 0.1), false, 3.0)
	text_c(c, "¡LISTA! (E)", READY_BTN.get_center().x, READY_BTN.get_center().y + 9, 24, Color(1, 1, 1), true)
