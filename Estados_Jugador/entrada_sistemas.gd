extends Area2D

const MISSION_SCENE := "res://Misiones/Sistemas/scenes/main_menu.tscn"

var _player: Node2D = null
var _prompt: Label


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	_prompt = Label.new()
	_prompt.text = "E para ir a Ingeniería en sistemas computacionales"
	_prompt.position = Vector2(24, 24)
	_prompt.size = Vector2(800, 40)
	_prompt.add_theme_font_size_override("font_size", 24)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	canvas.add_child(_prompt)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	_player = body
	_prompt.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		_prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player) or not event.is_action_pressed("Entrar"):
		return

	get_viewport().set_input_as_handled()
	EstadoJugador.save_map_position(_player.global_position)
	_prompt.visible = false

	var error: Error = get_tree().change_scene_to_file(MISSION_SCENE)
	if error != OK:
		push_error("No se pudo cargar Ingeniería en sistemas computacionales. Error: " + str(error))
