extends Node2D
## El misterio de las cuentas: explorar, clasificar, conciliar y cerrar la caja.

const DATOS = preload("res://Misiones/Administracion/Cuentas_TESH/datos_casos.gd")
const MUEBLE = preload("res://Misiones/Administracion/Cuentas_TESH/mueble_oficina.gd")
const JUGADOR = preload("res://Misiones/Administracion/Cafeteria_TESH/jugador.gd")
const TINTA := Color("192f2e")
const CREMA := Color("f5ead0")
const ORO := Color("d2b376")
const VERDE := Color("acd2ae")
const ESTACIONES := [Vector2(350,505), Vector2(735,505), Vector2(350,768)]
const NOMBRES_ESTACIONES := ["ARCHIVO A", "ARCHIVO B", "ARCHIVO C"]

var nivel: int = 1
var caso: Dictionary = {}
var documentos: Array = []
var totales: Dictionary = {}
var etapa: String = "evidencias"
var encontrados: Dictionary = {}
var revisados: Dictionary = {}
var corregidos: Dictionary = {}
var errores: int = 0
var segundos: float = 0.0
var terminado: bool = false
var modal_abierto: bool = false
var recompensa_obtenida: Dictionary = {}
var jugador: CharacterBody2D
var mundo: Node2D
var puntos: Array[Dictionary] = []
var muebles_evidencia: Array[Node2D] = []
var mueble_cercano: Node2D
var ui: Control
var titulo_hud: Label
var detalle_hud: Label
var progreso_hud: Label
var contexto_hud: Label
var aviso: Label
var aviso_tiempo: float = 0.0
var sombreado: ColorRect
var modal: PanelContainer
var modal_titulo: Label
var modal_subtitulo: Label
var modal_contenido: VBoxContainer
var modal_botones: HBoxContainer
var campo_importe: LineEdit
var etiqueta_validacion: Label

func _enter_tree() -> void:
	ProgresoAdmin.escala_mision()

func _ready() -> void:
	if not await ProgresoAdmin.activar_perfil():
		return
	nivel = ProgresoAdmin.nivel_actual("cuentas")
	caso = DATOS.obtener(nivel)
	documentos = caso["documentos"]
	totales = DATOS.totales(caso)
	_configurar_controles()
	_crear_oficina()
	_crear_jugador()
	_crear_interfaz()
	_actualizar_hud()
	_avisar("Explora los archivos A, B y C. Pulsa E junto a un escritorio para investigar.")

func _configurar_controles() -> void:
	var acciones: Dictionary = {
		"cafeteria_izquierda":[KEY_A,KEY_LEFT], "cafeteria_derecha":[KEY_D,KEY_RIGHT],
		"cafeteria_arriba":[KEY_W,KEY_UP], "cafeteria_abajo":[KEY_S,KEY_DOWN]
	}
	for nombre in acciones:
		if not InputMap.has_action(nombre):
			InputMap.add_action(nombre)
		for codigo in acciones[nombre]:
			var evento := InputEventKey.new()
			evento.physical_keycode = codigo
			if not InputMap.action_has_event(nombre,evento):
				InputMap.action_add_event(nombre,evento)

