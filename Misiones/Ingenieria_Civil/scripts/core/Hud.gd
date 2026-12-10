extends CanvasLayer

const UiKit = preload("res://Misiones/Ingenieria_Civil/scripts/core/UiKit.gd")
const Dialogue = preload("res://Misiones/Ingenieria_Civil/scripts/core/Dialogue.gd")

const SCREEN_W := 960
const SCREEN_H := 540

var level = null
var overlay: Control = null
var dialogue: Control = null

var _hearts: Array = []
var _score_lbl: Label = null
var _time_lbl: Label = null
var _steps_box: VBoxContainer = null
var _step_rows: Array = []
var _hint_lbl: Label = null
var _toast_panel: Panel = null
var _toast_lbl: Label = null
var _toast_tween: Tween = null
var _pause_menu: Control = null


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func build(lv) -> void:
	level = lv

	# FONDO SUPERIOR
	add_child(UiKit.rect(
		Vector2(0, 0),
		Vector2(SCREEN_W, 80),
		Color(0.06, 0.09, 0.16)
	))

	add_child(UiKit.rect(
		Vector2(0, 78),
		Vector2(SCREEN_W, 2),
		UiKit.C_BORDER
	))

	# INFORMACION DE LA MISION
	var sem: Label = UiKit.label(
		"%s - %s" % [
			str(level.semester_text).to_upper(),
			str(level.code_text)
		],
		14,
		UiKit.C_INFO
	)
	sem.position = Vector2(16, 10)
	add_child(sem)

	var sub: Label = UiKit.label(
		str(level.subject_text),
		26,
		UiKit.C_TEXT
	)
	sub.position = Vector2(16, 32)
	add_child(sub)

	# VIDAS
	var lv_lbl: Label = UiKit.label("VIDAS", 13, UiKit.C_INFO)
	lv_lbl.position = Vector2(560, 10)
	add_child(lv_lbl)

	_hearts.clear()

	for i in range(int(level.max_lives)):
		var tr := TextureRect.new()
		tr.texture = CivilAssets.tex("heart")
		tr.position = Vector2(560 + i * 28, 36)
		tr.custom_minimum_size = Vector2(24, 24)
		add_child(tr)
		_hearts.append(tr)

	# PUNTOS
	var sc_t: Label = UiKit.label("PUNTOS", 13, UiKit.C_INFO)
	sc_t.position = Vector2(690, 10)
	add_child(sc_t)

	_score_lbl = UiKit.label("00000", 26, UiKit.C_ACCENT)
	_score_lbl.position = Vector2(690, 32)
	add_child(_score_lbl)

	# TIEMPO
	var tm_t: Label = UiKit.label("TIEMPO", 13, UiKit.C_INFO)
	tm_t.position = Vector2(830, 10)
	add_child(tm_t)

	_time_lbl = UiKit.label("00:00", 26, UiKit.C_TEXT)
	_time_lbl.position = Vector2(830, 32)
	add_child(_time_lbl)

	# PANEL LATERAL
	add_child(UiKit.rect(
		Vector2(670, 80),
		Vector2(290, 460),
		Color(0.08, 0.11, 0.2)
	))

	add_child(UiKit.rect(
		Vector2(668, 80),
		Vector2(2, 460),
		UiKit.C_BORDER
	))

	# TITULO DE MISION
	var m1: Label = UiKit.label("MISIÓN", 14, UiKit.C_INFO)
	m1.position = Vector2(686, 88)
	add_child(m1)

	# NOMBRE DE MISION
	var m2: Label = UiKit.wrap(
		UiKit.label(str(level.mission_title), 19, UiKit.C_ACCENT),
		258
	)
	m2.position = Vector2(686, 108)
	m2.size = Vector2(258, 50)
	m2.clip_text = false
	add_child(m2)

	# DESCRIPCION DE LA MISION
	var m3: Label = UiKit.wrap(
		UiKit.label(str(level.mission_text), 13, UiKit.C_TEXT),
		258
	)
	m3.position = Vector2(686, 164)
	m3.size = Vector2(258, 84)
	m3.clip_text = false
	m3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(m3)

	# TITULO DE OBJETIVOS
	var m4: Label = UiKit.label("OBJETIVOS", 14, UiKit.C_INFO)
	m4.position = Vector2(686, 254)
	add_child(m4)

	# CONTENEDOR CON DESPLAZAMIENTO PARA OBJETIVOS
	var steps_scroll := ScrollContainer.new()
	steps_scroll.position = Vector2(686, 278)
	steps_scroll.size = Vector2(258, 132)
	steps_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	steps_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	steps_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(steps_scroll)

	_steps_box = VBoxContainer.new()
	_steps_box.custom_minimum_size = Vector2(250, 0)
	_steps_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_steps_box.add_theme_constant_override("separation", 8)
	steps_scroll.add_child(_steps_box)

	# PANEL DE INSTRUCCIONES
	add_child(UiKit.panel(
		Vector2(680, 420),
		Vector2(270, 116),
		Color(0.05, 0.08, 0.15),
		UiKit.C_ACCENT
	))

	# TITULO DE INSTRUCCIONES
	var h1: Label = UiKit.label(
		"INSTRUCCIONES:",
		15,
		UiKit.C_ACCENT
	)
	h1.position = Vector2(692, 427)
	add_child(h1)

	# TEXTO DE INSTRUCCIONES
	_hint_lbl = UiKit.label("", 15, UiKit.C_TEXT)
	_hint_lbl.position = Vector2(692, 452)
	_hint_lbl.size = Vector2(246, 78)
	_hint_lbl.custom_minimum_size = Vector2(246, 78)
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_hint_lbl.clip_text = false
	_hint_lbl.visible = true
	add_child(_hint_lbl)

	# CONTROLES DEL JUGADOR
	var ctl: Label = UiKit.label(
		"WASD/flechas: mover  |  E/Espacio: interactuar\nQ: soltar objeto  |  Esc: pausa",
		10,
		Color(0.6, 0.7, 0.85)
	)
	ctl.position = Vector2(16, 510)
	ctl.size = Vector2(630, 28)
	ctl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctl.clip_text = false
	add_child(ctl)

	# MENSAJES EMERGENTES
	_toast_panel = UiKit.panel(
		Vector2(40, 92),
		Vector2(580, 58),
		Color(0.05, 0.08, 0.15, 0.96),
		UiKit.C_BORDER
	)
	_toast_panel.modulate.a = 0.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_panel)

	_toast_lbl = UiKit.wrap(
		UiKit.label("", 17),
		556
	)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.position = Vector2(12, 8)
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_lbl)

	# DIALOGOS
	dialogue = Dialogue.new()
	add_child(dialogue)

	# CAPA PARA MENUS Y RESULTADOS
	overlay = Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(SCREEN_W, SCREEN_H)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	print("HUD CIVIL: construido correctamente")


