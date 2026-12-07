extends Area2D
## Puerta / entrada de un salón que abre la misión de Gastronomía.
## Uso: agrega un Area2D con un CollisionShape2D en la puerta del salón
## y asígnale este script. Tu jugador debe estar en el grupo "player".

@export_range(0, 5) var nivel: int = 2              ## Semestre que abre (1-5). 0 = mapa de la cocina-escuela.
@export var con_tecla: bool = true                  ## true: hay que presionar E/Espacio. false: entra solo al tocar.
@export var texto: String = "Presiona E para entrar al salón de Gastronomía"
@export var bloquear_si_completada: bool = false    ## Si ya se pasó la misión, ya no la vuelve a abrir.
@export var distancia_regreso: Vector2 = Vector2(0, 48)  ## Dónde reaparece el jugador al volver (relativo a la puerta).

var _jugador: Node2D = null
var _aviso: Label = null


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var capa_aviso: CanvasLayer = CanvasLayer.new()
	add_child(capa_aviso)
	_aviso = Label.new()
	_aviso.text = texto
	_aviso.position = Vector2(24, 24)
	_aviso.size = Vector2(500, 40)
	_aviso.add_theme_font_size_override("font_size", 24)
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.visible = false
	capa_aviso.add_child(_aviso)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if bloquear_si_completada and nivel > 0 and GastroGame.is_level_completed(nivel):
		_aviso.text = "Ya completaste esta misión"
		_aviso.visible = true
		return
	_jugador = body
	if con_tecla:
		_aviso.text = texto
		_aviso.visible = true
	else:
		_entrar()


func _on_body_exited(body: Node) -> void:
	if body == _jugador or body.is_in_group("player"):
		_jugador = null
		_aviso.visible = false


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
	_aviso.visible = false
	# Escena actual del juego principal: a ella se regresa al terminar.
	var escena: String = get_tree().current_scene.scene_file_path
	GastroGame.start_mission(nivel, escena, regreso)
