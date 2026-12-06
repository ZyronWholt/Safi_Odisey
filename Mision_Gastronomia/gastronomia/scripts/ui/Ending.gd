extends Control


const UiKit = preload("res://Mision_Gastronomia/gastronomia/scripts/core/UiKit.gd")


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	var bg: TextureRect = TextureRect.new()
	bg.texture = GastroAssets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.12, 0.06, 0.03, 0.82)))
	var hat: TextureRect = TextureRect.new()
	hat.texture = GastroAssets.tex("gorro")
	hat.scale = Vector2(3, 3)
	hat.position = Vector2(592, 18)
	add_child(hat)
	var title: Label = UiKit.outlined(UiKit.label("¡FELICIDADES, CHEF %s!" % GastroGame.display_name().to_upper(), 50, UiKit.C_ACCENT), 10)
	title.position = Vector2(0, 112)
	title.size = Vector2(1280, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub: Label = UiKit.wrap(UiKit.label("Superaste los primeros cinco semestres de Gastronomía: de la inocuidad de los alimentos a la barra de coctelería. Lo que sigue: cocina internacional, repostería, costos, servicio... ¡y tu propia cocina!", 21), 900)
	sub.position = Vector2(190, 186)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	for i in range(GastroGame.LEVELS.size()):
		var info: Dictionary = GastroGame.LEVELS[i]
		var y: float = 300.0 + i * 50.0
		var ic: TextureRect = TextureRect.new()
		ic.texture = GastroAssets.tex(str(info["icon"]))
		ic.position = Vector2(300, y - 6)
		add_child(ic)
		var a: Label = UiKit.outlined(UiKit.label("%s  -  %s" % [str(info["semester"]), str(info["subject"])], 22), 4)
		a.position = Vector2(345, y)
		add_child(a)
		var st: int = int(GastroGame.stars.get(i + 1, 0))
		for k in range(3):
			var s: TextureRect = TextureRect.new()
			s.texture = GastroAssets.tex("star_on" if k < st else "star_off")
			s.position = Vector2(860 + k * 38, y - 4)
			add_child(s)
	var tot: Label = UiKit.outlined(UiKit.label("Estrellas: %d / 15      Puntos totales: %d" % [GastroGame.total_stars(), GastroGame.total_score()], 28, UiKit.C_GOOD), 6)
	tot.position = Vector2(0, 560)
	tot.size = Vector2(1280, 40)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tot)
	var b1: Button = UiKit.button("Registro", Vector2(260, 54), 22)
	b1.position = Vector2(380, 626)
	b1.pressed.connect(func(): GastroGame.go_menu())
	add_child(b1)
	var b2: Button = UiKit.button("Mapa de la cocina", Vector2(260, 54), 22)
	b2.position = Vector2(660, 626)
	b2.pressed.connect(func(): GastroGame.go_select())
	add_child(b2)
	b2.grab_focus()
	GastroSfx.play("win")
