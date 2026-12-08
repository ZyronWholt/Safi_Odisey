extends Node2D
## Tercera misión de administración. Reutiliza el acabado gráfico de la oficina,
## con estaciones nuevas y un flujo de cotización y autorización.
const DATOS = preload("res://Misiones/Administracion/Presupuesto_TESH/datos_presupuesto.gd")
const MUEBLE = preload("res://Misiones/Administracion/Cuentas_TESH/mueble_oficina.gd")
const JUGADOR = preload("res://Misiones/Administracion/Cafeteria_TESH/jugador.gd")
const CREMA := Color("fff1d2")
const ORO := Color("d6b877")
const VERDE := Color("a8d6b0")
const POSICIONES := [Vector2(360,505),Vector2(770,505),Vector2(1180,505)]
const POS_PC := Vector2(770,780)
const POS_AYUDA := Vector2(305,780)
var nivel: int = 1
var caso: Dictionary = {}
var elegidas: Dictionary = {}
var errores: int = 0
var tiempo: float = 0.0
var terminado := false
var mundo: Node2D
var jugador: CharacterBody2D
var muebles: Array[Node2D] = []
var puntos: Array[Vector2] = []
var capa: CanvasLayer
var ui: Control
var oscurecer: ColorRect
var contenido: VBoxContainer
var acciones: HBoxContainer
var titulo_modal: Label
var estado: Label
var contexto: Label
var aviso: Label
var modal_abierto := false
var modal_tipo := ""
var estacion := -1
var aviso_tiempo: float = 0.0

func _enter_tree() -> void:
	ProgresoAdmin.escala_mision()

func _ready() -> void:
	if not await ProgresoAdmin.activar_perfil():
		return
	nivel = ProgresoAdmin.nivel_actual("presupuesto")
	caso = DATOS.obtener(nivel)
	_controles()
	_escenario()
	_crear_jugador()
	_crear_interfaz()
	_actualizar()
	_ayuda()

func _controles() -> void:
	var teclas := {"cafeteria_izquierda":[KEY_A,KEY_LEFT],"cafeteria_derecha":[KEY_D,KEY_RIGHT],"cafeteria_arriba":[KEY_W,KEY_UP],"cafeteria_abajo":[KEY_S,KEY_DOWN]}
	for id in teclas:
		if not InputMap.has_action(id): InputMap.add_action(id,0.2)
		for codigo in teclas[id]:
			var e := InputEventKey.new()
			e.physical_keycode = codigo
			if not InputMap.action_has_event(id,e): InputMap.action_add_event(id,e)

func _escenario() -> void:
	var fondo := Sprite2D.new()
	fondo.texture = preload("res://Misiones/Administracion/Cuentas_TESH/interior_cuentas.png")
	fondo.centered = false
	fondo.z_index = -20
	add_child(fondo)
	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	for r in [Rect2(0,0,1536,255),Rect2(0,0,59,1024),Rect2(1477,0,59,1024),Rect2(0,975,1536,49)]: _colision(r)
	for i in range(3):
		var m := _mueble("mesa",POSICIONES[i],Vector2(214,85))
		m.set("acento",[Color("b99a54"),Color("759e98"),Color("b58e79")][i])
		var cantidad: int = 0
		for j in range(caso["materiales"].size()):
			if j%3==i: cantidad+=1
		m.set("documentos",cantidad)
		muebles.append(m)
		puntos.append(POSICIONES[i]+Vector2(0,46))
		_rotulo(POSICIONES[i]+Vector2(-109,15),"COTIZACIONES %s" % ["A","B","C"][i],218)
	var pc := _mueble("pc",POS_PC,Vector2(258,85))
	muebles.append(pc)
	puntos.append(POS_PC+Vector2(0,45))
	_rotulo(POS_PC+Vector2(-140,15),"AUTORIZAR COMPRA",280)
	var ayuda := _mueble("recepcion",POS_AYUDA,Vector2(300,70))
	muebles.append(ayuda)
	puntos.append(POS_AYUDA+Vector2(0,45))
	_rotulo(POS_AYUDA+Vector2(-133,15),"COORDINACIÓN",266)
	_mueble("archivo",Vector2(1380,830),Vector2(130,58))
	_mueble("archivo",Vector2(140,520),Vector2(130,58))
	_mueble("silla",Vector2(1240,790),Vector2(60,32))
	_mueble("silla",Vector2(470,620),Vector2(60,32))
	var tapete := Polygon2D.new()
	tapete.polygon = PackedVector2Array([Vector2(600,805),Vector2(940,805),Vector2(940,950),Vector2(600,950)])
	tapete.color = Color("3b675a55")
	tapete.z_index = -3
	add_child(tapete)
	var npc := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://Misiones/Administracion/Cafeteria_TESH/NPCs_TESH/sprites/ADMIN_Profesor_Frontal.png")
	atlas.region = Rect2(0,0,64,64)
	npc.texture = atlas
	npc.position = Vector2(305,645)
	npc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mundo.add_child(npc)
	_colision(Rect2(292,640,26,28))