func _crear_oficina() -> void:
	var fondo := Sprite2D.new()
	fondo.name = "InteriorOficina"
	fondo.texture = load("res://Misiones/Administracion/Cuentas_TESH/interior_cuentas.png") as Texture2D
	fondo.centered = false
	fondo.z_index = -20
	add_child(fondo)
	mundo = Node2D.new()
	mundo.name = "Oficina"
	mundo.y_sort_enabled = true
	add_child(mundo)
	_colision(Rect2(0,0,1536,255))
	_colision(Rect2(0,0,59,1024))
	_colision(Rect2(1477,0,59,1024))
	_colision(Rect2(0,975,1536,49))
	# Mesas separadas por pasillos transitables. El orden vertical oculta al personaje detrás de muebles.
	for i in range(3):
		var cantidad: int = 0
		for j in range(documentos.size()):
			if j % 3 == i: cantidad += 1
		var m: Node2D = _mueble("mesa",ESTACIONES[i],Vector2(214,85))
		m.set("documentos",cantidad)
		m.set("acento",[Color("b99a54"),Color("7da593"),Color("a68773")][i])
		muebles_evidencia.append(m)
		_punto("archivo_%d" % i,NOMBRES_ESTACIONES[i],ESTACIONES[i]+Vector2(0,47),m,i)
		_rotulo(ESTACIONES[i]+Vector2(-111,18),NOMBRES_ESTACIONES[i],222)
	var pc: Node2D = _mueble("pc",Vector2(1170,505),Vector2(258,85))
	_punto("libro","COMPUTADORA · LIBRO MAYOR",Vector2(1170,552),pc)
	_rotulo(Vector2(1030,523),"LIBRO MAYOR",280)
	var cierre: Node2D = _mueble("cierre",Vector2(985,770),Vector2(258,85))
	_punto("cierre","MESA DE CIERRE",Vector2(985,817),cierre)
	_rotulo(Vector2(850,788),"CIERRE DE CAJA",270)
	var recepcion: Node2D = _mueble("recepcion",Vector2(780,325),Vector2(300,70))
	recepcion.set("indicador_desplazamiento",Vector2(-192,-64))
	_punto("archivista","ARCHIVISTA · AYUDA",Vector2(588,392),recepcion)
	_rotulo(Vector2(662,339),"ATENCIÓN Y ARCHIVO",236)
	_crear_archivista(Vector2(588,350))
	_mueble("archivo",Vector2(1336,790),Vector2(138,58))
	_mueble("archivo",Vector2(140,790),Vector2(138,58))
	_mueble("silla",Vector2(610,752),Vector2(60,32))
	_mueble("silla",Vector2(1324,380),Vector2(60,32))
	# Un tapete define el espacio de recepción sin cambiar el suelo del interior.
	var tapete := Polygon2D.new()
	tapete.polygon = PackedVector2Array([Vector2(628,348),Vector2(932,348),Vector2(932,418),Vector2(628,418)])
	tapete.color = Color("38554c66")
	tapete.z_index = -3
	add_child(tapete)

func _mueble(tipo: String, pos: Vector2, solido: Vector2) -> Node2D:
	var m := Node2D.new()
	m.set_script(MUEBLE)
	m.set("tipo",tipo)
	m.position = pos
	mundo.add_child(m)
	_colision(Rect2(pos+Vector2(-solido.x/2.0,-solido.y),solido))
	return m

func _colision(rect: Rect2) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.position = rect.get_center()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var caja := RectangleShape2D.new()
	caja.size = rect.size
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)

func _punto(id: String,nombre: String,pos: Vector2,mueble: Node2D,dato: int = -1) -> void:
	puntos.append({"id":id,"nombre":nombre,"pos":pos,"mueble":mueble,"dato":dato})

func _rotulo(pos: Vector2,texto: String,ancho: float) -> void:
	var placa := Panel.new()
	placa.position = pos
	placa.size = Vector2(ancho,27)
	placa.add_theme_stylebox_override("panel",_estilo(Color("1e3733e8"),Color("ba9c65"),2,2))
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.z_index = 3
	add_child(placa)
	var l := _label(texto,14,CREMA)
	l.position = Vector2(4,3)
	l.size = Vector2(ancho-8,21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa.add_child(l)

func _crear_archivista(pos: Vector2) -> void:
	var npc := Node2D.new()
	npc.name = "Archivista"
	npc.position = pos
	var sprite := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://Misiones/Administracion/Cafeteria_TESH/NPCs_TESH/sprites/ADMIN_Profesora_Frontal.png") as Texture2D
	atlas.region = Rect2(0,0,64,64)
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0,-14)
	npc.add_child(sprite)
	mundo.add_child(npc)
	_colision(Rect2(pos+Vector2(-12,-6),Vector2(24,22)))

