extends Node
## Progreso temporal del campus. Solo vive durante la sesión actual.

var perfil_activo := ""
var nombre_jugador := "SAFI"
var segundos_totales: float = 0.0
var volumen_musica: float = 1.0
var monedas: int = 0
var experiencia: int = 0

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
	var meta: Variant = usuario.get("user_metadata", {})
	if not meta is Dictionary:
		meta = {}
	nombre_jugador = str(meta.get("username", meta.get("full_name", "SAFI")))
	if nombre_jugador.strip_edges().is_empty(): nombre_jugador = "SAFI"
	monedas = 0
	experiencia = 0
	segundos_totales = 0.0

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

func xp_total() -> int:
	return experiencia

func nivel_jugador() -> int:
	return 1 + int(xp_total()/100.0)
