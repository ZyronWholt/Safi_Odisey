extends CanvasLayer
## HUD del campus. No modifica autenticación, base remota ni la geometría del mapa.
const MINIMAPA = preload("res://UI/minimapa.gd")
const ICONO_TIENDA_SKINS = preload("res://UI/tienda_skins.svg")
# Verde bosque transmite calma y progreso; oro reserva énfasis para recompensas.
const FONDO := Color("103a2edd")
const BORDE := Color("8bbf9a")
const AMBAR := Color("f5c25e")
const CLARO := Color("fff8e7")
const TURQUESA := Color("a4d7b5")
const BOTON_FONDO := Color("244a36")
const BOTON_HOVER := Color("37734f")
const BOTON_PRESIONADO := Color("173d2a")
const SALIDA_FONDO := Color("623d35")
const SALIDA_HOVER := Color("8b5041")
const SALIDA_PRESIONADO := Color("482d2a")
const SALIDA_BORDE := Color("e49a7d")
const PELIGRO_FONDO := Color("7a2828")
const PELIGRO_HOVER := Color("a33d39")
const PELIGRO_PRESIONADO := Color("5e1e1e")
const PELIGRO_BORDE := Color("ff9a88")
var jugador: CharacterBody2D
var interfaz: Control
var hud_fijo: Control
var overlay: ColorRect
var contenido: VBoxContainer
var retrato_jugador: TextureRect
var titulo_modal: Label
var texto_perfil: Label
var texto_estrellas: Label
var texto_monedas: Label
var texto_objetivo: Label
var texto_aviso: Label
var boton_cerrar_modal: Button
var modal_activo := ""
var aviso_restante: float = 0.0
var _eliminacion_en_curso := false
var _operacion_skin_en_curso := false
var _error_tienda_skin := ""
var _interfaz_visible_antes_dialogo := true

