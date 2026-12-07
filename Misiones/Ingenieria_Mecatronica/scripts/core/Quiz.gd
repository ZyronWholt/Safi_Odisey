extends Control
## Pregunta de opción múltiple. finished(result): 1 = correcto, 0 = incorrecto, -1 = cancelado.

signal finished(result)

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")

var _title: String = ""
var _question: String = ""
var _options: Array = []
var _correct: int = 0
var _explanation: String = ""
var _sel: int = 0
var _answered: bool = false
var _result: int = 0
var _armed_at: int = 0
var _buttons: Array = []
var _feedback: Label = null
var _continue_btn: Button = null
var _hint: Label = null


func setup(title: String, question: String, options: Array, correct: int, explanation: String) -> void:
	_title = title
	_question = question
	_explanation = explanation
	var order: Array = range(options.size())
	order.shuffle()
	for i in range(order.size()):
		_options.append(options[order[i]])
		if int(order[i]) == correct:
			_correct = i


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armed_at = Time.get_ticks_msec() + 250
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.72)))
	var panel: Panel = UiKit.panel(Vector2(190, 70), Vector2(900, 580), UiKit.C_PANEL, UiKit.C_BORDER)
	add_child(panel)
	var t: Label = UiKit.label(_title, 22, UiKit.C_ACCENT)
	t.position = Vector2(30, 18)
	panel.add_child(t)
	var q: Label = UiKit.wrap(UiKit.label(_question, 21), 840)
	q.position = Vector2(30, 58)
	panel.add_child(q)
	for i in range(_options.size()):
		var b: Button = UiKit.button("%d)  %s" % [i + 1, str(_options[i])], Vector2(840, 50), 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(30, 200 + i * 58)
		b.pressed.connect(_choose.bind(i))
		b.mouse_entered.connect(_hover.bind(i))
		panel.add_child(b)
		_buttons.append(b)
	_feedback = UiKit.wrap(UiKit.label("", 17), 640)
	_feedback.position = Vector2(30, 440)
	panel.add_child(_feedback)
	_continue_btn = UiKit.button("Continuar", Vector2(180, 48), 20)
	_continue_btn.focus_mode = Control.FOCUS_NONE
	_continue_btn.position = Vector2(690, 450)
	_continue_btn.visible = false
	_continue_btn.pressed.connect(_close)
	panel.add_child(_continue_btn)
	_hint = UiKit.label("Flechas / W S: elegir  -  E o Enter: confirmar  -  teclas 1-4  -  clic", 14, UiKit.C_INFO)
	_hint.position = Vector2(30, 545)
	panel.add_child(_hint)
	_refresh()


func _hover(i: int) -> void:
	if not _answered:
		_sel = i
		_refresh()


func _refresh() -> void:
	for i in range(_buttons.size()):
		var b: Button = _buttons[i]
		var bg: Color = Color(0.14, 0.25, 0.42)
		var border: Color = Color(0.37, 0.7, 1.0)
		if _answered:
			if i == _correct:
				bg = Color(0.1, 0.4, 0.2)
				border = UiKit.C_GOOD
			elif i == _sel:
				bg = Color(0.45, 0.14, 0.14)
				border = UiKit.C_BAD
			else:
				bg = Color(0.1, 0.14, 0.22)
				border = Color(0.25, 0.3, 0.4)
		elif i == _sel:
			bg = Color(0.22, 0.38, 0.65)
			border = UiKit.C_ACCENT
		var sb: StyleBoxFlat = UiKit.box(bg, border, 8, 3 if (i == _sel and not _answered) else 2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)


func _choose(i: int) -> void:
	if _answered:
		return
	_answered = true
	_sel = i
	var ok: bool = (i == _correct)
	_result = 1 if ok else 0
	if ok:
		_feedback.text = "¡Correcto! " + _explanation
		_feedback.add_theme_color_override("font_color", UiKit.C_GOOD)
		MecatronicaSfx.play("ok")
	else:
		_feedback.text = "Incorrecto. " + _explanation
		_feedback.add_theme_color_override("font_color", UiKit.C_BAD)
	_continue_btn.visible = true
	_hint.text = "Presiona E o Enter para continuar"
	_refresh()


func _close() -> void:
	finished.emit(_result)


func _input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _armed_at:
		return
	var confirm: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if _answered:
		if confirm:
			get_viewport().set_input_as_handled()
			_close()
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_sel = (_sel - 1 + _options.size()) % _options.size()
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_sel = (_sel + 1) % _options.size()
		_refresh()
		get_viewport().set_input_as_handled()
	elif confirm:
		get_viewport().set_input_as_handled()
		_choose(_sel)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finished.emit(-1)
	else:
		var ke: InputEventKey = event as InputEventKey
		if ke != null and ke.pressed and not ke.echo:
			var idx: int = int(ke.keycode) - int(KEY_1)
			if idx >= 0 and idx < _options.size():
				get_viewport().set_input_as_handled()
				_choose(idx)
