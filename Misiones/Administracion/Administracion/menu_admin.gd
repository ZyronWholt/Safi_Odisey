extends Control
## Menú propio de Administración. Lee el progreso a través de ProgresoAdmin.
const IDS := ["cafeteria", "cuentas", "presupuesto"]
const TITULOS := ["Organiza la cafetería", "El misterio de las cuentas", "La feria del presupuesto"]
const AREAS := ["OPERACIONES E INVENTARIO", "CONTABILIDAD Y AUDITORÍA", "COMPRAS Y PRESUPUESTOS"]
const DESCRIPCIONES := ["Atiende clientes, controla el inventario y mantén limpias las mesas.", "Investiga documentos, corrige diferencias y calcula el saldo del expediente.", "Compara proveedores y autoriza compras sin exceder el presupuesto."]
const ICONOS := [preload("res://Misiones/Administracion/Administracion/iconos/cafeteria.png"),preload("res://Misiones/Administracion/Administracion/iconos/cuentas.png"),preload("res://Misiones/Administracion/Administracion/iconos/presupuesto.png")]
const FOTOS := [preload("res://Misiones/Administracion/Cafeteria_TESH/interior_cafeteria.png"),preload("res://Misiones/Administracion/Cuentas_TESH/interior_cuentas.png"),preload("res://Misiones/Administracion/Cuentas_TESH/interior_cuentas.png")]
const SAFI := preload("res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/SISTSAFI_Frontal-Sheet.png")
const DOCENTE := preload("res://Misiones/Administracion/Cafeteria_TESH/NPCs_TESH/sprites/ADMIN_Profesor_Frontal.png")
const PRES := preload("res://Misiones/Administracion/Presupuesto_TESH/datos_presupuesto.gd")
const ORO := Color("efc86e")
const CREMA := Color("fff1d4")
const VERDE := Color("b3d5b2")
const GRIS := Color("9bb6b0")
const PANEL := Color("142c2df2")
const ACENTO := Color("4c7967")
var pagina := "inicio"
var indice: int = 0
var cafe := false
var indices: Array[int] = [1, 2]
var nivel: int = 1
var cuerpo: VBoxContainer
var raiz: VBoxContainer
var contenido: Control
var estado: Label
var volver: Button
var transicion := false

func _ready() -> void:
	if not await ProgresoAdmin.activar_perfil():
		return
	ProgresoAdmin.escala_mision()
	cafe = ProgresoAdmin.zona == "cafeteria"
	indices.assign([0] if cafe else [1, 2])
	pagina = ProgresoAdmin.pagina_admin
	indice = maxi(0, IDS.find(ProgresoAdmin.mision_admin))
	if not indices.has(indice): indice = indices[0]
	nivel = ProgresoAdmin.nivel_admin
	if pagina == "intro" and nivel > ProgresoAdmin.nivel_desbloqueado(IDS[indice]): pagina = "misiones"
	var fondo := TextureRect.new()
	fondo.texture = FOTOS[0 if cafe else 1]
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := ColorRect.new()
	velo.color = Color("0c2225cd")
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margen := MarginContainer.new()
	add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left","right"]: margen.add_theme_constant_override("margin_" + lado,32)
	for lado in ["top","bottom"]: margen.add_theme_constant_override("margin_" + lado,20)
	raiz = _col(margen,12)
	var cab := _caja(raiz, Color("10292bf5"), Color("52766c"), 12)
	var cab_fila := _fila(cab,14)
	volver = _boton(cab_fila,"‹  Campus" if _hay_campus() else "‹  Salir",_retroceder,false,36)
	volver.custom_minimum_size.x = 132
	var marca := _col(cab_fila,0)
	marca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marca.add_child(_label(("SAFI ODYSSEY    /    CAFETERÍA" if cafe else "SAFI ODYSSEY    /    ADMINISTRACIÓN"),21,ORO))
	marca.add_child(_label("TESH  •  FORMACIÓN PROFESIONAL",12,VERDE))
	var saldo := _col(cab_fila,0)
	saldo.add_child(_label("%d PUNTOS" % ProgresoAdmin.puntos_totales(),18,ORO))
	saldo.add_child(_label("%d/27 estrellas" % ProgresoAdmin.estrellas_totales(),13,VERDE))
	cuerpo = _col(raiz,10)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pie := _fila(raiz,12)
	estado = _label("",13,VERDE)
	estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(estado)
	pie.add_child(_label("ESC  Volver   •   Ratón / Enter  Seleccionar",13,GRIS))
	_mostrar(pagina)