func _ready() -> void:
	jugador = get_parent().get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	if jugador == null: return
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
	st.set_corner_radius_all(10 if compacto else 16)
	st.content_margin_left = 11 if compacto else 20
	st.content_margin_right = 11 if compacto else 20
	st.content_margin_top = 6 if compacto else 12
	st.content_margin_bottom = 6 if compacto else 12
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
	b.custom_minimum_size.y = 28 if compacto else 38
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
	var perfil := _panel(hud_fijo,Vector4.ZERO,Vector4(16,16,248,88),true)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation",10)
	perfil.add_child(fila)
	retrato_jugador = TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = SkinManager.front_texture(SkinManager.equipped_skin)
	atlas.region = Rect2(0,0,64,64)
	retrato_jugador.texture = atlas
	retrato_jugador.custom_minimum_size = Vector2(48,48)
	retrato_jugador.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato_jugador.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato_jugador.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(retrato_jugador)
	var info := _columna(fila,2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto_perfil = _label("SAFI",15,CLARO)
	texto_perfil.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(texto_perfil)
	texto_estrellas = _label("— ★",12,AMBAR)
	info.add_child(texto_estrellas)
	var estado := _panel(hud_fijo,Vector4(1,0,1,0),Vector4(-250,16,-16,140),true)
	var estado_col := _columna(estado,4)
	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation",8)
	estado_col.add_child(arriba)
	var etiqueta_creditos := _label("CRÉDITOS",10,TURQUESA)
	etiqueta_creditos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(etiqueta_creditos)
	texto_monedas = _label("0",16,AMBAR)
	texto_monedas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto_monedas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(texto_monedas)
	var boton_skins := _boton_hud("",func(): _abrir("tienda_skins"))
	boton_skins.icon = ICONO_TIENDA_SKINS
	boton_skins.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton_skins.custom_minimum_size.x = 34
	boton_skins.tooltip_text = "Tienda de skins"
	arriba.add_child(boton_skins)
	arriba.add_child(_boton_hud("ESC",func(): _abrir("pausa")))
	estado_col.add_child(_label("OBJETIVO",10,TURQUESA))
	texto_objetivo = _label("",12,CLARO)
	texto_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado_col.add_child(texto_objetivo)
	estado_col.add_child(_boton_hud("Misiones [J]",func(): _abrir("misiones")))
	var mapa := _panel(hud_fijo,Vector4(1,1,1,1),Vector4(-220,-170,-16,-16),true)
	var mapa_col := _columna(mapa,3)
	var mapa_titulo := HBoxContainer.new()
	mapa_col.add_child(mapa_titulo)
	var l := _label("MAPA DEL CAMPUS",11,TURQUESA)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapa_titulo.add_child(l)
	mapa_titulo.add_child(_boton_hud("M",func(): _abrir("mapa")))
	var mini := Control.new()
	mini.set_script(MINIMAPA)
	mini.set("jugador",jugador)
	mini.custom_minimum_size = Vector2(180,96)
	mini.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mapa_col.add_child(mini)
	texto_aviso = _label("",14,AMBAR)
	interfaz.add_child(texto_aviso)
	texto_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	texto_aviso.offset_left = -230
	texto_aviso.offset_right = 230
	texto_aviso.offset_top = 16
	texto_aviso.offset_bottom = 46
	texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_aviso.add_theme_stylebox_override("normal",_estilo(FONDO,AMBAR,1,true))
	texto_aviso.hide()

func _construir_modal() -> void:
	overlay = ColorRect.new()
	interfaz.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("071811e0")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := _panel(overlay,Vector4(0.5,0.5,0.5,0.5),Vector4(-345,-235,345,235))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _columna(panel,9)
	var fila := HBoxContainer.new()
	v.add_child(fila)
	titulo_modal = _label("",23,AMBAR)
	titulo_modal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(titulo_modal)
	boton_cerrar_modal = _boton("Cerrar [ESC]",_cerrar)
	fila.add_child(boton_cerrar_modal)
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

func _accion(texto: String, accion: Callable, tono: String = "normal") -> void:
	contenido.add_child(_boton(texto,accion,false,tono))

func _abrir(tipo: String) -> void:
	if jugador == null: return
	modal_activo = tipo
	get_tree().paused = true
	overlay.show()
	_limpiar()
	titulo_modal.add_theme_color_override("font_color",AMBAR)
	match tipo:
		"pausa":
			titulo_modal.text = "SAFI ODYSSEY  /  PAUSA"
			_accion("Continuar partida",_cerrar)
			_accion("Misiones y niveles",func(): _abrir("misiones"))
			_accion("Perfil y progreso",func(): _abrir("perfil"))
			_accion("Mapa del TESH",func(): _abrir("mapa"))
			_accion("Configuración de música",func(): _abrir("audio"))
			contenido.add_child(HSeparator.new())
			_texto("CUENTA",11,TURQUESA)
			_accion("Cerrar sesión",func(): _abrir("salir"),"salida")
			_accion("Eliminar cuenta",func(): _abrir("eliminar_cuenta"),"peligro")
			_texto("Controles: WASD mover · E entrar · F1 hablar/cerrar chat NPC · J misiones · M mapa · TAB perfil · H mostrar/ocultar HUD.",13,TURQUESA)
		"misiones":
			titulo_modal.text = "MISIONES"
			_texto("Consulta las actividades en los edificios del campus.",18,AMBAR)
			_texto("Acércate a las entradas de cada carrera para iniciar sus actividades.",16,TURQUESA)
		"tienda_skins":
			titulo_modal.text = "TIENDA DE SKINS"
			_mostrar_tienda_skins()
		"perfil":
			titulo_modal.text = "PERFIL DEL JUGADOR"
			_texto(Progreso.nombre_jugador,24,AMBAR)
			_texto("Estrellas acumuladas: %d" % Progreso.estrellas_totales,18,AMBAR)
			_texto("Tiempo de juego: %s" % _tiempo(),16)
			_texto("Tu progreso se guarda en Supabase para esta cuenta.",14,TURQUESA)
		"mapa":
			titulo_modal.text = "MAPA DEL TESH"
			_texto("Verde menta: tu posición en el campus",14,TURQUESA)
			var plano := Control.new()
			plano.set_script(MINIMAPA)
			plano.set("jugador",jugador)
			plano.custom_minimum_size.y = 290
			contenido.add_child(plano)
		"audio":
			titulo_modal.text = "CONFIGURACIÓN"
			_texto("Música del campus y salones",18,AMBAR)
			var slider := HSlider.new()
			slider.min_value = 0
			slider.max_value = 1
			slider.step = 0.05
			slider.value = Progreso.volumen_musica
			slider.custom_minimum_size.y = 40
			contenido.add_child(slider)
			var porcentaje := _label("%d %%" % roundi(slider.value*100),16,TURQUESA)
			contenido.add_child(porcentaje)
			slider.value_changed.connect(func(valor: float):
				Progreso.aplicar_volumen(valor)
				porcentaje.text = "%d %%" % roundi(valor*100))
			_texto("Se conserva la música original y su configuración de reproducción. El volumen elegido queda guardado en este equipo.",15)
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
			_accion("Cancelar",func(): _abrir("pausa"))
		"confirmar_eliminacion":
			titulo_modal.text = "CONFIRMACIÓN FINAL"
			titulo_modal.add_theme_color_override("font_color",PELIGRO_BORDE)
			_texto("SEGUNDA Y ÚLTIMA CONFIRMACIÓN",13,PELIGRO_BORDE)
			_texto("Se borrarán el perfil, créditos, estrellas, misiones, posición y demás datos de Supabase. No será posible recuperar la cuenta.",17)
			_accion("Eliminar cuenta definitivamente",_eliminar_cuenta,"peligro")
			_accion("Cancelar",func(): _abrir("pausa"))

func _mostrar_tienda_skins() -> void:
	_texto("Cargando catálogo de skins...",15,TURQUESA)
	var response: Dictionary = await SkinManager.load_state()
	if modal_activo != "tienda_skins":
		return
	_limpiar()
	if not bool(response.get("ok", false)):
		_texto("No se pudo cargar la tienda: " + str(response.get("error", "Error desconocido.")),15,AMBAR)
		_accion("Reintentar",func(): _abrir("tienda_skins"))
		return
	_texto("Saldo: %d créditos" % Progreso.monedas,18,AMBAR)
	if not _error_tienda_skin.is_empty():
		_texto(_error_tienda_skin,14,AMBAR)
		_error_tienda_skin = ""
	for skin in SkinManager.shop_items():
		_agregar_skin_a_tienda(skin)

func _agregar_skin_a_tienda(skin: Dictionary) -> void:
	var tarjeta := PanelContainer.new()
	tarjeta.add_theme_stylebox_override("panel",_estilo(Color("173d2a"),BORDE,1,true))
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenido.add_child(tarjeta)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation",10)
	tarjeta.add_child(fila)
	var vista := TextureRect.new()
	var textura: Texture2D = SkinManager.front_texture(str(skin["code"]))
	if textura != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = textura
		atlas.region = Rect2(0,0,64,64)
		vista.texture = atlas
	vista.custom_minimum_size = Vector2(52,52)
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(vista)
	var detalles := VBoxContainer.new()
	detalles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detalles.add_child(_label(str(skin["name"]),15,AMBAR))
	if not bool(skin["available"]):
		detalles.add_child(_label("No disponible: faltan recursos gráficos.",12,TURQUESA))
	elif bool(skin["equipped"]):
		detalles.add_child(_label("En uso",12,TURQUESA))
	elif bool(skin["owned"]):
		detalles.add_child(_label("Adquirida · %d créditos" % int(skin["price"]),12,TURQUESA))
	else:
		detalles.add_child(_label("Precio: %d créditos" % int(skin["price"]),12,TURQUESA))
	fila.add_child(detalles)
	var code := str(skin["code"])
	var boton: Button
	if not bool(skin["available"]):
		boton = _boton("Incompleta",func(): _cerrar(),true)
		boton.disabled = true
	elif bool(skin["equipped"]):
		boton = _boton("En uso",func(): _cerrar(),true)
		boton.disabled = true
	elif bool(skin["owned"]):
		boton = _boton("Equipar",Callable(self,"_equipar_skin").bind(code),true)
	elif bool(skin["purchasable"]):
		boton = _boton("Comprar",Callable(self,"_comprar_skin").bind(code),true)
	else:
		boton = _boton("No disponible",func(): _cerrar(),true)
		boton.disabled = true
	boton.custom_minimum_size.x = 104
	fila.add_child(boton)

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
	modal_activo = ""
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
		texto_estrellas.text = "— ★"
		texto_monedas.text = "—"
	else:
		texto_perfil.text = Progreso.nombre_jugador
		texto_estrellas.text = "%d ★" % Progreso.estrellas_totales
		texto_monedas.text = "%d" % Progreso.monedas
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

	if GameManager.dialogo_activo:
		return

	if _eliminacion_en_curso or jugador == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var codigo: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode

	if codigo == KEY_ESCAPE:
		if modal_activo.is_empty():
			_abrir("pausa")
		else:
			_cerrar()
	elif codigo == KEY_J:
		_abrir("misiones")
	elif codigo == KEY_M:
		_abrir("mapa")
	elif codigo == KEY_TAB:
		_abrir("perfil")
	elif codigo == KEY_H and modal_activo.is_empty():
		hud_fijo.visible = not hud_fijo.visible
		if not hud_fijo.visible:
			_aviso("H: volver a mostrar la interfaz")
	else:
		return

	get_viewport().set_input_as_handled()
