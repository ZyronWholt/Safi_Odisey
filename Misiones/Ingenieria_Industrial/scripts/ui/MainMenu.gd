

extends Control

const UiKit = preload("res://Misiones/Ingenieria_Industrial/scripts/core/UiKit.gd")
const DESIGN_SIZE := Vector2(1280.0, 720.0)

const SUBJECTS: Array = [
	{"icon": "spec_sheet", "scale": 2.0, "name": "Dibujo"},
	{"icon": "circuit_industrial", "scale": 1.0, "name": "Electricidad"},
	{"icon": "scale_lab", "scale": 2.0, "name": "Metrología"},
]

var _help: Control = null
var _confirm: Control = null
var _hero: Sprite2D = null
var _icons: Array = []
var _gear: Sprite2D = null
var _t: float = 0.0
var _first_btn: Button = null


func _ready() -> void:
	# Adaptación proporcional al tamaño del proyecto
	var viewport_size: Vector2 = get_viewport_rect().size

	var scale_factor: float = minf(
		viewport_size.x / DESIGN_SIZE.x,
		viewport_size.y / DESIGN_SIZE.y
	)

	size = DESIGN_SIZE
	scale = Vector2(scale_factor, scale_factor)
	position = (viewport_size - DESIGN_SIZE * scale_factor) / 2.0

	# Fondo
	var bg: TextureRect = TextureRect.new()
	bg.texture = Assets.tex("bg_menu")
	bg.position = Vector2.ZERO
	bg.size = DESIGN_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Mascota
	_hero = Sprite2D.new()
	_hero.texture = Assets.tex("mascot_menu")
	_hero.scale = Vector2(3.5, 3.5)
	_hero.position = Vector2(300, 390)
	add_child(_hero)

	# Iconos de las áreas
	for i in range(SUBJECTS.size()):
		var info: Dictionary = SUBJECTS[i]
		var x: float = 85.0 + 155.0 * i

		var sp: Sprite2D = Sprite2D.new()
		sp.texture = Assets.tex(str(info["icon"]))

		var sc: float = float(info["scale"])
		sp.scale = Vector2(sc * 1.3, sc * 1.3)
		sp.position = Vector2(x, 615)
		add_child(sp)
		_icons.append([sp, float(i) * 0.9])

		if str(info["icon"]) == "gear_40":
			_gear = sp

		var lbl: Label = UiKit.outlined(
			UiKit.label(str(info["name"]).to_upper(), 13, Color.WHITE),
			6
		)
		lbl.position = Vector2(x - 75, 665)
		lbl.size = Vector2(150, 22)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lbl)

	# Panel derecho
	var panel: Panel = UiKit.panel(
		Vector2(730, 45),
		Vector2(520, 630),
		Color(0.07, 0.1, 0.17, 0.95),
		Color(0.3, 0.45, 0.65)
	)
	add_child(panel)

	# Título
	var logo: Label = UiKit.label(
		"INGENIERÍA INDUSTRIAL",
		25,
		Color(1.0, 0.78, 0.20)
	)
	logo.position = Vector2(10, 25)
	logo.size = Vector2(500, 55)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(logo)

	# Descripción
	var tag: Label = UiKit.label(
		"Diseño · Producción · Calidad · Procesos",
		14,
		Color(0.62, 0.82, 1.0)
	)
	tag.position = Vector2(0, 88)
	tag.size = Vector2(520, 25)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(tag)

	panel.add_child(
		UiKit.rect(
			Vector2(60, 125),
			Vector2(400, 2),
			Color(0.3, 0.45, 0.65)
		)
	)

	# Botones
	var labels: Array = [
		"Continuar" if Game.has_progress() else "Jugar",
		"Seleccionar nivel",
		"Cómo jugar"
	]

	if not OS.has_feature("web"):
		labels.append("Salir")

	var actions: Array = [
		_on_play,
		_on_select,
		_on_help,
		_on_quit
	]

	for i in range(labels.size()):
		var b: Button = UiKit.button(
			str(labels[i]),
			Vector2(400, 48),
			20
		)
		b.position = Vector2(60, 150 + i * 65)
		b.pressed.connect(actions[i])
		panel.add_child(b)

		if i == 0:
			_first_btn = b

	# Estadísticas
	var stats: Label = UiKit.label(
		"Estrellas: %d / 9      Puntos: %d" % [
			Game.total_stars(),
			Game.total_score()
		],
		16,
		UiKit.C_INFO
	)
	stats.position = Vector2(0, 430)
	stats.size = Vector2(520, 30)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)

	# Borrar progreso
	var reset: Button = UiKit.danger_button(
		"Borrar progreso",
		Vector2(240, 44),
		16
	)
	reset.position = Vector2(140, 490)
	reset.disabled = not Game.has_progress()
	reset.pressed.connect(_on_reset)
	panel.add_child(reset)

	_build_help()
	_build_confirm()

	if _first_btn != null:
		_first_btn.grab_focus()


