extends "res://Mision_Gastronomia/gastronomia/scripts/core/minigames/MiniGame.gd"
## Cortar: el cuchillo se mueve sobre el alimento; presiona en el momento justo para cortar
## sobre cada guía punteada. Cada tipo de corte cambia el número de guías y la precisión.
## rounds: [{tex, name, color, cut}]  cut: "juliana" | "brunoise" | "bastones" | "rodajas" | "porciones"

const CUTS: Dictionary = {
	"juliana": {"marks": 8, "tol": 13.0, "speed": 330.0, "desc": "tiras muy delgadas y largas (1-2 mm)"},
	"brunoise": {"marks": 6, "tol": 15.0, "speed": 300.0, "desc": "cubitos pequeños de 2-3 mm (primero tiras, luego cubos)"},
	"bastones": {"marks": 4, "tol": 20.0, "speed": 280.0, "desc": "bastones gruesos de 1 cm, como papas a la francesa"},
	"rodajas": {"marks": 6, "tol": 18.0, "speed": 300.0, "desc": "discos o ruedas del mismo grosor"},
	"porciones": {"marks": 5, "tol": 18.0, "speed": 280.0, "desc": "porciones iguales de masa (mismo peso = mismo horneado)"},
}
const X0: float = 280.0
const X1: float = 900.0
const FOOD_Y: float = 445.0

var rounds: Array = []

var _round: int = 0
var _phase: int = 0
var _marks: Array = []
var _cut: Array = []
var _kx: float = X0
var _kdir: float = 1.0
var _chop_t: float = 0.0
var _wait: float = 0.0
var _gap: float = 0.0


func _setup() -> void:
	if controls == "":
		controls = "E / Espacio / clic: cortar"
	_start()


func _cfg() -> Dictionary:
	return CUTS[str(rounds[mini(_round, rounds.size() - 1)]["cut"])]


func _start() -> void:
	var n: int = int(_cfg()["marks"])
	_marks.clear()
	_cut.clear()
	for k in range(n):
		_marks.append(X0 + (X1 - X0) * float(k + 1) / float(n + 1))
		_cut.append(false)
	_kx = X0 - 30.0
	_kdir = 1.0
	_gap = 0.0


func _tick(delta: float) -> void:
	_chop_t = maxf(0.0, _chop_t - delta * 4.0)
	if _wait > 0.0:
		_gap = minf(1.0, _gap + delta * 2.0)
		_wait -= delta
		if _wait <= 0.0:
			if str(rounds[_round]["cut"]) == "brunoise" and _phase == 0:
				_phase = 1
				say("Ahora gira las tiras y córtalas en cubitos.", UiKit.C_INFO)
				_start()
			else:
				_phase = 0
				_round += 1
				if _round >= rounds.size():
					win("¡Todos los cortes listos!")
				else:
					_start()
		return
	var sp: float = float(_cfg()["speed"]) * (1.0 + 0.12 * float(_round))
	_kx += _kdir * sp * delta
	if _kx > X1 + 30.0:
		_kdir = -1.0
	elif _kx < X0 - 30.0:
		_kdir = 1.0


func _game_input(event: InputEvent) -> void:
	if _wait > 0.0:
		return
	if event.is_action_pressed("interact") or is_click(event):
		_chop()


func _chop() -> void:
	_chop_t = 1.0
	GastroSfx.play("chop")
	var best: int = -1
	var bd: float = 1.0e9
	for k in range(_marks.size()):
		if not _cut[k]:
			var d: float = absf(float(_marks[k]) - _kx)
			if d < bd:
				bd = d
				best = k
	if best >= 0 and bd <= float(_cfg()["tol"]):
		_cut[best] = true
		floater("¡Corte!", Vector2(float(_marks[best]), FOOD_Y - 90), UiKit.C_GOOD)
		if not _cut.has(false):
			var r: Dictionary = rounds[_round]
			if not (str(r["cut"]) == "brunoise" and _phase == 0):
				good("%s en %s: %s." % [str(r["name"]), str(r["cut"]), str(_cfg()["desc"])])
			_wait = 1.6
	else:
		fail("Corte disparejo: espera a que el cuchillo esté sobre la guía.", Vector2(_kx, FOOD_Y - 90))


