extends Node2D
## Objeto con el que el jugador puede interactuar (E): estaciones, items, NPCs.

signal interacted(player)

var prompt: String = "Interactuar"
var radius: float = 44.0
var enabled: bool = true
var bob: bool = false
var sprite: Sprite2D = null
var caption: Label = null
var _phase: float = 0.0


func _ready() -> void:
	_phase = randf() * TAU


func setup(tex_name: String, prompt_text: String, r: float = 44.0) -> void:
	prompt = prompt_text
	radius = r
	sprite = Sprite2D.new()
	sprite.texture = MecatronicaAssets.tex(tex_name)
	add_child(sprite)
	add_to_group("interactable")


func set_caption(text: String, size: int = 13, color: Color = Color(1, 1, 1), offset_y: float = 12.0) -> void:
	if caption == null:
		caption = Label.new()
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.z_index = 4
		add_child(caption)
	caption.text = text
	caption.add_theme_font_size_override("font_size", size)
	caption.add_theme_color_override("font_color", color)
	caption.add_theme_constant_override("outline_size", 5)
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	caption.size = Vector2(150, 20)
	caption.position = Vector2(-75, offset_y)


func make_solid(solid_size: Vector2, offset: Vector2 = Vector2.ZERO) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs: CollisionShape2D = CollisionShape2D.new()
	var rs: RectangleShape2D = RectangleShape2D.new()
	rs.size = solid_size
	cs.shape = rs
	cs.position = offset
	body.add_child(cs)
	add_child(body)


func set_enabled(value: bool) -> void:
	enabled = value


func is_active() -> bool:
	return enabled and is_visible_in_tree()


func highlight(on: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.3, 1.3, 1.3) if on else Color(1, 1, 1)


func interact(player) -> void:
	if is_active():
		interacted.emit(player)


func _process(_delta: float) -> void:
	if bob and sprite != null:
		sprite.position.y = sin(Time.get_ticks_msec() / 260.0 + _phase) * 2.0
