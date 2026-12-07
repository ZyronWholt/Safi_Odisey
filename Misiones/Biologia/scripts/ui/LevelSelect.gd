extends Control
## Selección de nivel: una tarjeta por semestre.

const UiKit = preload("res://Misiones/Biologia/scripts/core/UiKit.gd")


func _ready() -> void:
	UiKit.fit_design_canvas(self)
	var bg: TextureRect = TextureRect.new()
	bg.texture = BiologiaAssets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.04, 0.06, 0.12, 0.84)))
	var title: Label = UiKit.outlined(UiKit.label("SELECCIONA UN SEMESTRE", 44, UiKit.C_ACCENT), 8)
	title.position = Vector2(0, 40)
	title.size = Vector2(1280, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var focus_btn: Button = null
	var n: int = BiologiaGame.LEVELS.size()
	var cw: float = 232.0 if n >= 5 else 340.0
	var gap: float = 14.0 if n >= 5 else 30.0
	var x0: float = (1280.0 - (n * cw + (n - 1) * gap)) / 2.0
	for i in range(BiologiaGame.LEVELS.size()):
		var info: Dictionary = BiologiaGame.LEVELS[i]
		var idx: int = i + 1
		var locked: bool = idx > BiologiaGame.unlocked
		var card: Button = UiKit.button("", Vector2(cw, 400), 18)
		card.position = Vector2(x0 + i * (cw + gap), 140)
		card.disabled = locked
		card.pressed.connect(_start.bind(idx))
		add_child(card)
		if not locked and (focus_btn == null or idx == BiologiaGame.unlocked):
			focus_btn = card
		var sem: Label = UiKit.label(str(info["semester"]).to_upper(), 16, UiKit.C_INFO)
		sem.position = Vector2(0, 16)
		sem.size = Vector2(cw, 22)
		sem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(sem)
		var icon: Sprite2D = Sprite2D.new()
		icon.texture = BiologiaAssets.tex(str(info["icon"]))
		icon.position = Vector2(cw / 2.0, 100)
		var sc: float = float(info["icon_scale"])
		icon.scale = Vector2(sc, sc)
		icon.modulate = Color(0.35, 0.35, 0.4) if locked else Color(1, 1, 1)
		card.add_child(icon)
		var subj: Label = UiKit.wrap(UiKit.label(str(info["subject"]), 20, UiKit.C_ACCENT if not locked else Color(0.5, 0.55, 0.65)), cw - 24.0)
		subj.position = Vector2(12, 166)
		subj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(subj)
		var code: Label = UiKit.label(str(info["code"]), 14, Color(0.6, 0.7, 0.85))
		code.position = Vector2(0, 232)
		code.size = Vector2(cw, 20)
		code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(code)
		var desc: Label = UiKit.wrap(UiKit.label(str(info["place"]) + "\n" + str(info["goal"]), 14), cw - 24.0)
		desc.position = Vector2(12, 262)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(desc)
		if locked:
			var lk: Label = UiKit.label("BLOQUEADO", 16, UiKit.C_BAD)
			lk.position = Vector2(0, 360)
			lk.size = Vector2(cw, 22)
			lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(lk)
		else:
			var st: int = int(BiologiaGame.stars.get(idx, 0))
			for k in range(3):
				var s: TextureRect = TextureRect.new()
				s.texture = BiologiaAssets.tex("star_on" if k < st else "star_off")
				s.position = Vector2(cw / 2.0 - 69.0 + k * 46.0, 350)
				card.add_child(s)

	var back: Button = UiKit.button("Volver", Vector2(220, 50), 22)
	back.position = Vector2(60, 610)
	back.pressed.connect(func(): BiologiaGame.go_menu())
	add_child(back)
	if focus_btn != null:
		focus_btn.grab_focus()
	else:
		back.grab_focus()


func _start(idx: int) -> void:
	BiologiaSfx.play("click")
	BiologiaGame.start_level(idx)
