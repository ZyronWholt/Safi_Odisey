extends CharacterBody2D

# Personaje no jugable de SAFI Odyssey; no modifica el script de Zafi.
var id_npc: String = ""
var comentario: String = ""
var es_especial: bool = false
var velocidad: float = 38.0
var direccion: Vector2 = Vector2.ZERO
var tiempo_direccion: float = 0.0
var vida_restante: float = 70.0
var capas_caminos: Array[TileMapLayer] = []
var azar: RandomNumberGenerator = RandomNumberGenerator.new()
var jugador_referencia: CharacterBody2D = null

func enlazar_jugador(nuevo_jugador: CharacterBody2D) -> void:
	jugador_referencia = nuevo_jugador

@onready var imagen: AnimatedSprite2D = $AnimatedSprite2D
@onready var globo: PanelContainer = $Globo
@onready var mensaje: Label = $Globo/Mensaje

func configurar(datos: Dictionary, caminos: Array) -> void:
	azar.randomize()
	id_npc = str(datos.get("id", ""))
	comentario = str(datos.get("comentario", ""))
	es_especial = bool(datos.get("especial", false))
	for capa in caminos:
		if capa is TileMapLayer:
			capas_caminos.append(capa)
	vida_restante = azar.randf_range(50.0, 90.0)
	velocidad = azar.randf_range(27.0, 42.0)
	mensaje.text = comentario

	var imagenes: Dictionary = datos.get("imagenes", {})
	var fotogramas: SpriteFrames = SpriteFrames.new()
	if fotogramas.has_animation("default"):
		fotogramas.remove_animation("default")
	for nombre in ["Frontal", "Espalda", "Lateral_1", "Lateral_2"]:
		var ruta: String = str(imagenes.get(nombre, ""))
		var textura: Texture2D = load(ruta) as Texture2D
		if textura == null:
			continue
		fotogramas.add_animation(nombre)
		fotogramas.set_animation_speed(nombre, 5.0)
		fotogramas.set_animation_loop(nombre, true)
		var cantidad: int = int(textura.get_width() / 64)
		for i in range(cantidad):
			var region: AtlasTexture = AtlasTexture.new()
			region.atlas = textura
			region.region = Rect2(i * 64, 0, 64, 64)
			region.filter_clip = true
			fotogramas.add_frame(nombre, region)
	imagen.sprite_frames = fotogramas
	if fotogramas.has_animation("Frontal"):
		imagen.play("Frontal")
		imagen.stop()
	tiempo_direccion = azar.randf_range(1.0, 3.0)

func _physics_process(delta: float) -> void:
	vida_restante -= delta
	tiempo_direccion -= delta
	if tiempo_direccion <= 0.0:
		cambiar_direccion()
	# Si el jugador se aproxima mucho, el NPC busca espacio en vez de quedarse pegado.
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

func mostrar_globo(mostrar: bool) -> void:
	globo.visible = mostrar
