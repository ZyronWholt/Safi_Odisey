extends Node2D

var kind: String = "patrol"
var points: Array = []
var speed: float = 80.0
var half: Vector2 = Vector2(12, 12)
var active: bool = true
var frozen: bool = false
var spin: float = 0.0
var flip_by_dir: bool = false
var pulse: bool = false
var end_vec: Vector2 = Vector2.ZERO
var zone_size: Vector2 = Vector2(64, 64)
var on_time: float = 1.2
var off_time: float = 2.4
var warn_time: float = 0.8
var phase: float = 0.0
var zone_style: String = "fire"

var _sprite: Sprite2D = null
var _idx: int = 1
var _t: float = 0.0
var _warn: bool = false


func setup_patrol(tex_name: String, pts: Array, spd: float, half_size: Vector2, flip: bool = false, spin_speed: float = 0.0, do_pulse: bool = false) -> void:
	kind = "patrol"
	points = pts
	speed = spd
	half = half_size
	flip_by_dir = flip
	spin = spin_speed
	pulse = do_pulse
	_sprite = Sprite2D.new()
	_sprite.texture = GastroAssets.tex(tex_name)
	add_child(_sprite)
	if pts.size() > 0:
		position = pts[0]
	_idx = 1 % maxi(pts.size(), 1)
	add_to_group("hazard")


func setup_arc(a: Vector2, b: Vector2, on_t: float, off_t: float, warn_t: float, ph: float) -> void:
	kind = "arc"
	position = a
	end_vec = b - a
	on_time = on_t
	off_time = off_t
	warn_time = warn_t
	phase = ph
	active = false
	add_to_group("hazard")


func setup_zone(center: Vector2, zsize: Vector2, on_t: float, off_t: float, warn_t: float, ph: float) -> void:
	kind = "zone"
	position = center
	zone_size = zsize
	half = zsize / 2.0
	on_time = on_t
	off_time = off_t
	warn_time = warn_t
	phase = ph
	active = false
	add_to_group("hazard")


func set_frozen(value: bool) -> void:
	frozen = value


func _process(delta: float) -> void:
	if frozen:
		return
	if kind == "patrol":
		_update_patrol(delta)
	else:
		_update_toggle(delta)


func _update_patrol(delta: float) -> void:
	if _sprite != null and spin != 0.0:
		_sprite.rotation += spin * delta
	if pulse and _sprite != null:
		_t += delta
		_sprite.modulate.a = 0.78 + 0.22 * sin(_t * 4.0)
	if points.size() < 2 or speed <= 0.0:
		return
	var target: Vector2 = points[_idx]
	var diff: Vector2 = target - position
	var step: float = speed * delta
	if diff.length() <= step:
		position = target
		_idx = (_idx + 1) % points.size()
	else:
		position += diff.normalized() * step
		if flip_by_dir and _sprite != null and absf(diff.x) > 0.5:
			_sprite.flip_h = diff.x < 0.0


func _update_toggle(delta: float) -> void:
	_t += delta
	var cycle: float = on_time + off_time
	var t: float = fmod(_t + phase, cycle)
	if t < off_time - warn_time:
		active = false
		_warn = false
	elif t < off_time:
		active = false
		_warn = true
	else:
		active = true
		_warn = false
	queue_redraw()


func hits(p: Vector2) -> bool:
	if not active:
		return false
	if kind == "arc":
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, global_position, global_position + end_vec)
		return c.distance_to(p) < 14.0
	var d: Vector2 = p - global_position
	return absf(d.x) < half.x + 8.0 and absf(d.y) < half.y + 8.0


func _draw() -> void:
	if kind == "arc":
		_draw_arc_hazard()
	elif kind == "zone":
		_draw_zone_hazard()


func _draw_arc_hazard() -> void:
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = end_vec
	draw_circle(a, 7.0, Color(0.22, 0.25, 0.32))
	draw_circle(b, 7.0, Color(0.22, 0.25, 0.32))
	var core: Color = Color(0.5, 0.95, 1.0) if active else Color(0.45, 0.12, 0.12)
	draw_circle(a, 3.5, core)
	draw_circle(b, 3.5, core)
	if active:
		var pts: PackedVector2Array = PackedVector2Array()
		var n: int = 10
		var perp: Vector2 = Vector2(-end_vec.y, end_vec.x).normalized()
		for i in range(n + 1):
			var p: Vector2 = a.lerp(b, float(i) / float(n))
			if i > 0 and i < n:
				p += perp * randf_range(-7.0, 7.0)
			pts.append(p)
		draw_polyline(pts, Color(0.45, 0.9, 1.0, 0.8), 5.0)
		draw_polyline(pts, Color(1, 1, 1, 0.95), 1.6)
	elif _warn:
		if int(_t * 10.0) % 2 == 0:
			draw_dashed_line(a, b, Color(1.0, 0.85, 0.2, 0.95), 2.0, 6.0)
	else:
		draw_dashed_line(a, b, Color(0.5, 0.6, 0.7, 0.3), 1.0, 8.0)


func _draw_zone_hazard() -> void:
	var r: Rect2 = Rect2(-zone_size / 2.0, zone_size)
	if zone_style == "steam":
		_draw_steam(r)
		return
	# llamas de la estufa / horno
	if active:
		draw_rect(r, Color(0.85, 0.25, 0.08, 0.55))
		var n: int = maxi(3, int(r.size.x / 14.0))
		for i in range(n):
			var x: float = r.position.x + (float(i) + 0.5) * r.size.x / float(n)
			var h: float = r.size.y * (0.55 + 0.35 * sin(_t * 9.0 + float(i) * 1.7))
			var base_y: float = r.position.y + r.size.y
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(x - 8.0, base_y), Vector2(x, base_y - h), Vector2(x + 8.0, base_y)])
			draw_colored_polygon(pts, Color(1.0, 0.45, 0.1, 0.9))
			var pts2: PackedVector2Array = PackedVector2Array([
				Vector2(x - 4.0, base_y), Vector2(x, base_y - h * 0.55), Vector2(x + 4.0, base_y)])
			draw_colored_polygon(pts2, Color(1.0, 0.88, 0.35, 0.95))
		draw_rect(r, Color(1.0, 0.8, 0.3), false, 2.0)
	elif _warn:
		if int(_t * 10.0) % 2 == 0:
			draw_rect(r, Color(1.0, 0.55, 0.15, 0.35))
			draw_rect(r, Color(1.0, 0.7, 0.2), false, 2.0)
	else:
		draw_rect(r, Color(0.3, 0.15, 0.1, 0.12))
		draw_rect(r, Color(0.6, 0.4, 0.3, 0.35), false, 1.0)


func _draw_steam(r: Rect2) -> void:
	if active:
		for i in range(7):
			var a: float = _t * 2.0 + float(i)
			var p: Vector2 = r.get_center() + Vector2(sin(a * 1.3) * r.size.x * 0.3, cos(a) * r.size.y * 0.3)
			draw_circle(p, 12.0 + 4.0 * sin(a * 2.0), Color(1, 1, 1, 0.55))
		draw_rect(r, Color(1, 1, 1, 0.25))
	elif _warn:
		if int(_t * 10.0) % 2 == 0:
			draw_rect(r, Color(1, 1, 1, 0.2))
			draw_rect(r, Color(1, 1, 1, 0.6), false, 2.0)
	else:
		draw_rect(r, Color(1, 1, 1, 0.05))
