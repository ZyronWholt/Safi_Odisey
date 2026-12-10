extends CanvasLayer
## HUD del campus. No modifica autenticación, base remota ni la geometría del mapa.
const MINIMAPA = preload("res://UI/minimapa.gd")
const ICONO_TIENDA_SKINS = preload("res://UI/tienda_skins.svg")
# Salvia para navegación, dorado para logros y terracota para salir.
const FONDO := Color("102b25f2")
const SUPERFICIE := Color("1a3b32")
const BORDE := Color("719e88")
const AMBAR := Color("ffd580")
const CLARO := Color("f5f6e9")
const TURQUESA := Color("b4d8c3")
const BOTON_FONDO := Color("285044")
const BOTON_HOVER := Color("39705c")
const BOTON_PRESIONADO := Color("1b3c32")
const SALIDA_FONDO := Color("67483c")
const SALIDA_HOVER := Color("8f614d")
const SALIDA_PRESIONADO := Color("4c332b")
const SALIDA_BORDE := Color("efb598")
const PELIGRO_FONDO := Color("713e3b")
const PELIGRO_HOVER := Color("98504b")
const PELIGRO_PRESIONADO := Color("532c2a")
const PELIGRO_BORDE := Color("ffc1ad")
const COLOR_PERFIL := Color("38596d")
const COLOR_MISIONES := Color("286147")
const COLOR_MAPA := Color("276278")
const COLOR_TIENDA := Color("765623")
const COLOR_MENU := Color("514b65")
const ESCALAS_INTERFAZ := [0.7, 0.85, 1.0]
const CONFIG_INTERFAZ := "user://safi_interfaz.cfg"
const NOMBRES_MISIONES := {
	"biologia": "Biología",
	"ingenieria_industrial": "Ingeniería Industrial",
	"ingenieria_civil": "Ingeniería Civil",
	"ingenieria_mecatronica": "Ingeniería Mecatrónica",
	"sistemas": "Sistemas",
	"gastronomia": "Gastronomía",
	"admin_cafeteria": "Administración: Cafetería",
	"admin_cuentas": "Administración: Cuentas",
	"admin_presupuesto": "Administración: Presupuesto"
}
var jugador: CharacterBody2D
var interfaz: Control
var hud_fijo: Control
var overlay: ColorRect
var panel_modal: PanelContainer
var contenido: VBoxContainer
var retrato_jugador: TextureRect
var titulo_modal: Label
var texto_perfil: Label
var texto_estrellas: Label
var texto_monedas: Label
var texto_aviso: Label
var boton_cerrar_modal: Button
var modal_activo := ""
var aviso_restante: float = 0.0
var _eliminacion_en_curso := false
var _cambio_nombre_en_curso := false
var _operacion_skin_en_curso := false
var _error_tienda_skin := ""
var _interfaz_visible_antes_dialogo := true
var _animacion_modal: Tween
var _revision_modal := 0
var _skins_tienda: Array[Dictionary] = []
var _skin_seleccionada := ""
var _tarjetas_skin: Dictionary = {}
var _area_vista_skin: Control
var _sprite_vista_skin: AnimatedSprite2D
var _nombre_vista_skin: Label
var _estado_vista_skin: Label
var _accion_vista_skin: Button
var _elementos_hud: Array[Control] = []
var _tamano_interfaz := 2
var _volumen_pendiente := false
var _temporizador_volumen: Timer

func _ready() -> void:
	jugador = get_parent().get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	if jugador == null: return
	_cargar_tamano_interfaz()
	_temporizador_volumen = Timer.new()
	_temporizador_volumen.one_shot = true
	_temporizador_volumen.wait_time = 0.35
	_temporizador_volumen.timeout.connect(_guardar_volumen)
	add_child(_temporizador_volumen)
	interfaz = Control.new()
	add_child(interfaz)
	interfaz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_fijo = Control.new()
	interfaz.add_child(hud_fijo)
	hud_fijo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_fijo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_construir_hud()
	_construir_modal()
	_aplicar_tamano_interfaz()
	GameManager.dialogo_iniciado.connect(_ocultar_por_dialogo)
	GameManager.dialogo_cerrado.connect(_restaurar_tras_dialogo)
	if GameManager.dialogo_activo:
		_ocultar_por_dialogo()
	SkinManager.skin_changed.connect(_actualizar_skin)
	_actualizar()
	var resultado_perfil: Dictionary = await Progreso.activar_perfil()
	_actualizar()
	if not bool(resultado_perfil.get("ok", false)):
		_aviso("No se pudo cargar el progreso: " + str(resultado_perfil.get("error", "Error desconocido.")))
		return
	var resultado_skins: Dictionary = await SkinManager.load_state()
	if not bool(resultado_skins.get("ok", false)):
		_aviso("No se pudieron cargar las skins: " + str(resultado_skins.get("error", "Error desconocido.")))

func _exit_tree() -> void:
	_guardar_volumen()

