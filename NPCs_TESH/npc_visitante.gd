
extends CharacterBody2D

class DialogInputListener:
	extends Node

	signal next_part_requested

	var question_field: LineEdit

	func _input(event: InputEvent) -> void:
		# Avanzar página con ESPACIO
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE:
				if is_instance_valid(question_field) and question_field.has_focus():
					return

				get_viewport().set_input_as_handled()
				next_part_requested.emit()


# =========================================
# CONFIGURACIÓN
# =========================================

const ESCENA_DIALOGO: PackedScene = preload("res://IA/dialogo_npc.tscn")

var id_npc: String = ""
var comentario: String = ""
var nombre_personaje: String = ""
var es_especial: bool = false

var velocidad: float = 38.0
var direccion: Vector2 = Vector2.ZERO
var tiempo_direccion: float = 0.0
var vida_restante: float = 70.0

var capas_caminos: Array[TileMapLayer] = []
var azar: RandomNumberGenerator = RandomNumberGenerator.new()
var jugador_referencia: CharacterBody2D = null

var puede_interactuar: bool = false
var dialogo_abierto: bool = false

var solicitud_ia: HTTPRequest
var solicitud_pendiente: bool = false

var capa_interfaz: CanvasLayer = null
var campo_pregunta: LineEdit = null
var boton_enviar: Button = null
var escuchador_dialogo: DialogInputListener = null

var paginas_respuesta: Array[String] = []
var pagina_actual: int = 0
var burbuja_oculta_por_fin: bool = false


@onready var imagen: AnimatedSprite2D = $AnimatedSprite2D
@onready var globo: PanelContainer = $Globo
@onready var mensaje: Label = $Globo/Mensaje
@onready var indicador_interaccion: PanelContainer = $IndicadorInteraccion


# =========================================
# INICIO
# =========================================

func _ready() -> void:
	aplicar_estilo_globo()
	var estilo_indicador := StyleBoxFlat.new()
	estilo_indicador.bg_color = Color("#103a2e")
	estilo_indicador.border_color = Color("#8bbf9a")
	estilo_indicador.set_border_width_all(2)
	estilo_indicador.set_corner_radius_all(6)
	indicador_interaccion.add_theme_stylebox_override("panel", estilo_indicador)
	$IndicadorInteraccion/Tecla.add_theme_color_override("font_color", Color("#fff8e7"))

	solicitud_ia = HTTPRequest.new()
	solicitud_ia.timeout = 180.0
	add_child(solicitud_ia)

	solicitud_ia.request_completed.connect(_al_recibir_respuesta)

func _exit_tree() -> void:
	if dialogo_abierto:
		cerrar_dialogo()


func enlazar_jugador(nuevo_jugador: CharacterBody2D) -> void:
	jugador_referencia = nuevo_jugador


# =========================================
# CONFIGURAR NPC
# =========================================

func configurar(datos: Dictionary, caminos: Array) -> void:
	azar.randomize()

	id_npc = str(datos.get("id", ""))
	comentario = str(datos.get("comentario", ""))

	nombre_personaje = str(
		datos.get(
			"nombre",
			datos.get("nombre_completo", id_npc.replace("_", " "))
		)
	)

	es_especial = bool(datos.get("especial", false))

	capas_caminos.clear()

	for capa in caminos:
		if capa is TileMapLayer:
			capas_caminos.append(capa)

	vida_restante = azar.randf_range(50.0, 90.0)
	velocidad = azar.randf_range(27.0, 42.0)

	mensaje.text = comentario
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var imagenes: Dictionary = datos.get("imagenes", {})
	var fotogramas: SpriteFrames = SpriteFrames.new()

	for nombre in ["Frontal", "Espalda", "Lateral_1", "Lateral_2"]:
		var ruta: String = str(imagenes.get(nombre, ""))
		var textura: Texture2D = load(ruta) as Texture2D

		if textura == null:
			continue

		fotogramas.add_animation(nombre)
		fotogramas.set_animation_speed(nombre, 5.0)
		fotogramas.set_animation_loop(nombre, true)

		var cantidad: int = int(textura.get_width() / 64.0)

		for i in range(cantidad):
			var region := AtlasTexture.new()
			region.atlas = textura
			region.region = Rect2(i * 64, 0, 64, 64)
			region.filter_clip = true
			fotogramas.add_frame(nombre, region)

	imagen.sprite_frames = fotogramas

	if fotogramas.has_animation("Frontal"):
		imagen.play("Frontal")
		imagen.stop()

	tiempo_direccion = azar.randf_range(1.0, 3.0)


# =========================================
# MOVIMIENTO ORIGINAL
# =========================================