func _mueble(tipo: String,pos: Vector2,solido: Vector2) -> Node2D:
	var m := Node2D.new()
	m.set_script(MUEBLE)
	m.set("tipo",tipo)
	m.position = pos
	mundo.add_child(m)
	_colision(Rect2(pos+Vector2(-solido.x/2.0,-solido.y),solido))
	return m

func _colision(r: Rect2) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.position = r.get_center()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var caja := RectangleShape2D.new()
	caja.size = r.size
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)

func _rotulo(pos: Vector2,texto: String,ancho: float) -> void:
	var l := _label(texto,15,CREMA)
	l.position = pos
	l.size = Vector2(ancho,27)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal",_estilo(Color("1e3733ed"),ORO,1))
	l.z_index = 3
	add_child(l)

func _crear_jugador() -> void:
	jugador = CharacterBody2D.new()
	jugador.name = "SAFI"
	jugador.position = Vector2(770,905)
	jugador.collision_layer = 2
	jugador.collision_mask = 1
	jugador.set_script(JUGADOR)
	jugador.set("speed",190.0)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var imagenes := {"Frontal":"SISTSAFI_Frontal-Sheet.png","Espalda":"SISTSAFI_Espaldal-Sheet.png","Lateral_1":"SISTSAFI_Lateral1-Sheet.png","Lateral_2":"SISTSAFI_Lateral2-Sheet.png"}
	for nombre in imagenes:
		frames.add_animation(nombre)
		frames.set_animation_speed(nombre,8.0)
		frames.set_animation_loop(nombre,true)
		var tex := load("res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/"+str(imagenes[nombre])) as Texture2D
		for i in range(5):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i*64,0,64,64)
			frames.add_frame(nombre,atlas)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.position = Vector2(0,-16)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	jugador.add_child(sprite)
	var forma := CollisionShape2D.new()
	var capsula := CapsuleShape2D.new()
	capsula.radius = 10
	capsula.height = 24
	forma.shape = capsula
	jugador.add_child(forma)
	var cam := Camera2D.new()
	cam.zoom = Vector2(0.82,0.82)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 1536
	cam.limit_bottom = 1024
	jugador.add_child(cam)
	mundo.add_child(jugador)

