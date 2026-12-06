extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Tostar en el comal: cada ingrediente se va dorando a su propio ritmo. Retíralo (clic o
## tecla 1-6) cuando su anillo se ponga dorado. Antes queda crudo; después se quema y amarga.

var pool: Array = []          # texturas que van saliendo
var needed: int = 10
var window_lo: float = 0.55
var window_hi: float = 0.8

const COMAL_C: Vector2 = Vector2(520, 395)
const SLOTS: Array = [Vector2(-120, -60), Vector2(0, -85), Vector2(120, -60), Vector2(-120, 60), Vector2(0, 85), Vector2(120, 60)]

var _slots: Array = []
var _ok: int = 0
var _bowl: Array = []
var _smoke: Array = []


func _setup() -> void:
	if controls == "":
		controls = "Clic sobre el ingrediente o teclas 1-6: retirarlo del comal"
	for i in range(SLOTS.size()):
		_slots.append({"tex": "", "lvl": 0.0, "rate": 0.0, "delay": 0.3 + float(i) * 0.5})


func _tick(delta: float) -> void:
	for i in range(_slots.size()):
		var s: Dictionary = _slots[i]
		if str(s["tex"]) == "":
			s["delay"] = float(s["delay"]) - delta
			if float(s["delay"]) <= 0.0:
				s["tex"] = pool[randi() % pool.size()]
				s["lvl"] = 0.0
				s["rate"] = randf_range(0.1, 0.2) * (1.0 + 0.04 * float(_ok))
				GastroSfx.play("sizzle")
		else:
			s["lvl"] = float(s["lvl"]) + float(s["rate"]) * delta
			if float(s["lvl"]) >= 1.05:
				var p: Vector2 = COMAL_C + Vector2(SLOTS[i])
				fail("¡Se quemó en el comal! Un chile quemado amarga el mole.", p + Vector2(0, -50))
				_smoke.append({"pos": p, "t": 0.0})
				s["tex"] = ""
				s["delay"] = 1.0
	for sm in _smoke:
		sm["t"] = float(sm["t"]) + delta
	_smoke = _smoke.filter(func(sm): return float(sm["t"]) < 1.2)


func _game_input(event: InputEvent) -> void:
	if is_click(event):
		var m: Vector2 = mouse()
		for i in range(SLOTS.size()):
			if (COMAL_C + Vector2(SLOTS[i])).distance_to(m) < 55.0:
				_take(i)
				return
	var ke: InputEventKey = event as InputEventKey
	if ke != null and ke.pressed and not ke.echo:
		var idx: int = int(ke.keycode) - int(KEY_1)
		if idx >= 0 and idx < SLOTS.size():
			_take(idx)


func _take(i: int) -> void:
	var s: Dictionary = _slots[i]
	if str(s["tex"]) == "":
		return
	var p: Vector2 = COMAL_C + Vector2(SLOTS[i])
	var lvl: float = float(s["lvl"])
	if lvl < window_lo:
		fail("Todavía está crudo: espera a que el anillo se ponga dorado.", p + Vector2(0, -50))
		return
	if lvl <= window_hi:
		_ok += 1
		_bowl.append(s["tex"])
		good("¡Tostado perfecto! Suelta su aroma sin amargar.", p + Vector2(0, -50), "pop")
	else:
		fail("Se pasó de tostado: casi se quema.", p + Vector2(0, -50))
	s["tex"] = ""
	s["delay"] = randf_range(0.4, 1.0)
	if _ok >= needed:
		win("¡Ingredientes tostados en su punto!")


func _paint(c: Control) -> void:
	text(c, "Tostados en su punto: %d / %d" % [_ok, needed], AREA.position + Vector2(16, 32), 20, Color(0.3, 0.15, 0.05))
	# brasas y comal
	flame(c, COMAL_C + Vector2(0, 198), 320.0, 26.0, elapsed)
	c.draw_circle(COMAL_C + Vector2(0, 10), 184.0, Color(0, 0, 0, 0.18))
	c.draw_circle(COMAL_C, 180.0, Color(0.16, 0.14, 0.13))
	c.draw_circle(COMAL_C, 168.0, Color(0.24, 0.21, 0.2))
	for i in range(_slots.size()):
		var s: Dictionary = _slots[i]
		var p: Vector2 = COMAL_C + Vector2(SLOTS[i])
		text_c(c, str(i + 1), p.x - 58, p.y - 40, 16, Color(0.9, 0.8, 0.6))
		if str(s["tex"]) == "":
			continue
		var lvl: float = float(s["lvl"])
		var mod: Color = Color(1, 1, 1).lerp(Color(0.72, 0.5, 0.3), clampf(lvl / window_hi, 0.0, 1.0))
		if lvl > window_hi:
			mod = mod.lerp(Color(0.15, 0.1, 0.08), clampf((lvl - window_hi) / 0.25, 0.0, 1.0))
		draw_tex(c, str(s["tex"]), p + Vector2(0, sin(elapsed * 6.0 + float(i)) * 1.5), 3.0, mod)
		# anillo indicador
		var ring: Color = Color(0.7, 0.7, 0.7, 0.6)
		if lvl >= window_lo and lvl <= window_hi:
			ring = Color(1.0, 0.82, 0.2, 0.75 + 0.25 * sin(elapsed * 12.0))
		elif lvl > window_hi:
			ring = Color(0.9, 0.2, 0.1, 0.9)
		c.draw_arc(p, 50.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(lvl, 0.0, 1.0), 40, ring, 6.0)
		if lvl > 0.5:
			for k in range(2):
				var sp: Vector2 = p + Vector2(-10 + k * 20, -40 - fmod(elapsed * 30.0 + k * 15.0, 40.0))
				c.draw_circle(sp, 6.0, Color(1, 1, 1, 0.25))
	for sm in _smoke:
		var t: float = float(sm["t"])
		c.draw_circle(Vector2(sm["pos"]) + Vector2(0, -t * 60.0), 20.0 + t * 20.0, Color(0.15, 0.15, 0.15, 0.6 * (1.2 - t)))
	# cazo con lo tostado
	c.draw_circle(Vector2(980, 470), 80.0, Color(0.7, 0.36, 0.18))
	c.draw_circle(Vector2(980, 470), 66.0, Color(0.45, 0.2, 0.1))
	for i in range(_bowl.size()):
		var a: float = float(i) * 2.2
		draw_tex(c, str(_bowl[i]), Vector2(980, 470) + Vector2(cos(a), sin(a)) * (12.0 + float(i % 3) * 14.0), 1.5, Color(0.8, 0.62, 0.45))
	text_c(c, "Cazo", 980, 575, 16, Color(0.4, 0.2, 0.05))
	# leyenda
	c.draw_arc(Vector2(940, 250), 14.0, 0, TAU, 20, Color(1.0, 0.82, 0.2), 5.0)
	text(c, "= ¡retíralo!", Vector2(962, 256), 16, Color(0.4, 0.2, 0.05))
	c.draw_arc(Vector2(940, 290), 14.0, 0, TAU, 20, Color(0.9, 0.2, 0.1), 5.0)
	text(c, "= se quema", Vector2(962, 296), 16, Color(0.6, 0.15, 0.05))
