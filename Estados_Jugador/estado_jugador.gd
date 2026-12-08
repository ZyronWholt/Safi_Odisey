extends Node

const MAP_CODE := "mapa_01"
const NO_PENDING_POSITION := Vector2(INF, INF)

var saved_map_position := Vector2.ZERO
var has_saved_map_position := false
var _pending_position := NO_PENDING_POSITION
var _last_persisted_position := NO_PENDING_POSITION
var _position_save_in_flight := false
var _position_error_reported := false

func load_player_state(profile: Dictionary) -> void:
	saved_map_position = Vector2.ZERO
	has_saved_map_position = false
	_pending_position = NO_PENDING_POSITION
	_last_persisted_position = NO_PENDING_POSITION
	var current_map: Variant = profile.get("current_map")
	var x: Variant = profile.get("position_x")
	var y: Variant = profile.get("position_y")
	if current_map != MAP_CODE or typeof(x) not in [TYPE_FLOAT, TYPE_INT] or typeof(y) not in [TYPE_FLOAT, TYPE_INT]:
		return
	var position := Vector2(float(x), float(y))
	if not position.is_finite():
		return
	saved_map_position = position
	has_saved_map_position = true
	_last_persisted_position = position

func save_map_position(position: Vector2) -> void:
	if not position.is_finite():
		push_error("No se puede guardar una posición inválida del jugador.")
		return
	saved_map_position = position
	has_saved_map_position = true
	if _last_persisted_position.is_finite() and _last_persisted_position.distance_squared_to(position) < 25.0:
		return
	_pending_position = position
	_flush_pending_position()

func consume_map_position() -> Vector2:
	if not has_saved_map_position:
		return Vector2.INF

	has_saved_map_position = false
	return saved_map_position

func clear_session_state() -> void:
	saved_map_position = Vector2.ZERO
	has_saved_map_position = false
	_pending_position = NO_PENDING_POSITION
	_last_persisted_position = NO_PENDING_POSITION
	_position_error_reported = false

func _flush_pending_position() -> void:
	if _position_save_in_flight or not _pending_position.is_finite() or not SupabaseManager.is_logged_in:
		return
	var position := _pending_position
	_pending_position = NO_PENDING_POSITION
	var user_id := str(SupabaseManager.current_user.get("id", ""))
	_position_save_in_flight = true
	var response: Dictionary = await SupabaseManager.update_player_state(MAP_CODE, position)
	_position_save_in_flight = false
	if user_id != str(SupabaseManager.current_user.get("id", "")):
		if _pending_position.is_finite():
			_flush_pending_position()
		return
	if not bool(response.get("ok", false)):
		if SupabaseManager.is_logged_in and not _position_error_reported:
			SupabaseManager.report_progress_error(
				"No se pudo guardar la posición del jugador: " + str(response.get("error", "Error desconocido."))
			)
			_position_error_reported = true
	else:
		_last_persisted_position = position
		_position_error_reported = false
	if _pending_position.is_finite():
		_flush_pending_position()
