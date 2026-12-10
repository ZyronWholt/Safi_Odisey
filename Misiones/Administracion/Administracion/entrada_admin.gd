extends Area2D
## Entrada por proximidad, sin cambiar las colisiones ni la geometría del campus.
const IndicadorEntrada = preload("res://Estados_Jugador/indicador_entrada.gd")

@export_enum("administracion", "cafeteria") var zona: String = "administracion"
@export var titulo: String = "Administración"
const ORO := Color("efc86e")
var dentro := false
var entrando := false
var jugador: CharacterBody2D
var aviso: PanelContainer
var indicador: IndicadorEntrada

func _ready() -> void:
	jugador = get_parent().get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	body_entered.connect(_entrada)
	body_exited.connect(_salida)
	indicador = IndicadorEntrada.new()
	add_child(indicador)
	indicador.configurar(titulo)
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
	GameManager.dialogo_iniciado.connect(_actualizar_aviso)
	GameManager.dialogo_cerrado.connect(_actualizar_aviso)

func _actualizar_aviso() -> void:
	aviso.visible = dentro and not GameManager.dialogo_activo

func _entrada(cuerpo: Node2D) -> void:
	if cuerpo != jugador: return
	dentro = true
	_actualizar_aviso()
	indicador.set_cercano(true)

func _salida(cuerpo: Node2D) -> void:
	if cuerpo != jugador: return
	dentro = false
	aviso.hide()
	indicador.set_cercano(false)

func _unhandled_input(event: InputEvent) -> void:
	if dentro and not entrando and is_instance_valid(jugador) and event.is_action_pressed("Entrar") and not event.is_echo():
		entrando = true
		get_viewport().set_input_as_handled()
		if not await ProgresoAdmin.abrir_zona(zona, jugador.global_position):
			entrando = false

