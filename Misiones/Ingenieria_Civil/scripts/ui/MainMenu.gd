extends Control

const UiKit = preload("res://Misiones/Ingenieria_Civil/scripts/core/UiKit.gd")

const SUBJECTS: Array = [
	{"icon": "civil_blueprint", "scale": 2.0, "name": "Dibujo"},
	{"icon": "civil_level", "scale": 2.0, "name": "Topografía"},
	{"icon": "civil_cube", "scale": 2.0, "name": "Concreto"},
]

var _help: Control = null
var _confirm: Control = null
var _hero: Sprite2D = null
var _icons: Array = []
var _t: float = 0.0
var _first_btn: Button = null


func _ready() -> void:
	UiKit.fit_design_canvas(self)

	# FONDO
	var bg_color: ColorRect = ColorRect.new()
	bg_color.color = Color(0.10, 0.13, 0.18, 1.0)
	bg_color.position = Vector2.ZERO
	bg_color.size = Vector2(960, 540)
	bg_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_color)

	var bg_path: String = "res://Misiones/Ingenieria_Civil/assets/sprites/bg_civil_construction_final.png"

	if ResourceLoader.exists(bg_path):
		var bg: TextureRect = TextureRect.new()
		bg.texture = CivilAssets.tex("bg_civil_construction_final")
		bg.position = Vector2.ZERO
		bg.size = Vector2(960, 540)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)

	# MASCOTA
	var mascot_path: String = "res://Misiones/Ingenieria_Civil/assets/sprites/mascot_menu.png"

	if ResourceLoader.exists(mascot_path):
		_hero = Sprite2D.new()
		_hero.texture = CivilAssets.tex("mascot_menu")
		_hero.scale = Vector2(4, 4)
		_hero.position = Vector2(220, 310)
		add_child(_hero)

	# ICONOS DE LAS MATERIAS
	for i in range(SUBJECTS.size()):
		var info: Dictionary = SUBJECTS[i]
		var x: float = 70.0 + 130.0 * i
		var icon_name: String = str(info["icon"])
		var icon_path: String = "res://Misiones/Ingenieria_Civil/assets/sprites/%s.png" % icon_name

		if ResourceLoader.exists(icon_path):
			var sp: Sprite2D = Sprite2D.new()
			sp.texture = CivilAssets.tex(icon_name)

			var sc: float = float(info["scale"])
			sp.scale = Vector2(sc, sc)
			sp.position = Vector2(x, 455)

			add_child(sp)
			_icons.append([sp, float(i) * 0.9])

		var lbl: Label = UiKit.outlined(
			UiKit.label(str(info["name"]).to_upper(), 13, Color.WHITE),
			6
		)

		lbl.position = Vector2(x - 65, 485)
		lbl.size = Vector2(130, 18)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lbl)

	# PANEL PRINCIPAL
	var panel: Panel = UiKit.panel(
		Vector2(500, 25),
		Vector2(440, 490),
		Color(0.07, 0.1, 0.17, 0.96),
		Color(0.3, 0.45, 0.65)
	)
	add_child(panel)

	# LOGO
	var logo_path: String = "res://Misiones/Ingenieria_Civil/assets/sprites/logo.png"

	if ResourceLoader.exists(logo_path):
		var logo_texture: Texture2D = CivilAssets.tex("logo")

		if logo_texture != null:
			var logo: Sprite2D = Sprite2D.new()
			var logo_size: Vector2 = Vector2(370, 77)
			logo.texture = logo_texture
			logo.position = Vector2(panel.size.x / 2.0, 12 + logo_size.y / 2.0)
			logo.scale = logo_size / logo_texture.get_size()
			panel.add_child(logo)

	# DESCRIPCIÓN
	var tag: Label = UiKit.label(
		"Planos  ·  Terreno  ·  Materiales",
		14,
		Color(0.62, 0.82, 1.0)
	)

	tag.position = Vector2(0, 115)
	tag.size = Vector2(440, 24)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(tag)

	panel.add_child(
		UiKit.rect(
			Vector2(40, 145),
			Vector2(360, 2),
			Color(0.3, 0.45, 0.65)
		)
	)

	# BOTONES
	var labels: Array = [
		"Continuar" if CivilGame.has_progress() else "Jugar",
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
			Vector2(340, 46),
			19
		)

		b.position = Vector2(50, 160 + i * 57)
		b.pressed.connect(actions[i])
		panel.add_child(b)

		if i == 0:
			_first_btn = b

	# ESTADÍSTICAS
	var stats: Label = UiKit.label(
		"Estrellas: %d / 9      Puntos: %d" % [
			CivilGame.total_stars(),
			CivilGame.total_score()
		],
		15,
		UiKit.C_INFO
	)

	stats.position = Vector2(0, 395)
	stats.size = Vector2(440, 25)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)

	# BORRAR PROGRESO
	var reset: Button = UiKit.danger_button(
		"Borrar progreso",
		Vector2(220, 38),
		15
	)

	reset.position = Vector2(110, 435)
	reset.disabled = not CivilGame.has_progress()
	reset.pressed.connect(_on_reset)
	panel.add_child(reset)

	_build_help()
	_build_confirm()

	if _first_btn != null:
		_first_btn.grab_focus()


