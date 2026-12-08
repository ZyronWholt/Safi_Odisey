
extends Control
## Menú principal: laboratorio con la mascota y el panel de opciones.

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")
const SCREEN_SIZE := Vector2(960, 540)

const SUBJECTS: Array = [
	{"icon": "bottle_cyan", "scale": 2.0, "name": "Química"},
	{"icon": "code_block", "scale": 2.0, "name": "Programación"},
	{"icon": "lathe", "scale": 2.0, "name": "Fabricación"},
]

var _help: Control = null
var _confirm: Control = null
var _hero: Sprite2D = null
var _icons: Array = []
var _gear: Sprite2D = null
var _t: float = 0.0
var _first_btn: Button = null


func _ready() -> void:
	position = Vector2.ZERO
	size = SCREEN_SIZE
	custom_minimum_size = SCREEN_SIZE

	# Fondo de pantalla.
	var bg: TextureRect = TextureRect.new()
	bg.texture = MecatronicaAssets.tex("bg_menu")
	bg.position = Vector2.ZERO
	bg.size = SCREEN_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Mascota.
	_hero = Sprite2D.new()
	_hero.texture = MecatronicaAssets.tex("mascot_menu")
	_hero.scale = Vector2(4, 4)
	_hero.position = Vector2(260, 370)
	add_child(_hero)

	# Elementos decorativos de las materias.
	for i in range(SUBJECTS.size()):
		var info: Dictionary = SUBJECTS[i]
		var x: float = 95.0 + 165.0 * i

		var sp: Sprite2D = Sprite2D.new()
		sp.texture = MecatronicaAssets.tex(str(info["icon"]))

		var sc: float = float(info["scale"])
		sp.scale = Vector2(sc, sc)
		sp.position = Vector2(x, 215)
		add_child(sp)

		_icons.append([sp, float(i) * 0.9])

		if str(info["icon"]) == "gear_40":
			_gear = sp

		var lbl: Label = UiKit.outlined(
			UiKit.label(str(info["name"]).to_upper(), 13, Color.WHITE),
			6
		)
		lbl.position = Vector2(x - 65, 245)
		lbl.size = Vector2(130, 20)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lbl)

	# Panel de opciones.
	var panel: Panel = UiKit.panel(
		Vector2(560, 30),
		Vector2(370, 480),
		Color(0.07, 0.1, 0.17, 0.95),
		Color(0.3, 0.45, 0.65)
	)
	add_child(panel)

	# Logo.
	var logo_texture: Texture2D = MecatronicaAssets.tex("logo")
	var logo := Sprite2D.new()
	logo.texture = logo_texture
	logo.position = Vector2(185, 57)
	logo.scale = Vector2.ONE * (240.0 / float(logo_texture.get_width()))
	panel.add_child(logo)

	# Especialidades.
	var tag: Label = UiKit.label(
		"Mecánica  ·  Electrónica  ·  Programación",
		13,
		Color(0.62, 0.82, 1.0)
	)
	tag.position = Vector2(10, 105)
	tag.size = Vector2(350, 25)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(tag)

	panel.add_child(
		UiKit.rect(
			Vector2(35, 140),
			Vector2(300, 2),
			Color(0.3, 0.45, 0.65)
		)
	)

	# Botones principales.
	var labels: Array = [
		"Continuar" if MecatronicaGame.has_progress() else "Jugar",
		"Seleccionar nivel",
		"Cómo jugar"
	]

	var actions: Array = [
		_on_play,
		_on_select,
		_on_help
	]

	if not OS.has_feature("web"):
		labels.append("Salir")
		actions.append(_on_quit)

	for i in range(labels.size()):
		var b: Button = UiKit.button(
			str(labels[i]),
			Vector2(300, 40),
			16
		)

		b.position = Vector2(35, 155 + i * 45)
		b.pressed.connect(actions[i])
		panel.add_child(b)

		if i == 0:
			_first_btn = b

	# Estadísticas.
	var stats: Label = UiKit.label(
		"Estrellas: %d / 9      Puntos: %d" % [
			MecatronicaGame.total_stars(),
			MecatronicaGame.total_score()
		],
		14,
		UiKit.C_INFO
	)
	stats.position = Vector2(5, 397)
	stats.size = Vector2(360, 25)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)

	# Borrar progreso.
	var reset: Button = UiKit.danger_button(
		"Borrar progreso",
		Vector2(220, 38),
		15
	)
	reset.position = Vector2(75, 430)
	reset.disabled = not MecatronicaGame.has_progress()
	reset.pressed.connect(_on_reset)
	panel.add_child(reset)

	_build_help()
	_build_confirm()

	if _first_btn != null:
		_first_btn.grab_focus()