# ==========================================
# OBJETIVOS
# ==========================================

func set_steps(steps: Array) -> void:
	if _steps_box == null:
		push_error("HUD: No existe el contenedor de objetivos")
		return

	for ch in _steps_box.get_children():
		ch.queue_free()

	_step_rows.clear()

	print("HUD: Cantidad de objetivos recibidos: ", steps.size())

	for s in steps:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(250, 32)
		row.add_theme_constant_override("separation", 8)

		var icon := TextureRect.new()
		icon.texture = CivilAssets.tex("check_off")
		icon.custom_minimum_size = Vector2(20, 20)
		icon.size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.add_child(icon)

		var lbl := Label.new()
		lbl.text = str(s)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UiKit.C_TEXT)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.custom_minimum_size = Vector2(220, 0)
		lbl.clip_text = false
		row.add_child(lbl)

		_steps_box.add_child(row)
		_step_rows.append([icon, lbl])


func complete_step(i: int) -> void:
	if i >= 0 and i < _step_rows.size():
		var pair: Array = _step_rows[i]
		pair[0].texture = CivilAssets.tex("check_on")
		pair[1].add_theme_color_override("font_color", UiKit.C_GOOD)


# ==========================================
# INSTRUCCIONES
# ==========================================

func set_hint(text: String) -> void:
	if _hint_lbl == null:
		push_error("HUD: No existe el texto de instrucciones")
		return

	_hint_lbl.text = text
	_hint_lbl.visible = true
	_hint_lbl.modulate = Color.WHITE
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.clip_text = false

	print("HUD: Instrucciones actualizadas: ", text)


