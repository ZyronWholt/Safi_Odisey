extends Control
## Base de todos los minijuegos de cocina.
## - Se agrega a hud.overlay mediante LevelBase.run_game(juego).
## - Emite finished(errores) al terminar, o finished(-1) si el jugador cancela con Esc.
## - Las subclases sobrescriben _setup(), _tick(delta), _game_input(event) y _paint(c).
##   _paint dibuja sobre el lienzo "stage" (c) que está encima del panel.

signal finished(result)
@warning_ignore("unused_signal")
signal progress(stage)

const UiKit = preload("res://Misiones/gastronomia/scripts/core/UiKit.gd")
const AREA: Rect2 = Rect2(140, 150, 1000, 450)

var title: String = ""
var instruction: String = ""
var controls: String = ""
var mistakes: int = 0
var done: bool = false
var elapsed: float = 0.0

var stage: Control = null
var _armed_at: int = 0
var _feedback: Label = null
var _feedback_tween: Tween = null
var _floaters: Array = []
var _font: Font = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font
	_armed_at = Time.get_ticks_msec() + 250
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.08, 0.04, 0.02, 0.78)))
	add_child(UiKit.panel(Vector2(110, 36), Vector2(1060, 650), UiKit.C_PANEL, UiKit.C_BORDER))
	# mantel a cuadros de fondo del área de juego
	var cloth: Control = Control.new()
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloth.size = Vector2(1280, 720)
	cloth.draw.connect(_draw_cloth.bind(cloth))
	add_child(cloth)
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = Vector2(1280, 720)
	stage.draw.connect(_on_stage_draw)
	add_child(stage)
	var t: Label = UiKit.outlined(UiKit.label(title, 26, UiKit.C_ACCENT), 4)
	t.position = Vector2(140, 48)
	add_child(t)
	var ins: Label = UiKit.wrap(UiKit.label(instruction, 17), 1000)
	ins.position = Vector2(140, 88)
	add_child(ins)
	_feedback = UiKit.outlined(UiKit.label("", 20), 5)
	_feedback.position = Vector2(140, 606)
	_feedback.size = Vector2(1000, 30)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_feedback)
	_setup()
	var hint: Label = UiKit.label(controls + ("  -  " if controls != "" else "") + "Esc: salir", 14, UiKit.C_INFO)
	hint.position = Vector2(140, 646)
	add_child(hint)


# ------------------------------------------------------------- para sobrescribir
func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _game_input(_event: InputEvent) -> void:
	pass


func _paint(_c: Control) -> void:
	pass


# ------------------------------------------------------------------ ciclo
func _process(delta: float) -> void:
	elapsed += delta
	if not done:
		_tick(delta)
	for f in _floaters:
		f["t"] += delta
		f["pos"] += Vector2(0, -38.0 * delta)
	_floaters = _floaters.filter(func(f): return f["t"] < 1.3)
	stage.queue_redraw()


func _input(event: InputEvent) -> void:
	if done or Time.get_ticks_msec() < _armed_at:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		done = true
		finished.emit(-1)
		return
	_game_input(event)


