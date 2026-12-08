extends Control
## Pantalla de inicio / registro del chef (login) con temática de cocina.

const UiKit = preload("res://Misiones/gastronomia/scripts/core/UiKit.gd")

var _help: Control = null
var _confirm: Control = null
var _hero: Sprite2D = null
var _hat: Sprite2D = null
var _icons: Array = []
var _t: float = 0.0
var _name_edit: LineEdit = null
var _msg: Label = null
var _badge: Label = null
var _enter_btn: Button = null
var _fx: Control = null


func _ready() -> void:
	var perfil: Dictionary = await Progreso.activar_perfil()
	if not bool(perfil.get("ok", false)):
		SupabaseManager.report_progress_error("No se pudo cargar el perfil del chef: " + str(perfil.get("error", "Error desconocido.")))
		return
	GastroGame.chef_name = Progreso.nombre_jugador
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	var bg: TextureRect = TextureRect.new()
	bg.texture = GastroAssets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.size = Vector2(1280, 720)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)

	# mascota con gorro de chef
	_hero = Sprite2D.new()
	_hero.texture = GastroAssets.tex("mascot_menu")
	_hero.scale = Vector2(4, 4)
	_hero.position = Vector2(260, 470)
	add_child(_hero)
	_hat = Sprite2D.new()
	_hat.texture = GastroAssets.tex("gorro")
	_hat.scale = Vector2(3.4, 3.4)
	add_child(_hat)
	var hello: Label = UiKit.outlined(UiKit.label("¡Bienvenido a la\ncocina-escuela!", 24, UiKit.C_ACCENT), 6)
	hello.position = Vector2(110, 150)
	hello.size = Vector2(300, 70)
	hello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hello)

	# una pieza por semestre sobre la mesa
	for i in range(GastroGame.LEVELS.size()):
		var info: Dictionary = GastroGame.LEVELS[i]
		var x: float = 70.0 + 125.0 * i
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = GastroAssets.tex(str(info["icon"]))
		sp.scale = Vector2(2.2, 2.2)
		sp.position = Vector2(x, 648)
		add_child(sp)
		_icons.append([sp, float(i) * 0.9])
		var lbl: Label = UiKit.outlined(UiKit.label(str(info["subject"]).split(" ")[0].to_upper(), 12, Color(1, 1, 1)), 6)
		lbl.position = Vector2(x - 62, 688)
		lbl.size = Vector2(124, 18)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lbl)

	# tarjeta de registro (pizarrón de menú)
	var board: Panel = UiKit.panel(Vector2(700, 26), Vector2(540, 668), Color(0.13, 0.17, 0.14, 0.97), Color(0.55, 0.34, 0.16))
	var sb: StyleBoxFlat = UiKit.box(Color(0.13, 0.17, 0.14, 1.0), Color(0.55, 0.34, 0.16), 14, 10)
	board.add_theme_stylebox_override("panel", sb)
	add_child(board)
	var logo: TextureRect = TextureRect.new()
	logo.texture = GastroAssets.tex("logo")
	logo.position = Vector2(20, 12)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(logo)
	var tag: Label = UiKit.label("Inocuidad  ·  Técnicas  ·  Cocina mexicana  ·  Pan  ·  Bebidas", 14, Color(0.85, 0.95, 0.85))
	tag.position = Vector2(0, 146)
	tag.size = Vector2(540, 20)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(tag)
	board.add_child(UiKit.rect(Vector2(60, 172), Vector2(420, 2), Color(0.85, 0.95, 0.85, 0.4)))

	var reg: Label = UiKit.label("REGISTRO DEL CHEF", 20, UiKit.C_ACCENT)
	reg.position = Vector2(0, 184)
	reg.size = Vector2(540, 26)
	reg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(reg)
	var hint: Label = UiKit.label("Nombre del chef:", 15, Color(0.85, 0.95, 0.85))
	hint.position = Vector2(80, 218)
	board.add_child(hint)
	_name_edit = LineEdit.new()
	_name_edit.position = Vector2(80, 242)
	_name_edit.size = Vector2(380, 50)
	_name_edit.max_length = 18
	_name_edit.placeholder_text = "Escribe tu nombre..."
	_name_edit.text = GastroGame.chef_name
	_name_edit.add_theme_font_size_override("font_size", 22)
	_name_edit.add_theme_color_override("font_color", Color(0.25, 0.12, 0.05))
	_name_edit.add_theme_color_override("font_placeholder_color", Color(0.55, 0.45, 0.38))
	_name_edit.add_theme_color_override("caret_color", Color(0.62, 0.17, 0.14))
	_name_edit.add_theme_stylebox_override("normal", UiKit.box(Color(0.99, 0.96, 0.88), Color(0.86, 0.52, 0.26), 10, 3))
	_name_edit.add_theme_stylebox_override("focus", UiKit.box(Color(1, 0.98, 0.92), Color(1.0, 0.82, 0.3), 10, 4))
	_name_edit.text_submitted.connect(func(_submitted_text): _on_enter())
	_name_edit.text_changed.connect(func(_changed_text): _refresh_badge())
	board.add_child(_name_edit)
	_badge = UiKit.label("", 15, Color(1, 0.9, 0.7))
	_badge.position = Vector2(0, 298)
	_badge.size = Vector2(540, 22)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(_badge)

	_enter_btn = UiKit.green_button("Entrar a la cocina", Vector2(380, 56), 24)
	_enter_btn.position = Vector2(80, 330)
	_enter_btn.pressed.connect(_on_enter)
	board.add_child(_enter_btn)
	_msg = UiKit.label("", 15, UiKit.C_BAD)
	_msg.position = Vector2(0, 390)
	_msg.size = Vector2(540, 20)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(_msg)

	var row_y: float = 418.0
	var b_help: Button = UiKit.button("Cómo jugar", Vector2(185, 48), 19)
	b_help.position = Vector2(80, row_y)
	b_help.pressed.connect(_on_help)
	board.add_child(b_help)
	if not OS.has_feature("web"):
		var b_quit: Button = UiKit.button("Salir", Vector2(185, 48), 19)
		b_quit.position = Vector2(275, row_y)
		b_quit.pressed.connect(func(): get_tree().quit())
		board.add_child(b_quit)
	var stats: Label = UiKit.label("Estrellas: %d / 15      Puntos: %d" % [GastroGame.total_stars(), GastroGame.total_score()], 17, UiKit.C_INFO)
	stats.position = Vector2(0, 490)
	stats.size = Vector2(540, 26)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(stats)
	# semestres desbloqueados como "platos" del menú
	for i in range(GastroGame.LEVELS.size()):
		var ok: bool = i + 1 <= GastroGame.unlocked
		var star_icon: TextureRect = TextureRect.new()
		star_icon.texture = GastroAssets.tex("star_on" if int(GastroGame.stars.get(i + 1, 0)) > 0 else ("gorro" if ok else "candado"))
		star_icon.position = Vector2(150 + i * 50, 526)
		star_icon.modulate = Color(1, 1, 1) if ok else Color(0.6, 0.6, 0.6)
		board.add_child(star_icon)
	var reset: Button = UiKit.danger_button("Borrar progreso", Vector2(220, 42), 16)
	reset.position = Vector2(160, 590)
	reset.disabled = not GastroGame.has_progress()
	reset.pressed.connect(_on_reset)
	board.add_child(reset)
	_build_help()
	_build_confirm()
	_refresh_badge()
	if GastroGame.chef_name == "":
		_name_edit.grab_focus()
	else:
		_enter_btn.grab_focus()


