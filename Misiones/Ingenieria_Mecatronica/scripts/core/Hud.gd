extends CanvasLayer
## Interfaz del nivel adaptada a 960x540.

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")
const Dialogue = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/Dialogue.gd")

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
var _ui_root: Control = null


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func build(lv) -> void:
	level = lv

	# Escala toda la interfaz original de 1280x720 a 960x540.
	_ui_root = Control.new()
	_ui_root.name = "Hud960x540"
	_ui_root.position = Vector2.ZERO
	_ui_root.size = Vector2(1280, 720)
	_ui_root.scale = Vector2(0.75, 0.75)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_ui_root)

	# ---- BARRA SUPERIOR
	_ui_root.add_child(UiKit.rect(
		Vector2(0, 0),
		Vector2(960, 80),
		Color(0.06, 0.09, 0.16)
	))

	_ui_root.add_child(UiKit.rect(
		Vector2(0, 78),
		Vector2(960, 2),
		UiKit.C_BORDER
	))

	var sem: Label = UiKit.label(
		"%s  -  %s" % [
			str(level.semester_text).to_upper(),
			str(level.code_text)
		],
		14,
		UiKit.C_INFO
	)
	sem.position = Vector2(16, 10)
	_ui_root.add_child(sem)

	var sub: Label = UiKit.label(
		str(level.subject_text),
		26,
		UiKit.C_TEXT
	)
	sub.position = Vector2(16, 32)
	_ui_root.add_child(sub)

	var lv_lbl: Label = UiKit.label(
		"VIDAS",
		13,
		UiKit.C_INFO
	)
	lv_lbl.position = Vector2(560, 10)
	_ui_root.add_child(lv_lbl)

	for i in range(int(level.max_lives)):
		var tr: TextureRect = TextureRect.new()
		tr.texture = MecatronicaAssets.tex("heart")
		tr.position = Vector2(560 + i * 28, 36)
		_ui_root.add_child(tr)
		_hearts.append(tr)

	var sc_t: Label = UiKit.label(
		"PUNTOS",
		13,
		UiKit.C_INFO
	)
	sc_t.position = Vector2(690, 10)
	_ui_root.add_child(sc_t)

	_score_lbl = UiKit.label(
		"00000",
		26,
		UiKit.C_ACCENT
	)
	_score_lbl.position = Vector2(690, 32)
	_ui_root.add_child(_score_lbl)

	var tm_t: Label = UiKit.label(
		"TIEMPO",
		13,
		UiKit.C_INFO
	)
	tm_t.position = Vector2(830, 10)
	_ui_root.add_child(tm_t)

	_time_lbl = UiKit.label(
		"00:00",
		26,
		UiKit.C_TEXT
	)
	_time_lbl.position = Vector2(830, 32)
	_ui_root.add_child(_time_lbl)

	# ---- PANEL LATERAL DE MISIÓN
	_ui_root.add_child(UiKit.rect(
		Vector2(960, 0),
		Vector2(320, 720),
		Color(0.08, 0.11, 0.2)
	))

	_ui_root.add_child(UiKit.rect(
		Vector2(960, 0),
		Vector2(2, 720),
		UiKit.C_BORDER
	))

	var m1: Label = UiKit.label(
		"MISIÓN",
		14,
		UiKit.C_INFO
	)
	m1.position = Vector2(978, 10)
	_ui_root.add_child(m1)

	var m2: Label = UiKit.wrap(
		UiKit.label(
			str(level.mission_title),
			20,
			UiKit.C_ACCENT
		),
		288
	)
	m2.position = Vector2(978, 30)
	_ui_root.add_child(m2)

	var m3: Label = UiKit.wrap(
		UiKit.label(
			str(level.mission_text),
			14
		),
		288
	)
	m3.position = Vector2(978, 94)
	_ui_root.add_child(m3)

	var m4: Label = UiKit.label(
		"OBJETIVOS",
		14,
		UiKit.C_INFO
	)
	m4.position = Vector2(978, 206)
	_ui_root.add_child(m4)

	_steps_box = VBoxContainer.new()
	_steps_box.position = Vector2(978, 230)
	_steps_box.custom_minimum_size = Vector2(290, 0)
	_steps_box.add_theme_constant_override("separation", 6)
	_ui_root.add_child(_steps_box)

	_ui_root.add_child(UiKit.panel(
		Vector2(972, 524),
		Vector2(296, 112),
		Color(0.05, 0.08, 0.15),
		UiKit.C_ACCENT
	))

	var h1: Label = UiKit.label(
		"AHORA:",
		13,
		UiKit.C_ACCENT
	)
	h1.position = Vector2(984, 530)
	_ui_root.add_child(h1)

	_hint_lbl = UiKit.wrap(
		UiKit.label("", 15),
		272
	)
	_hint_lbl.position = Vector2(984, 550)
	_ui_root.add_child(_hint_lbl)

	var ctl: Label = UiKit.wrap(
		UiKit.label(
			"WASD / flechas: mover\nE / Espacio: interactuar\nQ: soltar objeto  -  Esc: pausa",
			13,
			Color(0.6, 0.7, 0.85)
		),
		290
	)
	ctl.position = Vector2(978, 648)
	_ui_root.add_child(ctl)

	# ---- AVISOS
	_toast_panel = UiKit.panel(
		Vector2(100, 92),
		Vector2(760, 62),
		Color(0.05, 0.08, 0.15, 0.96),
		UiKit.C_BORDER
	)
	_toast_panel.modulate.a = 0.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_toast_panel)

	_toast_lbl = UiKit.wrap(
		UiKit.label("", 17),
		736
	)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.position = Vector2(12, 8)
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_lbl)

	# ---- DIÁLOGOS
	dialogue = Dialogue.new()
	_ui_root.add_child(dialogue)

	# ---- CAPA DE VENTANAS EMERGENTES
	overlay = Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(1280, 720)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(overlay)