func _on_stage_draw() -> void:
	_paint(stage)
	for f in _floaters:
		var a: float = clampf(1.3 - float(f["t"]), 0.0, 1.0)
		var col: Color = f["color"]
		col.a = a
		var p: Vector2 = f["pos"]
		stage.draw_string_outline(_font, p - Vector2(150, 0), str(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 300, 20, 6, Color(0.1, 0.05, 0.02, a))
		stage.draw_string(_font, p - Vector2(150, 0), str(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 300, 20, col)


func _draw_cloth(c: Control) -> void:
	c.draw_rect(AREA, Color(0.97, 0.93, 0.85))
	var s: float = 50.0
	var y: float = AREA.position.y
	var row: int = 0
	while y < AREA.end.y:
		var x: float = AREA.position.x + (s if row % 2 == 1 else 0.0)
		while x < AREA.end.x:
			c.draw_rect(Rect2(Vector2(x, y), Vector2(minf(s, AREA.end.x - x), minf(s, AREA.end.y - y))), Color(0.85, 0.3, 0.24, 0.13))
			x += s * 2.0
		y += s
		row += 1
	c.draw_rect(AREA, Color(0.45, 0.27, 0.15), false, 3.0)


# ------------------------------------------------------------------ utilidades
func armed() -> bool:
	return Time.get_ticks_msec() >= _armed_at


func mouse() -> Vector2:
	return get_local_mouse_position()


func is_click(event: InputEvent) -> bool:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	return mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT


func is_release(event: InputEvent) -> bool:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	return mb != null and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT


func say(message: String, color: Color = UiKit.C_TEXT) -> void:
	_feedback.text = message
	_feedback.add_theme_color_override("font_color", color)
	_feedback.modulate.a = 1.0
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_feedback_tween = create_tween()
	_feedback_tween.tween_interval(2.6)
	_feedback_tween.tween_property(_feedback, "modulate:a", 0.0, 0.4)


func floater(message: String, pos: Vector2, color: Color = UiKit.C_GOOD) -> void:
	_floaters.append({"text": message, "pos": pos, "t": 0.0, "color": color})


func fail(message: String, pos: Vector2 = Vector2(-1, -1)) -> void:
	mistakes += 1
	GastroSfx.play("wrong")
	say(message, UiKit.C_BAD)
	if pos.x >= 0.0:
		floater("¡Error!", pos, UiKit.C_BAD)


func good(message: String, pos: Vector2 = Vector2(-1, -1), sound: String = "ok") -> void:
	if sound != "":
		GastroSfx.play(sound)
	say(message, UiKit.C_GOOD)
	if pos.x >= 0.0:
		floater("¡Bien!", pos, UiKit.C_GOOD)


func win(message: String, delay: float = 1.6) -> void:
	if done:
		return
	done = true
	GastroSfx.play("win")
	say(message, UiKit.C_ACCENT)
	await get_tree().create_timer(delay).timeout
	finished.emit(mistakes)


# --------------------------------------------------------------- dibujo
func tex(tex_name: String) -> Texture2D:
	return GastroAssets.tex(tex_name)


func draw_tex(c: Control, tex_name: String, center: Vector2, sc: float = 3.0, mod: Color = Color(1, 1, 1), rot: float = 0.0) -> void:
	var t: Texture2D = GastroAssets.tex(tex_name)
	var sz: Vector2 = t.get_size() * sc
	if rot == 0.0:
		c.draw_texture_rect(t, Rect2(center - sz / 2.0, sz), false, mod)
	else:
		c.draw_set_transform(center, rot, Vector2.ONE)
		c.draw_texture_rect(t, Rect2(-sz / 2.0, sz), false, mod)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func text(c: Control, s: String, pos: Vector2, fsize: int = 18, color: Color = Color(0.2, 0.1, 0.05), width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(_font, pos, s, align, width, fsize, color)


func text_c(c: Control, s: String, center_x: float, y: float, fsize: int = 18, color: Color = Color(0.2, 0.1, 0.05), outline: bool = false) -> void:
	if outline:
		c.draw_string_outline(_font, Vector2(center_x - 200, y), s, HORIZONTAL_ALIGNMENT_CENTER, 400, fsize, 5, Color(0.1, 0.05, 0.02))
	c.draw_string(_font, Vector2(center_x - 200, y), s, HORIZONTAL_ALIGNMENT_CENTER, 400, fsize, color)


func bar(c: Control, r: Rect2, value: float, fill: Color, label: String = "") -> void:
	c.draw_rect(r, Color(0.25, 0.15, 0.1))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(value, 0.0, 1.0), r.size.y)), fill)
	c.draw_rect(r, Color(0.12, 0.06, 0.03), false, 2.0)
	if label != "":
		c.draw_string_outline(_font, r.position + Vector2(0, r.size.y - 5), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, 4, Color(0.1, 0.05, 0.02))
		c.draw_string(_font, r.position + Vector2(0, r.size.y - 5), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1))


func vbar(c: Control, r: Rect2, value: float, fill: Color) -> void:
	c.draw_rect(r, Color(0.25, 0.15, 0.1))
	var h: float = r.size.y * clampf(value, 0.0, 1.0)
	c.draw_rect(Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h)), fill)
	c.draw_rect(r, Color(0.12, 0.06, 0.03), false, 2.0)


func flame(c: Control, base: Vector2, w: float, h: float, t: float) -> void:
	var n: int = maxi(2, int(w / 16.0))
	for i in range(n):
		var x: float = base.x - w / 2.0 + (float(i) + 0.5) * w / float(n)
		var hh: float = h * (0.7 + 0.3 * sin(t * 11.0 + float(i) * 2.1))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, base.y), Vector2(x, base.y - hh), Vector2(x + 9, base.y)]), Color(1.0, 0.45, 0.1, 0.95))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, base.y), Vector2(x, base.y - hh * 0.55), Vector2(x + 4, base.y)]), Color(1.0, 0.9, 0.4))
