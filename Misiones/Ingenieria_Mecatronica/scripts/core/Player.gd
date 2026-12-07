extends CharacterBody2D
## Jugador: vista cenital, 4 direcciones, animación de caminar, carga un objeto a la vez.

const SPEED: float = 185.0

var level = null
var facing: String = "down"
var boost_time: float = 0.0
var push: Vector2 = Vector2.ZERO
var knock: Vector2 = Vector2.ZERO
var invuln: float = 0.0
var cooldown: float = 0.0
var carrying: String = ""
var near = null

var _sprite: Sprite2D = null
var _carry_sprite: Sprite2D = null
var _prompt: Label = null
var _anim_t: float = 0.0
var _walking: bool = false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	_sprite = Sprite2D.new()
	add_child(_sprite)
	var cs: CollisionShape2D = CollisionShape2D.new()
	var rs: RectangleShape2D = RectangleShape2D.new()
	rs.size = Vector2(16, 12)
	cs.shape = rs
	cs.position = Vector2(0, 10)
	add_child(cs)
	_carry_sprite = Sprite2D.new()
	_carry_sprite.position = Vector2(0, -48)
	_carry_sprite.scale = Vector2(0.75, 0.75)
	_carry_sprite.z_index = 3
	_carry_sprite.visible = false
	add_child(_carry_sprite)
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 14)
	_prompt.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_prompt.size = Vector2(380, 22)
	_prompt.position = Vector2(-190, -86)
	_prompt.z_index = 30
	_prompt.visible = false
	add_child(_prompt)
	_refresh_sprite(0)


func _is_locked() -> bool:
	if level == null:
		return false
	return bool(level.ui_locked) or bool(level.finished_level)


func _physics_process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown -= delta
	var locked: bool = _is_locked()
	var dir: Vector2 = Vector2.ZERO
	if not locked:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var mult: float = 1.0
	if boost_time > 0.0:
		boost_time -= delta
		mult = 1.5
	var extra: Vector2 = Vector2.ZERO
	if locked:
		knock = Vector2.ZERO
	else:
		extra = push
	velocity = dir * SPEED * mult + extra + knock
	knock = knock.move_toward(Vector2.ZERO, 1200.0 * delta)
	move_and_slide()

	_walking = dir.length() > 0.1
	if _walking:
		if absf(dir.x) > absf(dir.y):
			facing = "right" if dir.x > 0.0 else "left"
		else:
			facing = "down" if dir.y > 0.0 else "up"
		_anim_t += delta * 9.0
	else:
		_anim_t = 0.0
	var frame: int = 0
	if _walking:
		frame = int(_anim_t) % 5
	_refresh_sprite(frame)

	if invuln > 0.0:
		invuln -= delta
		_sprite.modulate.a = 0.35 if int(invuln * 12.0) % 2 == 0 else 1.0
	else:
		_sprite.modulate.a = 1.0

	_update_near(locked)
	if not locked and cooldown <= 0.0 and near != null and Input.is_action_just_pressed("interact"):
		cooldown = 0.15
		near.interact(self)


func _refresh_sprite(frame: int) -> void:
	var t: Texture2D = MecatronicaAssets.tex("player_%s_%d" % [facing, frame])
	_sprite.texture = t
	# los pies del personaje quedan alineados con la colisión
	_sprite.offset = Vector2(0.0, 14.0 - float(t.get_height()) / 2.0)


func _update_near(locked: bool) -> void:
	if not is_instance_valid(near):
		near = null
	var best = null
	var best_d: float = 1.0e9
	if not locked:
		for n in get_tree().get_nodes_in_group("interactable"):
			if not is_instance_valid(n) or not n.is_active():
				continue
			var d: float = global_position.distance_to(n.global_position)
			if d <= float(n.radius) and d < best_d:
				best = n
				best_d = d
	if best != near:
		if near != null:
			near.highlight(false)
		near = best
		if near != null:
			near.highlight(true)
	if near != null:
		_prompt.text = "[E] " + str(near.prompt)
		_prompt.position.y = -86.0 if position.y > 130.0 else 30.0
		_prompt.visible = true
	else:
		_prompt.visible = false


func pickup(item_id: String, tex_name: String) -> void:
	carrying = item_id
	_carry_sprite.texture = MecatronicaAssets.tex(tex_name)
	_carry_sprite.visible = true


func drop() -> void:
	carrying = ""
	_carry_sprite.visible = false


func hurt(from_pos: Vector2) -> void:
	invuln = 1.6
	var d: Vector2 = global_position - from_pos
	if d.length() < 1.0:
		d = Vector2.DOWN
	knock = d.normalized() * 320.0


func boost(seconds: float) -> void:
	boost_time = seconds
