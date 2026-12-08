extends Area2D
## Puerta / entrada de un salón que abre la misión de Gastronomía.
## Uso: agrega un Area2D con un CollisionShape2D en la puerta del salón
## y asígnale este script. Tu jugador debe estar en el grupo "player".

const IndicadorEntrada = preload("res://Estados_Jugador/indicador_entrada.gd")

@export_range(0, 5) var nivel: int = 2              ## Semestre que abre (1-5). 0 = mapa de la cocina-escuela.
@export var con_tecla: bool = true                  ## true: hay que presionar E/Espacio. false: entra solo al tocar.
@export var texto: String = "Presiona E para entrar al salón de Gastronomía"
@export var titulo: String = "Gastronomía"
@export var bloquear_si_completada: bool = false    ## Si ya se pasó la misión, ya no la vuelve a abrir.
@export var distancia_regreso: Vector2 = Vector2(0, 48)  ## Dónde reaparece el jugador al volver (relativo a la puerta).

var _jugador: Node2D = null
var _indicador: IndicadorEntrada


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_indicador = IndicadorEntrada.new()
	var zona: CollisionShape2D = get_node_or_null("CollisionShape2D")

	if zona != null:
		_indicador.position = zona.position

	add_child(_indicador)
	_indicador.configurar(titulo, texto)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if bloquear_si_completada and nivel > 0 and GastroGame.is_level_completed(nivel):
		_indicador.set_texto_interaccion("Ya completaste esta misión")
		_indicador.set_cercano(true)
		return
	_jugador = body
	_indicador.set_texto_interaccion(texto)
	_indicador.set_cercano(true)
	if not con_tecla:
		_entrar()


func _on_body_exited(body: Node) -> void:
	if body == _jugador or body.is_in_group("player"):
		_jugador = null
		_indicador.set_cercano(false)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador != null and con_tecla and (
		event.is_action_pressed("interact") or event.is_action_pressed("Entrar")
	):
		get_viewport().set_input_as_handled()
		_entrar()


func _entrar() -> void:
	if _jugador == null:
		return
	var regreso: Vector2 = global_position + distancia_regreso
	_jugador = null
	_indicador.set_cercano(false)
	# Escena actual del juego principal: a ella se regresa al terminar.
	var escena: String = get_tree().current_scene.scene_file_path
	GastroGame.start_mission(nivel, escena, regreso)
