extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Controlar el fuego: mantén presionado para subir la flama y suelta para bajarla.
## La comida solo se cocina dentro de la zona verde; arriba se quema. Si stir=true,
## aparecen avisos de "¡Remueve!" que hay que atender con R (o clic en el botón).

var vessel: String = "olla"     # olla | sarten | freidora | parrilla | horno | cazuela
var food: Array = []           # texturas que se ven dentro
var band_lo: float = 0.45
var band_hi: float = 0.7
var temp_label: String = ""
var cook_time: float = 10.0
var stir: bool = false
var liquid: Color = Color(0.55, 0.78, 0.92)

var _temp: float = 0.2
var _cook: float = 0.0
var _burn: float = 0.0
var _hold: bool = false
var _stir_t: float = 4.0
var _stir_need: float = 0.0
var _gust_t: float = 6.0
var _gust: float = 0.0
var _stir_anim: float = 0.0
var _bubbles: Array = []

const C: Vector2 = Vector2(540, 375)
const STIR_BTN: Rect2 = Rect2(900, 470, 200, 60)


func _setup() -> void:
	if controls == "":
		controls = "Mantén E / Espacio / clic: subir el fuego" + ("  -  R o botón: remover" if stir else "")


func _tick(delta: float) -> void:
	var holding: bool = _hold or Input.is_action_pressed("interact")
	if holding:
		_temp += 0.32 * delta
	else:
		_temp -= 0.2 * delta
	# corrientes de aire / cambios de flama
	_gust_t -= delta
	if _gust_t <= 0.0:
		_gust_t = randf_range(4.0, 7.0)
		_gust = randf_range(-0.25, 0.25)
		say("¡La flama cambió sola! Corrige el fuego." if _gust > 0.0 else "¡Bajó la flama! Sube el fuego.", UiKit.C_INFO)
	_temp += _gust * delta
	_gust = move_toward(_gust, 0.0, delta * 0.12)
	_temp = clampf(_temp, 0.0, 1.0)
	if _temp >= band_lo and _temp <= band_hi:
		_cook += delta / cook_time
	elif _temp > band_hi:
		_burn += delta * (0.35 + (_temp - band_hi) * 2.0)
		if _burn >= 1.0:
			_burn = 0.0
			_cook = maxf(0.0, _cook - 0.3)
			fail("¡Se quemó! Demasiado fuego: perdiste parte de la cocción.", C + Vector2(0, -150))
	else:
		_burn = maxf(0.0, _burn - delta * 0.2)
	if stir:
		if _stir_need > 0.0:
			_stir_need -= delta
			if _stir_need <= 0.0:
				_cook = maxf(0.0, _cook - 0.15)
				fail("¡Se pegó al fondo! Hay que remover a tiempo.", C + Vector2(0, -150))
				_stir_t = randf_range(3.0, 5.0)
		else:
			_stir_t -= delta
			if _stir_t <= 0.0:
				_stir_need = 2.6
				GastroSfx.play("ding")
	_stir_anim = maxf(0.0, _stir_anim - delta * 2.0)
	if randf() < _temp * 0.5:
		_bubbles.append({"pos": C + Vector2(randf_range(-110, 110), randf_range(-30, 10)), "t": 0.0})
	for b in _bubbles:
		b["t"] = float(b["t"]) + delta
	_bubbles = _bubbles.filter(func(b): return float(b["t"]) < 0.6)
	if _cook >= 1.0:
		win("¡Cocción perfecta!")


func _game_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and stir and STIR_BTN.has_point(mouse()):
			_do_stir()
		else:
			_hold = mb.pressed
	elif event.is_action_pressed("stir"):
		_do_stir()


func _do_stir() -> void:
	if not stir:
		return
	_stir_anim = 1.0
	GastroSfx.play("splash")
	if _stir_need > 0.0:
		_stir_need = 0.0
		_stir_t = randf_range(3.0, 5.5)
		good("¡Bien removido!", C + Vector2(0, -150), "")


