extends Control
## Mapa de la cocina-escuela: cada semestre es una estación de la cocina. La mascota camina
## entre las estaciones desbloqueadas; elige una y entra a cocinar.

const UiKit = preload("res://Mision_Gastronomia/gastronomia/scripts/core/UiKit.gd")
# deben coincidir con MAP_NODES de tools/generate_assets.py
const NODES: Array = [Vector2(210, 470), Vector2(450, 250), Vector2(650, 500), Vector2(900, 240), Vector2(1090, 470)]

var _sel: int = 0
var _fx: Control = null
var _walker: Sprite2D = null
var _walk_tween: Tween = null
var _t: float = 0.0
var _info_sem: Label = null
var _info_sub: Label = null
var _info_desc: Label = null
var _info_stars: Array = []
var _go_btn: Button = null
var _font: Font = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	_font = ThemeDB.fallback_font
	var bg: TextureRect = TextureRect.new()
	bg.texture = GastroAssets.tex("bg_map")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_fx = Control.new()
	_fx.size = Vector2(1280, 720)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_map)
	add_child(_fx)
	# encabezado tipo letrero
	add_child(UiKit.panel(Vector2(290, 8), Vector2(700, 70), Color(0.62, 0.17, 0.14, 0.97), Color(0.95, 0.68, 0.3)))
	var title: Label = UiKit.outlined(UiKit.label("MAPA DE LA COCINA-ESCUELA", 32, UiKit.C_ACCENT), 6)
	title.position = Vector2(290, 12)
	title.size = Vector2(700, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var who: Label = UiKit.label("Chef %s   ·   Estrellas %d / 15   ·   Puntos %d" % [GastroGame.display_name(), GastroGame.total_stars(), GastroGame.total_score()], 16, Color(1, 0.93, 0.8))
	who.position = Vector2(290, 50)
	who.size = Vector2(700, 22)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(who)
	# botones invisibles sobre cada estación (clic)
	for i in range(NODES.size()):
		var b: Button = Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = NODES[i] - Vector2(110, 90)
		b.size = Vector2(220, 170)
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_on_node_click.bind(i))
		add_child(b)
	# la mascota que recorre el mapa
	_walker = Sprite2D.new()
	_walker.texture = GastroAssets.tex("player_down_0")
	_walker.scale = Vector2(1.6, 1.6)
	add_child(_walker)
	# panel de información
	var info: Panel = UiKit.panel(Vector2(150, 596), Vector2(980, 116), Color(0.17, 0.1, 0.07, 1.0), UiKit.C_BORDER)
	add_child(info)
	_info_sem = UiKit.label("", 15, UiKit.C_INFO)
	_info_sem.position = Vector2(22, 10)
	info.add_child(_info_sem)
	_info_sub = UiKit.label("", 26, UiKit.C_ACCENT)
	_info_sub.position = Vector2(22, 30)
	info.add_child(_info_sub)
	_info_desc = UiKit.wrap(UiKit.label("", 15), 560)
	_info_desc.position = Vector2(22, 66)
	info.add_child(_info_desc)
	for k in range(3):
		var s: TextureRect = TextureRect.new()
		s.texture = GastroAssets.tex("star_off")
		s.position = Vector2(600 + k * 36, 14)
		info.add_child(s)
		_info_stars.append(s)
	_go_btn = UiKit.green_button("¡A cocinar!", Vector2(220, 54), 22)
	_go_btn.position = Vector2(740, 10)
	_go_btn.pressed.connect(_start)
	info.add_child(_go_btn)
	var back: Button = UiKit.button("Registro", Vector2(140, 40), 17)
	back.position = Vector2(600, 66)
	back.pressed.connect(func(): GastroGame.go_menu())
	info.add_child(back)
	var unlock: Button = UiKit.button("Modo prueba", Vector2(170, 40), 15)
	unlock.position = Vector2(790, 66)
	unlock.tooltip_text = "Desbloquea todos los semestres"
	unlock.pressed.connect(func():
		GastroGame.unlock_all()
		GastroGame.go_select())
	info.add_child(unlock)
	_sel = clampi(GastroGame.current_level - 1, 0, GastroGame.unlocked - 1)
	if GastroGame.has_progress() and GastroGame.unlocked > GastroGame.current_level:
		_sel = GastroGame.unlocked - 1
	_walker.position = NODES[_sel] + Vector2(62, -14)
	_refresh()
	_go_btn.grab_focus()


func _locked(i: int) -> bool:
	return i + 1 > GastroGame.unlocked


func _on_node_click(i: int) -> void:
	if _locked(i):
		GastroSfx.play("wrong")
		_select(i)
		return
	if i == _sel:
		_start()
	else:
		_select(i)


