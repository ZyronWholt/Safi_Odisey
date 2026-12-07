extends Control
## Minijuego de rapidez: presiona E repetidamente para llenar la barra.
## finished(result): 1 = completado, -1 = cancelado.

signal finished(result)

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")
const BAR_W: float = 680.0

var title: String = ""
var instruction: String = ""
var gain: float = 0.075
var decay: float = 0.16

var _value: float = 0.0
var _done: bool = false
var _armed_at: int = 0
var _fill: ColorRect = null
var _pct: Label = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armed_at = Time.get_ticks_msec() + 250
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.72)))
	var panel: Panel = UiKit.panel(Vector2(220, 190), Vector2(840, 320), UiKit.C_PANEL, UiKit.C_BORDER)
	add_child(panel)
	var t: Label = UiKit.label(title, 22, UiKit.C_ACCENT)
	t.position = Vector2(30, 18)
	panel.add_child(t)
	var ins: Label = UiKit.wrap(UiKit.label(instruction, 18), 780)
	ins.position = Vector2(30, 56)
	panel.add_child(ins)
	panel.add_child(UiKit.rect(Vector2(80, 130), Vector2(BAR_W, 50), Color(0.1, 0.14, 0.24)))
	_fill = UiKit.rect(Vector2(80, 130), Vector2(0, 50), Color(0.25, 0.8, 0.4))
	panel.add_child(_fill)
	_pct = UiKit.label("0%", 22)
	_pct.position = Vector2(30, 200)
	panel.add_child(_pct)
	var hint: Label = UiKit.label("Presiona E (o Espacio) rápidamente  -  Esc: cancelar", 14, UiKit.C_INFO)
	hint.position = Vector2(30, 270)
	panel.add_child(hint)


func _process(delta: float) -> void:
	if _done:
		return
	_value = maxf(0.0, _value - decay * delta)
	_update_bar()


func _update_bar() -> void:
	_fill.size.x = BAR_W * clampf(_value, 0.0, 1.0)
	_pct.text = "%d%%" % int(clampf(_value, 0.0, 1.0) * 100.0)


func _input(event: InputEvent) -> void:
	if _done or Time.get_ticks_msec() < _armed_at:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_done = true
		finished.emit(-1)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_value += gain
		MecatronicaSfx.play("click")
		_update_bar()
		if _value >= 1.0:
			_done = true
			_value = 1.0
			_update_bar()
			MecatronicaSfx.play("ok")
			await get_tree().create_timer(0.45).timeout
			finished.emit(1)
