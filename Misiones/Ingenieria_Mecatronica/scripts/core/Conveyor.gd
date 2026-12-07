extends Node2D
## Banda transportadora: empuja al jugador y dibuja flechas animadas.

var size: Vector2 = Vector2(128, 64)
var dir: Vector2 = Vector2.RIGHT
var push_speed: float = 120.0
var visual_speed: float = 60.0
var running: bool = true
var _scroll: float = 0.0


func setup(top_left: Vector2, sz: Vector2, direction: Vector2, spd: float) -> void:
	position = top_left
	size = sz
	dir = direction.normalized()
	push_speed = spd


func contains(p: Vector2) -> bool:
	return Rect2(global_position, size).has_point(p)


func _process(delta: float) -> void:
	if running:
		var sp: float = push_speed if push_speed > 0.0 else visual_speed
		_scroll = fmod(_scroll + delta * sp, 24.0)
		queue_redraw()


func _map(u: float, v: float, length: float) -> Vector2:
	if absf(dir.x) > 0.5:
		return Vector2(u if dir.x > 0.0 else length - u, v)
	return Vector2(v, u if dir.y > 0.0 else length - u)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.17, 0.2))
	var horizontal: bool = absf(dir.x) > 0.5
	var length: float = size.x if horizontal else size.y
	var width: float = size.y if horizontal else size.x
	if horizontal:
		draw_rect(Rect2(0, 0, size.x, 4), Color(0.95, 0.75, 0.1))
		draw_rect(Rect2(0, size.y - 4, size.x, 4), Color(0.95, 0.75, 0.1))
	else:
		draw_rect(Rect2(0, 0, 4, size.y), Color(0.95, 0.75, 0.1))
		draw_rect(Rect2(size.x - 4, 0, 4, size.y), Color(0.95, 0.75, 0.1))
	var u: float = _scroll - 24.0
	while u < length:
		if u >= 6.0 and u <= length - 16.0:
			var pts: PackedVector2Array = PackedVector2Array([
				_map(u, 8.0, length), _map(u + 9.0, width / 2.0, length), _map(u, width - 8.0, length)])
			draw_polyline(pts, Color(0.75, 0.8, 0.9, 0.75), 3.0)
		u += 24.0
