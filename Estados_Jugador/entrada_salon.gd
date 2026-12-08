extends Node2D

const IndicadorEntrada = preload("res://Estados_Jugador/indicador_entrada.gd")

var player_inside := false
var _indicador: IndicadorEntrada

func _enter_tree() -> void:
	Progreso.escala_campus()

func _ready() -> void:
	var perfil: Dictionary = await Progreso.activar_perfil()
	if not bool(perfil.get("ok", false)):
		SupabaseManager.report_progress_error(
			"No se pudo cargar el estado del jugador: " + str(perfil.get("error", "Error desconocido."))
		)
	var zona: Area2D = $InteraccionSalon
	var colision: CollisionShape2D = zona.get_node_or_null("CollisionShape2D")
	_indicador = IndicadorEntrada.new()

	if colision != null:
		_indicador.position = colision.position

	zona.add_child(_indicador)
	_indicador.configurar(
		"INGENIERÍA INDUSTRIAL\nINGENIERÍA CIVIL",
		"[ E ] Entrar a Ingeniería Industrial\n[ R ] Entrar a Ingeniería Civil"
	)
	zona.body_entered.connect(_on_interaccion_salon_body_entered)
	zona.body_exited.connect(_on_interaccion_salon_body_exited)
	_restore_map_position()

func _restore_map_position() -> void:
	var map_position := EstadoJugador.consume_map_position()
	if not map_position.is_finite():
		return

	var player := get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	if player == null:
		push_error("No se encontró el jugador para restaurar su posición en el mapa.")
		return

	player.global_position = map_position

func _unhandled_input(event: InputEvent) -> void:
	if not player_inside:
		return

	if event.is_action_pressed("Entrar"):
		_enter_mission("res://Misiones/Ingenieria_Industrial/scenes/main_menu.tscn")
	elif (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.physical_keycode == KEY_R
	):
		_enter_mission("res://Misiones/Ingenieria_Civil/scenes/main_menu.tscn")

func _enter_mission(scene_path: String) -> void:
	var player := get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
	if player == null:
		push_error("No se encontró el jugador para guardar su posición antes de entrar a la misión.")
		return

	EstadoJugador.save_map_position(player.global_position)
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("No se pudo cargar la misión: " + scene_path + " (" + str(error) + ")")

func _on_interaccion_salon_body_entered(body: Node2D) -> void:
	if body.name == "Jugador":
		player_inside = true
		_indicador.set_cercano(true)

func _on_interaccion_salon_body_exited(body: Node2D) -> void:
	if body.name == "Jugador":
		player_inside = false
		_indicador.set_cercano(false)