func _process(delta: float) -> void:
	_t += delta

	if _hero != null:
		_hero.position.y = 390.0 + sin(_t * 2.2) * 4.0

	for pair in _icons:
		var sp: Sprite2D = pair[0]
		sp.position.y = 615.0 + sin(_t * 2.0 + float(pair[1])) * 5.0

	if _gear != null:
		_gear.rotation += 0.6 * delta


func _build_help() -> void:
	_help = Control.new()
	_help.position = Vector2.ZERO
	_help.size = DESIGN_SIZE
	_help.visible = false

	_help.add_child(
		UiKit.rect(Vector2.ZERO, DESIGN_SIZE, Color(0, 0, 0, 0.75))
	)

	_help.add_child(
		UiKit.panel(
			Vector2(200, 90),
			Vector2(880, 540),
			UiKit.C_PANEL,
			UiKit.C_BORDER
		)
	)

	var t: Label = UiKit.label("CÓMO JUGAR", 32, UiKit.C_ACCENT)
	t.position = Vector2(230, 106)
	_help.add_child(t)

	var txt: String = "CONTROLES\n"
	txt += "WASD o flechas: moverte      E o Espacio: interactuar / confirmar\n"
	txt += "Q: soltar el objeto que cargas      Esc o P: pausa\n\n"
	txt += "OBJETIVO\n"
	txt += "Cada misión corresponde a un área de Ingeniería Industrial. Completa los objetivos del panel derecho y sigue la pista AHORA.\n\n"
	txt += "RETOS\n"
	txt += "Responde preguntas, domina minijuegos de precisión y rapidez, y lleva objetos a la estación correcta. Solo puedes cargar un objeto a la vez.\n\n"
	txt += "PELIGROS\n"
	txt += "Los peligros te quitan vidas (3 por nivel). Equivocarte en los retos resta puntos y estrellas. Gana hasta 3 estrellas por nivel."

	var body: Label = UiKit.wrap(UiKit.label(txt, 18), 820)
	body.position = Vector2(230, 156)
	_help.add_child(body)

	var close: Button = UiKit.button("Cerrar", Vector2(200, 50), 22)
	close.position = Vector2(540, 556)
	close.pressed.connect(_on_help)
	_help.add_child(close)

	add_child(_help)


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.position = Vector2.ZERO
	_confirm.size = DESIGN_SIZE
	_confirm.visible = false

	_confirm.add_child(
		UiKit.rect(Vector2.ZERO, DESIGN_SIZE, Color(0, 0, 0, 0.78))
	)

	_confirm.add_child(
		UiKit.panel(
			Vector2(340, 220),
			Vector2(600, 280),
			UiKit.C_PANEL,
			UiKit.C_BAD
		)
	)

	var t: Label = UiKit.label("¿Borrar todo el progreso?", 30, UiKit.C_BAD)
	t.position = Vector2(340, 244)
	t.size = Vector2(600, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(t)

	var m: Label = UiKit.wrap(
		UiKit.label(
			"Se perderán las estrellas, los puntos y los niveles desbloqueados. Empezarás otra vez desde la Misión 1.",
			18
		),
		520
	)
	m.position = Vector2(380, 304)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(m)

	var yes: Button = UiKit.danger_button(
		"Sí, borrar todo",
		Vector2(220, 48),
		18
	)
	yes.position = Vector2(380, 404)
	yes.pressed.connect(_do_reset)
	_confirm.add_child(yes)

	var no: Button = UiKit.button(
		"Cancelar",
		Vector2(220, 48),
		18
	)
	no.position = Vector2(660, 404)
	no.pressed.connect(_cancel_reset)
	_confirm.add_child(no)

	add_child(_confirm)


func _on_reset() -> void:
	Sfx.play("click")
	_confirm.visible = true


func _cancel_reset() -> void:
	Sfx.play("click")
	_confirm.visible = false

	if _first_btn != null:
		_first_btn.grab_focus()


func _do_reset() -> void:
	var reiniciado: bool = await Game.reset_progress()
	if not reiniciado:
		return
	Sfx.play("click")
	get_tree().reload_current_scene()


func _on_play() -> void:
	Sfx.play("click")
	Game.go_select()


func _on_select() -> void:
	Sfx.play("click")
	Game.go_select()


func _on_help() -> void:
	Sfx.play("click")
	_help.visible = not _help.visible


func _on_quit() -> void:
	Sfx.play("click")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Mapa_TESH/mapa_tesh.tscn")
