extends Node
## Supabase es la fuente de verdad; estos campos son una caché de sesión.

const CAMPUS_SCENE := "res://Mapa_TESH/mapa_tesh.tscn"
const PLAYTIME_HEARTBEAT_SECONDS := 10.0
const POSITION_SAVE_SECONDS := 15.0

var perfil_activo := ""
var nombre_jugador := "SAFI"
var segundos_totales: float = 0.0
var volumen_musica: float = 1.0
var _volumen_antes_silenciar: float = 1.0
var monedas: int = 0
var experiencia: int = 0
var estrellas_totales: int = 0
var nivel: int = 1
var _playtime_heartbeat_elapsed := 0.0
var _playtime_heartbeat_in_flight := false
var _playtime_error_reported := false
var _position_save_elapsed := 0.0
var _perfil_actualizacion_revision := 0

func _ready() -> void:
	var indice := AudioServer.get_bus_index("Musica")
	if indice < 0:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice,"Musica")
	var cfg := ConfigFile.new()
	if cfg.load("user://safi_audio.cfg") == OK:
		volumen_musica = clampf(float(cfg.get_value("audio","musica",1.0)),0.0,1.0)
		_volumen_antes_silenciar = clampf(float(cfg.get_value("audio","volumen_antes_silenciar",1.0)),0.01,1.0)
	aplicar_volumen(volumen_musica, false)
	SupabaseManager.logged_out.connect(_al_salir)
	SupabaseManager.player_progress_changed.connect(_actualizar_perfil)

func activar_perfil() -> Dictionary:
	var usuario: Dictionary = SupabaseManager.current_user
	var identificador: String = str(usuario.get("id", ""))
	if identificador.is_empty() or not SupabaseManager.is_logged_in:
		return {"ok":false, "error":"Inicia sesión para cargar el progreso del jugador."}
	if perfil_activo == identificador:
		return {"ok":true}
	var response: Dictionary = await SupabaseManager.get_player_dashboard()
	if not bool(response.get("ok", false)):
		return response
	if not SupabaseManager.is_logged_in or str(SupabaseManager.current_user.get("id", "")) != identificador:
		return {"ok":false, "error":"La sesión cambió mientras se cargaba el perfil."}
	var perfil: Dictionary = response.get("data", {})
	perfil_activo = identificador
	var meta: Variant = usuario.get("user_metadata", {})
	if not meta is Dictionary:
		meta = {}
	nombre_jugador = str(perfil.get("display_name", "")).strip_edges()
	if nombre_jugador.is_empty():
		nombre_jugador = str(perfil.get("username", meta.get("username", meta.get("full_name", "SAFI")))).strip_edges()
	if nombre_jugador.is_empty(): nombre_jugador = "SAFI"
	monedas = int(perfil.get("coins", 0))
	experiencia = int(perfil.get("experience", 0))
	estrellas_totales = int(perfil.get("total_stars", 0))
	nivel = int(perfil.get("level", 1))
	segundos_totales = float(perfil.get("total_playtime_seconds", 0))
	EstadoJugador.load_player_state(perfil)
	_playtime_heartbeat_elapsed = 0.0
	_position_save_elapsed = 0.0
	_send_playtime_heartbeat()
	return {"ok":true}

func _actualizar_perfil() -> void:
	if perfil_activo.is_empty():
		return
	_perfil_actualizacion_revision += 1
	var revision := _perfil_actualizacion_revision
	var perfil_solicitado := perfil_activo
	var response: Dictionary = await SupabaseManager.get_player_dashboard()
	if revision != _perfil_actualizacion_revision or perfil_activo != perfil_solicitado or str(SupabaseManager.current_user.get("id", "")) != perfil_solicitado:
		return
	if not bool(response.get("ok", false)):
		push_error("No se pudo actualizar el perfil desde Supabase: " + str(response.get("error", "Error desconocido.")))
		return
	var perfil: Dictionary = response.get("data", {})
	var nombre_visible := str(perfil.get("display_name", "")).strip_edges()
	if nombre_visible.is_empty():
		nombre_visible = str(perfil.get("username", "SAFI")).strip_edges()
	nombre_jugador = nombre_visible if not nombre_visible.is_empty() else "SAFI"
	monedas = int(perfil.get("coins", 0))
	experiencia = int(perfil.get("experience", 0))
	estrellas_totales = int(perfil.get("total_stars", 0))
	nivel = int(perfil.get("level", 1))

