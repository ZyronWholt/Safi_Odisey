extends Control

const LOGIN := preload("res://Login/login.tscn")

@onready var contenido: Control = $Contenido
@onready var logo: TextureRect = $Contenido/Logo
@onready var estudio: Label = $Contenido/Estudio
@onready var lema: Label = $Contenido/Lema
@onready var aviso: Label = $Contenido/Aviso

func _ready() -> void:
	logo.modulate.a = 0.0
	estudio.modulate.a = 0.0
	lema.modulate.a = 0.0

	var animacion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animacion.tween_property(logo, "modulate:a", 1.0, 1.1)
	animacion.parallel().tween_property(estudio, "modulate:a", 1.0, 0.9).set_delay(0.3)
	animacion.parallel().tween_property(lema, "modulate:a", 1.0, 0.9).set_delay(0.6)
	animacion.tween_interval(2.0)
	animacion.tween_property(contenido, "modulate:a", 0.0, 0.8)
	await animacion.finished
	_abrir_login()

func _abrir_login() -> void:
	var arbol := get_tree()
	var transicion := CanvasLayer.new()
	transicion.layer = 1000
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.mouse_filter = Control.MOUSE_FILTER_STOP
	transicion.add_child(negro)
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arbol.root.add_child(transicion)

	var error := arbol.change_scene_to_packed(LOGIN)
	if error != OK:
		transicion.queue_free()
		contenido.modulate.a = 1.0
		aviso.text = "No se pudo abrir el inicio de sesión."
		push_error("No se pudo abrir el inicio de sesión (código %d)." % error)
		return

	var entrada := transicion.create_tween()
	entrada.tween_interval(0.1)
	entrada.tween_property(negro, "modulate:a", 0.0, 0.7)
	entrada.tween_callback(transicion.queue_free)
