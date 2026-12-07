
extends Control
## Selección de nivel: una tarjeta por semestre.

const UiKit = preload("res://Misiones/Ingenieria_Mecatronica/scripts/core/UiKit.gd")

const SCREEN_SIZE := Vector2(960, 540)


func _ready() -> void:
	position = Vector2.ZERO
	size = SCREEN_SIZE
	custom_minimum_size = SCREEN_SIZE

	# FONDO
	var bg: TextureRect = TextureRect.new()
	bg.texture = MecatronicaAssets.tex("bg_menu")
	bg.position = Vector2.ZERO
	bg.size = SCREEN_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# OSCURECER FONDO
	var overlay = UiKit.rect(
		Vector2.ZERO,
		SCREEN_SIZE,
		Color(0.04, 0.06, 0.12, 0.84)
	)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# TÍTULO
	var title: Label = UiKit.outlined(
		UiKit.label(
			"SELECCIONA UN SEMESTRE",
			36,
			UiKit.C_ACCENT
		),
		7
	)
	title.position = Vector2(10, 20)
	title.size = Vector2(940, 55)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)

	# TARJETAS DE SEMESTRES
	var focus_btn: Button = null

	for i in range(MecatronicaGame.LEVELS.size()):
		var info: Dictionary = MecatronicaGame.LEVELS[i]
		var idx: int = i + 1
		var locked: bool = idx > MecatronicaGame.unlocked

		# TARJETA
		var card: Button = UiKit.button(
			"",
			Vector2(288, 350),
			18
		)

		card.position = Vector2(24 + i * 312, 105)
		card.disabled = locked
		card.pressed.connect(_start.bind(idx))
		add_child(card)

		if not locked and (
			focus_btn == null or idx == MecatronicaGame.unlocked
		):
			focus_btn = card

		# SEMESTRE
		var sem: Label = UiKit.label(
			str(info["semester"]).to_upper(),
			17,
			UiKit.C_INFO
		)
		sem.position = Vector2(0, 15)
		sem.size = Vector2(288, 25)
		sem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(sem)

		# IMAGEN DE LA MISIÓN
		var icon: Sprite2D = Sprite2D.new()
		icon.texture = MecatronicaAssets.tex(str(info["icon"]))
		icon.position = Vector2(144, 95)

		var sc: float = float(info["icon_scale"])
		icon.scale = Vector2(sc, sc)
		icon.modulate = (
			Color(0.35, 0.35, 0.4)
			if locked else Color.WHITE
		)
		card.add_child(icon)

		# NOMBRE DE LA MATERIA
		var subj: Label = UiKit.wrap(
			UiKit.label(
				str(info["subject"]),
				21,
				UiKit.C_ACCENT if not locked else Color(0.5, 0.55, 0.65)
			),
			260
		)
		subj.position = Vector2(14, 155)
		subj.size = Vector2(260, 55)
		subj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subj.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(subj)

		# CLAVE DE LA MATERIA
		var code: Label = UiKit.label(
			str(info["code"]),
			15,
			Color(0.6, 0.7, 0.85)
		)
		code.position = Vector2(0, 218)
		code.size = Vector2(288, 22)
		code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		code.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(code)

		# LUGAR Y OBJETIVO
		var desc: Label = UiKit.wrap(
			UiKit.label(
				str(info["place"]) + "\n" + str(info["goal"]),
				15
			),
			260
		)
		desc.position = Vector2(14, 248)
		desc.size = Vector2(260, 58)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(desc)

		# ESTADO BLOQUEADO
		if locked:
			var lk: Label = UiKit.label(
				"BLOQUEADO",
				18,
				UiKit.C_BAD
			)
			lk.position = Vector2(0, 310)
			lk.size = Vector2(288, 25)
			lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(lk)

		else:
			# ESTRELLAS CONSEGUIDAS
			var st: int = int(
				MecatronicaGame.stars.get(idx, 0)
			)

			for k in range(3):
				var s: TextureRect = TextureRect.new()
				s.texture = MecatronicaAssets.tex(
					"star_on" if k < st else "star_off"
				)
				s.position = Vector2(80 + k * 48, 310)
				s.size = Vector2(30, 30)
				s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				s.mouse_filter = Control.MOUSE_FILTER_IGNORE
				card.add_child(s)

	# BOTÓN VOLVER
	var back: Button = UiKit.button(
		"Volver",
		Vector2(200, 42),
		18
	)
	back.position = Vector2(380, 485)
	back.pressed.connect(
		func():
			MecatronicaGame.go_menu()
	)
	add_child(back)

	# ENFOQUE INICIAL
	if focus_btn != null:
		focus_btn.grab_focus()
	else:
		back.grab_focus()


func _start(idx: int) -> void:
	MecatronicaSfx.play("click")
	MecatronicaGame.start_level(idx)