# ==========================================
# VIDAS
# ==========================================

func set_lives(n: int) -> void:
	for i in range(_hearts.size()):
		_hearts[i].texture = CivilAssets.tex(
			"heart" if i < n else "heart_empty"
		)


# ==========================================
# PUNTOS
# ==========================================

func set_score(n: int) -> void:
	if _score_lbl != null:
		_score_lbl.text = "%05d" % n


# ==========================================
# TIEMPO
# ==========================================

func set_time(t: float) -> void:
	if _time_lbl != null:
		_time_lbl.text = "%02d:%02d" % [
			floori(t / 60.0),
			int(t) % 60
		]


# ==========================================
# MENSAJES EMERGENTES
# ==========================================

func toast(text: String, color: Color = Color(0.91, 0.95, 1.0)) -> void:
	if _toast_lbl == null or _toast_panel == null:
		return

	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", color)

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_panel.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.0)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.5)


# ==========================================
# MENU DE PAUSA
# ==========================================

func show_pause() -> void:
	if _pause_menu != null:
		return

	get_tree().paused = true

	_pause_menu = Control.new()
	_pause_menu.size = Vector2(SCREEN_W, SCREEN_H)

	_pause_menu.add_child(UiKit.rect(
		Vector2.ZERO,
		Vector2(SCREEN_W, SCREEN_H),
		Color(0, 0, 0, 0.7)
	))

	_pause_menu.add_child(UiKit.panel(
		Vector2(280, 70),
		Vector2(400, 400),
		UiKit.C_PANEL,
		UiKit.C_BORDER
	))

	var t: Label = UiKit.label("PAUSA", 36, UiKit.C_ACCENT)
	t.position = Vector2(400, 88)
	_pause_menu.add_child(t)

	var b1: Button = UiKit.button("Continuar", Vector2(300, 50), 21)
	b1.position = Vector2(330, 160)
	b1.pressed.connect(hide_pause)
	_pause_menu.add_child(b1)

	var b2: Button = UiKit.button("Reiniciar nivel", Vector2(300, 50), 21)
	b2.position = Vector2(330, 222)
	b2.pressed.connect(
		func():
			CivilGame.start_level(int(level.level_index))
	)
	_pause_menu.add_child(b2)

	var b3: Button = UiKit.button(
		"Sonido: " + ("ACTIVADO" if CivilSfx.enabled else "SILENCIO"),
		Vector2(300, 50),
		21
	)
	b3.position = Vector2(330, 284)
	b3.pressed.connect(
		func():
			CivilSfx.enabled = not CivilSfx.enabled
			b3.text = "Sonido: " + ("ACTIVADO" if CivilSfx.enabled else "SILENCIO")
	)
	_pause_menu.add_child(b3)

	var b4: Button = UiKit.button("Menú principal", Vector2(300, 50), 21)
	b4.position = Vector2(330, 346)
	b4.pressed.connect(
		func():
			CivilGame.go_menu()
	)
	_pause_menu.add_child(b4)

	overlay.add_child(_pause_menu)
	b1.grab_focus()


func hide_pause() -> void:
	if _pause_menu == null:
		return

	get_tree().paused = false
	_pause_menu.queue_free()
	_pause_menu = null