func _crear_jugador() -> void:
	jugador = CharacterBody2D.new()
	jugador.name = "SAFI"
	jugador.position = Vector2(770,850)
	jugador.collision_layer = 2
	jugador.collision_mask = 1
	jugador.set_script(JUGADOR)
	jugador.set("speed",190.0)
	var animaciones := SpriteFrames.new()
	animaciones.remove_animation("default")
	var archivos: Dictionary = {
		"Frontal":"SISTSAFI_Frontal-Sheet.png", "Espalda":"SISTSAFI_Espaldal-Sheet.png",
		"Lateral_1":"SISTSAFI_Lateral1-Sheet.png", "Lateral_2":"SISTSAFI_Lateral2-Sheet.png"
	}
	for direccion in archivos:
		animaciones.add_animation(direccion)
		animaciones.set_animation_speed(direccion,8.0)
		var textura: Texture2D = load("res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/"+str(archivos[direccion])) as Texture2D
		for i in range(5):
			var frame := AtlasTexture.new()
			frame.atlas = textura
			frame.region = Rect2(i*64,0,64,64)
			animaciones.add_frame(direccion,frame)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = animaciones
	sprite.position = Vector2(0,-16)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	jugador.add_child(sprite)
	var forma := CollisionShape2D.new()
	var capsula := CapsuleShape2D.new()
	capsula.radius = 10.0
	capsula.height = 24.0
	forma.shape = capsula
	jugador.add_child(forma)
	var camara := Camera2D.new()
	camara.name = "Camera2D"
	camara.zoom = Vector2(0.82,0.82)
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = 1536
	camara.limit_bottom = 1024
	jugador.add_child(camara)
	mundo.add_child(jugador)

func _estilo(fondo: Color,borde: Color = ORO,ancho: int = 1,radio: int = 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_corner_radius_all(radio)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _label(texto: String,tamano: int = 18,color: Color = CREMA) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size",tamano)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(texto: String,accion: Callable,principal: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0,43)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",TINTA if principal else CREMA)
	b.add_theme_color_override("font_hover_color",TINTA)
	b.add_theme_color_override("font_pressed_color",TINTA)
	b.add_theme_stylebox_override("normal",_estilo(ORO if principal else Color("294640"),ORO,1,5))
	b.add_theme_stylebox_override("hover",_estilo(Color("e4c993"),CREMA,2,5))
	b.add_theme_stylebox_override("pressed",_estilo(Color("bfa06a"),CREMA,2,5))
	b.add_theme_stylebox_override("focus",_estilo(Color.TRANSPARENT,CREMA,2,5))
	b.pressed.connect(accion)
	return b

func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(ui)
	var cabecera := Panel.new()
	cabecera.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabecera.offset_bottom = 101
	cabecera.add_theme_stylebox_override("panel",_estilo(Color("172e2df5"),ORO,0,0))
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cabecera)
	titulo_hud = _label("EL MISTERIO DE LAS CUENTAS",23)
	titulo_hud.position = Vector2(24,12)
	cabecera.add_child(titulo_hud)
	detalle_hud = _label("",15,VERDE)
	detalle_hud.position = Vector2(24,47)
	cabecera.add_child(detalle_hud)
	progreso_hud = _label("",14,ORO)
	progreso_hud.position = Vector2(24,76)
	cabecera.add_child(progreso_hud)
	var cuaderno := _boton("CUADERNO  [TAB]",abrir_cuaderno)
	cuaderno.position = Vector2(837,14)
	cuaderno.size = Vector2(202,43)
	cabecera.add_child(cuaderno)
	var pausa := _boton("PAUSA",abrir_pausa)
	pausa.position = Vector2(1049,14)
	pausa.size = Vector2(87,43)
	cabecera.add_child(pausa)
	var pie := Panel.new()
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_top = -84
	pie.add_theme_stylebox_override("panel",_estilo(Color("172e2df5"),ORO,0,0))
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pie)
	contexto_hud = _label("",18,CREMA)
	contexto_hud.position = Vector2(24,12)
	contexto_hud.size = Vector2(1104,30)
	pie.add_child(contexto_hud)
	var controles := _label("WASD / flechas: caminar     E: investigar     TAB: cuaderno     ESC: pausa / cerrar",14,Color("b9c8bb"))
	controles.position = Vector2(24,49)
	pie.add_child(controles)
	aviso = _label("",16,CREMA)
	aviso.position = Vector2(180,505)
	aviso.size = Vector2(792,45)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.add_theme_stylebox_override("normal",_estilo(Color("1d3c37f2"),ORO,1,5))
	ui.add_child(aviso)
	sombreado = ColorRect.new()
	sombreado.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombreado.color = Color(0.03,0.07,0.07,0.72)
	sombreado.visible = false
	ui.add_child(sombreado)
	modal = PanelContainer.new()
	modal.position = Vector2(71,35)
	modal.size = Vector2(1010,578)
	modal.add_theme_stylebox_override("panel",_estilo(Color("1a3330"),ORO,2,12))
	modal.visible = false
	ui.add_child(modal)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation",10)
	modal.add_child(columna)
	modal_titulo = _label("",27)
	columna.add_child(modal_titulo)
	modal_subtitulo = _label("",16,Color("c3d4bf"))
	modal_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(modal_subtitulo)
	var linea := HSeparator.new()
	columna.add_child(linea)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(scroll)
	modal_contenido = VBoxContainer.new()
	modal_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_contenido.add_theme_constant_override("separation",12)
	scroll.add_child(modal_contenido)
	modal_botones = HBoxContainer.new()
	modal_botones.add_theme_constant_override("separation",12)
	columna.add_child(modal_botones)