func _estilo(color: Color,borde: Color = ORO,grosor: int = 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.border_color = borde
	st.set_border_width_all(grosor)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st

func _label(texto: String,tam: int = 17,color: Color = CREMA) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size",tam)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(texto: String,accion: Callable,principal: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 38
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",CREMA)
	b.add_theme_stylebox_override("normal",_estilo(Color("426b50") if principal else Color("294845")))
	b.add_theme_stylebox_override("hover",_estilo(Color("547d5d"),ORO,2))
	b.add_theme_stylebox_override("pressed",_estilo(Color("183d37"),ORO,2))
	b.pressed.connect(accion)
	return b

func _crear_interfaz() -> void:
	capa = CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	ui = Control.new()
	capa.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cabecera := Panel.new()
	ui.add_child(cabecera)
	cabecera.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabecera.offset_bottom = 90
	cabecera.add_theme_stylebox_override("panel",_estilo(Color("172f2df4"),ORO,0))
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titulo := _label("LA FERIA DEL PRESUPUESTO",23,ORO)
	titulo.position = Vector2(24,10)
	cabecera.add_child(titulo)
	estado = _label("",16,VERDE)
	estado.position = Vector2(24,46)
	cabecera.add_child(estado)
	var b := _boton("CARPETA  [TAB]",_carpeta)
	b.position = Vector2(805,16)
	b.size = Vector2(207,44)
	cabecera.add_child(b)
	var pausa := _boton("PAUSA",_pausa)
	pausa.position = Vector2(1023,16)
	pausa.size = Vector2(105,44)
	cabecera.add_child(pausa)
	var pie := Panel.new()
	ui.add_child(pie)
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_top = -79
	pie.add_theme_stylebox_override("panel",_estilo(Color("172f2df4"),ORO,0))
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contexto = _label("",18,CREMA)
	contexto.position = Vector2(22,8)
	pie.add_child(contexto)
	var control := _label("WASD / flechas: caminar   ·   E: interactuar   ·   TAB: carpeta   ·   ESC: pausa",14,VERDE)
	control.position = Vector2(22,46)
	pie.add_child(control)
	aviso = _label("",16,ORO)
	aviso.position = Vector2(180,505)
	aviso.size = Vector2(792,45)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_stylebox_override("normal",_estilo(Color("173b35f0")))
	ui.add_child(aviso)
	aviso.hide()
	oscurecer = ColorRect.new()
	ui.add_child(oscurecer)
	oscurecer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	oscurecer.color = Color("081919d9")
	oscurecer.mouse_filter = Control.MOUSE_FILTER_STOP
	var modal := PanelContainer.new()
	oscurecer.add_child(modal)
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -505
	modal.offset_right = 505
	modal.offset_top = -285
	modal.offset_bottom = 285
	modal.add_theme_stylebox_override("panel",_estilo(Color("1a3430"),ORO,2))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation",9)
	modal.add_child(columna)
	titulo_modal = _label("",26,ORO)
	columna.add_child(titulo_modal)
	columna.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(scroll)
	contenido = VBoxContainer.new()
	contenido.add_theme_constant_override("separation",8)
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(contenido)
	acciones = HBoxContainer.new()
	acciones.add_theme_constant_override("separation",9)
	columna.add_child(acciones)
	oscurecer.hide()

func _modal(titulo: String,tipo: String) -> void:
	modal_abierto = true
	modal_tipo = tipo
	jugador.set_physics_process(false)
	jugador.velocity = Vector2.ZERO
	for child in jugador.get_children():
		if child is AnimatedSprite2D: child.pause()
	for padre in [contenido,acciones]:
		for child in padre.get_children():
			padre.remove_child(child)
			child.queue_free()
	titulo_modal.text = titulo
	oscurecer.show()

func _cerrar() -> void:
	if terminado: return
	modal_abierto = false
	modal_tipo = ""
	oscurecer.hide()
	jugador.set_physics_process(true)

func _texto(texto: String,tam: int = 17,color: Color = CREMA) -> void:
	var l := _label(texto,tam,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenido.add_child(l)

func _accion(texto: String,fn: Callable,principal: bool = false) -> void:
	acciones.add_child(_boton(texto,fn,principal))

func _ayuda() -> void:
	_modal("COORDINACIÓN DE LA FERIA","ayuda")
	_texto("Nivel %d de 3 · %s" % [nivel,ProgresoAdmin.config_nivel("presupuesto",nivel)["nombre"]],21,ORO)
	_texto("Tu equipo necesita adquirir material para un evento académico con un presupuesto de $%d." % caso["presupuesto"],21)
	_texto("1. Recorre las estaciones de cotización A, B y C.\n2. Elige un proveedor por material: compara unidades, precio total y plazo de entrega.\n3. Revisa tu carpeta con TAB y ajusta las ofertas elegidas.\n4. Acércate a la computadora y presiona E para autorizar las compras.",19)
	_texto("No siempre la oferta más barata es la mejor: debe cumplir las cantidades y el plazo. No puedes exceder el presupuesto.",18,VERDE)
	_accion("EMPEZAR",_cerrar,true)

func _abrir_estacion(i: int) -> void:
	_modal("ESTACIÓN DE COTIZACIONES %s" % ["A","B","C"][i],"estacion")
	var materiales: Array = caso["materiales"]
	for n in range(materiales.size()):
		if n%3!=i: continue
		var m: Dictionary = materiales[n]
		_texto("%s · Necesitas %d unidades · Máximo %d días" % [m["nombre"],m["cantidad"],m["plazo"]],19,ORO)
		for o in range(m["ofertas"].size()):
			var oferta: Dictionary = m["ofertas"][o]
			var elegido: bool = int(elegidas.get(n,-1))==o
			var texto: String = "%s%s  |  %d unidades  |  $%d total  |  %d días" % ["✓ " if elegido else "",oferta["proveedor"],oferta["unidades"],oferta["precio"],oferta["dias"]]
			contenido.add_child(_boton(texto,_elegir.bind(n,o,i),elegido))
		contenido.add_child(HSeparator.new())
	_accion("REGRESAR",_cerrar,true)

func _elegir(material: int,oferta: int,i: int) -> void:
	elegidas[material] = oferta
	_actualizar()
	_abrir_estacion(i)

func _resumen() -> void:
	var materiales: Array = caso["materiales"]
	var r: Dictionary = DATOS.revisar(caso,elegidas)
	for i in range(materiales.size()):
		var m: Dictionary = materiales[i]
		var o: int = int(elegidas.get(i,-1))
		if o < 0:
			_texto("%s · Sin cotización" % m["nombre"],16,ORO)
		else:
			var oferta: Dictionary = m["ofertas"][o]
			_texto("%s · %s · %d u. / %d días · $%d" % [m["nombre"],oferta["proveedor"],oferta["unidades"],oferta["dias"],oferta["precio"]],16)
	_texto("Total: $%d    |    Presupuesto: $%d    |    Disponible: $%d" % [r["total"],caso["presupuesto"],r["restante"]],21,VERDE if r["restante"]>=0 else Color("ef9f8c"))

func _carpeta() -> void:
	if terminado: return
	_modal("CARPETA DE COTIZACIONES","carpeta")
	_resumen()
	_texto("Vuelve a la estación correspondiente para cambiar tu elección.",16,VERDE)
	_accion("CERRAR",_cerrar,true)

func _autorizar(feedback: Array = []) -> void:
	_modal("COMPUTADORA · AUTORIZAR PEDIDO","autorizar")
	_resumen()
	for problema in feedback: _texto(str(problema),16,Color("ffb9a3"))
	_accion("REVISAR Y AUTORIZAR",_validar,true)
	_accion("VOLVER",_cerrar)

func _validar() -> void:
	if terminado: return
	var r: Dictionary = DATOS.revisar(caso,elegidas)
	if not r["valido"]:
		errores += 1
		_autorizar(r["problemas"])
		_actualizar()
		return
	terminado = true
	var premio: Dictionary = await ProgresoAdmin.registrar_nivel("presupuesto",nivel,errores,tiempo)
	_modal("¡PRESUPUESTO APROBADO!","resultado")
	_texto("Nivel %d / 3 completado · %d/3 estrellas" % [nivel,premio["estrellas"]],25,ORO)
	_texto("El pedido cumple cantidades, plazos y presupuesto.\nGasto autorizado: $%d · Ahorro: $%d\nErrores: %d · Tiempo: %02d:%02d" % [r["total"],r["restante"],errores,int(tiempo/60.0),int(tiempo)%60],21,VERDE)
	_texto("%d puntos de %d posibles · Mejor: %d" % [int(premio["puntos"]), ProgresoAdmin.puntos_maximos(nivel), int(premio["mejor_puntuacion"])],20,ORO)
	if not bool(premio.get("guardado", false)):
		_texto("No se pudo guardar el resultado: " + str(premio.get("error", "revisa la conexión.")),17,Color("ff9f91"))
	if nivel<3: _accion("SIGUIENTE NIVEL",_siguiente,true)
	_accion("REPETIR",_reiniciar)
	_accion("VOLVER A ADMINISTRACIÓN",ProgresoAdmin.volver_administracion)

func _siguiente() -> void:
	ProgresoAdmin.preparar_nivel("presupuesto", nivel + 1)

func _reiniciar() -> void:
	ProgresoAdmin.seleccionar_nivel("presupuesto",nivel)
	get_tree().reload_current_scene()

func _pausa() -> void:
	if terminado: return
	_modal("PAUSA · PRESUPUESTO","pausa")
	_texto("El tiempo del intento está detenido. Los niveles ya aprobados se conservan durante la sesión; al salir se reinicia el intento actual.",20)
	_accion("CONTINUAR",_cerrar,true)
	_accion("REINICIAR",_reiniciar)
	_accion("VOLVER A ADMINISTRACIÓN",ProgresoAdmin.volver_administracion)

func _actualizar() -> void:
	if estado == null: return
	var r: Dictionary = DATOS.revisar(caso,elegidas)
	estado.text = "Nivel %d/3   |   Cotizaciones %d/%d   |   $%d disponibles   |   Errores %d" % [nivel,elegidas.size(),caso["materiales"].size(),r["restante"],errores]

func _process(delta: float) -> void:
	if not modal_abierto and not terminado: tiempo+=delta
	estacion = -1
	var dmin: float = 100
	for i in range(puntos.size()):
		var d: float = jugador.global_position.distance_to(puntos[i])
		if d<dmin:
			dmin = d
			estacion = i
	for i in range(muebles.size()):
		muebles[i].set("activo",i==estacion and not modal_abierto)
		muebles[i].queue_redraw()
	if estacion<0: contexto.text = "Explora las mesas de cotización y autoriza el presupuesto en la computadora."
	elif estacion<3: contexto.text = "E · Revisar cotizaciones %s" % ["A","B","C"][estacion]
	elif estacion==3: contexto.text = "E · Autorizar compra en computadora"
	else: contexto.text = "E · Consultar a coordinación"

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var tecla: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if tecla==KEY_ESCAPE:
		if terminado: return
		if modal_abierto: _cerrar()
		else: _pausa()
	elif tecla==KEY_TAB and not terminado:
		if modal_tipo=="carpeta": _cerrar()
		else: _carpeta()
	elif tecla==KEY_E and not modal_abierto and not terminado:
		if estacion>=0 and estacion<3: _abrir_estacion(estacion)
		elif estacion==3: _autorizar()
		elif estacion==4: _ayuda()
	else: return
	get_viewport().set_input_as_handled()