func _select(i: int) -> void:
	if i == _sel:
		return
	_sel = i
	GastroSfx.play("click")
	_refresh()
	if _locked(i):
		return
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	_walk_tween = create_tween()
	_walk_tween.tween_property(_walker, "position", NODES[i] + Vector2(62, -14), 0.45).set_trans(Tween.TRANS_SINE)


func _refresh() -> void:
	var info: Dictionary = GastroGame.LEVELS[_sel]
	var locked: bool = _locked(_sel)
	_info_sem.text = "%s  ·  %s" % [str(info["semester"]).to_upper(), str(info["code"])]
	_info_sub.text = str(info["subject"])
	if locked:
		_info_desc.text = "Bloqueado: completa el semestre anterior para abrir esta estación."
	else:
		_info_desc.text = "%s. Misión: %s." % [str(info["place"]), str(info["goal"])]
	var st: int = int(GastroGame.stars.get(_sel + 1, 0))
	for k in range(3):
		_info_stars[k].texture = GastroAssets.tex("star_on" if k < st else "star_off")
	_go_btn.disabled = locked
	_go_btn.text = "Bloqueado" if locked else "¡A cocinar!"


func _start() -> void:
	if _locked(_sel):
		return
	GastroSfx.play("ok")
	GastroGame.start_level(_sel + 1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_right") or event.is_action_pressed("move_down"):
		_select(mini(_sel + 1, NODES.size() - 1))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_up"):
		_select(maxi(_sel - 1, 0))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		GastroGame.go_menu()


func _process(delta: float) -> void:
	_t += delta
	var moving: bool = _walk_tween != null and _walk_tween.is_valid() and _walk_tween.is_running()
	var frame: int = int(_t * 9.0) % 5 if moving else 0
	_walker.texture = GastroAssets.tex("player_down_%d" % frame)
	_walker.offset.y = sin(_t * 3.0) * 1.5
	_fx.queue_redraw()


func _draw_map() -> void:
	# camino punteado entre estaciones
	for i in range(NODES.size() - 1):
		var a: Vector2 = NODES[i]
		var b: Vector2 = NODES[i + 1]
		var open: bool = i + 2 <= GastroGame.unlocked
		var col: Color = Color(0.95, 0.68, 0.25) if open else Color(0.5, 0.42, 0.36, 0.8)
		var n: int = int(a.distance_to(b) / 18.0)
		for k in range(n):
			var t: float = fmod(float(k) / float(n) + (_t * 0.08 if open else 0.0), 1.0)
			var p: Vector2 = a.lerp(b, t)
			_fx.draw_circle(p, 5.0, Color(0.3, 0.15, 0.05, 0.5))
			_fx.draw_circle(p, 3.5, col)
	for i in range(NODES.size()):
		var p: Vector2 = NODES[i]
		var info: Dictionary = GastroGame.LEVELS[i]
		var locked: bool = _locked(i)
		if i == _sel:
			var r: float = 46.0 + sin(_t * 4.0) * 4.0
			_fx.draw_arc(p, r, 0, TAU, 40, Color(1.0, 0.85, 0.3), 5.0)
		_fx.draw_circle(p + Vector2(3, 4), 36.0, Color(0, 0, 0, 0.3))
		_fx.draw_circle(p, 36.0, Color(0.62, 0.17, 0.14) if not locked else Color(0.35, 0.3, 0.28))
		_fx.draw_arc(p, 36.0, 0, TAU, 40, Color(0.95, 0.68, 0.3) if not locked else Color(0.55, 0.5, 0.45), 4.0)
		var icon: Texture2D = GastroAssets.tex(str(info["icon"]) if not locked else "candado")
		var sz: Vector2 = icon.get_size() * 1.7
		_fx.draw_texture_rect(icon, Rect2(p - sz / 2.0, sz), false, Color(1, 1, 1) if not locked else Color(0.9, 0.9, 0.9))
		# placa con nombre
		var plate: Rect2 = Rect2(p + Vector2(-105, 44), Vector2(210, 44))
		_fx.draw_rect(plate, Color(0.99, 0.96, 0.88, 0.95))
		_fx.draw_rect(plate, Color(0.45, 0.27, 0.12), false, 2.0)
		_fx.draw_string(_font, plate.position + Vector2(0, 17), str(info["semester"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 13, Color(0.62, 0.17, 0.14))
		_fx.draw_string(_font, plate.position + Vector2(0, 36), str(info["subject"]), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 15, Color(0.25, 0.12, 0.05))
		var st: int = int(GastroGame.stars.get(i + 1, 0))
		if not locked:
			for k in range(3):
				var s: Texture2D = GastroAssets.tex("star_on" if k < st else "star_off")
				_fx.draw_texture_rect(s, Rect2(p + Vector2(-42 + k * 28, -70), Vector2(26, 26)), false)