# ---------------------------------------------------------
# ACTUALIZAR OBJETIVOS
# ---------------------------------------------------------

func set_steps(steps: Array) -> void:
	for ch in _steps_box.get_children():
		ch.queue_free()

	_step_rows.clear()

	for s in steps:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var icon: TextureRect = TextureRect.new()
		icon.texture = MecatronicaAssets.tex("check_off")
		icon.custom_minimum_size = Vector2(20, 20)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(icon)

		var lbl: Label = UiKit.label(str(s), 14)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(258, 0)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		_steps_box.add_child(row)
		_step_rows.append([icon, lbl])


func complete_step(i: int) -> void:
	if i >= 0 and i < _step_rows.size():
		var pair: Array = _step_rows[i]
		pair[0].texture = MecatronicaAssets.tex("check_on")
		pair[1].add_theme_color_override(
			"font_color",
			UiKit.C_GOOD
		)


func set_hint(text: String) -> void:
	if _hint_lbl != null:
		_hint_lbl.text = text


func set_lives(n: int) -> void:
	for i in range(_hearts.size()):
		_hearts[i].texture = MecatronicaAssets.tex(
			"heart" if i < n else "heart_empty"
		)


func set_score(n: int) -> void:
	_score_lbl.text = "%05d" % n


func set_time(t: float) -> void:
	_time_lbl.text = "%02d:%02d" % [
		floori(t / 60.0),
		int(t) % 60
	]


func toast(
	text: String,
	color: Color = Color(0.91, 0.95, 1.0)
) -> void:
	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", color)

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_panel.modulate.a = 1.0

	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.0)
	_toast_tween.tween_property(
		_toast_panel,
		"modulate:a",
		0.0,
		0.5
	)


# ---------------------------------------------------------
# PAUSA
# ---------------------------------------------------------

