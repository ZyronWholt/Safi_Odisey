extends Control
## Cuadro de diálogo con efecto de escritura. Líneas con formato "Nombre|texto".

signal finished

const UiKit = preload("res://Misiones/Biologia/scripts/core/UiKit.gd")

var _lines: Array = []
var _idx: int = 0
var _name_lbl: Label = null
var _text_lbl: Label = null
var _chars: float = 0.0
var _total: int = 0
var _active: bool = false
var _armed_at: int = 0


func _ready() -> void:
	visible = false
	position = Vector2(24, 540)
	size = Vector2(912, 164)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.panel(Vector2.ZERO, size, Color(0.05, 0.08, 0.15, 0.97), UiKit.C_ACCENT))
	_name_lbl = UiKit.label("", 20, UiKit.C_ACCENT)
	_name_lbl.position = Vector2(22, 10)
	add_child(_name_lbl)
	_text_lbl = UiKit.wrap(UiKit.label("", 20), 868)
	_text_lbl.position = Vector2(22, 44)
	add_child(_text_lbl)
	var hint: Label = UiKit.label("E / Espacio / clic: continuar", 13, UiKit.C_INFO)
	hint.position = Vector2(690, 136)
	add_child(hint)


func start(lines: Array) -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_idx = 0
	_active = true
	visible = true
	_armed_at = Time.get_ticks_msec() + 200
	_show_line()


func _show_line() -> void:
	var raw: String = str(_lines[_idx])
	var who: String = ""
	var txt: String = raw
	var parts: PackedStringArray = raw.split("|", true, 1)
	if parts.size() == 2:
		who = parts[0]
		txt = parts[1]
	_name_lbl.text = who
	_text_lbl.text = txt
	_text_lbl.visible_characters = 0
	_chars = 0.0
	_total = txt.length()


func _process(delta: float) -> void:
	if not _active:
		return
	if _chars < float(_total):
		_chars += 60.0 * delta
		_text_lbl.visible_characters = int(_chars)


func _input(event: InputEvent) -> void:
	if not _active or Time.get_ticks_msec() < _armed_at:
		return
	var go: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if not go:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			go = true
	if not go:
		return
	get_viewport().set_input_as_handled()
	if _chars < float(_total):
		_chars = float(_total)
		_text_lbl.visible_characters = -1
		return
	BiologiaSfx.play("click")
	_idx += 1
	if _idx >= _lines.size():
		_active = false
		visible = false
		finished.emit()
	else:
		_show_line()
