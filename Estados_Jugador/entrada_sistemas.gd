extends Area2D

const MISSION_SCENE := "res://Misiones/Sistemas/scenes/main_menu.tscn"
const IndicadorEntrada = preload("res://Estados_Jugador/indicador_entrada.gd")

var _player: Node2D = null
var _indicador: IndicadorEntrada


func _ready() -> void:
	monitoring = true
	_indicador = IndicadorEntrada.new()
	var zona: CollisionShape2D = get_node_or_null("CollisionShape2D")

	if zona != null:
		_indicador.position = zona.position

	add_child(_indicador)
	_indicador.configurar(
		"Ingeniería en Sistemas Computacionales",
		"[ E ] Entrar a Ingeniería en Sistemas Computacionales"
	)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	_player = body
	_indicador.set_cercano(true)


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		_indicador.set_cercano(false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player) or not event.is_action_pressed("Entrar"):
		return

	get_viewport().set_input_as_handled()
	EstadoJugador.save_map_position(_player.global_position)
	_indicador.set_cercano(false)

	var error: Error = get_tree().change_scene_to_file(MISSION_SCENE)
	if error != OK:
		push_error("No se pudo cargar Ingeniería en sistemas computacionales. Error: " + str(error))