func _paint(c: Control) -> void:
	var r: Dictionary = rounds[mini(_round, rounds.size() - 1)]
	text(c, "Corte %d de %d:  %s  →  %s" % [mini(_round + 1, rounds.size()), rounds.size(), str(r["name"]).to_upper(), str(r["cut"]).to_upper()], AREA.position + Vector2(16, 32), 22, Color(0.3, 0.15, 0.05))
	text(c, str(_cfg()["desc"]), AREA.position + Vector2(16, 58), 16, Color(0.5, 0.3, 0.15))
	draw_tex(c, str(r["tex"]), AREA.position + Vector2(930, 50), 2.0)
	# tabla de picar
	c.draw_rect(Rect2(Vector2(X0 - 90, FOOD_Y - 100), Vector2(X1 - X0 + 180, 200)), Color(0.85, 0.65, 0.4))
	c.draw_rect(Rect2(Vector2(X0 - 90, FOOD_Y - 100), Vector2(X1 - X0 + 180, 200)), Color(0.45, 0.28, 0.12), false, 4.0)
	for k in range(5):
		c.draw_line(Vector2(X0 - 80, FOOD_Y - 80 + k * 38), Vector2(X1 + 80, FOOD_Y - 92 + k * 38), Color(0.75, 0.55, 0.32), 2.0)
	var col: Color = Color(str(r.get("color", "#e8a050")))
	var h: float = 90.0 if _phase == 0 else 60.0
	# piezas entre cortes (se separan al terminar)
	var edges: Array = [X0]
	for k in range(_marks.size()):
		if _cut[k]:
			edges.append(_marks[k])
	edges.append(X1)
	for k in range(edges.size() - 1):
		var off: float = (float(k) - float(edges.size() - 2) / 2.0) * 10.0 * _gap
		var a: float = float(edges[k]) + 2.0 + off
		var b: float = float(edges[k + 1]) - 2.0 + off
		var rr: Rect2 = Rect2(Vector2(a, FOOD_Y - h / 2.0), Vector2(maxf(2.0, b - a), h))
		c.draw_rect(rr, col)
		c.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 10)), col.lightened(0.25))
		c.draw_rect(rr, col.darkened(0.45), false, 2.0)
		if _phase == 1:
			for q in range(1, 3):
				c.draw_line(Vector2(a, FOOD_Y - h / 2.0 + h * q / 3.0), Vector2(b, FOOD_Y - h / 2.0 + h * q / 3.0), col.darkened(0.3), 1.0)
	# guías
	for k in range(_marks.size()):
		if not _cut[k]:
			var x: float = float(_marks[k])
			c.draw_dashed_line(Vector2(x, FOOD_Y - h / 2.0 - 16), Vector2(x, FOOD_Y + h / 2.0 + 16), Color(0.2, 0.45, 0.9), 3.0, 7.0)
	# cuchillo
	var drop: float = sin(_chop_t * PI) * 70.0
	var tip: float = FOOD_Y - 70.0 + drop
	var blade: PackedVector2Array = PackedVector2Array([
		Vector2(_kx - 3, tip - 108), Vector2(_kx + 26, tip - 108), Vector2(_kx + 30, tip - 40), Vector2(_kx + 2, tip + 4), Vector2(_kx - 3, tip)])
	c.draw_colored_polygon(blade, Color(0.85, 0.88, 0.9))
	c.draw_polyline(blade + PackedVector2Array([blade[0]]), Color(0.25, 0.25, 0.3), 2.0)
	c.draw_line(Vector2(_kx - 1, tip - 105), Vector2(_kx - 1, tip), Color(1, 1, 1), 2.0)
	c.draw_rect(Rect2(Vector2(_kx - 2, tip - 150), Vector2(28, 42)), Color(0.18, 0.1, 0.06))
	c.draw_circle(Vector2(_kx + 12, tip - 138), 3.0, Color(0.8, 0.8, 0.8))
	c.draw_circle(Vector2(_kx + 12, tip - 128), 3.0, Color(0.8, 0.8, 0.8))
	c.draw_line(Vector2(_kx, FOOD_Y + h / 2.0 + 20), Vector2(_kx, FOOD_Y + h / 2.0 + 34), Color(0.9, 0.3, 0.2), 4.0)