func _ocultar_por_dialogo() -> void:
	_interfaz_visible_antes_dialogo = interfaz.visible
	interfaz.hide()

func _restaurar_tras_dialogo() -> void:
	interfaz.visible = _interfaz_visible_antes_dialogo

func _estilo(color: Color, borde: Color = BORDE, ancho: int = 2, compacto: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.border_color = borde
	st.set_border_width_all(ancho)
	st.set_corner_radius_all(8 if compacto else 18)
	st.content_margin_left = 12 if compacto else 22
	st.content_margin_right = 12 if compacto else 22
	st.content_margin_top = 7 if compacto else 18
	st.content_margin_bottom = 7 if compacto else 18
	return st

func _label(texto: String, tam: int = 15, color: Color = CLARO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size",tam)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(texto: String, accion: Callable, compacto: bool = false, tono: String = "normal") -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 32 if compacto else 42
	b.add_theme_font_size_override("font_size",13 if compacto else 15)
	b.add_theme_color_override("font_color",CLARO)
	var fondo_normal := BOTON_FONDO
	var fondo_hover := BOTON_HOVER
	var fondo_presionado := BOTON_PRESIONADO
	var borde_normal := BORDE
	var borde_hover := TURQUESA
	match tono:
		"salida":
			fondo_normal = SALIDA_FONDO
			fondo_hover = SALIDA_HOVER
			fondo_presionado = SALIDA_PRESIONADO
			borde_hover = SALIDA_BORDE
		"peligro":
			fondo_normal = PELIGRO_FONDO
			fondo_hover = PELIGRO_HOVER
			fondo_presionado = PELIGRO_PRESIONADO
			borde_normal = PELIGRO_BORDE
			borde_hover = PELIGRO_BORDE
	b.add_theme_stylebox_override("normal",_estilo(fondo_normal,borde_normal,1,compacto))
	b.add_theme_stylebox_override("hover",_estilo(fondo_hover,borde_hover,2,compacto))
	b.add_theme_stylebox_override("pressed",_estilo(fondo_presionado,borde_hover,2,compacto))
	b.add_theme_stylebox_override("disabled",_estilo(Color("34483a"),Color("637667"),1,compacto))
	b.pressed.connect(accion)
	return b

func _boton_modulo(texto: String, accion: Callable, color: Color) -> Button:
	var boton := _boton(texto,accion,true)
	var borde := color.lightened(0.5)
	boton.custom_minimum_size.y = 36
	boton.add_theme_stylebox_override("normal",_estilo(color,borde,1,true))
	boton.add_theme_stylebox_override("hover",_estilo(color.lightened(0.18),borde,2,true))
	boton.add_theme_stylebox_override("pressed",_estilo(color.darkened(0.2),borde,2,true))
	return boton

func _panel(padre: Control, anchors: Vector4, offsets: Vector4, compacto: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	padre.add_child(panel)
	panel.anchor_left = anchors.x
	panel.anchor_top = anchors.y
	panel.anchor_right = anchors.z
	panel.anchor_bottom = anchors.w
	panel.offset_left = offsets.x
	panel.offset_top = offsets.y
	panel.offset_right = offsets.z
	panel.offset_bottom = offsets.w
	var estilo_panel := _estilo(FONDO,BORDE,1,compacto)
	estilo_panel.border_width_left = 3
	estilo_panel.shadow_color = Color("06150f80")
	estilo_panel.shadow_size = 5
	estilo_panel.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel",estilo_panel)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _columna(padre: Control, separacion: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",separacion)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(v)
	return v

func _construir_hud() -> void:
	var perfil := _panel(hud_fijo,Vector4(0,1,0,1),Vector4(16,-134,270,-60),true)
	_registrar_elemento_hud(perfil, false)
	perfil.add_theme_stylebox_override("panel",_estilo(Color("1d3443f2"),COLOR_PERFIL.lightened(0.45),1,true))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation",8)
	perfil.add_child(fila)
	retrato_jugador = TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = SkinManager.front_texture(SkinManager.equipped_skin)
	atlas.region = Rect2(0,0,64,64)
	retrato_jugador.texture = atlas
	retrato_jugador.custom_minimum_size = Vector2(42,42)
	retrato_jugador.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato_jugador.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato_jugador.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(retrato_jugador)
	var info := _columna(fila,1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto_perfil = _label("SAFI",16,CLARO)
	texto_perfil.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(texto_perfil)
	texto_estrellas = _label("★  —",13,AMBAR)
	var estadisticas := HBoxContainer.new()
	estadisticas.add_theme_constant_override("separation",12)
	info.add_child(estadisticas)
	estadisticas.add_child(texto_estrellas)
	texto_monedas = _label("— créditos",13,AMBAR)
	estadisticas.add_child(texto_monedas)

	var barra := HBoxContainer.new()
	hud_fijo.add_child(barra)
	barra.anchor_top = 1.0
	barra.anchor_bottom = 1.0
	barra.offset_left = 16
	barra.offset_top = -52
	barra.offset_right = 350
	barra.offset_bottom = -16
	_registrar_elemento_hud(barra, false)
	barra.add_theme_constant_override("separation",5)
	barra.add_child(_boton_modulo("Misiones [J]",func(): _abrir("misiones"),COLOR_MISIONES))
	var boton_skins := _boton_modulo("Tienda [T]",func(): _abrir("tienda_skins"),COLOR_TIENDA)
	boton_skins.icon = ICONO_TIENDA_SKINS
	boton_skins.tooltip_text = "Tienda de skins [T]"
	barra.add_child(boton_skins)
	barra.add_child(_boton_modulo("Menú [ESC]",func(): _abrir("pausa"),COLOR_MENU))

	var mapa := _panel(hud_fijo,Vector4(1,1,1,1),Vector4(-204,-160,-16,-16),true)
	_registrar_elemento_hud(mapa, true)
	mapa.add_theme_stylebox_override("panel",_estilo(Color("173642ef"),COLOR_MAPA.lightened(0.5),1,true))
	var mapa_col := _columna(mapa,5)
	mapa_col.add_child(_label("CAMPUS  /  M",11,Color("b8e3ee")))
	var vista_mini := Control.new()
	vista_mini.set_script(MINIMAPA)
	vista_mini.set("jugador",jugador)
	vista_mini.custom_minimum_size = Vector2(160,70)
	vista_mini.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mapa_col.add_child(vista_mini)
	mapa_col.add_child(_boton_modulo("Abrir mapa",func(): _abrir("mapa"),COLOR_MAPA))
	texto_aviso = _label("",14,AMBAR)
	interfaz.add_child(texto_aviso)
	texto_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	texto_aviso.offset_left = -230
	texto_aviso.offset_right = 230
	texto_aviso.offset_top = 16
	texto_aviso.offset_bottom = 46
	texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_aviso.add_theme_stylebox_override("normal",_estilo(FONDO,AMBAR,1,true))
	texto_aviso.resized.connect(_centrar_pivote_aviso)
	_centrar_pivote_aviso()
	texto_aviso.hide()

func _construir_modal() -> void:
	overlay = ColorRect.new()
	interfaz.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("0d1822d6")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_modal = _panel(overlay,Vector4(0.08,0.06,0.92,0.94),Vector4.ZERO)
	panel_modal.add_theme_stylebox_override("panel",_estilo(Color("182731fa"),Color("77929a"),1))
	panel_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_modal.resized.connect(_centrar_pivote_modal)
	_centrar_pivote_modal()
	var v := _columna(panel_modal,10)
	v.add_child(_label("SAFI  /  CENTRO DE CONTROL",11,Color("b9d1db")))
	var fila := HBoxContainer.new()
	v.add_child(fila)
	titulo_modal = _label("",25,CLARO)
	titulo_modal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(titulo_modal)
	boton_cerrar_modal = _boton_modulo("Cerrar  [ESC]",_cerrar,COLOR_MENU)
	fila.add_child(boton_cerrar_modal)
	v.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	contenido = _columna(scroll,10)
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay.hide()

func _limpiar() -> void:
	for hijo in contenido.get_children():
		contenido.remove_child(hijo)
		hijo.queue_free()

func _texto(texto: String, tam: int = 16, color: Color = CLARO) -> void:
	var l := _label(texto,tam,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenido.add_child(l)

func _accion(texto: String, accion: Callable, tono: String = "normal") -> void:
	contenido.add_child(_boton(texto,accion,false,tono))

func _abrir(tipo: String) -> void:
	if jugador == null or _eliminacion_en_curso or _cambio_nombre_en_curso: return
	var estaba_abierto := overlay.visible
	_revision_modal += 1
	modal_activo = tipo
	get_tree().paused = true
	overlay.show()
	if not estaba_abierto:
		if is_instance_valid(_animacion_modal):
			_animacion_modal.kill()
		overlay.modulate.a = 0.0
		_animacion_modal = create_tween()
		_animacion_modal.tween_property(overlay,"modulate:a",1.0,0.16)
	_limpiar()
	titulo_modal.add_theme_color_override("font_color",CLARO)
	match tipo:
		"pausa":
			titulo_modal.text = "Menú"
			_accion("Continuar partida",_cerrar)
			_construir_ajustes()
			_accion("Editar perfil",func(): _abrir("perfil"))
			_accion("Cerrar sesión",func(): _abrir("salir"),"salida")
		"misiones":
			titulo_modal.text = "Misiones completadas"
			_mostrar_misiones(_revision_modal)
		"tienda_skins":
			titulo_modal.text = "Tienda / Tu estilo"
			_mostrar_tienda_skins(_revision_modal)
		"perfil":
			titulo_modal.text = "Editar perfil"
			_texto("Nombre del jugador",14,TURQUESA)
			var campo_nombre := LineEdit.new()
			campo_nombre.text = Progreso.nombre_jugador
			campo_nombre.max_length = 32
			campo_nombre.custom_minimum_size.y = 40
			contenido.add_child(campo_nombre)
			var aviso_nombre := _label("",14,AMBAR)
			aviso_nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			contenido.add_child(aviso_nombre)
			var guardar := _boton("Guardar nombre",func(): _guardar_nombre(campo_nombre, aviso_nombre))
			contenido.add_child(guardar)
			_texto("Estrellas acumuladas: %d" % Progreso.estrellas_totales,18,AMBAR)
			_texto("Tiempo de juego: %s" % _tiempo(),16)
			contenido.add_child(HSeparator.new())
			_accion("Eliminar cuenta",func(): _abrir("eliminar_cuenta"),"peligro")
		"mapa":
			titulo_modal.text = "Explora el TESH"
			_texto("Verde menta: tu posición en el campus",14,TURQUESA)
			var plano := Control.new()
			plano.set_script(MINIMAPA)
			plano.set("jugador",jugador)
			plano.custom_minimum_size.y = 290
			contenido.add_child(plano)
		"salir":
			titulo_modal.text = "CERRAR SESIÓN"
			_texto("Cerrarás sesión y regresarás al inicio.",18)
			_accion("Confirmar salida",_salir,"salida")
			_accion("Cancelar",func(): _abrir("pausa"))
		"eliminar_cuenta":
			titulo_modal.text = "ELIMINAR CUENTA"
			titulo_modal.add_theme_color_override("font_color",PELIGRO_BORDE)
			_texto("PRIMERA CONFIRMACIÓN",13,AMBAR)
			_texto("Se eliminarán permanentemente tu cuenta y los datos asociados. Esta acción no se puede deshacer. Todavía no se eliminará nada en este paso.",17)
			_accion("Continuar con la eliminación",func(): _abrir("confirmar_eliminacion"),"peligro")
			_accion("Cancelar",func(): _abrir("perfil"))
		"confirmar_eliminacion":
			titulo_modal.text = "CONFIRMACIÓN FINAL"
			titulo_modal.add_theme_color_override("font_color",PELIGRO_BORDE)
			_texto("SEGUNDA Y ÚLTIMA CONFIRMACIÓN",13,PELIGRO_BORDE)
			_texto("Se borrarán el perfil, créditos, estrellas, misiones, posición y demás datos de Supabase. No será posible recuperar la cuenta.",17)
			_accion("Eliminar cuenta definitivamente",_eliminar_cuenta,"peligro")
			_accion("Cancelar",func(): _abrir("perfil"))

func _construir_ajustes() -> void:
	var encabezado := HBoxContainer.new()
	contenido.add_child(encabezado)
	var titulo := _label("Volumen de música",15,CLARO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encabezado.add_child(titulo)
	var porcentaje := _label("%d %%" % roundi(Progreso.volumen_musica * 100.0),15,AMBAR)
	encabezado.add_child(porcentaje)
	var volumen := HSlider.new()
	volumen.min_value = 0
	volumen.max_value = 100
	volumen.step = 1
	volumen.value = roundi(Progreso.volumen_musica * 100.0)
	volumen.custom_minimum_size.y = 24
	volumen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volumen.focus_mode = Control.FOCUS_ALL
	volumen.tooltip_text = "Volumen de música; 0 % silencia."
	volumen.value_changed.connect(func(valor: float):
		porcentaje.text = "%d %%" % roundi(valor)
		Progreso.aplicar_volumen(valor / 100.0, false)
		_volumen_pendiente = true
		_temporizador_volumen.start()
	)
	contenido.add_child(volumen)

	_texto("Tamaño de interfaz",15,CLARO)
	var opciones := HBoxContainer.new()
	opciones.add_theme_constant_override("separation",8)
	contenido.add_child(opciones)
	var grupo := ButtonGroup.new()
	var nombres := ["Pequeño", "Mediano", "Grande"]
	for indice in range(nombres.size()):
		var boton := _boton(nombres[indice],Callable(self,"_seleccionar_tamano_interfaz").bind(indice),true)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.focus_mode = Control.FOCUS_ALL
		boton.toggle_mode = true
		boton.button_group = grupo
		boton.add_theme_stylebox_override("pressed",_estilo(COLOR_MENU,TURQUESA,2,true))
		boton.add_theme_stylebox_override("hover_pressed",_estilo(COLOR_MENU.lightened(0.18),TURQUESA,2,true))
		opciones.add_child(boton)
		boton.button_pressed = indice == _tamano_interfaz

func _guardar_volumen() -> void:
	if not _volumen_pendiente:
		return
	_volumen_pendiente = false
	Progreso.aplicar_volumen(Progreso.volumen_musica)

func _cargar_tamano_interfaz() -> void:
	var config := ConfigFile.new()
	var error := config.load(CONFIG_INTERFAZ)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_warning("No se pudo cargar el tamaño de interfaz: %d." % error)
		return
	var guardado: Variant = config.get_value("interfaz","tamano",2)
	if not guardado is int or guardado < 0 or guardado >= ESCALAS_INTERFAZ.size():
		push_warning("El tamaño de interfaz guardado no es válido.")
		return
	_tamano_interfaz = guardado

func _seleccionar_tamano_interfaz(indice: int) -> void:
	if indice < 0 or indice >= ESCALAS_INTERFAZ.size():
		push_error("Tamaño de interfaz inválido: %d." % indice)
		return
	_tamano_interfaz = indice
	_aplicar_tamano_interfaz()
	var config := ConfigFile.new()
	config.set_value("interfaz","tamano",_tamano_interfaz)
	var error := config.save(CONFIG_INTERFAZ)
	if error != OK:
		push_warning("No se pudo guardar el tamaño de interfaz: %d." % error)
		_aviso("No se pudo guardar el tamaño de interfaz.")

func _registrar_elemento_hud(elemento: Control, derecha: bool) -> void:
	_elementos_hud.append(elemento)
	elemento.resized.connect(_actualizar_pivote_hud.bind(elemento,derecha))
	_actualizar_pivote_hud(elemento,derecha)

func _actualizar_pivote_hud(elemento: Control, derecha: bool) -> void:
	elemento.pivot_offset = Vector2(elemento.size.x if derecha else 0.0,elemento.size.y)

func _centrar_pivote_modal() -> void:
	panel_modal.pivot_offset = panel_modal.size * 0.5

func _centrar_pivote_aviso() -> void:
	texto_aviso.pivot_offset = Vector2(texto_aviso.size.x * 0.5,0.0)

func _aplicar_tamano_interfaz() -> void:
	var escala := Vector2.ONE * float(ESCALAS_INTERFAZ[_tamano_interfaz])
	for elemento in _elementos_hud:
		elemento.scale = escala
	panel_modal.scale = escala
	texto_aviso.scale = escala

func _guardar_nombre(campo: LineEdit, aviso: Label) -> void:
	if _cambio_nombre_en_curso:
		return
	var nombre := campo.text.strip_edges()
	if nombre.is_empty():
		aviso.text = "Escribe un nombre antes de guardar."
		return
	_cambio_nombre_en_curso = true
	campo.editable = false
	boton_cerrar_modal.disabled = true
	for hijo in contenido.get_children():
		if hijo is Button:
			hijo.disabled = true
	aviso.text = "Guardando nombre..."
	var response: Dictionary = await Progreso.cambiar_nombre(nombre)
	_cambio_nombre_en_curso = false
	campo.editable = true
	boton_cerrar_modal.disabled = false
	for hijo in contenido.get_children():
		if hijo is Button:
			hijo.disabled = false
	if not bool(response.get("ok", false)):
		aviso.text = "No se pudo guardar: " + str(response.get("error", "Error desconocido."))
		return
	campo.text = Progreso.nombre_jugador
	aviso.text = "Nombre actualizado."
	_actualizar()

func _mostrar_misiones(revision: int) -> void:
	_texto("Cargando misiones...",15,TURQUESA)
	var usuario := str(SupabaseManager.current_user.get("id", ""))
	var response: Dictionary = await SupabaseManager.get_player_mission_progress()
	if revision != _revision_modal or modal_activo != "misiones":
		return
	_limpiar()
	if usuario != str(SupabaseManager.current_user.get("id", "")) or not SupabaseManager.is_logged_in:
		_texto("La sesión cambió al cargar las misiones.",15,AMBAR)
		return
	if not bool(response.get("ok", false)):
		_texto("No se pudieron cargar las misiones: " + str(response.get("error", "Error desconocido.")),15,AMBAR)
		_accion("Reintentar",func(): _abrir("misiones"))
		return
	var misiones: Dictionary = response.get("data", {})
	if misiones.is_empty():
		_texto("Aún no tienes misiones completadas.",16,TURQUESA)
		return
	_texto("Mejor resultado guardado por nivel",14,TURQUESA)
	var codigos := misiones.keys()
	codigos.sort()
	for codigo in codigos:
		var niveles: Dictionary = misiones[codigo]
		_texto(str(NOMBRES_MISIONES.get(codigo, str(codigo).replace("_", " ").capitalize())),17,AMBAR)
		var numeros := niveles.keys()
		numeros.sort_custom(func(a, b): return int(a) < int(b))
		for numero in numeros:
			var resultado: Dictionary = niveles[numero]
			var intentos := int(resultado.get("intentos", 0))
			_texto("Nivel %s  ·  %d ★  ·  %d puntos  ·  %d %s" % [
				str(numero), int(resultado.get("estrellas", 0)), int(resultado.get("puntos", 0)),
				intentos, "intento" if intentos == 1 else "intentos"
			],14,CLARO)

func _mostrar_tienda_skins(revision: int) -> void:
	_texto("Cargando catálogo de skins...",15,TURQUESA)
	var response: Dictionary = await SkinManager.load_state()
	if modal_activo != "tienda_skins" or revision != _revision_modal:
		return
	_limpiar()
	if not bool(response.get("ok", false)):
		_texto("No se pudo cargar la tienda: " + str(response.get("error", "Error desconocido.")),15,AMBAR)
		_accion("Reintentar",func(): _abrir("tienda_skins"))
		return
	_skins_tienda = SkinManager.shop_items()
	if _skins_tienda.is_empty():
		_texto("El catálogo de skins está vacío.",15,AMBAR)
		return
	var seleccion_existe := false
	for skin in _skins_tienda:
		if str(skin["code"]) == _skin_seleccionada:
			seleccion_existe = true
			break
	if not seleccion_existe:
		_skin_seleccionada = SkinManager.equipped_skin

	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation",10)
	contenido.add_child(cabecera)
	var coleccion := _label("COLECCIÓN  /  ELIGE TU SAFI",14,TURQUESA)
	coleccion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(coleccion)
	cabecera.add_child(_label("%d créditos" % Progreso.monedas,17,AMBAR))
	if not _error_tienda_skin.is_empty():
		_texto(_error_tienda_skin,14,AMBAR)
		_error_tienda_skin = ""

	var escaparate := HBoxContainer.new()
	escaparate.add_theme_constant_override("separation",12)
	escaparate.custom_minimum_size.y = 276
	contenido.add_child(escaparate)

	var desplazamiento := ScrollContainer.new()
	desplazamiento.custom_minimum_size = Vector2(300,276)
	desplazamiento.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazamiento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	escaparate.add_child(desplazamiento)
	var galeria := GridContainer.new()
	galeria.columns = 2
	galeria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	galeria.add_theme_constant_override("h_separation",8)
	galeria.add_theme_constant_override("v_separation",8)
	desplazamiento.add_child(galeria)
	var grupo := ButtonGroup.new()
	_tarjetas_skin.clear()
	for skin in _skins_tienda:
		_agregar_skin_a_galeria(galeria, grupo, skin)

	var destacado := PanelContainer.new()
	destacado.custom_minimum_size.x = 235
	destacado.add_theme_stylebox_override("panel",_estilo(Color("203e37"),AMBAR,1,true))
	escaparate.add_child(destacado)
	var detalle := _columna(destacado,5)
	detalle.add_child(_label("VISTA PREVIA",11,TURQUESA))
	_area_vista_skin = Control.new()
	_area_vista_skin.custom_minimum_size.y = 100
	_area_vista_skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_vista_skin.resized.connect(_centrar_vista_skin)
	detalle.add_child(_area_vista_skin)
	_nombre_vista_skin = _label("",18,CLARO)
	_nombre_vista_skin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.add_child(_nombre_vista_skin)
	_estado_vista_skin = _label("",14,AMBAR)
	_estado_vista_skin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.add_child(_estado_vista_skin)
	_accion_vista_skin = _boton("",_accionar_skin_seleccionada)
	detalle.add_child(_accion_vista_skin)
	_seleccionar_skin(_skin_seleccionada)

func _agregar_skin_a_galeria(galeria: GridContainer, grupo: ButtonGroup, skin: Dictionary) -> void:
	var code := str(skin["code"])
	var tarjeta := _boton("",Callable(self,"_seleccionar_skin").bind(code),true)
	tarjeta.custom_minimum_size = Vector2(130,130)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tarjeta.toggle_mode = true
	tarjeta.button_group = grupo
	tarjeta.tooltip_text = str(skin["name"])
	tarjeta.add_theme_stylebox_override("normal",_estilo(Color("203b38"),BORDE,1,true))
	tarjeta.add_theme_stylebox_override("hover",_estilo(Color("31554a"),TURQUESA,2,true))
	tarjeta.add_theme_stylebox_override("pressed",_estilo(Color("40503b"),AMBAR,2,true))
	tarjeta.add_theme_stylebox_override("hover_pressed",_estilo(Color("4a5b41"),AMBAR,2,true))
	galeria.add_child(tarjeta)
	_tarjetas_skin[code] = tarjeta

	var contenido_tarjeta := VBoxContainer.new()
	tarjeta.add_child(contenido_tarjeta)
	contenido_tarjeta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenido_tarjeta.offset_left = 8
	contenido_tarjeta.offset_right = -8
	contenido_tarjeta.offset_top = 5
	contenido_tarjeta.offset_bottom = -5
	contenido_tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido_tarjeta.add_theme_constant_override("separation",2)
	var vista := TextureRect.new()
	var textura: Texture2D = SkinManager.front_texture(code)
	if textura != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = textura
		atlas.region = Rect2(0,0,64,64)
		vista.texture = atlas
	vista.custom_minimum_size.y = 60
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido_tarjeta.add_child(vista)
	var nombre := _label(str(skin["name"]),13,CLARO)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido_tarjeta.add_child(nombre)
	var color_estado := TURQUESA if bool(skin["owned"]) and bool(skin["available"]) else AMBAR
	var estado := _label(_resumen_skin(skin),12,color_estado)
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido_tarjeta.add_child(estado)

func _resumen_skin(skin: Dictionary) -> String:
	if not bool(skin["available"]):
		return "No disponible"
	if bool(skin["equipped"]):
		return "En uso"
	if bool(skin["owned"]):
		return "Adquirida"
	if not bool(skin["purchasable"]):
		return "No disponible"
	return "%d créditos" % int(skin["price"])

func _seleccionar_skin(code: String) -> void:
	var seleccion: Dictionary = {}
	for skin in _skins_tienda:
		if str(skin["code"]) == code:
			seleccion = skin
			break
	if seleccion.is_empty():
		push_error("La skin seleccionada no está en el catálogo: " + code)
		return
	_skin_seleccionada = code
	for codigo in _tarjetas_skin:
		var tarjeta: Button = _tarjetas_skin[codigo]
		tarjeta.button_pressed = codigo == code
	_nombre_vista_skin.text = str(seleccion["name"])
	_estado_vista_skin.text = _resumen_skin(seleccion)
	_estado_vista_skin.add_theme_color_override("font_color",TURQUESA if bool(seleccion["owned"]) else AMBAR)
	_accion_vista_skin.disabled = _operacion_skin_en_curso
	_sprite_vista_skin = null
	for hijo in _area_vista_skin.get_children():
		_area_vista_skin.remove_child(hijo)
		hijo.queue_free()
	if bool(seleccion["available"]):
		var frames := SkinManager.create_sprite_frames(code)
		if frames != null:
			_sprite_vista_skin = AnimatedSprite2D.new()
			_sprite_vista_skin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_sprite_vista_skin.sprite_frames = frames
			_sprite_vista_skin.scale = Vector2(1.5,1.5)
			_area_vista_skin.add_child(_sprite_vista_skin)
			_centrar_vista_skin()
			_sprite_vista_skin.play("Frontal")
		else:
			_estado_vista_skin.text = "No se pudo cargar la vista previa."
	else:
		var sin_vista := _label("Vista no disponible",13,TURQUESA)
		_area_vista_skin.add_child(sin_vista)
		sin_vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sin_vista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sin_vista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	if not bool(seleccion["available"]):
		_estado_vista_skin.text = "No disponible: faltan recursos gráficos."
		_accion_vista_skin.text = "No disponible"
		_accion_vista_skin.disabled = true
	elif bool(seleccion["equipped"]):
		_accion_vista_skin.text = "En uso"
		_accion_vista_skin.disabled = true
	elif bool(seleccion["owned"]):
		_accion_vista_skin.text = "Equipar"
	elif bool(seleccion["purchasable"]):
		_accion_vista_skin.text = "Comprar · %d créditos" % int(seleccion["price"])
	else:
		_accion_vista_skin.text = "No disponible"
		_accion_vista_skin.disabled = true
	var color_accion := COLOR_TIENDA if not bool(seleccion["owned"]) else BOTON_FONDO
	var borde_accion := AMBAR if not bool(seleccion["owned"]) else TURQUESA
	_accion_vista_skin.add_theme_stylebox_override("normal",_estilo(color_accion,borde_accion,1))
	_accion_vista_skin.add_theme_stylebox_override("hover",_estilo(color_accion.lightened(0.18),borde_accion,2))
	_accion_vista_skin.add_theme_stylebox_override("pressed",_estilo(color_accion.darkened(0.2),borde_accion,2))

func _centrar_vista_skin() -> void:
	if is_instance_valid(_sprite_vista_skin) and is_instance_valid(_area_vista_skin):
		_sprite_vista_skin.position = _area_vista_skin.size * 0.5

func _accionar_skin_seleccionada() -> void:
	if _operacion_skin_en_curso:
		return
	for skin in _skins_tienda:
		if str(skin["code"]) != _skin_seleccionada:
			continue
		if not bool(skin["available"]):
			return
		if bool(skin["owned"]) and not bool(skin["equipped"]):
			_accion_vista_skin.disabled = true
			_accion_vista_skin.text = "Procesando..."
			_equipar_skin(_skin_seleccionada)
		elif bool(skin["purchasable"]) and not bool(skin["owned"]):
			_accion_vista_skin.disabled = true
			_accion_vista_skin.text = "Procesando..."
			_comprar_skin(_skin_seleccionada)
		return
	push_error("No se encontró la skin seleccionada para la operación.")

func _comprar_skin(skin_code: String) -> void:
	await _procesar_compra_skin(skin_code)

func _equipar_skin(skin_code: String) -> void:
	await _procesar_equipar_skin(skin_code)

func _procesar_compra_skin(skin_code: String) -> void:
	if _operacion_skin_en_curso:
		return
	_operacion_skin_en_curso = true
	var response: Dictionary = await SkinManager.purchase_skin(skin_code)
	_operacion_skin_en_curso = false
	if not bool(response.get("ok", false)):
		_error_tienda_skin = str(response.get("error", "No se pudo completar la compra."))
	if modal_activo == "tienda_skins":
		_abrir("tienda_skins")

func _procesar_equipar_skin(skin_code: String) -> void:
	if _operacion_skin_en_curso:
		return
	_operacion_skin_en_curso = true
	var response: Dictionary = await SkinManager.equip_skin(skin_code)
	_operacion_skin_en_curso = false
	if not bool(response.get("ok", false)):
		_error_tienda_skin = str(response.get("error", "No se pudo equipar la skin."))
	if modal_activo == "tienda_skins":
		_abrir("tienda_skins")

func _cerrar() -> void:
	if _eliminacion_en_curso or _cambio_nombre_en_curso:
		return
	_revision_modal += 1
	modal_activo = ""
	if is_instance_valid(_animacion_modal):
		_animacion_modal.kill()
	overlay.modulate.a = 1.0
	overlay.hide()
	get_tree().paused = false

func _actualizar_skin(_skin_code: String = "") -> void:
	var sprite: AnimatedSprite2D
	for child in jugador.get_children():
		if child is AnimatedSprite2D:
			sprite = child as AnimatedSprite2D
			break
	if sprite == null:
		push_error("No se encontró el AnimatedSprite2D del jugador para aplicar la skin.")
		return
	if not SkinManager.apply_to_sprite(sprite):
		push_error("No se pudo aplicar la skin equipada al jugador.")
	if not is_instance_valid(retrato_jugador):
		return
	var textura: Texture2D = SkinManager.front_texture(SkinManager.equipped_skin)
	if textura == null:
		push_error("No se pudo cargar el retrato de la skin equipada.")
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = textura
	atlas.region = Rect2(0,0,64,64)
	retrato_jugador.texture = atlas

func _salir() -> void:
	SupabaseManager.logout()
	get_tree().paused = false
	Progreso.escala_campus()
	get_tree().change_scene_to_file("res://Login/login.tscn")

func _eliminar_cuenta() -> void:
	if _eliminacion_en_curso:
		return
	_eliminacion_en_curso = true
	boton_cerrar_modal.disabled = true
	for hijo in contenido.get_children():
		if hijo is Button:
			hijo.disabled = true
	var response: Dictionary = await SupabaseManager.delete_account()
	_eliminacion_en_curso = false
	if not bool(response.get("ok", false)):
		boton_cerrar_modal.disabled = false
		for hijo in contenido.get_children():
			if hijo is Button:
				hijo.disabled = false
		SupabaseManager.report_progress_error(
			"No se pudo eliminar la cuenta: " + str(response.get("error", "Error desconocido."))
		)
		return
	SupabaseManager.logout()
	get_tree().paused = false
	Progreso.escala_campus()
	var error := get_tree().change_scene_to_file("res://Login/login.tscn")
	if error != OK:
		push_error("La cuenta se eliminó, pero no se pudo abrir el inicio de sesión (código %d)." % error)

func _tiempo() -> String:
	var segundos: int = int(Progreso.segundos_totales)
	return "%02d:%02d:%02d" % [int(segundos/3600.0),int(segundos/60.0)%60,segundos%60]

func _actualizar() -> void:
	if Progreso.perfil_activo.is_empty():
		texto_perfil.text = "SAFI"
		texto_estrellas.text = "★  —"
		texto_monedas.text = "— créditos"
	else:
		texto_perfil.text = Progreso.nombre_jugador
		texto_estrellas.text = "★  %d" % Progreso.estrellas_totales
		texto_monedas.text = "%d créditos" % Progreso.monedas

func _aviso(texto: String) -> void:
	texto_aviso.text = texto
	texto_aviso.show()
	aviso_restante = 5.0

func _process(delta: float) -> void:
	if jugador == null: return
	_actualizar()
	if aviso_restante > 0:
		aviso_restante -= delta
		if aviso_restante <= 0: texto_aviso.hide()

func _input(event: InputEvent) -> void:

	if GameManager.dialogo_activo:
		return

	if _eliminacion_en_curso or _cambio_nombre_en_curso or jugador == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var codigo: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if get_viewport().gui_get_focus_owner() is LineEdit and codigo != KEY_ESCAPE:
		return

	if codigo == KEY_ESCAPE:
		if modal_activo.is_empty():
			_abrir("pausa")
		else:
			_cerrar()
	elif codigo == KEY_J:
		_abrir("misiones")
	elif codigo == KEY_M:
		_abrir("mapa")
	elif codigo == KEY_T:
		_abrir("tienda_skins")
	elif codigo == KEY_TAB:
		_abrir("perfil")
	elif codigo == KEY_H and modal_activo.is_empty():
		hud_fijo.visible = not hud_fijo.visible
		if not hud_fijo.visible:
			_aviso("H: volver a mostrar la interfaz")
	else:
		return

	get_viewport().set_input_as_handled()