func _process(delta: float) -> void:
	if not modal_abierto and not terminado:
		segundos += delta
	if aviso_tiempo > 0:
		aviso_tiempo -= delta
		aviso.visible = aviso_tiempo > 0 and not modal_abierto
	var cercano: Dictionary = _cercano()
	for p in puntos:
		var m: Node2D = p["mueble"]
		var resaltado: bool = not cercano.is_empty() and p["id"] == cercano["id"] and not modal_abierto
		if bool(m.get("activo")) != resaltado:
			m.set("activo",resaltado)
			m.queue_redraw()
	if not cercano.is_empty():
		contexto_hud.text = "[E] " + str(cercano["nombre"])
	else:
		contexto_hud.text = _objetivo()

func _cercano() -> Dictionary:
	var elegido: Dictionary = {}
	var distancia: float = 100.0
	if not is_instance_valid(jugador): return elegido
	for p in puntos:
		var d: float = jugador.global_position.distance_to(p["pos"])
		if d < distancia:
			distancia = d
			elegido = p
	return elegido

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		if terminado: return
		if modal_abierto: cerrar_modal()
		else: abrir_pausa()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_TAB and not terminado:
		if modal_abierto: cerrar_modal()
		else: abrir_cuaderno()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_E and not modal_abierto and not terminado:
		var p: Dictionary = _cercano()
		if p.is_empty():
			_avisar("Acércate a una mesa o computadora y pulsa E.")
		else:
			match str(p["id"]):
				"archivista": abrir_ayuda()
				"libro": abrir_libro()
				"cierre": abrir_cierre()
				_: abrir_estacion(int(p["dato"]))
		get_viewport().set_input_as_handled()

func _nuevo_modal(titulo: String,subtitulo: String = "") -> void:
	for n in modal_contenido.get_children():
		modal_contenido.remove_child(n)
		n.queue_free()
	for n in modal_botones.get_children():
		modal_botones.remove_child(n)
		n.queue_free()
	campo_importe = null
	etiqueta_validacion = null
	modal_titulo.text = titulo
	modal_subtitulo.text = subtitulo
	modal_abierto = true
	sombreado.visible = true
	modal.visible = true
	aviso.visible = false
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)
	var sprite: AnimatedSprite2D = jugador.get_node("AnimatedSprite2D")
	sprite.stop()
	# Evita que una selección previa haga crecer indefinidamente la ventana.
	modal.size = Vector2(1010,578)
	call_deferred("_ajustar_modal")

func _ajustar_modal() -> void:
	# Espera al primer ajuste de líneas del contenido antes de fijar el alto visible.
	# El exceso de texto permanece accesible en el ScrollContainer.
	await get_tree().process_frame
	if is_instance_valid(modal):
		modal.size = Vector2(1010,578)

func cerrar_modal() -> void:
	if terminado: return
	modal_abierto = false
	modal.visible = false
	sombreado.visible = false
	jugador.set_physics_process(true)
	_actualizar_hud()

