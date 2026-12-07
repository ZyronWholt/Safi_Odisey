extends CanvasLayer
## HUD del campus. No modifica autenticación, base remota ni la geometría del mapa.
const MINIMAPA = preload("res://UI/minimapa.gd")
const RETRATO = preload("res://Jugadores/SIST_SAFI/SISTSAFI_Frontal-Sheet.png")
const FONDO := Color("152c2ef2")
const BORDE := Color("9eae83")
const ORO := Color("efc86e")
const CLARO := Color("fff3d7")
const VERDE := Color("a4d9b3")
var jugador: CharacterBody2D
var interfaz: Control
var hud_fijo: Control
var overlay: ColorRect
var contenido: VBoxContainer
var titulo_modal: Label
var texto_perfil: Label
var texto_nivel: Label
var xp: ProgressBar
var texto_monedas: Label
var texto_tiempo: Label
var texto_objetivo: Label
var texto_aviso: Label
var modal_activo := ""
var aviso_restante: float = 0.0

func _ready() -> void:
	jugador = get_parent().get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	if jugador == null: return
	Progreso.activar_perfil()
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
	_actualizar()
	if not Progreso.error_guardado.is_empty():
		_aviso(Progreso.error_guardado)

func _estilo(color: Color, borde: Color = BORDE, ancho: int = 2, compacto: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.border_color = borde
	st.set_border_width_all(ancho)
	st.set_corner_radius_all(3)
	st.content_margin_left = 7 if compacto else 12
	st.content_margin_right = 7 if compacto else 12
	st.content_margin_top = 4 if compacto else 8
	st.content_margin_bottom = 4 if compacto else 8
	return st

func _label(texto: String, tam: int = 15, color: Color = CLARO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size",tam)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(texto: String, accion: Callable, compacto: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 24 if compacto else 32
	b.add_theme_font_size_override("font_size",12 if compacto else 14)
	b.add_theme_color_override("font_color",CLARO)
	b.add_theme_stylebox_override("normal",_estilo(Color("294b47"),BORDE,1,compacto))
	b.add_theme_stylebox_override("hover",_estilo(Color("426854"),ORO,2,compacto))
	b.add_theme_stylebox_override("pressed",_estilo(Color("183f3a"),ORO,2,compacto))
	b.add_theme_stylebox_override("disabled",_estilo(Color("263333"),Color("556361"),1,compacto))
	b.pressed.connect(accion)
	return b

func _boton_hud(texto: String, accion: Callable) -> Button:
	return _boton(texto,accion,true)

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
	panel.add_theme_stylebox_override("panel",_estilo(FONDO,BORDE,1 if compacto else 2,compacto))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _columna(padre: Control, separacion: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",separacion)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(v)
	return v

func _construir_hud() -> void:
	var perfil := _panel(hud_fijo,Vector4.ZERO,Vector4(8,8,210,72),true)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation",6)
	perfil.add_child(fila)
	var retrato := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = RETRATO
	atlas.region = Rect2(0,0,64,64)
	retrato.texture = atlas
	retrato.custom_minimum_size = Vector2(44,44)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(retrato)
	var info := _columna(fila,2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto_perfil = _label("SAFI",14,CLARO)
	texto_perfil.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(texto_perfil)
	texto_nivel = _label("Nivel 1",11,VERDE)
	info.add_child(texto_nivel)
	xp = ProgressBar.new()
	xp.max_value = 100
	xp.show_percentage = false
	xp.custom_minimum_size.y = 7
	xp.add_theme_stylebox_override("background",_estilo(Color("283c3d"),Color("283c3d"),0,true))
	xp.add_theme_stylebox_override("fill",_estilo(Color("8dc29d"),Color("8dc29d"),0,true))
	info.add_child(xp)
	var saldo := _panel(hud_fijo,Vector4(1,0,1,0),Vector4(-188,8,-8,65),true)
	var saldo_col := _columna(saldo,3)
	var arriba := HBoxContainer.new()
	saldo_col.add_child(arriba)
	texto_monedas = _label("0 Zafi Coins",14,ORO)
	texto_monedas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arriba.add_child(texto_monedas)
	arriba.add_child(_boton_hud("ESC",func(): _abrir("pausa")))
	texto_tiempo = _label("Tiempo 00:00",11,VERDE)
	saldo_col.add_child(texto_tiempo)
	var objetivo := _panel(hud_fijo,Vector4(1,0,1,0),Vector4(-188,71,-8,124),true)
	var objetivo_col := _columna(objetivo,3)
	texto_objetivo = _label("",11,CLARO)
	texto_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objetivo_col.add_child(texto_objetivo)
	objetivo_col.add_child(_boton_hud("Misiones [J]",func(): _abrir("misiones")))
	var mapa := _panel(hud_fijo,Vector4(1,1,1,1),Vector4(-166,-121,-8,-8),true)
	var mapa_col := _columna(mapa,3)
	var mapa_titulo := HBoxContainer.new()
	mapa_col.add_child(mapa_titulo)
	var l := _label("CAMPUS",11,ORO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapa_titulo.add_child(l)
	mapa_titulo.add_child(_boton_hud("M",func(): _abrir("mapa")))
	var mini := Control.new()
	mini.set_script(MINIMAPA)
	mini.set("jugador",jugador)
	mini.custom_minimum_size = Vector2(136,72)
	mini.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mapa_col.add_child(mini)
	var pie := _panel(hud_fijo,Vector4(0,1,0,1),Vector4(8,-34,348,-8),true)
	var pie_l := _label("WASD · E · J · M · I · TAB · ESC · H: Ocultar UI",11,VERDE)
	pie_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pie.add_child(pie_l)
	texto_aviso = _label("",14,ORO)
	interfaz.add_child(texto_aviso)
	texto_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	texto_aviso.offset_left = -230
	texto_aviso.offset_right = 230
	texto_aviso.offset_top = 16
	texto_aviso.offset_bottom = 46
	texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_aviso.add_theme_stylebox_override("normal",_estilo(FONDO,ORO,1,true))
	texto_aviso.hide()

func _construir_modal() -> void:
	overlay = ColorRect.new()
	interfaz.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("081819d9")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := _panel(overlay,Vector4(0.5,0.5,0.5,0.5),Vector4(-345,-235,345,235))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _columna(panel,9)
	var fila := HBoxContainer.new()
	v.add_child(fila)
	titulo_modal = _label("",23,ORO)
	titulo_modal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(titulo_modal)
	fila.add_child(_boton("Cerrar [ESC]",_cerrar))
	v.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	contenido = _columna(scroll,8)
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

func _accion(texto: String, accion: Callable) -> void:
	contenido.add_child(_boton(texto,accion))

func _abrir(tipo: String) -> void:
	if jugador == null: return
	modal_activo = tipo
	get_tree().paused = true
	overlay.show()
	_limpiar()
	match tipo:
		"pausa":
			titulo_modal.text = "SAFI ODYSSEY  /  PAUSA"
			_accion("Continuar partida",_cerrar)
			_accion("Misiones y niveles",func(): _abrir("misiones"))
			_accion("Perfil y progreso",func(): _abrir("perfil"))
			_accion("Inventario de medallas",func(): _abrir("inventario"))
			_accion("Mapa del TESH",func(): _abrir("mapa"))
			_accion("Configuración de música",func(): _abrir("audio"))
			_accion("Guardar progreso local",_guardar)
			_accion("Cerrar sesión",func(): _abrir("salir"))
			_texto("Controles: WASD mover · E interactuar · J misiones · M mapa · I medallas · TAB perfil · H mostrar/ocultar HUD.",13,VERDE)
		"misiones":
			titulo_modal.text = "MISIONES"
			_texto("Consulta las actividades en los edificios del campus.",18,ORO)
			_texto("Acércate a las entradas de cada carrera para iniciar sus actividades.",16,VERDE)
		"perfil":
			titulo_modal.text = "PERFIL DEL JUGADOR"
			_texto(Progreso.nombre_jugador,24,ORO)
			_texto("Nivel general %d · XP %d · Zafi Coins %d" % [Progreso.nivel_jugador(),Progreso.xp_total(),Progreso.monedas],18)
			_texto("Tiempo de juego: %s" % _tiempo(),16)
			_texto("Progreso guardado en este equipo por cuenta. La autenticación de Supabase sigue siendo la original.",14,VERDE)
			_accion("Guardar progreso local",_guardar)
		"inventario":
			titulo_modal.text = "INVENTARIO  /  MEDALLAS"
			_texto("Sin medallas todavía",18,ORO)
			_texto("Aquí aparecerán las recompensas obtenidas cuando se incorporen actividades.",14,VERDE)
		"mapa":
			titulo_modal.text = "MAPA DEL TESH"
			_texto("Verde claro: tu posición en el campus",14,VERDE)
			var plano := Control.new()
			plano.set_script(MINIMAPA)
			plano.set("jugador",jugador)
			plano.custom_minimum_size.y = 290
			contenido.add_child(plano)
		"audio":
			titulo_modal.text = "CONFIGURACIÓN"
			_texto("Música del campus y salones",18,ORO)
			var slider := HSlider.new()
			slider.min_value = 0
			slider.max_value = 1
			slider.step = 0.05
			slider.value = Progreso.volumen_musica
			slider.custom_minimum_size.y = 40
			contenido.add_child(slider)
			var porcentaje := _label("%d %%" % roundi(slider.value*100),16,VERDE)
			contenido.add_child(porcentaje)
			slider.value_changed.connect(func(valor: float):
				Progreso.aplicar_volumen(valor)
				porcentaje.text = "%d %%" % roundi(valor*100))
			_texto("Se conserva la música original y su configuración de reproducción. El volumen elegido queda guardado en este equipo.",15)
		"salir":
			titulo_modal.text = "CERRAR SESIÓN"
			_texto("Se guardará tu progreso local y regresarás al inicio de sesión.",18)
			_accion("Confirmar salida",_salir)
			_accion("Cancelar",func(): _abrir("pausa"))

func _cerrar() -> void:
	modal_activo = ""
	overlay.hide()
	get_tree().paused = false

func _guardar() -> void:
	var ok: bool = Progreso.guardar_campus(jugador.global_position)
	_cerrar()
	_aviso("Progreso guardado en este equipo." if ok else Progreso.error_guardado)

func _salir() -> void:
	if not Progreso.guardar_campus(jugador.global_position):
		_cerrar()
		_aviso(Progreso.error_guardado)
		return
	SupabaseManager.logout()
	get_tree().paused = false
	Progreso.escala_campus()
	get_tree().change_scene_to_file("res://Login/login.tscn")

func _tiempo() -> String:
	var segundos: int = int(Progreso.segundos_totales)
	return "%02d:%02d:%02d" % [int(segundos/3600.0),int(segundos/60.0)%60,segundos%60]

func _actualizar() -> void:
	texto_perfil.text = Progreso.nombre_jugador
	texto_nivel.text = "Nivel %d · %d/100 XP" % [Progreso.nivel_jugador(),Progreso.xp_total()%100]
	xp.value = Progreso.xp_total()%100
	texto_monedas.text = "%d Zafi Coins" % Progreso.monedas
	texto_tiempo.text = "Tiempo %s" % _tiempo()
	texto_objetivo.text = "Explora el campus"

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
	if jugador == null or not (event is InputEventKey) or not event.pressed or event.echo: return
	var codigo: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if codigo == KEY_ESCAPE:
		if modal_activo.is_empty(): _abrir("pausa")
		else: _cerrar()
	elif codigo == KEY_J: _abrir("misiones")
	elif codigo == KEY_M: _abrir("mapa")
	elif codigo == KEY_I: _abrir("inventario")
	elif codigo == KEY_TAB: _abrir("perfil")
	elif codigo == KEY_H and modal_activo.is_empty():
		hud_fijo.visible = not hud_fijo.visible
		if not hud_fijo.visible: _aviso("H: volver a mostrar la interfaz")
	else: return
	get_viewport().set_input_as_handled()