func _paint(c: Control) -> void:
	text(c, temp_label, AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	# estufa vista desde arriba
	c.draw_rect(Rect2(C + Vector2(-200, -170), Vector2(400, 340)), Color(0.22, 0.22, 0.25))
	c.draw_rect(Rect2(C + Vector2(-200, -170), Vector2(400, 340)), Color(0.1, 0.1, 0.1), false, 3.0)
	if vessel != "horno" and vessel != "parrilla":
		# corona de flamas alrededor del recipiente
		var n: int = 18
		var fh: float = 8.0 + _temp * 34.0
		for k in range(n):
			var a: float = float(k) / float(n) * TAU + sin(elapsed * 3.0) * 0.05
			var dir: Vector2 = Vector2(cos(a), sin(a))
			var side: Vector2 = Vector2(-dir.y, dir.x)
			var base: Vector2 = C + dir * 127.0
			var hh: float = fh * (0.75 + 0.25 * sin(elapsed * 12.0 + float(k) * 1.7))
			c.draw_colored_polygon(PackedVector2Array([base - side * 9.0, base + dir * hh, base + side * 9.0]), Color(0.35, 0.55, 1.0, 0.9) if _temp < 0.35 else Color(1.0, 0.5, 0.12, 0.95))
			c.draw_colored_polygon(PackedVector2Array([base - side * 4.0, base + dir * hh * 0.55, base + side * 4.0]), Color(1.0, 0.92, 0.5))
	match vessel:
		"sarten":
			c.draw_rect(Rect2(C + Vector2(110, -12), Vector2(150, 24)), Color(0.18, 0.1, 0.06))
			c.draw_circle(C, 125.0, Color(0.2, 0.2, 0.22))
			c.draw_circle(C, 108.0, Color(0.32, 0.32, 0.35))
			c.draw_circle(C + Vector2(-20, -20), 60.0, Color(0.85, 0.7, 0.3, 0.25))
		"parrilla":
			c.draw_rect(Rect2(C + Vector2(-160, -130), Vector2(320, 260)), Color(0.12, 0.12, 0.14))
			flame(c, C + Vector2(0, 120), 300.0, 20.0 + _temp * 120.0, elapsed)
			for k in range(12):
				c.draw_line(C + Vector2(-150, -120 + k * 22), C + Vector2(150, -120 + k * 22), Color(0.55, 0.55, 0.6), 5.0)
		"horno":
			c.draw_rect(Rect2(C + Vector2(-180, -150), Vector2(360, 300)), Color(0.6, 0.62, 0.65))
			c.draw_rect(Rect2(C + Vector2(-150, -115), Vector2(300, 220)), Color(0.15, 0.1, 0.08))
			c.draw_rect(Rect2(C + Vector2(-140, -105), Vector2(280, 200)), Color(1.0, 0.45, 0.15, 0.2 + _temp * 0.6))
			for k in range(5):
				c.draw_line(C + Vector2(-130 + k * 65, 95), C + Vector2(-130 + k * 65 + 40, 95), Color(1.0, 0.4 + _temp * 0.4, 0.1), 4.0)
		_:
			var rim: Color = Color(0.7, 0.36, 0.18) if vessel == "cazuela" else Color(0.62, 0.64, 0.67)
			c.draw_rect(Rect2(C + Vector2(-150, -14), Vector2(300, 28)), rim.darkened(0.3))
			c.draw_circle(C, 125.0, rim)
			c.draw_circle(C, 110.0, liquid if liquid.a > 0.0 else rim.darkened(0.2))
			c.draw_circle(C + Vector2(-30, -30), 40.0, Color(1, 1, 1, 0.08))
	# comida dentro
	for i in range(food.size()):
		var ang: float = float(i) * 2.4 + _stir_anim * 4.0
		var p: Vector2 = C + Vector2(cos(ang), sin(ang)) * (25.0 + 30.0 * float(i % 3))
		p.y += sin(elapsed * (4.0 + _temp * 10.0) + float(i)) * _temp * 5.0
		var cooked: Color = Color(1, 1, 1).lerp(Color(0.85, 0.65, 0.45), clampf(_cook, 0.0, 1.0))
		if _burn > 0.6:
			cooked = cooked.lerp(Color(0.3, 0.2, 0.15), (_burn - 0.6) * 2.0)
		draw_tex(c, str(food[i]), p, 2.6, cooked)
	for b in _bubbles:
		var t: float = float(b["t"])
		c.draw_arc(Vector2(b["pos"]) + Vector2(0, -t * 40.0), 6.0 + t * 6.0, 0, TAU, 12, Color(1, 1, 1, 0.8 - t), 2.0)
	if _burn > 0.3:
		for k in range(4):
			var sp: Vector2 = C + Vector2(-60 + k * 40, -20 - fmod(elapsed * 40.0 + k * 20.0, 80.0))
			c.draw_circle(sp, 14.0, Color(0.2, 0.2, 0.2, 0.35 * _burn))
	# termómetro
	var th: Rect2 = Rect2(Vector2(880, 180), Vector2(46, 260))
	c.draw_rect(th, Color(0.25, 0.15, 0.1))
	c.draw_rect(Rect2(Vector2(th.position.x, th.end.y - th.size.y * band_hi), Vector2(th.size.x, th.size.y * (band_hi - band_lo))), Color(0.35, 0.75, 0.3, 0.7))
	c.draw_rect(Rect2(Vector2(th.position.x, th.position.y), Vector2(th.size.x, th.size.y * (1.0 - band_hi))), Color(0.85, 0.25, 0.15, 0.4))
	var ty: float = th.end.y - th.size.y * _temp
	c.draw_rect(Rect2(Vector2(th.position.x - 10, ty - 4), Vector2(th.size.x + 20, 8)), Color(1, 1, 1))
	c.draw_rect(th, Color(0.1, 0.05, 0.02), false, 3.0)
	text(c, "FUEGO", Vector2(872, 170), 16, Color(0.4, 0.2, 0.05))
	text(c, "Quemado", Vector2(940, 200), 14, Color(0.7, 0.2, 0.1))
	text(c, "Cocción", Vector2(940, th.end.y - th.size.y * (band_lo + band_hi) / 2.0 + 5), 14, Color(0.2, 0.5, 0.15))
	bar(c, Rect2(Vector2(160, 562), Vector2(560, 26)), _cook, Color(0.45, 0.8, 0.35), "Cocción %d%%" % int(_cook * 100.0))
	bar(c, Rect2(Vector2(780, 560), Vector2(300, 26)), _burn, Color(0.9, 0.3, 0.15), "Riesgo de quemado")
	if stir:
		var col: Color = Color(0.85, 0.5, 0.2) if _stir_need <= 0.0 else Color(1.0, 0.3, 0.2).lerp(Color(1, 0.85, 0.2), 0.5 + 0.5 * sin(elapsed * 14.0))
		c.draw_rect(STIR_BTN, col)
		c.draw_rect(STIR_BTN, Color(0.3, 0.15, 0.05), false, 3.0)
		text_c(c, "REMOVER (R)", STIR_BTN.get_center().x, STIR_BTN.get_center().y + 8, 20, Color(1, 1, 1), true)
		if _stir_need > 0.0:
			text_c(c, "¡REMUEVE!", C.x, C.y - 140, 30, Color(1, 0.85, 0.2), true)