func _physics_process(delta: float) -> void:
	if dialogo_abierto:
		velocity = Vector2.ZERO
		imagen.stop()
		return

	vida_restante -= delta
	tiempo_direccion -= delta

	if tiempo_direccion <= 0.0:
		cambiar_direccion()

	if is_instance_valid(jugador_referencia):
		var separacion: Vector2 = global_position - jugador_referencia.global_position

		if separacion.length() > 0.01 and separacion.length() < 45.0:
			var alejarse: Vector2 = separacion.normalized()

			if esta_en_camino(global_position + alejarse * velocidad * delta * 2.0):
				direccion = alejarse
				tiempo_direccion = 0.5

				if abs(direccion.x) > abs(direccion.y):
					imagen.animation = "Lateral_1" if direccion.x > 0.0 else "Lateral_2"
				else:
					imagen.animation = "Frontal" if direccion.y > 0.0 else "Espalda"

	if direccion != Vector2.ZERO:
		var destino: Vector2 = global_position + direccion * velocidad * delta

		if not esta_en_camino(destino):
			direccion = Vector2.ZERO
			tiempo_direccion = 0.25

	velocity = direccion * velocidad
	move_and_slide()

	if get_slide_collision_count() > 0:
		direccion = Vector2.ZERO
		tiempo_direccion = 0.2

	if direccion == Vector2.ZERO:
		imagen.stop()
		imagen.frame = 0
	else:
		if not imagen.is_playing():
			imagen.play()


func esta_en_camino(p: Vector2) -> bool:
	if capas_caminos.is_empty():
		return true

	for capa in capas_caminos:
		var local: Vector2 = capa.to_local(p)
		var celda: Vector2i = capa.local_to_map(local)

		if capa.get_cell_source_id(celda) != -1:
			return true

	return false


func cambiar_direccion() -> void:
	tiempo_direccion = azar.randf_range(1.0, 3.1)

	match azar.randi_range(0, 5):
		0:
			direccion = Vector2.LEFT
			imagen.animation = "Lateral_2"
		1:
			direccion = Vector2.RIGHT
			imagen.animation = "Lateral_1"
		2:
			direccion = Vector2.UP
			imagen.animation = "Espalda"
		3:
			direccion = Vector2.DOWN
			imagen.animation = "Frontal"
		_:
			direccion = Vector2.ZERO


# =========================================
# GLOBO ORIGINAL DEL NPC
# =========================================

func mostrar_globo(mostrar: bool) -> void:
	if dialogo_abierto:
		globo.visible = not burbuja_oculta_por_fin
	else:
		globo.visible = mostrar and not GameManager.dialogo_activo


func establecer_interaccion(valor: bool) -> void:
	puede_interactuar = valor
	indicador_interaccion.visible = valor and not GameManager.dialogo_activo


# =========================================
# INTERACCIÓN CON TECLA F1
# =========================================

func _input(event: InputEvent) -> void:
	if dialogo_abierto and event.is_action_pressed("Entrar"):
		if not is_instance_valid(campo_pregunta) or not campo_pregunta.has_focus():
			get_viewport().set_input_as_handled()
		return

	if not event.is_action_pressed("interactuar_npc") or event.is_echo():
		return

	if dialogo_abierto:
		get_viewport().set_input_as_handled()
		cerrar_dialogo()
	elif puede_interactuar and not GameManager.dialogo_activo:
		get_viewport().set_input_as_handled()
		abrir_dialogo()


# =========================================
# ABRIR DIÁLOGO
# =========================================

func abrir_dialogo() -> void:
	if dialogo_abierto or GameManager.dialogo_activo:
		return

	GameManager.activar_dialogo()
	dialogo_abierto = true
	burbuja_oculta_por_fin = false
	indicador_interaccion.hide()

	mensaje.text = nombre_personaje + ": Hola, ¿en qué puedo ayudarte?"
	globo.show()

	# Crear interfaz independiente de la cámara.
	capa_interfaz = CanvasLayer.new()
	capa_interfaz.name = "InterfazPreguntaNPC"
	capa_interfaz.layer = 100

	get_tree().root.add_child(capa_interfaz)

	# Lector de teclado del diálogo.
	escuchador_dialogo = DialogInputListener.new()
	escuchador_dialogo.next_part_requested.connect(_avanzar_pagina)

	capa_interfaz.add_child(escuchador_dialogo)

	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_interfaz.add_child(raiz)

	var panel := PanelContainer.new()

	panel.anchor_left = 0.15
	panel.anchor_right = 0.85
	panel.anchor_top = 0.91
	panel.anchor_bottom = 0.985

	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0

	raiz.add_child(panel)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	panel.add_child(fila)

	campo_pregunta = LineEdit.new()

	if is_instance_valid(escuchador_dialogo):
		escuchador_dialogo.question_field = campo_pregunta

	campo_pregunta.placeholder_text = "Escribe tu pregunta..."
	campo_pregunta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo_pregunta.custom_minimum_size = Vector2(0, 36)

	fila.add_child(campo_pregunta)

	boton_enviar = Button.new()
	boton_enviar.text = "Enviar"
	boton_enviar.custom_minimum_size = Vector2(100, 36)

	fila.add_child(boton_enviar)
	var ayuda_cerrar := Label.new()
	ayuda_cerrar.text = "F1: cerrar"
	ayuda_cerrar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(ayuda_cerrar)

	boton_enviar.pressed.connect(enviar_pregunta)
	campo_pregunta.text_submitted.connect(enviar_pregunta)

	campo_pregunta.grab_focus()


