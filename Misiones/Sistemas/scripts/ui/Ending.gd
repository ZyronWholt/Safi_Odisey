extends Control


const UiKit = preload("res://Misiones/Sistemas/scripts/core/UiKit.gd")


func _ready() -> void:
	UiKit.fit_design_canvas(self)
	var bg: TextureRect = TextureRect.new()
	bg.texture = SistemasAssets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = Vector2(1280, 720)
	add_child(bg)
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.04, 0.06, 0.12, 0.84)))
	var title: Label = UiKit.outlined(UiKit.label("¡FELICIDADES, INGENIERO!", 56, UiKit.C_ACCENT), 10)
	title.position = Vector2(0, 50)
	title.size = Vector2(1280, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub: Label = UiKit.wrap(UiKit.label("Completaste tus primeras misiones de Ingeniería en Sistemas Computacionales: desde tu primer programa hasta el manejo de arreglos. ¡Este es el comienzo de tu camino en el desarrollo de software y la tecnología!", 22), 900)
	sub.position = Vector2(190, 140)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	for i in range(SistemasGame.LEVELS.size()):
		var info: Dictionary = SistemasGame.LEVELS[i]
		var y: float = 270.0 + i * 52.0
		var a: Label = UiKit.outlined(UiKit.label("%s  -  %s" % [str(info["semester"]), str(info["subject"])], 22), 4)
		a.position = Vector2(300, y)
		add_child(a)
		var st: int = int(SistemasGame.stars.get(i + 1, 0))
		for k in range(3):
			var s: TextureRect = TextureRect.new()
			s.texture = SistemasAssets.tex("star_on" if k < st else "star_off")
			s.position = Vector2(850 + k * 38, y - 4)
			add_child(s)
	var tot: Label = UiKit.outlined(UiKit.label("Estrellas: %d / 9      Puntos totales: %d" % [SistemasGame.total_stars(), SistemasGame.total_score()], 28, UiKit.C_GOOD), 6)
	tot.position = Vector2(0, 545)
	tot.size = Vector2(1280, 40)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tot)
	var b1: Button = UiKit.button("Menú principal", Vector2(260, 54), 22)
	b1.position = Vector2(380, 620)
	b1.pressed.connect(func(): SistemasGame.go_menu())
	add_child(b1)
	var b2: Button = UiKit.button("Elegir nivel", Vector2(260, 54), 22)
	b2.position = Vector2(660, 620)
	b2.pressed.connect(func(): SistemasGame.go_select())
	add_child(b2)
	b1.grab_focus()
	SistemasSfx.play("win")