func _hay_campus() -> bool:
	return ResourceLoader.exists("res://Mapa_TESH/mapa_tesh.tscn")

func _estilo(fondo: Color, borde: Color, grosor: int = 1, margen: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fondo
	st.border_color = borde
	st.set_border_width_all(grosor)
	st.set_corner_radius_all(5)
	st.content_margin_left = margen
	st.content_margin_right = margen
	st.content_margin_top = margen
	st.content_margin_bottom = margen
	return st

func _caja(padre: Control, fondo: Color = PANEL, borde: Color = ACENTO, margen: int = 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",_estilo(fondo,borde,2,margen))
	padre.add_child(p)
	return p

func _col(padre: Control, sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",sep)
	padre.add_child(v)
	return v

func _fila(padre: Control, sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",sep)
	padre.add_child(h)
	return h

func _label(texto: String, tam: int = 16, color: Color = CREMA, ajustar: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size",tam)
	l.add_theme_color_override("font_color",color)
	if ajustar: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _texto(padre: Control, texto: String, tam: int = 16, color: Color = CREMA) -> Label:
	var l := _label(texto,tam,color,true)
	padre.add_child(l)
	return l

func _boton(padre: Control, texto: String, accion: Callable, principal: bool = false, alto: int = 42) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size.y = alto
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",Color("142e2d") if principal else CREMA)
	b.add_theme_color_override("font_hover_color",Color("142e2d") if principal else ORO)
	b.add_theme_color_override("font_pressed_color",CREMA)
	b.add_theme_color_override("font_disabled_color",Color("8ba09d"))
	b.add_theme_stylebox_override("normal",_estilo(ORO if principal else Color("294c47"),Color("eecb79") if principal else ACENTO,1,8))
	b.add_theme_stylebox_override("hover",_estilo(Color("ffde96") if principal else Color("3e6758"),ORO,2,8))
	b.add_theme_stylebox_override("pressed",_estilo(Color("365448"),ORO,2,8))
	b.add_theme_stylebox_override("disabled",_estilo(Color("263939"),Color("52605d"),1,8))
	var foco := _estilo(Color.TRANSPARENT,ORO,2,0)
	foco.draw_center = false
	b.add_theme_stylebox_override("focus",foco)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b

func _imagen(padre: Control, tex: Texture2D, alto: int, ancho: int = 0, cubierta: bool = false) -> TextureRect:
	var img := TextureRect.new()
	img.texture = tex
	img.custom_minimum_size = Vector2(ancho,alto)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cubierta else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(img)
	return img

func _retrato(textura: Texture2D) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = textura
	atlas.region = Rect2(0,0,64,64)
	return atlas

func _espacio(padre: Control) -> void:
	var e := Control.new()
	e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	padre.add_child(e)

func _estrellas(id: String, n: int) -> String:
	var registro: Dictionary = ProgresoAdmin.resultado_nivel(id,n)
	var cantidad: int = clampi(int(registro.get("estrellas",0)),0,3)
	return "★".repeat(cantidad) + "☆".repeat(3-cantidad)

func _estrellas_mision(id: String) -> int:
	var total: int = 0
	for n in range(1,4): total += int(ProgresoAdmin.resultado_nivel(id,n).get("estrellas",0))
	return total

func _mostrar(destino: String) -> void:
	pagina = destino
	ProgresoAdmin.pagina_admin = destino
	for hijo in cuerpo.get_children():
		cuerpo.remove_child(hijo)
		hijo.queue_free()
	volver.text = ("‹  Campus" if _hay_campus() else "‹  Salir") if pagina == "inicio" else "‹  Volver"
	var total: int = 0
	for i in indices: total += ProgresoAdmin.niveles_terminados(IDS[i])
	estado.text = "PROGRESO    %d de %d niveles completados  ·  sesión actual" % [total,indices.size()*3]
	match destino:
		"misiones": _misiones()
		"niveles": _niveles()
		"intro": _introduccion()
		"ayuda": _ayuda()
		_: _inicio()
	cuerpo.modulate.a = 0.0
	create_tween().tween_property(cuerpo,"modulate:a",1.0,0.20)

func _inicio() -> void:
	var fila := _fila(cuerpo,16)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hero := _caja(fila,Color("183b38e0"),Color("678878"),20)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.size_flags_stretch_ratio = 1.35
	var h := _col(hero,8)
	h.add_child(_label(("BIENVENIDO A LA CAFETERÍA" if cafe else "BIENVENIDO AL CENTRO ADMINISTRATIVO"),14,VERDE))
	h.add_child(_label("CAFETERÍA" if cafe else "ADMINISTRACIÓN",38,ORO))
	_texto(h,("Organiza pedidos, inventario y limpieza en tres turnos de servicio." if cafe else "Aprende a organizar, analizar y decidir. Cada actividad pone a prueba una habilidad administrativa diferente."),18,CREMA)
	var arte := _imagen(h,_retrato(SAFI),176)
	arte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var distintivos := _fila(h,10)
	for i in indices:
		var insignia := _col(distintivos,3)
		insignia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_imagen(insignia,ICONOS[i],48)
		var l := _label(["OPERACIONES","CONTABILIDAD","COMPRAS"][i],12,VERDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		insignia.add_child(l)
	var menu := _caja(fila,PANEL,ORO,22)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := _col(menu,12)
	m.add_child(_label("CENTRO DE MISIONES",23,ORO))
	_texto(m,("Una misión · tres niveles. Atiende a los estudiantes y obtén estrellas y puntos." if cafe else "Dos misiones · tres niveles cada una. Demuestra tus habilidades y obtén estrellas y puntos."),17)
	m.add_child(HSeparator.new())
	var btn := _boton(m,"CONTINUAR   ›",_continuar,true,50)
	_boton(m,"Seleccionar misión",func(): _mostrar("misiones"),false,48)
	_boton(m,"Cómo jugar",func(): _mostrar("ayuda"),false,48)
	_boton(m,"Regresar al campus" if _hay_campus() else "Cerrar demostración",_salir,false,44)
	_espacio(m)
	_texto(m,"Explora a tu ritmo. Repetir niveles permite mejorar tus estrellas y tu mejor puntuación.",14,VERDE)
	btn.grab_focus()

func _misiones() -> void:
	cuerpo.add_child(_label("SELECCIONA UNA MISIÓN",30,ORO))
	_texto(cuerpo,("Organiza la cafetería. Completa cada nivel para desbloquear el siguiente." if cafe else "Elige una de las dos actividades de Administración."),15,VERDE)
	var fila := _fila(cuerpo,12)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in indices:
		var id: String = IDS[i]
		var tarjeta := _caja(fila,PANEL,ACENTO,13)
		tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _col(tarjeta,8)
		v.add_child(_label("MISIÓN  %02d     ·     %s" % [indices.find(i)+1, "COMPLETA" if ProgresoAdmin.niveles_terminados(id)==3 else "DISPONIBLE"],13,VERDE))
		var arte := _caja(v,Color("203d38"),Color("577f69"),0)
		var capa := Control.new()
		capa.custom_minimum_size.y = 106
		arte.add_child(capa)
		var foto := _imagen(capa,FOTOS[i],0,0,true)
		foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sombra := ColorRect.new()
		sombra.color = Color("122d2c90")
		capa.add_child(sombra)
		sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icono := _imagen(capa,ICONOS[i],0)
		icono.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		icono.offset_left = -44; icono.offset_right = 44
		icono.offset_top = -44; icono.offset_bottom = 44
		_texto(v,TITULOS[i],22,ORO)
		_texto(v,AREAS[i],12,VERDE)
		_texto(v,DESCRIPCIONES[i],16)
		_espacio(v)
		var progreso := ProgressBar.new()
		progreso.max_value = 3
		progreso.value = ProgresoAdmin.niveles_terminados(id)
		progreso.show_percentage = false
		progreso.custom_minimum_size.y = 8
		progreso.add_theme_stylebox_override("background",_estilo(Color("213d3d"),Color("213d3d"),0,0))
		progreso.add_theme_stylebox_override("fill",_estilo(Color("85b695"),Color("85b695"),0,0))
		v.add_child(progreso)
		v.add_child(_label("%d/3 niveles   •   %d/9 ★" % [ProgresoAdmin.niveles_terminados(id),_estrellas_mision(id)],15,ORO))
		var b := _boton(v,"ELEGIR MISIÓN   ›",_elegir.bind(i),true,43)
		if i == indices[0]: b.grab_focus()

func _elegir(i: int) -> void:
	indice = i
	ProgresoAdmin.mision_admin = IDS[i]
	_mostrar("niveles")

func _niveles() -> void:
	var id: String = IDS[indice]
	cuerpo.add_child(_label(TITULOS[indice].to_upper(),30,ORO))
	_texto(cuerpo,"SELECCIÓN DE NIVEL   /   " + AREAS[indice],15,VERDE)
	var fila := _fila(cuerpo,12)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for n in range(1,4):
		var habilitado: bool = n <= ProgresoAdmin.nivel_desbloqueado(id)
		var tarjeta := _caja(fila,PANEL if habilitado else Color("253333ee"),ORO if habilitado else Color("536461"),16)
		tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _col(tarjeta,12)
		v.add_child(_label("NIVEL  %02d" % n,18,VERDE if habilitado else GRIS))
		_imagen(v,ICONOS[indice],88)
		_texto(v,str(ProgresoAdmin.config_nivel(id,n)["nombre"]),22,ORO if habilitado else GRIS)
		_texto(v,_objetivo(indice,n),17)
		_espacio(v)
		v.add_child(_label(_estrellas(id,n),27,ORO if habilitado else GRIS))
		v.add_child(_label("Máx. %d pts · Mejor: %d" % [ProgresoAdmin.puntos_maximos(n), int(ProgresoAdmin.resultado_nivel(id,n).get("puntos",0))],14,VERDE))
		var b := _boton(v,"JUGAR NIVEL   ›" if habilitado else "BLOQUEADO",_elegir_nivel.bind(n),habilitado,46)
		b.disabled = not habilitado
		if n == ProgresoAdmin.nivel_desbloqueado(id): b.grab_focus()

func _elegir_nivel(n: int) -> void:
	if n > ProgresoAdmin.nivel_desbloqueado(IDS[indice]): return
	nivel = n
	ProgresoAdmin.nivel_admin = n
	_mostrar("intro")

func _objetivo(i: int,n: int) -> String:
	var cfg: Dictionary = ProgresoAdmin.config_nivel(IDS[i],n)
	match i:
		0: return "Atiende %d pedidos y deposita %d basuras." % [cfg["meta_ventas"],cfg["meta_limpieza"]]
		1: return "Revisa %d comprobantes y corrige %d diferencias." % [cfg["documentos"],cfg["diferencias"]]
		_:
			var caso: Dictionary = PRES.obtener(n)
			return "Compra %d materiales con un presupuesto máximo de $%d." % [caso["materiales"].size(),caso["presupuesto"]]

func _introduccion() -> void:
	var id: String = IDS[indice]
	cuerpo.add_child(_label("MISIÓN %02d   /   NIVEL %02d" % [indices.find(indice)+1,nivel],16,VERDE))
	cuerpo.add_child(_label(TITULOS[indice],30,ORO))
	var fila := _fila(cuerpo,14)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var izquierda := _caja(fila,PANEL,ACENTO,12)
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izquierda.size_flags_stretch_ratio = 1.15
	var izq := _col(izquierda,9)
	var img := _imagen(izq,FOTOS[indice],180,0,true)
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var dialogo := _fila(izq,12)
	_imagen(dialogo,_retrato(DOCENTE),88,88)
	var mensaje := _col(dialogo,5)
	mensaje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mensaje.add_child(_label(("ENCARGADO DE CAFETERÍA" if cafe else "PROFESOR DE ADMINISTRACIÓN"),14,ORO))
	_texto(mensaje,["¡Bienvenido, SAFI! Hoy serás responsable del servicio de la cafetería. Procura atender bien a todos.","SAFI, hay inconsistencias en nuestros registros. Revisa los comprobantes antes de cerrar la auditoría.","Necesitamos organizar un evento. Elige las mejores ofertas respetando cantidades, plazos y presupuesto."][indice],17)
	var derecha := _caja(fila,PANEL,ORO,17)
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var der := _col(derecha,10)
	der.add_child(_label("OBJETIVO",16,VERDE))
	_texto(der,_objetivo(indice,nivel),23,ORO)
	der.add_child(HSeparator.new())
	der.add_child(_label("INSTRUCCIONES",15,VERDE))
	var pasos: Array = [["1. Acércate al mostrador y escucha el pedido.","2. Compra existencias en la PC; usa 1–4 para tomar productos.","3. Entrega lo correcto y lleva la basura al bote."],["1. Explora los archivos y reúne los comprobantes.","2. Clasifica ingresos y gastos; corrige las diferencias.","3. Calcula el saldo final en la mesa de cierre."],["1. Revisa las cotizaciones de las estaciones A, B y C.","2. Compara cantidad, precio y plazo de entrega.","3. Autoriza las compras en la computadora."]][indice]
	for paso in pasos: _texto(der,str(paso),16)
	_espacio(der)
	_texto(der,"WASD / flechas: mover  ·  E: interactuar  ·  ESC: pausa",13,VERDE)
	var b := _boton(der,"COMENZAR MISIÓN   ›",_iniciar,true,47)
	b.grab_focus()

func _iniciar() -> void:
	if transicion: return
	if not ProgresoAdmin.seleccionar_nivel(IDS[indice],nivel): return
	transicion = true
	if not ProgresoAdmin.abrir_mision(IDS[indice],nivel): transicion = false

func _continuar() -> void:
	for i in indices:
		if ProgresoAdmin.niveles_terminados(IDS[i]) < 3:
			indice = i
			nivel = ProgresoAdmin.nivel_desbloqueado(IDS[i])
			ProgresoAdmin.mision_admin = IDS[i]
			ProgresoAdmin.nivel_admin = nivel
			_mostrar("intro")
			return
	_mostrar("misiones")

func _ayuda() -> void:
	var p := _caja(cuerpo,PANEL,ORO,24)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := _col(p,14)
	v.add_child(_label("CÓMO JUGAR",30,ORO))
	_texto(v,"Elige una misión y un nivel. Lee el objetivo y las instrucciones del profesor antes de comenzar.",20)
	_texto(v,"WASD o flechas: moverte. E: interactuar con personas, documentos y estaciones. ESC: pausar. En cafetería, 1–4 sirven para tomar productos; en contabilidad, TAB abre tu cuaderno.",18)
	_texto(v,"Los niveles completados desbloquean el siguiente. Una victoria sin errores recibe tres estrellas; con uno o dos errores, dos estrellas; con más errores, una estrella. Puedes repetir para mejorar tu resultado.",18)
	_texto(v,"Cada nivel vale hasta 100, 150 o 200 puntos. Tres estrellas: 100%, dos: 80%, una: 60%. Solo se conserva el mejor resultado de cada nivel durante la sesión. Si sales durante un intento, tendrás que reiniciarlo.",18,VERDE)
	_espacio(v)
	_boton(v,"VOLVER AL INICIO",func(): _mostrar("inicio"),true,44).grab_focus()

func _retroceder() -> void:
	match pagina:
		"inicio": _salir()
		"intro": _mostrar("niveles")
		"niveles": _mostrar("misiones")
		_: _mostrar("inicio")

func _salir() -> void:
	if transicion: return
	transicion = true
	if not ProgresoAdmin.volver_campus(): transicion = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_retroceder()