func _process(delta: float) -> void:
	_t += delta

	if _hero != null:
		_hero.position.y = 370.0 + sin(_t * 2.2) * 3.0

	for pair in _icons:
		var sp: Sprite2D = pair[0]
		sp.position.y = 215.0 + sin(
			_t * 2.0 + float(pair[1])
		) * 4.0

	if _gear != null:
		_gear.rotation += 0.6 * delta


func _build_help() -> void:
	_help = Control.new()
	_help.position = Vector2.ZERO
	_help.size = SCREEN_SIZE
	_help.visible = false

	_help.add_child(
		UiKit.rect(
			Vector2.ZERO,
			SCREEN_SIZE,
			Color(0, 0, 0, 0.75)
		)
	)

	_help.add_child(
		UiKit.panel(
			Vector2(40, 30),
			Vector2(880, 480),
			UiKit.C_PANEL,
			UiKit.C_BORDER
		)
	)

	var t: Label = UiKit.label(
		"CÓMO JUGAR",
		28,
		UiKit.C_ACCENT
	)
	t.position = Vector2(75, 45)
	t.size = Vector2(810, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_child(t)

	var txt: String = "CONTROLES\n"
	txt += "WASD o flechas: moverte      E o Espacio: interactuar / confirmar\n"
	txt += "Q: soltar el objeto que cargas      Esc o P: pausa\n\n"

	txt += "OBJETIVO\n"
	txt += "Cada semestre es un nivel con una materia distinta. Completa la misión siguiendo la lista de objetivos del panel derecho y la pista \"AHORA\".\n\n"

	txt += "RETOS\n"
	txt += "Responde preguntas, domina minijuegos de precisión y rapidez, y lleva objetos a la estación correcta. Solo puedes cargar un objeto a la vez.\n\n"

	txt += "PELIGROS\n"
	txt += "Los peligros te quitan vidas (3 por nivel). Equivocarte en los retos resta puntos y estrellas. Gana hasta 3 estrellas por nivel."

	var body: Label = UiKit.wrap(
		UiKit.label(txt, 15),
		800
	)
	body.position = Vector2(75, 100)
	body.size = Vector2(800, 300)
	_help.add_child(body)

	var close: Button = UiKit.button(
		"Cerrar",
		Vector2(180, 42),
		18
	)
	close.position = Vector2(390, 435)
	close.pressed.connect(_on_help)
	_help.add_child(close)

	add_child(_help)


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.position = Vector2.ZERO
	_confirm.size = SCREEN_SIZE
	_confirm.visible = false

	_confirm.add_child(
		UiKit.rect(
			Vector2.ZERO,
			SCREEN_SIZE,
			Color(0, 0, 0, 0.78)
		)
	)

	_confirm.add_child(
		UiKit.panel(
			Vector2(180, 130),
			Vector2(600, 280),
			UiKit.C_PANEL,
			UiKit.C_BAD
		)
	)

	var t: Label = UiKit.label(
		"¿Borrar todo el progreso?",
		25,
		UiKit.C_BAD
	)
	t.position = Vector2(190, 155)
	t.size = Vector2(580, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(t)

	var m: Label = UiKit.wrap(
		UiKit.label(
			"Se perderán las estrellas, los puntos y los niveles desbloqueados. Empezarás otra vez desde el Semestre 1.",
			16
		),
		520
	)
	m.position = Vector2(220, 210)
	m.size = Vector2(520, 75)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(m)

	var yes: Button = UiKit.danger_button(
		"Sí, borrar todo",
		Vector2(220, 45),
		17
	)
	yes.position = Vector2(220, 325)
	yes.pressed.connect(_do_reset)
	_confirm.add_child(yes)

	var no: Button = UiKit.button(
		"Cancelar",
		Vector2(220, 45),
		17
	)
	no.position = Vector2(520, 325)
	no.pressed.connect(_cancel_reset)
	_confirm.add_child(no)

	add_child(_confirm)


func _on_reset() -> void:
	MecatronicaSfx.play("click")
	_confirm.visible = true


func _cancel_reset() -> void:
	MecatronicaSfx.play("click")
	_confirm.visible = false

	if _first_btn != null:
		_first_btn.grab_focus()


func _do_reset() -> void:
	var reiniciado: bool = await MecatronicaGame.reset_progress()
	if not reiniciado:
		return
	MecatronicaSfx.play("click")
	get_tree().reload_current_scene()


func _on_play() -> void:
	MecatronicaSfx.play("click")
	MecatronicaGame.start_level(MecatronicaGame.unlocked)


func _on_select() -> void:
	MecatronicaSfx.play("click")
	MecatronicaGame.go_select()


func _on_help() -> void:
	MecatronicaSfx.play("click")
	_help.visible = not _help.visible


func _on_quit() -> void:
	MecatronicaSfx.play("click")
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(
		"res://Mapa_TESH/mapa_tesh.tscn"
	)
	if error != OK:
		push_error("No se pudo regresar al mapa TESH. Error: " + str(error))