func _texto(texto: String,tamano: int = 18,color: Color = CREMA) -> Label:
	var l := _label(texto,tamano,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_contenido.add_child(l)
	return l

func _accion(texto: String,fn: Callable,principal: bool = false) -> Button:
	var b: Button = _boton(texto,fn,principal)
	modal_botones.add_child(b)
	return b

func abrir_estacion(indice: int) -> void:
	if indice < 0 or indice > 2: return
	_nuevo_modal(NOMBRES_ESTACIONES[indice],"Examinar originales · Los comprobantes revisados se guardan en tu cuaderno.")
	for i in range(documentos.size()):
		if i % 3 != indice: continue
		var d: Dictionary = documentos[i]
		var estado: String = "REVISADO" if revisados.has(i) else "POR CLASIFICAR"
		var boton := _boton("%02d   %s    ·    %s" % [i+1,d["nombre"],estado],abrir_documento.bind(i))
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.custom_minimum_size.y = 62
		modal_contenido.add_child(boton)
	_accion("VOLVER A LA OFICINA",cerrar_modal)

func abrir_documento(indice: int,feedback: String = "") -> void:
	if indice < 0 or indice >= documentos.size(): return
	encontrados[indice] = true
	var d: Dictionary = documentos[indice]
	_nuevo_modal("COMPROBANTE ORIGINAL %02d" % [indice+1],"Expediente %s · %s" % [caso["codigo"],NOMBRES_ESTACIONES[indice%3]])
	_texto(str(d["nombre"]).to_upper(),25,ORO)
	_texto("IMPORTE: $%d" % int(d["valor"]),30,CREMA)
	_texto(str(d["detalle"]),20)
	_texto("¿Este movimiento representa dinero que entra o dinero que sale del negocio?",18,Color("c2d1c0"))
	if not feedback.is_empty(): _texto(feedback,18,Color("f0b9a4"))
	if revisados.has(indice):
		_texto("Clasificado correctamente: " + str(d["clase"]).to_upper(),19,VERDE)
		_accion("VOLVER AL ARCHIVO",abrir_estacion.bind(indice%3),true)
	else:
		_accion("INGRESO · ENTRA DINERO",clasificar.bind(indice,"ingreso"),true)
		_accion("GASTO · SALE DINERO",clasificar.bind(indice,"gasto"))
	_accion("CERRAR",cerrar_modal)

func clasificar(indice: int,seleccion: String) -> bool:
	if terminado or indice < 0 or indice >= documentos.size(): return false
	if revisados.has(indice): return true
	var d: Dictionary = documentos[indice]
	if seleccion != str(d["clase"]):
		errores += 1
		_actualizar_hud()
		abrir_documento(indice,"Revisa quién recibe el dinero. Si el negocio cobra es ingreso; si paga, es gasto. Puedes intentarlo otra vez.")
		return false
	encontrados[indice] = true
	revisados[indice] = seleccion
	_actualizar_muebles()
	if revisados.size() == documentos.size():
		etapa = "conciliar"
		cerrar_modal()
		_avisar("Comprobantes completos. Acércate a la computadora y revisa el libro mayor.")
	else:
		abrir_estacion(indice%3)
	_actualizar_hud()
	return true

func _actualizar_muebles() -> void:
	for i in range(muebles_evidencia.size()):
		var cantidad: int = 0
		for j in revisados:
			if int(j) % 3 == i: cantidad += 1
		muebles_evidencia[i].set("revisados",cantidad)
		muebles_evidencia[i].queue_redraw()

func abrir_cuaderno() -> void:
	if terminado: return
	_nuevo_modal("CUADERNO DE SAFI","%s · Saldo inicial: $%d · %d de %d comprobantes clasificados" % [caso["codigo"],caso["saldo_inicial"],revisados.size(),documentos.size()])
	_texto("ORIGINALES RECOPILADOS",16,ORO)
	if encontrados.is_empty():
		_texto("Todavía no has examinado comprobantes. Visita los archivos A, B y C y pulsa E.")
	for i in range(documentos.size()):
		if not encontrados.has(i):
			_texto("%02d   Pendiente de examinar · %s" % [i+1,NOMBRES_ESTACIONES[i%3]],17,Color("8fa79a"))
			continue
		var d: Dictionary = documentos[i]
		var clase: String = str(revisados.get(i,"sin clasificar")).to_upper()
		_texto("%02d   %s   |   $%d   |   %s" % [i+1,d["nombre"],d["valor"],clase],18)
		if corregidos.has(i): _texto("         Libro corregido con este comprobante.",15,VERDE)
	_texto("Regla de caja: saldo inicial + ingresos − gastos = saldo final.",18,ORO)
	_accion("REGRESAR",cerrar_modal,true)

func abrir_libro() -> void:
	_nuevo_modal("LIBRO MAYOR","Compara los importes registrados con tus comprobantes originales. Corrige solo los que no coincidan.")
	if revisados.size() != documentos.size():
		_texto("Antes de modificar el libro debes clasificar todos los comprobantes. Llevas %d de %d." % [revisados.size(),documentos.size()],21)
		_texto("Explora los archivos A, B y C. El cuaderno conserva todos los documentos que hayas examinado.")
		_accion("VOLVER A INVESTIGAR",cerrar_modal,true)
		return
	_texto("Diferencias corregidas: %d / %d" % [corregidos.size(),totales["diferencias"].size()],18,VERDE)
	for i in range(documentos.size()):
		var d: Dictionary = documentos[i]
		var valor: int = int(d["valor"]) if corregidos.has(i) else int(d["libro"])
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation",14)
		modal_contenido.add_child(fila)
		var texto: Label = _label("%02d  %s · %s  →  $%d" % [i+1,d["nombre"],str(d["clase"]).to_upper(),valor],17)
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fila.add_child(texto)
		if corregidos.has(i) or etapa != "conciliar":
			fila.add_child(_label("CORREGIDO" if corregidos.has(i) else "COINCIDE",15,VERDE))
		else:
			fila.add_child(_boton("REVISAR",abrir_correccion.bind(i)))
	_accion("VER ORIGINALES",abrir_comparacion)
	_accion("VOLVER A LA OFICINA",cerrar_modal,true)

func abrir_comparacion() -> void:
	_nuevo_modal("COMPROBANTES Y LIBRO","Compara cada comprobante original con el registro correspondiente.")
	for i in range(documentos.size()):
		var d: Dictionary = documentos[i]
		var valor: int = int(d["valor"]) if corregidos.has(i) else int(d["libro"])
		_texto("%02d  %s\nOriginal: $%d     ·     Libro: $%d" % [i+1,d["nombre"],d["valor"],valor],18)
	_accion("VOLVER AL LIBRO",abrir_libro,true)
	_accion("CERRAR",cerrar_modal)

func abrir_correccion(indice: int) -> void:
	if etapa != "conciliar" or indice < 0 or indice >= documentos.size(): return
	if corregidos.has(indice): return
	var d: Dictionary = documentos[indice]
	_nuevo_modal("REVISAR REGISTRO %02d" % [indice+1],str(d["nombre"]))
	_texto("Importe anotado en el libro: $%d" % int(d["libro"]),26,ORO)
	_texto("Consulta el original en tu cuaderno y escribe el importe correcto. Si coincide, no es necesario modificarlo.",19)
	_campo("Importe correcto en pesos (ejemplo: 300)")
	campo_importe.text_submitted.connect(func(valor: String): corregir_registro(indice,valor))
	_accion("CONFIRMAR CORRECCIÓN",func(): corregir_registro(indice,campo_importe.text),true)
	_accion("VOLVER AL LIBRO",abrir_libro)
	_accion("VER ORIGINAL",func(): _mostrar_original_en_correccion(indice))

func _mostrar_original_en_correccion(indice: int) -> void:
	var d: Dictionary = documentos[indice]
	etiqueta_validacion.text = "Comprobante original: %s · $%d." % [d["nombre"],d["valor"]]
	etiqueta_validacion.add_theme_color_override("font_color",VERDE)

func _campo(ayuda: String) -> void:
	campo_importe = LineEdit.new()
	campo_importe.placeholder_text = ayuda
	campo_importe.max_length = 20
	campo_importe.custom_minimum_size = Vector2(0,57)
	campo_importe.add_theme_font_size_override("font_size",25)
	campo_importe.add_theme_color_override("font_color",TINTA)
	campo_importe.add_theme_stylebox_override("normal",_estilo(CREMA,ORO,2,5))
	campo_importe.add_theme_stylebox_override("focus",_estilo(CREMA,VERDE,3,5))
	modal_contenido.add_child(campo_importe)
	etiqueta_validacion = _texto("Se aceptan cantidades enteras, con o sin signo de pesos.",16,Color("c3d4bf"))
	campo_importe.call_deferred("grab_focus")

func _leer_importe(texto: String) -> Dictionary:
	var limpio: String = texto.strip_edges().replace("$","").replace(" ","").replace(",","")
	if limpio.is_empty() or not limpio.is_valid_float(): return {"valido":false,"valor":0}
	var numero: float = limpio.to_float()
	if not is_finite(numero) or absf(numero)>1000000000.0 or numero != floorf(numero): return {"valido":false,"valor":0}
	return {"valido":true,"valor":int(numero)}

func _invalidar(texto: String,contar_error: bool = true) -> void:
	if contar_error: errores += 1
	if is_instance_valid(etiqueta_validacion):
		etiqueta_validacion.text = texto
		etiqueta_validacion.add_theme_color_override("font_color",Color("f1b29f"))
	_actualizar_hud()

func corregir_registro(indice: int,texto_importe: String) -> bool:
	if etapa != "conciliar" or indice < 0 or indice >= documentos.size(): return false
	if corregidos.has(indice): return true
	var entrada: Dictionary = _leer_importe(texto_importe)
	if not entrada["valido"]:
		_invalidar("Escribe un importe en pesos enteros, por ejemplo 300. Este intento no cuenta como error.",false)
		return false
	var d: Dictionary = documentos[indice]
	if int(d["valor"]) == int(d["libro"]):
		_invalidar("Este registro ya coincide con el comprobante. Revisa otro concepto en el libro.")
		return false
	if int(entrada["valor"]) != int(d["valor"]):
		_invalidar("El importe todavía no coincide con el comprobante original. Puedes consultar el original y volver a intentar.")
		return false
	corregidos[indice] = int(d["valor"])
	if corregidos.size() == totales["diferencias"].size():
		etapa = "saldo"
		cerrar_modal()
		_avisar("Libro conciliado. Ve a la mesa de cierre para calcular el saldo final.")
	else:
		abrir_libro()
	_actualizar_hud()
	return true

func abrir_cierre() -> void:
	_nuevo_modal("CIERRE DE CAJA",str(caso["codigo"])+" · Comprueba el resultado de la investigación.")
	if etapa != "saldo":
		_texto("Primero reúne y clasifica todos los comprobantes. Después corrige las diferencias del libro mayor.",23)
		_texto(_objetivo(),19,ORO)
		_accion("CONTINUAR INVESTIGANDO",cerrar_modal,true)
		return
	_texto("Saldo inicial  +  ingresos  −  gastos  =  saldo final",23,ORO)
	_texto("Saldo inicial: $%d\nIngresos comprobados: $%d\nGastos comprobados: $%d" % [caso["saldo_inicial"],totales["ingresos"],totales["gastos"]],24)
	_campo("¿Cuánto dinero debe quedar en caja?")
	campo_importe.text_submitted.connect(comprobar_saldo)
	_accion("ENTREGAR CIERRE",func(): comprobar_saldo(campo_importe.text),true)
	_accion("VOLVER A LA OFICINA",cerrar_modal)

func comprobar_saldo(texto_importe: String) -> bool:
	if etapa != "saldo" or terminado: return false
	var entrada: Dictionary = _leer_importe(texto_importe)
	if not entrada["valido"]:
		_invalidar("Escribe una cantidad entera en pesos. Este intento no cuenta como error.",false)
		return false
	if int(entrada["valor"]) != int(totales["saldo"]):
		_invalidar("Todavía no coincide. Suma el saldo inicial y los ingresos; después resta los gastos. Puedes volver a intentar.")
		return false
	_terminar()
	return true

func _terminar() -> void:
	if terminado: return
	terminado = true
	etapa = "terminado"
	recompensa_obtenida = await ProgresoAdmin.registrar_nivel("cuentas",nivel,errores,segundos)
	_actualizar_hud()
	_nuevo_modal("¡EXPEDIENTE RESUELTO!","Nivel %d de 3 · %s" % [nivel,caso["nombre"]])
	var estrellas: int = int(recompensa_obtenida.get("estrellas",1))
	_texto("CALIFICACIÓN: %d / 3 ESTRELLAS" % estrellas,27,ORO)
	_texto("Clasificaste %d comprobantes y corregiste %d diferencias.\nErrores: %d   ·   Tiempo: %d min %02d s" % [documentos.size(),corregidos.size(),errores,int(segundos)/60,int(segundos)%60],20)
	_texto("Saldo verificado: $%d + $%d − $%d = $%d" % [caso["saldo_inicial"],totales["ingresos"],totales["gastos"],totales["saldo"]],25,VERDE)
	_texto("%d puntos de %d posibles · Mejor: %d" % [int(recompensa_obtenida.get("puntos",0)), ProgresoAdmin.puntos_maximos(nivel), int(recompensa_obtenida.get("mejor_puntuacion",0))],18,ORO)
	if not bool(recompensa_obtenida.get("guardado", false)):
		_texto("No se pudo guardar el resultado: " + str(recompensa_obtenida.get("error", "revisa la conexión.")),17,Color("ff9f91"))
	if nivel < 3:
		_accion("SIGUIENTE NIVEL",_siguiente,true)
	else:
		_texto("Completaste los tres expedientes de El misterio de las cuentas.",20,ORO)
	_accion("REPETIR NIVEL",func(): get_tree().reload_current_scene())
	_accion("VOLVER A ADMINISTRACIÓN",_menu)

func _siguiente() -> void:
	ProgresoAdmin.preparar_nivel("cuentas", nivel + 1)

func _menu() -> void:
	ProgresoAdmin.volver_administracion()

func abrir_ayuda() -> void:
	_nuevo_modal("ARCHIVISTA","Bienvenido a la oficina de administración del TESH.")
	_texto(str(caso["introduccion"]),22,CREMA)
	_texto("1. Reúne los comprobantes en los archivos A, B y C.\n2. Clasifica cada cobro como ingreso y cada pago como gasto.\n3. Compara el libro mayor con los originales y corrige las diferencias.\n4. Calcula el saldo en la mesa de cierre.",20)
	_texto("Tu cuaderno [TAB] conserva los comprobantes. Un error permite reintentar: lee la explicación y corrige tu respuesta.",18,VERDE)
	_accion("CONTINUAR",cerrar_modal,true)

func abrir_pausa() -> void:
	if terminado: return
	_nuevo_modal("PAUSA","El tiempo de este intento está detenido.")
	_texto("Puedes continuar la investigación o regresar al campus. Al regresar se conserva tu progreso de niveles completados; este intento comenzará de nuevo.",22)
	_accion("CONTINUAR",cerrar_modal,true)
	_accion("REINICIAR NIVEL",func(): get_tree().reload_current_scene())
	_accion("VOLVER A ADMINISTRACIÓN",_menu)

func _objetivo() -> String:
	match etapa:
		"evidencias": return "Busca los comprobantes en los archivos A, B y C y clasifícalos."
		"conciliar": return "Ve a la computadora y corrige los importes que no coinciden."
		"saldo": return "Ve a la mesa de cierre y calcula el efectivo que debe quedar."
		_: return "Expediente cerrado."

func _actualizar_hud() -> void:
	if not is_instance_valid(detalle_hud): return
	detalle_hud.text = "NIVEL %d / 3 · %s    |    Errores: %d" % [nivel,str(caso["nombre"]).to_upper(),errores]
	progreso_hud.text = "01 COMPROBANTES %d/%d     →     02 DIFERENCIAS %d/%d     →     03 CIERRE %s" % [revisados.size(),documentos.size(),corregidos.size(),totales["diferencias"].size(),"LISTO" if terminado else "PENDIENTE"]

func _avisar(texto: String) -> void:
	aviso.text = texto
	aviso_tiempo = 7.0
	aviso.visible = not modal_abierto
