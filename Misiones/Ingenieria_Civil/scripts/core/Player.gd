
extends CharacterBody2D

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

var _sprite: Sprite2D
var _carry_sprite: Sprite2D
var _prompt: Label
var _anim_t: float = 0.0
var _walking: bool = false
var _diagnostic_shown: bool = false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1

	_sprite = Sprite2D.new()
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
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

	set_physics_process(true)


# ==============================================================
# BLOQUEO

func _is_locked() -> bool:
	if level == null or not is_instance_valid(level):
		return true

	return bool(level.ui_locked) or bool(level.finished_level)


# ==============================================================
# CONTROLES

func _get_movement() -> Vector2:
	var left: bool = (
		Input.is_physical_key_pressed(KEY_A)
		or Input.is_physical_key_pressed(KEY_LEFT)
	)

	var right: bool = (
		Input.is_physical_key_pressed(KEY_D)
		or Input.is_physical_key_pressed(KEY_RIGHT)
	)

	var up: bool = (
		Input.is_physical_key_pressed(KEY_W)
		or Input.is_physical_key_pressed(KEY_UP)
	)

	var down: bool = (
		Input.is_physical_key_pressed(KEY_S)
		or Input.is_physical_key_pressed(KEY_DOWN)
	)

	var dir := Vector2(
		float(right) - float(left),
		float(down) - float(up)
	)

	return dir.normalized()


# ==============================================================
# MOVIMIENTO PRINCIPAL

func _physics_process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)

	var locked: bool = _is_locked()
	var dir: Vector2 = _get_movement()

	# Diagnóstico: informa una sola vez al pulsar una tecla.
	if dir != Vector2.ZERO and not _diagnostic_shown:
		_diagnostic_shown = true
		print("SAFI RECIBE TECLADO")
		print("Bloqueada: ", locked)
		if level != null and is_instance_valid(level):
			print("ui_locked: ", level.ui_locked)
			print("finished_level: ", level.finished_level)

	if locked:
		dir = Vector2.ZERO

	var mult: float = 1.0

	if boost_time > 0.0:
		boost_time = maxf(0.0, boost_time - delta)
		mult = 1.5

	var extra: Vector2 = Vector2.ZERO

	if not locked:
		extra = push
	else:
		knock = Vector2.ZERO

	velocity = dir * SPEED * mult + extra + knock

	knock = knock.move_toward(
		Vector2.ZERO,
		1200.0 * delta
	)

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
		invuln = maxf(0.0, invuln - delta)
		_sprite.modulate.a = 0.35 if int(invuln * 12.0) % 2 == 0 else 1.0
	else:
		_sprite.modulate.a = 1.0

	_update_near(locked)

	if not locked and cooldown <= 0.0 and near != null:
		if Input.is_action_just_pressed("interact"):
			cooldown = 0.15
			near.interact(self)


# ==============================================================
# SPRITES

func _refresh_sprite(frame: int) -> void:
	var texture: Texture2D = CivilAssets.tex(
		"player_%s_%d" % [facing, frame]
	)

	_sprite.texture = texture

	if texture != null:
		_sprite.offset = Vector2(
			0.0,
			14.0 - float(texture.get_height()) / 2.0
		)


# ==============================================================
# INTERACCIONES

func _update_near(locked: bool) -> void:
	if not is_instance_valid(near):
		near = null

	var best = null
	var best_d: float = 1.0e9

	if not locked:
		for n in get_tree().get_nodes_in_group("interactable"):
			if not is_instance_valid(n):
				continue

			if not n.is_active():
				continue

			var d: float = global_position.distance_to(n.global_position)

			if d <= float(n.radius) and d < best_d:
				best = n
				best_d = d

	if best != near:
		if near != null and is_instance_valid(near):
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


# ==============================================================
# OBJETOS

func pickup(item_id: String, tex_name: String) -> void:
	carrying = item_id
	_carry_sprite.texture = CivilAssets.tex(tex_name)
	_carry_sprite.visible = true


func drop() -> void:
	carrying = ""
	_carry_sprite.visible = false


# ==============================================================
# DAÑO Y MEJORAS

func hurt(from_pos: Vector2) -> void:
	invuln = 1.6

	var d: Vector2 = global_position - from_pos

	if d.length() < 1.0:
		d = Vector2.DOWN

	knock = d.normalized() * 320.0


func boost(seconds: float) -> void:
	boost_time = seconds
