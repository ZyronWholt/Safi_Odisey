extends Node
## Progreso local del campus, separado por cuenta. Sin misiones integradas.

var guardado := "user://safi_campus_invitado.json"
var perfil_activo := ""
var nombre_jugador := "SAFI"
var posicion_guardada := Vector2.INF
var segundos_totales: float = 0.0
var volumen_musica: float = 1.0
var monedas: int = 0
var experiencia: int = 0
var error_guardado: String = ""

func _ready() -> void:
	var indice := AudioServer.get_bus_index("Musica")
	if indice < 0:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice,"Musica")
	var cfg := ConfigFile.new()
	if cfg.load("user://safi_audio.cfg") == OK:
		volumen_musica = clampf(float(cfg.get_value("audio","musica",1.0)),0.0,1.0)
	aplicar_volumen(volumen_musica, false)
	SupabaseManager.logged_out.connect(_al_salir)

func activar_perfil() -> void:
	var usuario: Dictionary = SupabaseManager.current_user
	var identificador: String = str(usuario.get("id", ""))
	var perfil: String = identificador.sha256_text() if not identificador.is_empty() else "invitado"
	if perfil_activo == perfil:
		return
	perfil_activo = perfil
	guardado = "user://safi_campus_%s.json" % perfil
	var meta: Variant = usuario.get("user_metadata", {})
	if not meta is Dictionary:
		meta = {}
	nombre_jugador = str(meta.get("username", meta.get("full_name", "SAFI")))
	if nombre_jugador.strip_edges().is_empty(): nombre_jugador = "SAFI"
	monedas = 0
	experiencia = 0
	segundos_totales = 0.0
	posicion_guardada = Vector2.INF
	error_guardado = ""
	cargar()

func _al_salir() -> void:
	perfil_activo = ""
	EstadoJugador.has_saved_map_position = false

func _process(delta: float) -> void:
	if perfil_activo.is_empty() or get_tree().paused: return
	var escena := get_tree().current_scene
	if escena != null and not escena.scene_file_path.begins_with("res://Login/"):
		segundos_totales += delta

func aplicar_volumen(valor: float, persistir: bool = true) -> void:
	volumen_musica = clampf(valor,0.0,1.0)
	var indice := AudioServer.get_bus_index("Musica")
	if indice >= 0:
		AudioServer.set_bus_mute(indice, volumen_musica <= 0.001)
		AudioServer.set_bus_volume_db(indice,linear_to_db(maxf(0.001,volumen_musica)))
	if persistir:
		var cfg := ConfigFile.new()
		cfg.set_value("audio","musica",volumen_musica)
		cfg.save("user://safi_audio.cfg")

func escala_campus() -> void:
	get_tree().root.content_scale_size = Vector2i(960,540)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func guardar_campus(posicion: Vector2) -> bool:
	posicion_guardada = posicion
	return guardar()

func xp_total() -> int:
	return experiencia

func nivel_jugador() -> int:
	return 1 + int(xp_total()/100.0)


func cargar() -> void:
	if not FileAccess.file_exists(guardado):
		return
	var contenido: Variant = JSON.parse_string(FileAccess.get_file_as_string(guardado))
	if not contenido is Dictionary:
		error_guardado = "No se pudo leer el progreso anterior. Se conserva el archivo para recuperarlo."
		return
	monedas = maxi(0, int(contenido.get("monedas", 0)))
	experiencia = maxi(0, int(contenido.get("xp", 0)))
	segundos_totales = maxf(0.0, float(contenido.get("segundos",0.0)))
	var posicion: Variant = contenido.get("posicion", [])
	if posicion is Array and posicion.size() == 2:
		posicion_guardada = Vector2(float(posicion[0]),float(posicion[1]))

func guardar() -> bool:
	var temporal: String = guardado + ".tmp"
	var archivo: FileAccess = FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		error_guardado = "No fue posible guardar el progreso en este equipo."
		push_warning(error_guardado)
		return false
	archivo.store_string(JSON.stringify({"version":1, "monedas":monedas, "xp":experiencia, "segundos":segundos_totales, "posicion":[posicion_guardada.x,posicion_guardada.y] if posicion_guardada.is_finite() else []}, "\t"))
	archivo.flush()
	var escritura: Error = archivo.get_error()
	archivo.close()
	if escritura != OK:
		error_guardado = "No fue posible terminar de guardar el progreso."
		return false
	var cambio: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporal), ProjectSettings.globalize_path(guardado))
	if cambio != OK:
		error_guardado = "No fue posible actualizar el archivo de progreso."
		push_warning(error_guardado)
		return false
	error_guardado = ""
	return true
