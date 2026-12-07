extends "res://Misiones/Administracion/Cafeteria_TESH/NPCs_TESH/npc_visitante.gd"

# Apariencia, animaciones y colisionador de los NPC originales del TESH.
# Sólo cambia el controlador de movimiento dentro de la cafetería.
signal llegada(cliente: CharacterBody2D)
signal atascado(cliente: CharacterBody2D)

var estado: String = "entrando"
var pedido: String = ""
var mesa: int = -1
var atendido: bool = false
var modo_pedido: String = "mostrador"
var ruta: Array[Vector2] = []
var destino: Vector2 = Vector2.ZERO
var consume_en: float = 0.0
var aviso_llegada: bool = false
var atasco: float = 0.0

func navegar(puntos: Array[Vector2], posicion_final: Vector2) -> void:
	ruta = puntos.duplicate()
	destino = posicion_final
	aviso_llegada = false
	atasco = 0.0

func detenerse() -> void:
	ruta.clear()
	velocity = Vector2.ZERO
	imagen.stop()
	imagen.frame = 0

func poner_globo(texto: String) -> void:
	mensaje.text = texto
	globo.visible = not texto.is_empty()

func _physics_process(delta: float) -> void:
	if ruta.is_empty():
		velocity = Vector2.ZERO
		imagen.stop()
		if not aviso_llegada:
			aviso_llegada = true
			llegada.emit(self)
		return
	var punto: Vector2 = ruta[0]
	if global_position.distance_to(punto) < 12.0:
		ruta.remove_at(0)
		if ruta.is_empty():
			velocity = Vector2.ZERO
			imagen.stop()
			if not aviso_llegada:
				aviso_llegada = true
				llegada.emit(self)
			return
		punto = ruta[0]
	var vector: Vector2 = global_position.direction_to(punto)
	if absf(vector.x) > absf(vector.y):
		imagen.animation = "Lateral_1" if vector.x > 0 else "Lateral_2"
	else:
		imagen.animation = "Frontal" if vector.y > 0 else "Espalda"
	if not imagen.is_playing():
		imagen.play()
	velocity = vector * 74.0
	var previo: Vector2 = global_position
	move_and_slide()
	if global_position.distance_to(previo) < 0.5:
		atasco += delta
	else:
		atasco = 0.0
	if atasco > 1.7:
		atasco = 0.0
		atascado.emit(self)
