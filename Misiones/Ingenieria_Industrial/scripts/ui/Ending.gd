extends Control


const UiKit = preload("res://Misiones/Ingenieria_Industrial/scripts/core/UiKit.gd")
const DESIGN_SIZE := Vector2(1280.0, 720.0)


func _ready() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var scale_factor: float = minf(
		viewport_size.x / DESIGN_SIZE.x,
		viewport_size.y / DESIGN_SIZE.y
	)
	size = DESIGN_SIZE
	scale = Vector2.ONE * scale_factor
	position = (viewport_size - DESIGN_SIZE * scale_factor) / 2.0
	var bg: TextureRect = TextureRect.new()
	bg.texture = Assets.tex("bg_menu")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(UiKit.rect(Vector2.ZERO, Vector2(1280, 720), Color(0.04, 0.06, 0.12, 0.84)))
	var title: Label = UiKit.outlined(UiKit.label("¡FELICIDADES, INGENIERO!", 56, UiKit.C_ACCENT), 10)
	title.position = Vector2(0, 50)
	title.size = Vector2(1280, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub: Label = UiKit.wrap(UiKit.label("Completaste tres misiones de Ingeniería Industrial: dibujo de piezas, construcción de circuitos y medición para control de calidad. ¡Diseña, mejora y verifica procesos con precisión!", 22), 900)
	sub.position = Vector2(190, 140)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	for i in range(Game.LEVELS.size()):
		var info: Dictionary = Game.LEVELS[i]
		var y: float = 270.0 + i * 52.0
		var a: Label = UiKit.outlined(UiKit.label("%s  -  %s" % [str(info["semester"]), str(info["subject"])], 22), 4)
		a.position = Vector2(300, y)
		add_child(a)
		var st: int = int(Game.stars.get(i + 1, 0))
		for k in range(3):
			var s: TextureRect = TextureRect.new()
			s.texture = Assets.tex("star_on" if k < st else "star_off")
			s.position = Vector2(850 + k * 38, y - 4)
			add_child(s)
	var tot: Label = UiKit.outlined(UiKit.label("Estrellas: %d / 9      Puntos totales: %d" % [Game.total_stars(), Game.total_score()], 28, UiKit.C_GOOD), 6)
	tot.position = Vector2(0, 545)
	tot.size = Vector2(1280, 40)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tot)
	var b1: Button = UiKit.button("Menú principal", Vector2(260, 54), 22)
	b1.position = Vector2(380, 620)
	b1.pressed.connect(func(): Game.go_menu())
	add_child(b1)
	var b2: Button = UiKit.button("Elegir misión", Vector2(260, 54), 22)
	b2.position = Vector2(660, 620)
	b2.pressed.connect(func(): Game.go_select())
	add_child(b2)
	b1.grab_focus()
	Sfx.play("win")