# =========================================
# AVANZAR PÁGINAS
# =========================================

func _avanzar_pagina() -> void:
	if not dialogo_abierto or solicitud_pendiente:
		return

	if is_instance_valid(campo_pregunta) and campo_pregunta.has_focus():
		return

	if pagina_actual < paginas_respuesta.size() - 1:
		pagina_actual += 1
		_mostrar_pagina_actual()
	else:
		mensaje.text = ""
		burbuja_oculta_por_fin = true
		globo.hide()

		paginas_respuesta.clear()
		pagina_actual = 0


# =========================================
# ENVIAR PREGUNTA
# =========================================

func enviar_pregunta(_texto: String = "") -> void:
	if not is_instance_valid(campo_pregunta):
		return

	if solicitud_pendiente:
		return

	var texto: String = campo_pregunta.text.strip_edges()

	if texto.is_empty():
		return

	print("NPC: ", id_npc)
	print("Pregunta: ", texto)

	var datos := {
		"npc_id": id_npc,
		"nombre_npc": nombre_personaje,
		"mensaje": texto
	}

	var cuerpo := JSON.stringify(datos)
	var encabezados := ["Content-Type: application/json"]

	mostrar_respuesta("Estoy pensando en tu pregunta...")

	var error := solicitud_ia.request(
		"https://safi-backend-pkhw.onrender.com/dialogo",
		encabezados,
		HTTPClient.METHOD_POST,
		cuerpo
	)

	if error != OK:
		mostrar_respuesta("No pude enviar tu pregunta. Inténtalo de nuevo.")
		print("Error al iniciar la solicitud HTTP: ", error)
		return

	solicitud_pendiente = true

	if is_instance_valid(boton_enviar):
		boton_enviar.disabled = true

	campo_pregunta.clear()
	campo_pregunta.release_focus()


# =========================================
# RECIBIR RESPUESTA DE IA
# =========================================

func _al_recibir_respuesta(
	resultado: int,
	codigo: int,
	_encabezados: PackedStringArray,
	cuerpo: PackedByteArray
) -> void:
	solicitud_pendiente = false

	if is_instance_valid(boton_enviar):
		boton_enviar.disabled = false

	if resultado != HTTPRequest.RESULT_SUCCESS:
		mostrar_respuesta("No pude conectar con el servidor de IA.")
		print("Error de conexión HTTPRequest: ", resultado)
		return

	var texto_respuesta := cuerpo.get_string_from_utf8()
	var datos = JSON.parse_string(texto_respuesta)

	if codigo != 200:
		var detalle := "Error del servidor: " + str(codigo)

		if datos is Dictionary:
			detalle = str(datos.get("detail", detalle))

		mostrar_respuesta(detalle)
		print("Respuesta HTTP: ", texto_respuesta)
		return

	if not datos is Dictionary:
		mostrar_respuesta("No pude interpretar la respuesta del servidor.")
		print("Respuesta JSON no válida: ", texto_respuesta)
		return

	var respuesta: String = str(datos.get("respuesta", ""))

	if respuesta.is_empty():
		mostrar_respuesta("El NPC no devolvió una respuesta.")
		return

	mostrar_respuesta(respuesta)
	print("Respuesta de ", id_npc, ": ", respuesta)


# =========================================
# RESPUESTA EN BURBUJA
# =========================================

func mostrar_respuesta(texto: String) -> void:
	if not is_instance_valid(globo) or not is_instance_valid(mensaje):
		return

	burbuja_oculta_por_fin = false

	var texto_limpio := texto.replace("**", "").replace("*", "")

	paginas_respuesta = _dividir_en_paginas(texto_limpio, 150)
	pagina_actual = 0

	_mostrar_pagina_actual()
	globo.show()


