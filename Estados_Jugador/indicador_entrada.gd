extends Node2D

const ORO := Color("efc86e")
const FONDO := Color("173a36f5")
const TEXTO := Color("fff3d7")
const TAMANO_FUENTE := 14

var titulo: String = ""
var _cercano: bool = false
var _aviso: PanelContainer
var _texto_aviso: Label


func configurar(nombre: String, texto_interaccion: String = "") -> void:
	titulo = nombre

	if not texto_interaccion.is_empty():
		var capa := CanvasLayer.new()
		capa.layer = 19
		add_child(capa)

		_aviso = PanelContainer.new()
		capa.add_child(_aviso)
		_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_aviso.offset_left = -220
		_aviso.offset_right = 220
		_aviso.offset_top = -82
		_aviso.offset_bottom = -38

		var estilo := StyleBoxFlat.new()
		estilo.bg_color = FONDO
		estilo.border_color = ORO
		estilo.set_border_width_all(1)
		estilo.set_corner_radius_all(3)
		_aviso.add_theme_stylebox_override("panel", estilo)
		_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_texto_aviso = Label.new()
		_texto_aviso.text = texto_interaccion
		_texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_texto_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_texto_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_texto_aviso.add_theme_color_override("font_color", TEXTO)
		_texto_aviso.add_theme_font_size_override("font_size", 15)
		_texto_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aviso.add_child(_texto_aviso)
		_aviso.hide()
		GameManager.dialogo_iniciado.connect(_actualizar_aviso)
		GameManager.dialogo_cerrado.connect(_actualizar_aviso)

	queue_redraw()


func set_cercano(cercano: bool) -> void:
	_cercano = cercano

	_actualizar_aviso()
	queue_redraw()

func _actualizar_aviso() -> void:
	if is_instance_valid(_aviso):
		_aviso.visible = _cercano and not GameManager.dialogo_activo


func set_texto_interaccion(texto: String) -> void:
	if is_instance_valid(_texto_aviso):
		_texto_aviso.text = texto


func _draw() -> void:
	if not _cercano or titulo.is_empty():
		return

	var lineas: PackedStringArray = titulo.to_upper().split("\n")
	var fuente: Font = ThemeDB.fallback_font
	var ancho_texto: float = 0.0

	for linea in lineas:
		ancho_texto = maxf(
			ancho_texto,
			fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FUENTE).x
		)

	var ancho: float = maxf(172.0, ancho_texto + 24.0)
	var alto: float = 24.0 * lineas.size()
	var marco := Rect2(Vector2(-ancho / 2.0, -11.0 - alto), Vector2(ancho, alto))
	draw_rect(marco, FONDO)
	draw_rect(marco, ORO, false, 1.5)

	for i in range(lineas.size()):
		draw_string(
			fuente,
			Vector2(marco.position.x + 8.0, marco.position.y + 17.0 + 24.0 * i),
			lineas[i],
			HORIZONTAL_ALIGNMENT_CENTER,
			ancho - 16.0,
			TAMANO_FUENTE,
			TEXTO
		)

	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 32, ORO, 2.0, true)
	draw_circle(Vector2.ZERO, 3.0, ORO)