func _input(event: InputEvent) -> void:
	if _pause_menu != null and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hide_pause()


# ==========================================
# RESULTADOS DE LA MISION
# ==========================================

func show_result(win: bool, info: Dictionary) -> void:
	overlay.add_child(UiKit.rect(
		Vector2.ZERO,
		Vector2(SCREEN_W, SCREEN_H),
		Color(0, 0, 0, 0.74)
	))

	var border: Color = UiKit.C_ACCENT if win else UiKit.C_BAD

	var p: Panel = UiKit.panel(
		Vector2(160, 55),
		Vector2(640, 430),
		UiKit.C_PANEL,
		border
	)
	overlay.add_child(p)

	var title: Label = UiKit.label(
		"¡MISIÓN CUMPLIDA!" if win else "MISIÓN FALLIDA",
		38,
		border
	)
	title.position = Vector2(0, 20)
	title.size = Vector2(640, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(title)

	var first: Button = null

	if win:
		var st: int = int(info["stars"])

		for i in range(3):
			var tr := TextureRect.new()
			tr.texture = CivilAssets.tex("star_on" if i < st else "star_off")
			tr.position = Vector2(264 + i * 40, 72)
			p.add_child(tr)

		var rows: Array = [
			["Objetivos y retos", "%d pts" % int(info["base"])],
			["Bonus de tiempo (%s)" % str(info["time_str"]), "+%d" % int(info["time_bonus"])],
			["Bonus de vidas (%d)" % int(info["lives"]), "+%d" % int(info["life_bonus"])],
			["PUNTUACIÓN FINAL", str(info["total"])]
		]

		var y := 140

		for r in rows:
			var l: Label = UiKit.label(str(r[0]), 17, UiKit.C_TEXT)
			l.position = Vector2(45, y)
			l.size = Vector2(350, 30)
			p.add_child(l)

			var v: Label = UiKit.label(str(r[1]), 18, UiKit.C_ACCENT)
			v.position = Vector2(430, y)
			v.size = Vector2(165, 30)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			p.add_child(v)

			y += 48
	else:
		var msg: Label = UiKit.label(
			"Puedes intentarlo nuevamente.",
			19,
			UiKit.C_TEXT
		)
		msg.position = Vector2(60, 170)
		msg.size = Vector2(520, 40)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(msg)

	var aviso_guardado: Label
	if win and not bool(info["saved"]):
		aviso_guardado = UiKit.label("Resultado sin guardar. Reintenta la sincronización.", 15, UiKit.C_BAD)
		aviso_guardado.position = Vector2(40, 320)
		aviso_guardado.size = Vector2(560, 24)
		aviso_guardado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(aviso_guardado)

	var retry: Button = UiKit.button(
		"Guardar de nuevo" if win and not bool(info["saved"]) else "Reintentar",
		Vector2(220, 48), 19
	)
	retry.position = Vector2(70, 350)
	retry.pressed.connect(
		func():
			if win and not bool(info["saved"]):
				retry.disabled = true
				var saved: bool = await CivilGame.complete_level(
					int(level.level_index), int(info["stars"]), int(info["total"]),
					int(info["mistakes"]), int(info["duration_seconds"])
				)
				if not is_instance_valid(retry):
					return
				retry.disabled = false
				if saved:
					info["saved"] = true
					aviso_guardado.text = "Resultado guardado."
					aviso_guardado.add_theme_color_override("font_color", UiKit.C_GOOD)
					retry.text = "Reintentar"
			else:
				CivilGame.start_level(int(level.level_index))
	)
	p.add_child(retry)
	first = retry

	var menu: Button = UiKit.button("Menú principal", Vector2(220, 48), 19)
	menu.position = Vector2(350, 350)
	menu.pressed.connect(
		func():
			CivilGame.go_menu()
	)
	p.add_child(menu)

	first.grab_focus()