func cambiar_nombre(nombre: String) -> Dictionary:
	var perfil_solicitado := perfil_activo
	if perfil_solicitado.is_empty():
		return {"ok":false, "error":"Se requiere un perfil activo para cambiar el nombre."}
	var response: Dictionary = await SupabaseManager.update_display_name(nombre)
	if perfil_activo != perfil_solicitado or str(SupabaseManager.current_user.get("id", "")) != perfil_solicitado:
		return {"ok":false, "error":"La sesión cambió mientras se actualizaba el nombre."}
	if bool(response.get("ok", false)):
		var perfil: Dictionary = response.get("data", {})
		nombre_jugador = str(perfil.get("display_name", ""))
	return response

func _al_salir() -> void:
	_perfil_actualizacion_revision += 1
	perfil_activo = ""
	nombre_jugador = "SAFI"
	monedas = 0
	experiencia = 0
	estrellas_totales = 0
	nivel = 1
	segundos_totales = 0.0
	_playtime_heartbeat_elapsed = 0.0
	_position_save_elapsed = 0.0
	_playtime_error_reported = false
	EstadoJugador.clear_session_state()

func _process(delta: float) -> void:
	if perfil_activo.is_empty() or get_tree().paused: return
	var escena := get_tree().current_scene
	if escena == null or escena.scene_file_path.begins_with("res://Login/"):
		return
	segundos_totales += delta
	_playtime_heartbeat_elapsed += delta
	if _playtime_heartbeat_elapsed >= PLAYTIME_HEARTBEAT_SECONDS:
		_playtime_heartbeat_elapsed = 0.0
		_send_playtime_heartbeat()
	if escena.scene_file_path == CAMPUS_SCENE:
		_position_save_elapsed += delta
		if _position_save_elapsed >= POSITION_SAVE_SECONDS:
			_position_save_elapsed = 0.0
			var jugador := escena.get_node_or_null("Objetos_YSort/Jugador") as CharacterBody2D
			if jugador != null:
				EstadoJugador.save_map_position(jugador.global_position)

func _send_playtime_heartbeat() -> void:
	if _playtime_heartbeat_in_flight or perfil_activo.is_empty() or not SupabaseManager.is_logged_in:
		return
	var perfil_solicitado := perfil_activo
	_playtime_heartbeat_in_flight = true
	var response: Dictionary = await SupabaseManager.record_playtime_heartbeat()
	_playtime_heartbeat_in_flight = false
	if perfil_activo != perfil_solicitado or str(SupabaseManager.current_user.get("id", "")) != perfil_solicitado:
		return
	if not bool(response.get("ok", false)):
		if SupabaseManager.is_logged_in and not _playtime_error_reported:
			SupabaseManager.report_progress_error(
				"No se pudo sincronizar el tiempo de juego: " + str(response.get("error", "Error desconocido."))
			)
			_playtime_error_reported = true
	else:
		_playtime_error_reported = false

func aplicar_volumen(valor: float, persistir: bool = true) -> void:
	volumen_musica = clampf(valor,0.0,1.0)
	if volumen_musica > 0.001:
		_volumen_antes_silenciar = volumen_musica
	var indice := AudioServer.get_bus_index("Musica")
	if indice >= 0:
		AudioServer.set_bus_mute(indice, volumen_musica <= 0.001)
		AudioServer.set_bus_volume_db(indice,linear_to_db(maxf(0.001,volumen_musica)))
	if persistir:
		var cfg := ConfigFile.new()
		cfg.set_value("audio","musica",volumen_musica)
		cfg.set_value("audio","volumen_antes_silenciar",_volumen_antes_silenciar)
		var error := cfg.save("user://safi_audio.cfg")
		if error != OK:
			push_warning("No se pudo guardar la configuración de música: %d." % error)

func alternar_musica() -> void:
	aplicar_volumen(0.0 if volumen_musica > 0.001 else _volumen_antes_silenciar)

func escala_campus() -> void:
	get_tree().root.content_scale_size = Vector2i(960,540)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func xp_total() -> int:
	return experiencia

func nivel_jugador() -> int:
	return nivel
