
extends Control

const UiKit = preload("res://Misiones/Ingenieria_Civil/scripts/core/UiKit.gd")

const SCREEN_W := 960
const SCREEN_H := 540


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(SCREEN_W, SCREEN_H)

	# FONDO
	var bg := TextureRect.new()
	bg.texture = CivilAssets.tex("bg_menu")
	bg.position = Vector2.ZERO
	bg.size = Vector2(SCREEN_W, SCREEN_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# OSCURECER FONDO
	add_child(
		UiKit.rect(
			Vector2.ZERO,
			Vector2(SCREEN_W, SCREEN_H),
			Color(0.04, 0.06, 0.12, 0.84)
		)
	)

	# TÍTULO
	var title: Label = UiKit.outlined(
		UiKit.label(
			"ELIGE TU MISIÓN DE INGENIERÍA CIVIL",
			27,
			UiKit.C_ACCENT
		),
		6
	)

	title.position = Vector2(0, 28)
	title.size = Vector2(SCREEN_W, 45)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var focus_btn: Button = null

	# TARJETAS DE MISIONES
	for i in range(CivilGame.LEVELS.size()):
		var info: Dictionary = CivilGame.LEVELS[i]
		var idx: int = i + 1

		# Comprobar si la misión está bloqueada.
		# En modo prueba se habilitan todas.
		var locked: bool = (
			idx > CivilGame.unlocked
			and not CivilGame.test_mode_active
		)

		var card := UiKit.button(
			"",
			Vector2(270, 330),
			16
		)

		card.position = Vector2(40 + i * 295, 105)
		card.disabled = locked
		card.pressed.connect(_start.bind(idx))
		add_child(card)

		if not locked and (
			focus_btn == null
			or idx == CivilGame.unlocked
		):
			focus_btn = card

		# SEMESTRE
		var sem: Label = UiKit.label(
			str(info["semester"]).to_upper(),
			14,
			UiKit.C_INFO
		)

		sem.position = Vector2(5, 12)
		sem.size = Vector2(260, 22)
		sem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(sem)

		# ICONO
		var icon := Sprite2D.new()
		icon.texture = CivilAssets.tex(str(info["icon"]))
		icon.position = Vector2(135, 82)

		var sc: float = float(info["icon_scale"])
		icon.scale = Vector2(sc, sc)

		icon.modulate = (
			Color(0.35, 0.35, 0.4)
			if locked
			else Color.WHITE
		)

		card.add_child(icon)

		# MATERIA
		var subj: Label = UiKit.wrap(
			UiKit.label(
				str(info["subject"]),
				18,
				UiKit.C_ACCENT if not locked else Color(0.5, 0.55, 0.65)
			),
			240
		)

		subj.position = Vector2(15, 140)
		subj.size = Vector2(240, 50)
		subj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subj.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		subj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		subj.clip_text = false
		card.add_child(subj)

		# CÓDIGO
		var code: Label = UiKit.label(
			str(info["code"]),
			13,
			Color(0.6, 0.7, 0.85)
		)

		code.position = Vector2(5, 200)
		code.size = Vector2(260, 20)
		code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(code)

		# DESCRIPCIÓN
		var desc: Label = UiKit.wrap(
			UiKit.label(
				str(info["place"]) + "\n" + str(info["goal"]),
				13
			),
			230
		)

		desc.position = Vector2(20, 230)
		desc.size = Vector2(230, 65)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.clip_text = false
		card.add_child(desc)

		# ESTADO DE MISIÓN
		if locked:
			var lk: Label = UiKit.label(
				"BLOQUEADO",
				15,
				UiKit.C_BAD
			)

			lk.position = Vector2(5, 295)
			lk.size = Vector2(260, 22)
			lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(lk)

		else:
			var st: int = int(CivilGame.stars.get(idx, 0))

			for k in range(3):
				var s := TextureRect.new()
				s.texture = CivilAssets.tex(
					"star_on" if k < st else "star_off"
				)
				s.position = Vector2(94 + k * 30, 298)
				s.custom_minimum_size = Vector2(24, 24)
				s.size = Vector2(24, 24)
				s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				card.add_child(s)

	# BOTÓN VOLVER
	var back: Button = UiKit.button(
		"Volver",
		Vector2(180, 42),
		18
	)

	back.position = Vector2(40, 475)
	back.pressed.connect(_back_to_menu)
	add_child(back)

	# BOTÓN MODO PRUEBA
	var unlock_text: String = "Modo prueba: desbloquear todos"

	if CivilGame.test_mode_active:
		unlock_text = "Modo prueba: ACTIVADO"

	var unlock: Button = UiKit.button(
		unlock_text,
		Vector2(300, 42),
		15
	)

	unlock.position = Vector2(620, 475)

	# Evitar activar dos veces el modo prueba.
	unlock.disabled = CivilGame.test_mode_active

	unlock.pressed.connect(_activate_test_mode)
	add_child(unlock)

	# FOCO INICIAL
	if focus_btn != null:
		focus_btn.grab_focus()
	else:
		back.grab_focus()


# ------------------------------------------------------------------
# ACTIVAR MODO PRUEBA
# ------------------------------------------------------------------

func _activate_test_mode() -> void:
	if CivilGame.test_mode_active:
		return

	CivilSfx.play("click")

	CivilGame.unlock_all()

	# Recargar la selección para mostrar las tres misiones.
	CivilGame.go_select()


# ------------------------------------------------------------------
# REGRESAR AL MENÚ
# ------------------------------------------------------------------

func _back_to_menu() -> void:
	CivilSfx.play("click")

	CivilGame.disable_test_mode()
	CivilGame.go_menu()


# ------------------------------------------------------------------
# INICIAR MISIÓN
# ------------------------------------------------------------------

func _start(idx: int) -> void:
	CivilSfx.play("click")

	# CivilGame desactiva el modo prueba al iniciar.
	CivilGame.start_level(idx)