func _dividir_en_paginas(texto: String, _max_caracteres: int) -> Array[String]:
	var resultado: Array[String] = []
	var limpio := texto.replace("\r", "").strip_edges()

	var regex_numeracion := RegEx.new()
	regex_numeracion.compile("\\s+(?=\\d+[:.)]\\s)")
	limpio = regex_numeracion.sub(limpio, "\n", true)

	var lineas := limpio.split("\n", false)
	var es_lista_numerada := false

	for linea in lineas:
		if linea.strip_edges().is_empty():
			continue

		var regex_punto := RegEx.new()
		regex_punto.compile("^\\s*\\d+[:.)]\\s*")

		if regex_punto.search(linea):
			es_lista_numerada = true
			break

	if es_lista_numerada:
		var punto_actual := ""

		for linea in lineas:
			var parte := linea.strip_edges()

			if parte.is_empty():
				continue

			var regex_inicio := RegEx.new()
			regex_inicio.compile("^\\s*\\d+[:.)]\\s*")

			if regex_inicio.search(parte):
				if not punto_actual.is_empty():
					resultado.append(punto_actual.strip_edges())

				punto_actual = parte

			elif not punto_actual.is_empty():
				punto_actual += " " + parte

		if not punto_actual.is_empty():
			resultado.append(punto_actual.strip_edges())

	else:
		var regex_oraciones := RegEx.new()
		regex_oraciones.compile("[^.!?]+[.!?]+|[^.!?]+")

		var oraciones: Array[RegExMatch] = regex_oraciones.search_all(limpio)

		for oracion: RegExMatch in oraciones:
			var parte: String = oracion.get_string().strip_edges()

			if not parte.is_empty():
				resultado.append(parte)

	if resultado.is_empty():
		resultado.append(limpio)

	var fragmentos: Array[String] = []
	var maximo_caracteres: int = 105

	for elemento: String in resultado:
		var palabras: PackedStringArray = elemento.split(" ")
		var fragmento: String = ""

		for indice in range(palabras.size()):
			var palabra: String = palabras[indice]

			if fragmento.is_empty():
				fragmento = palabra

			elif fragmento.length() + palabra.length() + 1 <= maximo_caracteres:
				fragmento += " " + palabra

			else:
				var palabras_restantes: int = palabras.size() - indice

				if palabras_restantes == 1:
					fragmento += " " + palabra
					break

				fragmentos.append(fragmento)
				fragmento = palabra

		if not fragmento.is_empty():
			fragmentos.append(fragmento)

	if fragmentos.size() >= 2:
		var ultima: String = fragmentos[fragmentos.size() - 1]

		if ultima.split(" ").size() == 1:
			fragmentos[fragmentos.size() - 2] += " " + ultima
			fragmentos.remove_at(fragmentos.size() - 1)

	return fragmentos


func _mostrar_pagina_actual() -> void:
	if pagina_actual < 0 or pagina_actual >= paginas_respuesta.size():
		return

	var contenido: String = paginas_respuesta[pagina_actual]

	mensaje.text = contenido
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	burbuja_oculta_por_fin = false
	globo.show()


# =========================================
# CERRAR CONVERSACIÓN
# =========================================

func cerrar_dialogo() -> void:
	if not dialogo_abierto:
		return

	# Liberar el bloqueo global.
	GameManager.desactivar_dialogo()

	dialogo_abierto = false
	burbuja_oculta_por_fin = false
	if solicitud_pendiente:
		solicitud_ia.cancel_request()
		solicitud_pendiente = false

	if is_instance_valid(capa_interfaz):
		capa_interfaz.queue_free()

	capa_interfaz = null
	escuchador_dialogo = null
	campo_pregunta = null
	boton_enviar = null

	paginas_respuesta.clear()
	pagina_actual = 0

	mensaje.text = comentario

	globo.visible = puede_interactuar
	indicador_interaccion.visible = puede_interactuar


# =========================================
# ESPECIALIDAD
# =========================================

func obtener_especialidad() -> String:
	if id_npc.begins_with("BIO"):
		return "Biología"
	elif id_npc.begins_with("GASTRO"):
		return "Gastronomía"
	elif id_npc.begins_with("ADMIN"):
		return "Administración"
	elif id_npc.begins_with("IC_"):
		return "Ingeniería Civil"
	elif id_npc.begins_with("ID_"):
		return "Ingeniería Industrial"
	elif id_npc.begins_with("IM_"):
		return "Ingeniería Mecatrónica"
	elif id_npc.begins_with("ISC_"):
		return "Ingeniería en Sistemas Computacionales"

	return "Vida universitaria"


# =========================================
# ESTILO DEL GLOBO
# =========================================

func aplicar_estilo_globo() -> void:
	var estilo := StyleBoxFlat.new()

	estilo.bg_color = Color("#142D38")

	estilo.border_color = Color("#6BBDB3")
	estilo.set_border_width_all(2)

	estilo.set_corner_radius_all(7)

	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8

	globo.add_theme_stylebox_override("panel", estilo)

	mensaje.add_theme_color_override(
		"font_color",
		Color("#F2F5F3")
	)

	mensaje.add_theme_font_size_override("font_size", 14)