func _process(delta: float) -> void:
	_t += delta

	if _hero != null:
		_hero.position.y = 310.0 + sin(_t * 2.2) * 3.0

	for pair in _icons:
		var sp: Sprite2D = pair[0]
		sp.position.y = 455.0 + sin(_t * 2.0 + float(pair[1])) * 4.0


# ------------------------------------------------------------------
# AYUDA
# ------------------------------------------------------------------

func _build_help() -> void:
	_help = Control.new()
	_help.size = Vector2(960, 540)
	_help.visible = false

	_help.add_child(
		UiKit.rect(
			Vector2.ZERO,
			Vector2(960, 540),
			Color(0, 0, 0, 0.75)
		)
	)

	_help.add_child(
		UiKit.panel(
			Vector2(80, 45),
			Vector2(800, 450),
			UiKit.C_PANEL,
			UiKit.C_BORDER
		)
	)

	var t: Label = UiKit.label(
		"CÓMO JUGAR",
		28,
		UiKit.C_ACCENT
	)

	t.position = Vector2(110, 60)
	_help.add_child(t)

	var txt: String = "CONTROLES\n"
	txt += "WASD o flechas: moverte      E o Espacio: interactuar / confirmar\n"
	txt += "Q: soltar el objeto que cargas      Esc o P: pausa\n\n"

	txt += "OBJETIVO\n"
	txt += "El juego contiene tres misiones de Ingeniería Civil. Completa cada una siguiendo la lista de objetivos del panel derecho y la pista AHORA.\n\n"

	txt += "RETOS\n"
	txt += "Responde preguntas, domina minijuegos de precisión y rapidez, y lleva objetos a la estación correcta. Solo puedes cargar un objeto a la vez.\n\n"

	txt += "PELIGROS\n"
	txt += "Los peligros te quitan vidas (3 por nivel). Equivocarte en los retos resta puntos y estrellas. Gana hasta 3 estrellas por nivel."

	var body: Label = UiKit.wrap(
		UiKit.label(txt, 15),
		740
	)

	body.position = Vector2(110, 105)
	_help.add_child(body)

	var close: Button = UiKit.button(
		"Cerrar",
		Vector2(180, 42),
		19
	)

	close.position = Vector2(390, 430)
	close.pressed.connect(_on_help)
	_help.add_child(close)

	add_child(_help)


# ------------------------------------------------------------------
# CONFIRMAR BORRADO
# ------------------------------------------------------------------

func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.size = Vector2(960, 540)
	_confirm.visible = false

	_confirm.add_child(
		UiKit.rect(
			Vector2.ZERO,
			Vector2(960, 540),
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

	t.position = Vector2(180, 155)
	t.size = Vector2(600, 40)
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
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(m)

	var yes: Button = UiKit.danger_button(
		"Sí, borrar todo",
		Vector2(220, 45),
		17
	)

	yes.position = Vector2(220, 315)
	yes.pressed.connect(_do_reset)
	_confirm.add_child(yes)

	var no: Button = UiKit.button(
		"Cancelar",
		Vector2(220, 45),
		17
	)

	no.position = Vector2(520, 315)
	no.pressed.connect(_cancel_reset)
	_confirm.add_child(no)

	add_child(_confirm)


# ------------------------------------------------------------------
# ACCIONES
# ------------------------------------------------------------------

func _on_reset() -> void:
	CivilSfx.play("click")
	_confirm.visible = true


func _cancel_reset() -> void:
	CivilSfx.play("click")
	_confirm.visible = false

	if _first_btn != null:
		_first_btn.grab_focus()


func _do_reset() -> void:
	var reiniciado: bool = await CivilGame.reset_progress()
	if not reiniciado:
		return
	CivilSfx.play("click")
	get_tree().reload_current_scene()


func _on_play() -> void:
	CivilSfx.play("click")
	CivilGame.start_level(CivilGame.unlocked)


func _on_select() -> void:
	CivilSfx.play("click")
	CivilGame.go_select()


func _on_help() -> void:
	CivilSfx.play("click")
	_help.visible = not _help.visible


func _on_quit() -> void:
	CivilSfx.play("click")
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(
		"res://Mapa_TESH/mapa_tesh.tscn"
	)
	if error != OK:
		push_error("No se pudo regresar al mapa TESH. Error: " + str(error))
