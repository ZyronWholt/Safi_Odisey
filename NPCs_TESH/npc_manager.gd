extends Node2D

# Control autónomo de NPCs en el mapa TESH, sin tocar Zafi, puertas ni interiores.

const ESCENA_NPC: PackedScene = preload("res://NPCs_TESH/npc_visitante.tscn")
const ARCHIVO_NPCS: String = "res://NPCs_TESH/catalogo_npc.json"
const NOMBRES := [
	"Ana", "Andrés", "Camila", "Carlos", "Daniel", "Daniela", "Diego", "Elena",
	"Emiliano", "Fernanda", "Gabriel", "Isabel", "Javier", "Jimena", "José",
	"Lucía", "Luis", "Mariana", "Mateo", "Paola", "Sofía", "Valeria", "Victoria"
]

@export var maximo_visibles: int = 4
@export var segundos_entre_apariciones: float = 8.0
@export var distancia_para_comentar: float = 110.0

var azar: RandomNumberGenerator = RandomNumberGenerator.new()
var perfiles: Array = []
var activos: Array[Node2D] = []
var segundos: float = 2.5
var numero_apariciones: int = 0
var jugador: CharacterBody2D
var objetos: Node2D
var camino: TileMapLayer
var otros_caminos: Array[TileMapLayer] = []

func _ready() -> void:
	azar.randomize()
	objetos = get_parent().get_node_or_null("Objetos_YSort") as Node2D
	if objetos == null:
		return
	jugador = objetos.get_node_or_null("Jugador") as CharacterBody2D
	camino = get_parent().get_node_or_null("Node2D/Capa_2_Pisos") as TileMapLayer
	var escalera: TileMapLayer = get_parent().get_node_or_null("Node2D/Escaleras") as TileMapLayer
	if camino != null:
		otros_caminos.append(camino)
	if escalera != null:
		otros_caminos.append(escalera)
	var archivo: FileAccess = FileAccess.open(ARCHIVO_NPCS, FileAccess.READ)
	if archivo == null:
		push_warning("No se encuentra el catálogo de NPCs")
		return
	var datos: Variant = JSON.parse_string(archivo.get_as_text())
	if datos is Array:
		perfiles = datos

func _physics_process(delta: float) -> void:
	if jugador == null or objetos == null or perfiles.is_empty():
		return
	for i in range(activos.size() - 1, -1, -1):
		var npc: Node2D = activos[i]
		if not is_instance_valid(npc):
			activos.remove_at(i)
		elif float(npc.get("vida_restante")) < 0.0:
			if npc.global_position.distance_to(jugador.global_position) > distancia_para_comentar + 80.0:
				npc.queue_free()
				activos.remove_at(i)

	segundos -= delta
	if segundos <= 0.0 and activos.size() < maximo_visibles:
		crear_npc_aleatorio()
		segundos = azar.randf_range(segundos_entre_apariciones * 0.75, segundos_entre_apariciones * 1.35)

	var mas_proximo: Node2D = null
	var distancia_minima: float = distancia_para_comentar
	for npc in activos:
		if not is_instance_valid(npc):
			continue
		var distancia: float = npc.global_position.distance_to(jugador.global_position)
		if distancia < distancia_minima:
			distancia_minima = distancia
			mas_proximo = npc
	for npc in activos:
		if is_instance_valid(npc):
			npc.call("mostrar_globo", npc == mas_proximo)
			# NUEVO: habilita la interacción con el NPC más cercano.
			npc.call("establecer_interaccion", npc == mas_proximo)

func crear_npc_aleatorio() -> void:
	var libres: Array = []
	var especial_presente: bool = false
	for npc in activos:
		if not is_instance_valid(npc):
			continue
		if bool(npc.get("es_especial")):
			especial_presente = true
	for item in perfiles:
		if not (item is Dictionary):
			continue
		var repetido: bool = false
		for npc in activos:
			if is_instance_valid(npc) and str(npc.get("id_npc")) == str(item.get("id", "")):
				repetido = true
				break
		if not repetido:
			libres.append(item)
	if libres.is_empty():
		return

	var elegido: Dictionary = libres[azar.randi_range(0, libres.size() - 1)]
	# El docente de IM es el único personaje con comentario especial.
	# Se intenta mostrar después de varias apariciones, sin duplicarlo.
	if numero_apariciones == 3 and not especial_presente:
		for item in libres:
			if bool(item.get("especial", false)):
				elegido = item
				break

	var posicion: Vector2 = buscar_punto_de_aparicion()
	if posicion == Vector2.INF:
		return
	var npc: CharacterBody2D = ESCENA_NPC.instantiate() as CharacterBody2D
	if npc == null:
		return
	objetos.add_child(npc)
	npc.global_position = posicion
	var datos_instancia := elegido.duplicate()
	datos_instancia["nombre"] = elegir_nombre()
	npc.call("configurar", datos_instancia, otros_caminos)
	# El jugador y los NPC no deben empujarse ni arrastrarse entre sí.
	# Se siguen respetando las colisiones con las construcciones y obstáculos.
	if jugador != null:
		npc.add_collision_exception_with(jugador)
		jugador.add_collision_exception_with(npc)
	npc.call("enlazar_jugador", jugador)
	for otro in activos:
		if is_instance_valid(otro) and otro is PhysicsBody2D:
			var otro_cuerpo: PhysicsBody2D = otro as PhysicsBody2D
			npc.add_collision_exception_with(otro_cuerpo)
			otro_cuerpo.add_collision_exception_with(npc)
	activos.append(npc)
	numero_apariciones += 1

func elegir_nombre() -> String:
	var disponibles: Array = NOMBRES.duplicate()
	for npc in activos:
		if is_instance_valid(npc):
			disponibles.erase(str(npc.get("nombre_personaje")))
	if disponibles.is_empty():
		disponibles = NOMBRES.duplicate()
	return str(disponibles[azar.randi_range(0, disponibles.size() - 1)])

func buscar_punto_de_aparicion() -> Vector2:
	if jugador == null or otros_caminos.is_empty():
		return Vector2.INF
	var candidatos: Array[Vector2] = []
	for capa in otros_caminos:
		for celda in capa.get_used_cells():
			var posicion: Vector2 = capa.to_global(capa.map_to_local(celda))
			var distancia: float = posicion.distance_to(jugador.global_position)
			if distancia >= 145.0 and distancia <= 700.0:
				candidatos.append(posicion)
	if candidatos.is_empty():
		return Vector2.INF
	for intento in range(mini(150, candidatos.size())):
		var posicion: Vector2 = candidatos[azar.randi_range(0, candidatos.size() - 1)]
		if punto_libre(posicion):
			return posicion
	return Vector2.INF

func punto_libre(posicion: Vector2) -> bool:
	if jugador != null and posicion.distance_to(jugador.global_position) < 128.0:
		return false
	for npc in activos:
		if is_instance_valid(npc) and posicion.distance_to(npc.global_position) < 100.0:
			return false
	var figura: CircleShape2D = CircleShape2D.new()
	figura.radius = 13.0
	var consulta: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	consulta.shape = figura
	consulta.transform = Transform2D(0.0, posicion + Vector2(0, 12))
	consulta.collision_mask = 1
	consulta.collide_with_bodies = true
	consulta.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()
