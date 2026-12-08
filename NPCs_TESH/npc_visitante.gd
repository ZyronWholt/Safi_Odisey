extends CharacterBody2D

# Control autónomo de NPCs en el mapa TESH, sin tocar Zafi, puertas ni interiores
# Se con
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

var capa_interfaz: CanvasLayer = null
var campo_pregunta: LineEdit = null
var boton_enviar: Button = null


@onready var imagen: AnimatedSprite2D = $AnimatedSprite2D
@onready var globo: PanelContainer = $Globo
@onready var mensaje: Label = $Globo/Mensaje


func _ready() -> void:
	aplicar_estilo_globo()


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
		globo.visible = true
	else:
		globo.visible = mostrar


func establecer_interaccion(valor: bool) -> void:
	puede_interactuar = valor


# =========================================
# INTERACCION CON TECLA F
# =========================================

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("cerrar_dialogo_npc") and not event.is_echo():
		if dialogo_abierto:
			cerrar_dialogo()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("interactuar_npc") and not event.is_echo():
		if puede_interactuar and not dialogo_abierto:
			abrir_dialogo()
			get_viewport().set_input_as_handled()
			return



# =========================================
# CAMPO PEQUEÑO PARA ESCRIBIR
# =========================================

func abrir_dialogo() -> void:
	if dialogo_abierto:
		return

	dialogo_abierto = true

	# Ocultar el comentario original.
	# La burbuja permanece sobre el NPC.
	mensaje.text = nombre_personaje + ": Hola, ¿en qué puedo ayudarte?"
	globo.show()

	# Crear interfaz independiente de la cámara.
	capa_interfaz = CanvasLayer.new()
	capa_interfaz.name = "InterfazPreguntaNPC"
	capa_interfaz.layer = 100

	get_tree().root.add_child(capa_interfaz)

	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_interfaz.add_child(raiz)

	# Solo una pequeña barra para escribir.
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
	campo_pregunta.placeholder_text = "Escribe tu pregunta..."
	campo_pregunta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo_pregunta.custom_minimum_size = Vector2(0, 36)
	fila.add_child(campo_pregunta)

	boton_enviar = Button.new()
	boton_enviar.text = "Enviar"
	boton_enviar.custom_minimum_size = Vector2(100, 36)
	fila.add_child(boton_enviar)

	boton_enviar.pressed.connect(enviar_pregunta)
	campo_pregunta.text_submitted.connect(enviar_pregunta)

	campo_pregunta.grab_focus()


# =========================================
# ENVIAR PREGUNTA
# =========================================

func enviar_pregunta(_texto: String = "") -> void:

	if not is_instance_valid(campo_pregunta):
		return

	var texto: String = campo_pregunta.text.strip_edges()

	if texto.is_empty():
		return

	print("NPC: ", id_npc)
	print("Pregunta: ", texto)

	# Respuesta provisional en la burbuja del NPC.
	mostrar_respuesta(
        "He recibido tu pregunta. Pronto podré responderte."
	)

	campo_pregunta.clear()
	campo_pregunta.grab_focus()


# =========================================
# RESPUESTA EN BURBUJA SOBRE EL NPC
# =========================================

func mostrar_respuesta(texto: String) -> void:

	if not is_instance_valid(globo):
		return

	mensaje.text = texto
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	globo.show()


# =========================================
# CERRAR CONVERSACION
# =========================================

func cerrar_dialogo() -> void:

	if not dialogo_abierto:
		return

	dialogo_abierto = false

	if is_instance_valid(capa_interfaz):
		capa_interfaz.queue_free()

	capa_interfaz = null
	campo_pregunta = null
	boton_enviar = null

	# Recuperar comentario original.
	mensaje.text = comentario

	# El manager volverá a mostrarlo si sigue siendo el NPC más cercano.
	globo.visible = puede_interactuar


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


func aplicar_estilo_globo() -> void:
	var estilo := StyleBoxFlat.new()

	# Fondo igual al panel de SAFI.
	estilo.bg_color = Color("#142D38")

	# Borde turquesa.
	estilo.border_color = Color("#6BBDB3")
	estilo.set_border_width_all(2)

	# Esquinas redondeadas.
	estilo.set_corner_radius_all(7)

	# Márgenes interiores.
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8

	globo.add_theme_stylebox_override("panel", estilo)

	# Texto claro.
	mensaje.add_theme_color_override(
		"font_color",
		Color("#F2F5F3")
	)

	mensaje.add_theme_font_size_override("font_size", 14)
