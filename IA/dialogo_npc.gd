extends Control

signal pregunta_enviada(id_npc: String, pregunta: String)
signal dialogo_cerrado

@onready var panel: Panel = $Panel
@onready var contenedor: VBoxContainer = $Panel/VBoxContainer
@onready var nombre_npc: Label = $Panel/VBoxContainer/NombreNPC
@onready var especialidad_npc: Label = $Panel/VBoxContainer/EspecialidadNPC
@onready var conversacion = $Panel/VBoxContainer/Conversacion
@onready var pregunta: LineEdit = $Panel/VBoxContainer/Pregunta
@onready var enviar: Button = $Panel/VBoxContainer/Enviar

var npc_actual_id: String = ""
var npc_actual_nombre: String = ""
var npc_actual_especialidad: String = ""


func _ready() -> void:
	# La interfaz ocupa toda la ventana.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Panel fijo abajo, con márgenes relativos a la pantalla.
	panel.anchor_left = 0.015
	panel.anchor_right = 0.985
	panel.anchor_top = 0.72
	panel.anchor_bottom = 0.985

	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0

	panel.custom_minimum_size = Vector2.ZERO
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	# El contenedor ocupa el interior del panel.
	contenedor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenedor.offset_left = 14
	contenedor.offset_right = -14
	contenedor.offset_top = 10
	contenedor.offset_bottom = -10
	contenedor.add_theme_constant_override("separation", 4)

	# Estilo visual RPG.
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.025, 0.065, 0.035, 0.96)
	estilo.border_color = Color(0.75, 0.40, 0.15, 1.0)
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8

	panel.add_theme_stylebox_override("panel", estilo)

	# Nombre del NPC.
	nombre_npc.add_theme_color_override(
		"font_color",
		Color(1.0, 0.83, 0.55)
	)
	nombre_npc.add_theme_font_size_override("font_size", 19)

	# Especialidad.
	especialidad_npc.add_theme_color_override(
		"font_color",
		Color(0.85, 0.91, 0.80)
	)
	especialidad_npc.add_theme_font_size_override("font_size", 14)

	# Conversación.
	conversacion.add_theme_color_override(
		"font_color",
		Color(1.0, 1.0, 0.94)
	)
	conversacion.add_theme_font_size_override("font_size", 16)
	conversacion.custom_minimum_size = Vector2(0, 35)
	conversacion.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if conversacion is Label:
		conversacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Fila inferior para escribir y enviar.
	var fila := HBoxContainer.new()
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.custom_minimum_size = Vector2(0, 34)
	fila.add_theme_constant_override("separation", 8)

	contenedor.remove_child(pregunta)
	contenedor.remove_child(enviar)

	contenedor.add_child(fila)
	fila.add_child(pregunta)
	fila.add_child(enviar)

	pregunta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pregunta.custom_minimum_size = Vector2(0, 32)
	pregunta.placeholder_text = "Escribe tu pregunta..."

	enviar.custom_minimum_size = Vector2(135, 32)
	enviar.text = "Enviar"

	if not enviar.pressed.is_connected(_enviar_pregunta):
		enviar.pressed.connect(_enviar_pregunta)

	if not pregunta.text_submitted.is_connected(_enviar_pregunta_enter):
		pregunta.text_submitted.connect(_enviar_pregunta_enter)

	panel.hide()


func abrir_dialogo(
	id_npc: String,
	nombre: String,
	especialidad: String,
	saludo: String
) -> void:
	npc_actual_id = id_npc
	npc_actual_nombre = nombre
	npc_actual_especialidad = especialidad

	nombre_npc.text = nombre
	especialidad_npc.text = especialidad
	conversacion.text = saludo
	pregunta.text = ""

	show()
	panel.show()


func agregar_mensaje(emisor: String, mensaje: String) -> void:
	conversacion.text += "\n\n" + emisor + ": " + mensaje


func _enviar_pregunta() -> void:
	var texto: String = pregunta.text.strip_edges()

	if texto.is_empty():
		return

	agregar_mensaje("Tú", texto)
	pregunta_enviada.emit(npc_actual_id, texto)

	pregunta.text = ""
	pregunta.grab_focus()


func _enviar_pregunta_enter(_texto: String) -> void:
	_enviar_pregunta()


func responder(texto: String) -> void:
	agregar_mensaje(npc_actual_nombre, texto)


func cerrar_dialogo() -> void:
	panel.hide()
	dialogo_cerrado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and panel.visible:
		cerrar_dialogo()
		get_viewport().set_input_as_handled()
