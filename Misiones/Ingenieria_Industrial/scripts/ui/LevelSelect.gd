
extends Control

const UiKit = preload("res://Misiones/Ingenieria_Industrial/scripts/core/UiKit.gd")

var detail_overlay: ColorRect = null


func _ready() -> void:
	size = Vector2(1280, 720)
	scale = Vector2(0.75, 0.75)
	pivot_offset = Vector2.ZERO

	var viewport_size: Vector2 = get_viewport_rect().size
	position = (viewport_size - Vector2(960, 540)) / 2.0

	var bg: TextureRect = TextureRect.new()
	bg.texture = Assets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.04, 0.06, 0.12, 0.84)))

	var title: Label = UiKit.outlined(UiKit.label("SELECCIONA UNA MISIÓN", 44, UiKit.C_ACCENT), 8)
	title.position = Vector2(0, 40)
	title.size = Vector2(1280, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var focus_btn: Button = null

	for i in range(Game.LEVELS.size()):
		var info: Dictionary = Game.LEVELS[i]
		var idx: int = i + 1
		var locked: bool = idx > Game.unlocked

		var card: Button = UiKit.button("", Vector2(300, 430), 20)
		card.position = Vector2(90 + i * 370, 132)
		card.disabled = locked
		card.pressed.connect(_show_mission.bind(idx))
		add_child(card)

		if not locked and (focus_btn == null or idx == Game.unlocked):
			focus_btn = card

		var sem: Label = UiKit.label(str(info["semester"]).to_upper(), 16, UiKit.C_INFO)
		sem.position = Vector2(0, 16)
		sem.size = Vector2(300, 26)
		sem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(sem)

		var icon: Sprite2D = Sprite2D.new()
		icon.texture = Assets.tex(str(info["icon"]))
		icon.position = Vector2(150, 112)

		var sc: float = float(info["icon_scale"])
		icon.scale = Vector2(sc * 1.35, sc * 1.35)
		icon.modulate = Color(0.35, 0.35, 0.4) if locked else Color(1, 1, 1)
		card.add_child(icon)

		var subj: Label = UiKit.wrap(
			UiKit.label(str(info["subject"]), 23, UiKit.C_ACCENT if not locked else Color(0.5, 0.55, 0.65)),
			270
		)
		subj.position = Vector2(15, 188)
		subj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(subj)

		var code: Label = UiKit.label(str(info["code"]), 14, Color(0.6, 0.7, 0.85))
		code.position = Vector2(0, 260)
		code.size = Vector2(300, 22)
		code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(code)

		var desc: Label = UiKit.wrap(
			UiKit.label(str(info["place"]) + "\n" + str(info["goal"]), 17),
			270
		)
		desc.position = Vector2(15, 292)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(desc)

		if locked:
			var lk: Label = UiKit.label("BLOQUEADO", 16, UiKit.C_BAD)
			lk.position = Vector2(0, 390)
			lk.size = Vector2(300, 24)
			lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(lk)
		else:
			var st: int = int(Game.stars.get(idx, 0))

			for k in range(3):
				var s: TextureRect = TextureRect.new()
				s.texture = Assets.tex("star_on" if k < st else "star_off")
				s.position = Vector2(78 + k * 58, 386)
				s.scale = Vector2(1.25, 1.25)
				card.add_child(s)

	var back: Button = UiKit.button("Volver", Vector2(240, 56), 24)
	back.position = Vector2(60, 620)
	back.pressed.connect(_go_back)
	add_child(back)

	if focus_btn != null:
		focus_btn.grab_focus()
	else:
		back.grab_focus()


func _show_mission(idx: int) -> void:
	Sfx.play("click")

	if detail_overlay != null:
		detail_overlay.queue_free()

	var info: Dictionary = Game.LEVELS[idx - 1]

	detail_overlay = ColorRect.new()
	detail_overlay.color = Color(0.0, 0.0, 0.0, 0.82)
	detail_overlay.position = Vector2.ZERO
	detail_overlay.size = Vector2(1280, 720)
	detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(detail_overlay)

	var panel: Panel = Panel.new()
	panel.position = Vector2(340, 130)
	panel.size = Vector2(600, 460)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.21)
	style.border_color = UiKit.C_ACCENT
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", style)
	detail_overlay.add_child(panel)

	var title: Label = UiKit.label(str(info["semester"]).to_upper(), 30, UiKit.C_ACCENT)
	title.position = Vector2(30, 25)
	title.size = Vector2(540, 45)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var subject: Label = UiKit.wrap(
		UiKit.label(str(info["subject"]), 26, Color.WHITE),
		500
	)
	subject.position = Vector2(50, 95)
	subject.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subject)

	var code: Label = UiKit.label(str(info["code"]), 17, UiKit.C_INFO)
	code.position = Vector2(30, 175)
	code.size = Vector2(540, 30)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(code)

	var place: Label = UiKit.wrap(
		UiKit.label("Lugar: " + str(info["place"]), 19, Color.WHITE),
		500
	)
	place.position = Vector2(50, 220)
	panel.add_child(place)

	var goal: Label = UiKit.wrap(
		UiKit.label("Objetivo: " + str(info["goal"]), 19, Color.WHITE),
		500
	)
	goal.position = Vector2(50, 280)
	panel.add_child(goal)

	var start_button: Button = UiKit.button(
		"COMENZAR MISIÓN",
		Vector2(250, 60),
		23
	)
	start_button.position = Vector2(175, 340)
	start_button.pressed.connect(_confirm_start.bind(idx))
	panel.add_child(start_button)

	var back_button: Button = UiKit.button(
		"VOLVER",
		Vector2(150, 50),
		19
	)
	back_button.position = Vector2(225, 405)
	back_button.pressed.connect(_close_mission)
	panel.add_child(back_button)

	start_button.grab_focus()


func _confirm_start(idx: int) -> void:
	Sfx.play("click")
	Game.start_level(idx)


func _close_mission() -> void:
	if detail_overlay != null:
		detail_overlay.queue_free()
		detail_overlay = null


func _go_back() -> void:
	Sfx.play("click")
	Game.go_menu()
