extends Area2D
## Entrada por proximidad, sin cambiar las colisiones ni la geometría del campus.
@export_enum("administracion", "cafeteria") var zona: String = "administracion"
@export var titulo: String = "Administración"
const ORO := Color("efc86e")
var dentro := false
var entrando := false
var jugador: CharacterBody2D
var aviso: PanelContainer

func _ready() -> void:
	jugador = get_parent().get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	body_entered.connect(_entrada)
	body_exited.connect(_salida)
	var capa := CanvasLayer.new()
	capa.layer = 19
	add_child(capa)
	aviso = PanelContainer.new()
	capa.add_child(aviso)
	aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	aviso.offset_left = -160
	aviso.offset_right = 160
	aviso.offset_top = -85
	aviso.offset_bottom = -52
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("173a36f5")
	estilo.border_color = ORO
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	aviso.add_theme_stylebox_override("panel", estilo)
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texto := Label.new()
	texto.text = "[ E ] Entrar a " + titulo
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.add_theme_color_override("font_color", Color("fff3d7"))
	texto.add_theme_font_size_override("font_size", 15)
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.add_child(texto)
	aviso.hide()

func _entrada(cuerpo: Node2D) -> void:
	if cuerpo != jugador: return
	dentro = true
	aviso.show()
	queue_redraw()

func _salida(cuerpo: Node2D) -> void:
	if cuerpo != jugador: return
	dentro = false
	aviso.hide()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if dentro and not entrando and is_instance_valid(jugador) and event.is_action_pressed("Entrar") and not event.is_echo():
		entrando = true
		get_viewport().set_input_as_handled()
		if not ProgresoAdmin.abrir_zona(zona, jugador.global_position):
			entrando = false

func _draw() -> void:
	var marco := Rect2(-86, -35, 172, 24)
	draw_rect(marco, Color("102e2b"))
	draw_rect(marco, ORO, false, 1.5)
	draw_string(ThemeDB.fallback_font, Vector2(-82,-18), titulo.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 164, 14, Color("fff3d7"))
	draw_arc(Vector2.ZERO, 15, 0, TAU, 32, ORO if dentro else Color("efc86e99"), 2.0, true)
	draw_circle(Vector2.ZERO, 3.0, ORO)
