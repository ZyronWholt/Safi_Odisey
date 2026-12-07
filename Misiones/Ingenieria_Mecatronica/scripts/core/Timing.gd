extends Control
## Minijuego de precisión: detén el cursor dentro de la zona verde.
## finished(result): número de fallos al completar, o -1 si se cancela.

signal finished(result)

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")
const TRACK_W: float = 680.0

var title: String = ""
var instruction: String = ""
var rounds: int = 3

var _round: int = 0
var _fails: int = 0
var _pos: float = 0.0
var _dir: float = 1.0
var _speed: float = 0.9
var _zone_w: float = 0.22
var _zone_x: float = 0.4
var _done: bool = false
var _armed_at: int = 0
var _zone: ColorRect = null
var _cursor: ColorRect = null
var _round_lbl: Label = null
var _msg: Label = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armed_at = Time.get_ticks_msec() + 250
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.72)))
	var panel: Panel = UiKit.panel(Vector2(220, 190), Vector2(840, 340), UiKit.C_PANEL, UiKit.C_BORDER)
	add_child(panel)
	var t: Label = UiKit.label(title, 22, UiKit.C_ACCENT)
	t.position = Vector2(30, 18)
	panel.add_child(t)
	var ins: Label = UiKit.wrap(UiKit.label(instruction, 18), 780)
	ins.position = Vector2(30, 56)
	panel.add_child(ins)
	panel.add_child(UiKit.rect(Vector2(80, 140), Vector2(TRACK_W, 46), Color(0.1, 0.14, 0.24)))
	_zone = UiKit.rect(Vector2(80, 140), Vector2(100, 46), Color(0.2, 0.75, 0.35, 0.9))
	panel.add_child(_zone)
	_cursor = UiKit.rect(Vector2(80, 130), Vector2(6, 66), Color(1, 1, 1))
	panel.add_child(_cursor)
	_round_lbl = UiKit.label("", 20)
	_round_lbl.position = Vector2(30, 215)
	panel.add_child(_round_lbl)
	_msg = UiKit.label("", 18, UiKit.C_INFO)
	_msg.position = Vector2(30, 255)
	panel.add_child(_msg)
	var hint: Label = UiKit.label("E o Espacio: detener  -  Esc: cancelar", 14, UiKit.C_INFO)
	hint.position = Vector2(30, 300)
	panel.add_child(hint)
	_new_round()


func _new_round() -> void:
	_zone_w = [0.22, 0.17, 0.13, 0.11][mini(_round, 3)]
	_speed = 0.8 + 0.25 * float(_round)
	_zone_x = randf_range(0.1, 0.9 - _zone_w)
	_zone.position.x = 80.0 + _zone_x * TRACK_W
	_zone.size.x = _zone_w * TRACK_W
	_round_lbl.text = "Pasada %d de %d" % [_round + 1, rounds]


func _process(delta: float) -> void:
	if _done:
		return
	_pos += _dir * _speed * delta
	if _pos >= 1.0:
		_pos = 1.0
		_dir = -1.0
	elif _pos <= 0.0:
		_pos = 0.0
		_dir = 1.0
	_cursor.position.x = 80.0 + _pos * (TRACK_W - 6.0)


func _input(event: InputEvent) -> void:
	if _done or Time.get_ticks_msec() < _armed_at:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_done = true
		finished.emit(-1)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_stop()


func _stop() -> void:
	var c: float = _pos
	if c >= _zone_x and c <= _zone_x + _zone_w:
		MecatronicaSfx.play("ok")
		_round += 1
		if _round >= rounds:
			_done = true
			_msg.text = "¡Perfecto!"
			_msg.add_theme_color_override("font_color", UiKit.C_GOOD)
			await get_tree().create_timer(0.45).timeout
			finished.emit(_fails)
		else:
			_msg.text = "¡Bien! Siguiente pasada..."
			_msg.add_theme_color_override("font_color", UiKit.C_GOOD)
			_new_round()
	else:
		MecatronicaSfx.play("wrong")
		_fails += 1
		_msg.text = "¡Fuera de la zona! Inténtalo de nuevo."
		_msg.add_theme_color_override("font_color", UiKit.C_BAD)