func show_pause() -> void:
	if _pause_menu != null:
		return

	get_tree().paused = true

	_pause_menu = Control.new()
	_pause_menu.size = Vector2(1280, 720)

	_pause_menu.add_child(UiKit.rect(
		Vector2.ZERO,
		Vector2(1280, 720),
		Color(0, 0, 0, 0.7)
	))

	_pause_menu.add_child(UiKit.panel(
		Vector2(440, 170),
		Vector2(400, 390),
		UiKit.C_PANEL,
		UiKit.C_BORDER
	))

	var t: Label = UiKit.label(
		"PAUSA",
		36,
		UiKit.C_ACCENT
	)
	t.position = Vector2(560, 186)
	_pause_menu.add_child(t)

	var b1: Button = UiKit.button(
		"Continuar",
		Vector2(300, 50),
		21
	)
	b1.position = Vector2(490, 250)
	b1.pressed.connect(hide_pause)
	_pause_menu.add_child(b1)

	var b2: Button = UiKit.button(
		"Reiniciar nivel",
		Vector2(300, 50),
		21
	)
	b2.position = Vector2(490, 312)
	b2.pressed.connect(
		func():
			MecatronicaGame.start_level(int(level.level_index))
	)
	_pause_menu.add_child(b2)

	var b3: Button = UiKit.button(
		"Sonido: " + (
			"ACTIVADO" if MecatronicaSfx.enabled else "SILENCIO"
		),
		Vector2(300, 50),
		21
	)
	b3.position = Vector2(490, 374)
	b3.pressed.connect(
		func():
			MecatronicaSfx.enabled = not MecatronicaSfx.enabled
			b3.text = "Sonido: " + (
				"ACTIVADO" if MecatronicaSfx.enabled else "SILENCIO"
			)
	)
	_pause_menu.add_child(b3)

	var b4: Button = UiKit.button(
		"Menú principal",
		Vector2(300, 50),
		21
	)
	b4.position = Vector2(490, 436)
	b4.pressed.connect(
		func():
			MecatronicaGame.go_menu()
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


# ---------------------------------------------------------
# RESULTADOS
# ---------------------------------------------------------

func show_result(win: bool, info: Dictionary) -> void:
	overlay.add_child(UiKit.rect(
		Vector2.ZERO,
		Vector2(1280, 720),
		Color(0, 0, 0, 0.74)
	))

	var border: Color = (
		UiKit.C_ACCENT if win else UiKit.C_BAD
	)

	var p: Panel = UiKit.panel(
		Vector2(300, 80),
		Vector2(680, 560),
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
	title.size = Vector2(680, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(title)

	var first: Button = null

	if win:
		var st: int = int(info["stars"])

		for i in range(3):
			var tr: TextureRect = TextureRect.new()
			tr.texture = MecatronicaAssets.tex(
				"star_on" if i < st else "star_off"
			)
			tr.position = Vector2(284 + i * 40, 80)
			p.add_child(tr)

		var rows: Array = [
			[
				"Objetivos y retos",
				"%d pts" % int(info["base"])
			],
			[
				"Bonus de tiempo (%s)" % str(info["time_str"]),
				"+%d" % int(info["time_bonus"])
			],
			[
				"Bonus de vidas (%d)" % int(info["lives"]),
				"+%d" % int(info["life_bonus"])
			],
			[
				"Errores cometidos",
				str(int(info["mistakes"]))
			],
		]

		for i in range(rows.size()):
			var a: Label = UiKit.label(
				str(rows[i][0]),
				20
			)
			a.position = Vector2(110, 136 + i * 36)
			p.add_child(a)

			var b: Label = UiKit.label(
				str(rows[i][1]),
				20,
				UiKit.C_ACCENT
			)
			b.position = Vector2(470, 136 + i * 36)
			p.add_child(b)

		var tot: Label = UiKit.label(
			"TOTAL: %d" % int(info["total"]),
			34,
			UiKit.C_GOOD
		)
		tot.position = Vector2(0, 296)
		tot.size = Vector2(680, 44)
		tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(tot)

		var is_final: bool = bool(info["final"])

		var bn: Button = UiKit.button(
			"Ver final" if is_final else "Siguiente nivel",
			Vector2(210, 54),
			20
		)
		bn.position = Vector2(20, 440)
		bn.pressed.connect(
			func():
				MecatronicaGame.next_level()
		)
		p.add_child(bn)
		first = bn

		var br: Button = UiKit.button(
			"Repetir nivel",
			Vector2(210, 54),
			20
		)
		br.position = Vector2(235, 440)
		br.pressed.connect(
			func():
				MecatronicaGame.start_level(int(level.level_index))
		)
		p.add_child(br)

		var bm: Button = UiKit.button(
			"Menú",
			Vector2(190, 54),
			20
		)
		bm.position = Vector2(470, 440)
		bm.pressed.connect(
			func():
				MecatronicaGame.go_menu()
		)
		p.add_child(bm)

	else:
		var msg: Label = UiKit.wrap(
			UiKit.label(
				"Te quedaste sin vidas. Aprende de tus errores: ¡los ingenieros iteran hasta lograrlo!",
				22
			),
			560
		)
		msg.position = Vector2(60, 150)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(msg)

		var b1: Button = UiKit.button(
			"Reintentar",
			Vector2(260, 54),
			22
		)
		b1.position = Vector2(70, 400)
		b1.pressed.connect(
			func():
				MecatronicaGame.start_level(int(level.level_index))
		)
		p.add_child(b1)
		first = b1

		var b2: Button = UiKit.button(
			"Menú",
			Vector2(260, 54),
			22
		)
		b2.position = Vector2(350, 400)
		b2.pressed.connect(
			func():
				MecatronicaGame.go_menu()
		)
		p.add_child(b2)

	if first != null:
		first.grab_focus()