func _refresh_badge() -> void:
	var n: String = _name_edit.text.strip_edges()
	_badge.text = ("Gafete: Chef %s" % n) if n != "" else "Tu nombre aparecerá en tu gafete y en los diálogos."


func _process(delta: float) -> void:
	_t += delta
	_hero.position.y = 470.0 + sin(_t * 2.2) * 3.0
	_hat.position = _hero.position + Vector2(2, -118)
	for pair in _icons:
		var sp: Sprite2D = pair[0]
		sp.position.y = 646.0 + sin(_t * 2.0 + float(pair[1])) * 4.0
	_fx.queue_redraw()


func _draw_fx() -> void:
	# vapor de la cazuela del fondo
	for k in range(4):
		var a: float = _t * 1.4 + float(k) * 1.6
		var p: Vector2 = Vector2(518 + sin(a) * 12.0, 540 - fmod(_t * 40.0 + k * 30.0, 120.0))
		_fx.draw_circle(p, 14.0 + float(k) * 2.0, Color(1, 1, 1, 0.22))


func _build_help() -> void:
	_help = Control.new()
	_help.size = Vector2(1280, 720)
	_help.visible = false
	_help.add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.08, 0.04, 0.02, 0.78)))
	_help.add_child(UiKit.panel(Vector2(180, 70), Vector2(920, 580), UiKit.C_PANEL, UiKit.C_BORDER))
	var t: Label = UiKit.label("CÓMO JUGAR", 32, UiKit.C_ACCENT)
	t.position = Vector2(210, 86)
	_help.add_child(t)
	var txt: String = "CONTROLES\n"
	txt += "WASD o flechas: moverte por la cocina      E o Espacio: interactuar / confirmar\n"
	txt += "Q: soltar lo que cargas      Esc o P: pausa\n"
	txt += "En los minijuegos puedes usar el ratón (clic, arrastrar, girar) o el teclado.\n\n"
	txt += "OBJETIVO\n"
	txt += "Cada semestre es una misión de cocina. Sigue los objetivos del panel derecho y la pista \"AHORA\". En el mapa de la cocina-escuela eliges a qué estación ir.\n\n"
	txt += "MINIJUEGOS\n"
	txt += "Inspecciona con lupa, clasifica en la banda, lava, corta al ritmo del cuchillo, controla el fuego, tuesta en el comal, muele en molcajete, amasa, mide con báscula y jigger, hornea, agita el shaker y emplata.\n\n"
	txt += "PELIGROS\n"
	txt += "Cucarachas, ratones, meseros con prisa, llamas, vapor, charcos y vidrios te quitan vidas (3 por nivel). Los errores restan puntos y estrellas: gana hasta 3 por nivel."
	var body: Label = UiKit.wrap(UiKit.label(txt, 17), 860)
	body.position = Vector2(210, 136)
	_help.add_child(body)
	var close: Button = UiKit.button("Cerrar", Vector2(200, 50), 22)
	close.position = Vector2(540, 584)
	close.pressed.connect(_on_help)
	_help.add_child(close)
	add_child(_help)


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.size = Vector2(1280, 720)
	_confirm.visible = false
	_confirm.add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.08, 0.04, 0.02, 0.8)))
	_confirm.add_child(UiKit.panel(Vector2(340, 220), Vector2(600, 280), UiKit.C_PANEL, UiKit.C_BAD))
	var t: Label = UiKit.label("¿Borrar todo el progreso?", 30, UiKit.C_BAD)
	t.position = Vector2(340, 244)
	t.size = Vector2(600, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(t)
	var m: Label = UiKit.wrap(UiKit.label("Se perderán las estrellas, los puntos y los semestres desbloqueados. Empezarás otra vez desde Microbiología de alimentos.", 18), 520)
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


func _on_enter() -> void:
	var n: String = _name_edit.text.strip_edges()
	if n == "":
		GastroSfx.play("wrong")
		_msg.text = "Escribe tu nombre de chef para registrarte."
		_name_edit.grab_focus()
		return
	var response: Dictionary = await SupabaseManager.update_display_name(n)
	if not bool(response.get("ok", false)):
		_msg.text = "No se pudo guardar el nombre en Supabase."
		SupabaseManager.report_progress_error("No se pudo guardar el nombre del chef: " + str(response.get("error", "Error desconocido.")))
		return
	GastroGame.chef_name = n
	GastroSfx.play("ok")
	GastroGame.go_select()


func _on_reset() -> void:
	GastroSfx.play("click")
	_confirm.visible = true


func _cancel_reset() -> void:
	GastroSfx.play("click")
	_confirm.visible = false
	_enter_btn.grab_focus()


func _do_reset() -> void:
	var reiniciado: bool = await GastroGame.reset_progress()
	if not reiniciado:
		return
	GastroSfx.play("click")
	get_tree().reload_current_scene()


func _on_help() -> void:
	GastroSfx.play("click")
	_help.visible = not _help.visible
