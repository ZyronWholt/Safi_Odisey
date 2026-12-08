extends Control


const UiKit = preload("res://Misiones/Sistemas/scripts/core/UiKit.gd")

const SUBJECTS: Array = [
	{"icon": "code_block", "scale": 2.0, "name": "Hola mundo"},
	{"icon": "monitor_big", "scale": 1.3, "name": "POO"},
	{"icon": "terminal", "scale": 2.0, "name": "Arreglos"},
]

var _help: Control = null
var _confirm: Control = null
var _hero: Sprite2D = null
var _icons: Array = []
var _gear: Sprite2D = null
var _t: float = 0.0
var _first_btn: Button = null


func _ready() -> void:
	UiKit.fit_design_canvas(self)
	var bg: TextureRect = TextureRect.new()
	bg.texture = SistemasAssets.tex("bg_menu")
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Guía digital SAFI
	_hero = Sprite2D.new()
	_hero.texture = SistemasAssets.tex("safi_menu")
	_hero.scale = Vector2(0.28, 0.28)
	_hero.position = Vector2(330, 420)
	add_child(_hero)

	# Iconos de las tres misiones de Sistemas Computacionales
	for i in range(SUBJECTS.size()):
		var info: Dictionary = SUBJECTS[i]
		var x: float = 70.0 + 130.0 * i
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = SistemasAssets.tex(str(info["icon"]))
		var sc: float = float(info["scale"])
		sp.scale = Vector2(sc, sc)
		sp.position = Vector2(x, 640)
		add_child(sp)
		_icons.append([sp, float(i) * 0.9])
		if str(info["icon"]) == "gear_40":
			_gear = sp
		var lbl: Label = UiKit.outlined(UiKit.label(str(info["name"]).to_upper(), 13, Color(1, 1, 1)), 6)
		lbl.position = Vector2(x - 65, 690)
		lbl.size = Vector2(130, 18)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lbl)

	# panel de opciones
	var panel: Panel = UiKit.panel(Vector2(690, 50), Vector2(520, 620), Color(0.07, 0.1, 0.17, 0.95), Color(0.3, 0.45, 0.65))
	add_child(panel)
	var logo: Label = UiKit.outlined(UiKit.label("SISTEMAS COMPUTACIONALES QUEST", 27, Color(0.35, 0.88, 1.0)), 5)
	logo.position = Vector2(20, 28)
	logo.size = Vector2(480, 56)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(logo)
	var tag: Label = UiKit.label("Código  ·  Objetos  ·  Datos  ·  Tecnología", 16, Color(0.62, 0.82, 1.0))
	tag.position = Vector2(0, 124)
	tag.size = Vector2(520, 24)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(tag)
	panel.add_child(UiKit.rect(Vector2(60, 156), Vector2(400, 2), Color(0.3, 0.45, 0.65)))

	var labels: Array = ["Continuar" if SistemasGame.has_progress() else "Jugar", "Seleccionar nivel", "Cómo jugar"]
	if not OS.has_feature("web"):
		labels.append("Salir")
	var actions: Array = [_on_play, _on_select, _on_help, _on_quit]
	for i in range(labels.size()):
		var b: Button = UiKit.button(str(labels[i]), Vector2(340, 54), 22)
		b.position = Vector2(90, 180 + i * 66)
		b.pressed.connect(actions[i])
		panel.add_child(b)
		if i == 0:
			_first_btn = b
	var stats: Label = UiKit.label("Estrellas: %d / 9      Puntos: %d" % [SistemasGame.total_stars(), SistemasGame.total_score()], 17, UiKit.C_INFO)
	stats.position = Vector2(0, 480)
	stats.size = Vector2(520, 26)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)
	var reset: Button = UiKit.danger_button("Borrar progreso", Vector2(240, 42), 17)
	reset.position = Vector2(140, 530)
	reset.disabled = not SistemasGame.has_progress()
	reset.pressed.connect(_on_reset)
	panel.add_child(reset)
	_build_help()
	_build_confirm()
	_first_btn.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	_hero.position.y = 420.0 + sin(_t * 2.2) * 3.0
	for pair in _icons:
		var sp: Sprite2D = pair[0]
		sp.position.y = 640.0 + sin(_t * 2.0 + float(pair[1])) * 4.0
	if _gear != null:
		_gear.rotation += 0.6 * delta


func _build_help() -> void:
	_help = Control.new()
	_help.size = Vector2(1280, 720)
	_help.visible = false
	_help.add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.75)))
	_help.add_child(UiKit.panel(Vector2(200, 90), Vector2(880, 540), UiKit.C_PANEL, UiKit.C_BORDER))
	var t: Label = UiKit.label("CÓMO JUGAR", 32, UiKit.C_ACCENT)
	t.position = Vector2(230, 106)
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
	_confirm.size = Vector2(1280, 720)
	_confirm.visible = false
	_confirm.add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.78)))
	_confirm.add_child(UiKit.panel(Vector2(340, 220), Vector2(600, 280), UiKit.C_PANEL, UiKit.C_BAD))
	var t: Label = UiKit.label("¿Borrar todo el progreso?", 30, UiKit.C_BAD)
	t.position = Vector2(340, 244)
	t.size = Vector2(600, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(t)
	var m: Label = UiKit.wrap(UiKit.label("Se perderán las estrellas, los puntos y los niveles desbloqueados. Empezarás otra vez desde el Semestre 1.", 18), 520)
	m.position = Vector2(380, 304)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(m)
	var yes: Button = UiKit.danger_button("Sí, borrar todo", Vector2(240, 54), 20)
	yes.position = Vector2(380, 404)
	yes.pressed.connect(_do_reset)
	_confirm.add_child(yes)
	var no: Button = UiKit.button("Cancelar", Vector2(240, 54), 20)
	no.position = Vector2(660, 404)
	no.pressed.connect(_cancel_reset)
	_confirm.add_child(no)
	add_child(_confirm)


func _on_reset() -> void:
	SistemasSfx.play("click")
	_confirm.visible = true


func _cancel_reset() -> void:
	SistemasSfx.play("click")
	_confirm.visible = false
	_first_btn.grab_focus()


func _do_reset() -> void:
	var reiniciado: bool = await SistemasGame.reset_progress()
	if not reiniciado:
		return
	SistemasSfx.play("click")
	get_tree().reload_current_scene()


func _on_play() -> void:
	SistemasSfx.play("click")
	SistemasGame.start_level(SistemasGame.unlocked)


func _on_select() -> void:
	SistemasSfx.play("click")
	SistemasGame.go_select()


func _on_help() -> void:
	SistemasSfx.play("click")
	_help.visible = not _help.visible


func _on_quit() -> void:
	var error: Error = get_tree().change_scene_to_file("res://Mapa_TESH/mapa_tesh.tscn")
	if error != OK:
		push_error("No se pudo regresar al mapa TESH. Error: " + str(error))
