extends Node
const MisionProgress = preload("res://Scripts/mision_progress.gd")
## Cache de sesión para el progreso de Administración, sincronizado con Supabase.
## Los puntos del primer intento de cada nivel se acreditan como créditos en Supabase.
const MISIONES := ["cafeteria", "cuentas", "presupuesto"]
const CODIGOS_SUPABASE := {
	"cafeteria":"admin_cafeteria",
	"cuentas":"admin_cuentas",
	"presupuesto":"admin_presupuesto"
}
const PUNTOS_MAXIMOS := [100, 150, 200]
const CAFE := [
	{"nombre":"Primer turno", "meta_ventas":5, "meta_limpieza":3, "max_clientes":3, "spawn_min":6.0, "spawn_max":8.0, "caja_inicial":180, "inventario":{"agua":2,"sandwich":1,"jugo":1,"galletas":1}},
	{"nombre":"Hora del recreo", "meta_ventas":8, "meta_limpieza":5, "max_clientes":4, "spawn_min":4.0, "spawn_max":6.0, "caja_inicial":130, "inventario":{"agua":1,"sandwich":1,"jugo":1,"galletas":1}},
	{"nombre":"Turno completo", "meta_ventas":12, "meta_limpieza":8, "max_clientes":6, "spawn_min":3.0, "spawn_max":4.5, "caja_inicial":100, "inventario":{"agua":1,"sandwich":1,"jugo":1,"galletas":1}}
]
const CUENTAS := [
	{"nombre":"Primer expediente", "documentos":3, "diferencias":1},
	{"nombre":"Registro alterado", "documentos":5, "diferencias":1},
	{"nombre":"Cierre de auditoría", "documentos":7, "diferencias":2}
]

const PRESUPUESTO := [
	{"nombre":"Material para la feria"},
	{"nombre":"Evento académico"},
	{"nombre":"Expo tecnológica"}
]
const RUTAS := {"cafeteria":"res://Misiones/Administracion/Cafeteria_TESH/cafeteria_tesh.tscn", "cuentas":"res://Misiones/Administracion/Cuentas_TESH/cuentas_tesh.tscn", "presupuesto":"res://Misiones/Administracion/Presupuesto_TESH/presupuesto.tscn"}
const MENU := "res://Misiones/Administracion/Administracion/menu_admin.tscn"
const CAMPUS := "res://Mapa_TESH/mapa_tesh.tscn"
var sesion_activa := false
var zona := "administracion"
var pagina_admin := "inicio"
var mision_admin := "cuentas"
var nivel_admin: int = 1
var completadas: Dictionary = {}
var niveles: Dictionary = {"cafeteria":{}, "cuentas":{}, "presupuesto":{}}
var seleccionados: Dictionary = {"cafeteria":1, "cuentas":1, "presupuesto":1}

func _ready() -> void:
	SupabaseManager.logged_out.connect(_al_salir)

func _al_salir() -> void:
	sesion_activa = false
	_resetear()

func _resetear() -> void:
	zona = "administracion"
	pagina_admin = "inicio"
	mision_admin = "cuentas"
	nivel_admin = 1
	completadas.clear()
	for mision in MISIONES:
		niveles[mision] = {}
		seleccionados[mision] = 1

func activar_perfil() -> bool:
	if sesion_activa:
		return true
	_resetear()
	var response: Dictionary = await SupabaseManager.get_player_mission_progress()
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Administración: no se pudo cargar el progreso: " + str(response.get("error", "Error desconocido.")))
		return false
	var todos: Dictionary = response.get("data", {})
	for mision in MISIONES:
		var codigo: String = CODIGOS_SUPABASE[mision]
		var registros: Dictionary = todos.get(codigo, {})
		for numero in range(1, 4):
			var registro: Variant = registros.get(str(numero))
			if not registro is Dictionary:
				continue
			var errores_mejores: Variant = registro.get("errores")
			var tiempo_mejor: Variant = registro.get("tiempo")
			niveles[mision][str(numero)] = {
				"estrellas":int(registro.get("estrellas", 0)),
				"puntos":int(registro.get("puntos", 0)),
				"errores":-1 if errores_mejores == null else int(errores_mejores),
				"tiempo":0.0 if tiempo_mejor == null else float(tiempo_mejor)
			}
		completadas[mision] = niveles[mision].has("3")
		seleccionados[mision] = nivel_desbloqueado(mision)
	sesion_activa = true
	return true

func escala_mision() -> void:
	get_tree().root.content_scale_size = Vector2i(1152,648)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

func _cambiar_escena(ruta: String) -> bool:
	get_tree().paused = false
	var error := get_tree().change_scene_to_file(ruta)
	if error != OK:
		push_error("No se pudo abrir: %s (%d)" % [ruta,error])
		return false
	return true

func abrir_zona(nombre: String, posicion: Vector2) -> bool:
	if not await activar_perfil():
		return false
	if nombre != "cafeteria" and nombre != "administracion":
		return false
	zona = nombre
	mision_admin = "cafeteria" if zona == "cafeteria" else "cuentas"
	nivel_admin = nivel_actual(mision_admin)
	pagina_admin = "inicio"
	EstadoJugador.save_map_position(posicion)
	return _cambiar_escena(MENU)

func abrir_mision(mision: String, numero: int) -> bool:
	if not seleccionar_nivel(mision, numero):
		return false
	mision_admin = mision
	nivel_admin = numero
	zona = "cafeteria" if mision == "cafeteria" else "administracion"
	return _cambiar_escena(str(RUTAS[mision]))

func preparar_nivel(mision: String, numero: int) -> void:
	if not seleccionar_nivel(mision, numero): return
	mision_admin = mision
	nivel_admin = numero
	zona = "cafeteria" if mision == "cafeteria" else "administracion"
	pagina_admin = "intro"
	_cambiar_escena(MENU)

func volver_administracion() -> void:
	# También se usa desde cafetería; vuelve al menú de la zona correcta.
	pagina_admin = "misiones"
	_cambiar_escena(MENU)

func volver_campus() -> bool:
	pagina_admin = "inicio"
	return _cambiar_escena(CAMPUS)

func puntos_maximos(numero: int) -> int:
	return PUNTOS_MAXIMOS[clampi(numero, 1, 3) - 1]

func puntos_totales() -> int:
	var total: int = 0
	for mision in MISIONES:
		for registro in niveles[mision].values():
			total += int(registro.get("puntos", 0))
	return total

func estrellas_totales() -> int:
	var total: int = 0
	for mision in MISIONES:
		for registro in niveles[mision].values():
			total += int(registro.get("estrellas", 0))
	return total

func config_nivel(mision: String, numero: int) -> Dictionary:
	var indice: int = clampi(numero, 1, 3) - 1
	if mision == "cafeteria": return CAFE[indice].duplicate(true)
	if mision == "cuentas": return CUENTAS[indice].duplicate(true)
	return PRESUPUESTO[indice].duplicate(true)

func nivel_desbloqueado(mision: String) -> int:
	var registros: Dictionary = niveles.get(mision, {})
	var disponible: int = 1
	while disponible < 3 and registros.has(str(disponible)):
		disponible += 1
	return disponible

func nivel_actual(mision: String) -> int:
	return clampi(int(seleccionados.get(mision, 1)), 1, nivel_desbloqueado(mision))

func seleccionar_nivel(mision: String, numero: int) -> bool:
	if not MISIONES.has(mision) or numero < 1 or numero > nivel_desbloqueado(mision):
		return false
	seleccionados[mision] = numero
	return true

func resultado_nivel(mision: String, numero: int) -> Dictionary:
	return niveles.get(mision, {}).get(str(numero), {}).duplicate(true)

func niveles_terminados(mision: String) -> int:
	return niveles.get(mision, {}).size()

func registrar_nivel(mision: String, numero: int, errores: int, tiempo: float = 0.0) -> Dictionary:
	if not MISIONES.has(mision) or numero < 1 or numero > nivel_desbloqueado(mision):
		return {"primera_vez":false, "puntos":0, "mejor_puntuacion":0, "estrellas":0, "valido":false}
	var fallos: int = maxi(0, errores)
	var estrellas: int = 3 if fallos == 0 else (2 if fallos <= 2 else 1)
	var primera: bool = not niveles[mision].has(str(numero))
	var puntuacion: int = roundi(float(puntos_maximos(numero)) * (0.4 + 0.2 * estrellas))
	var response: Dictionary = await MisionProgress.guardar(
		str(CODIGOS_SUPABASE[mision]),
		numero,
		estrellas,
		puntuacion,
		fallos,
		maxi(0, int(tiempo))
	)
	if not bool(response.get("ok", false)):
		SupabaseManager.report_progress_error("Administración: no se pudo guardar el resultado: " + str(response.get("error", "Error desconocido.")))
		return {
			"primera_vez":primera,
			"puntos":puntuacion,
			"mejor_puntuacion":int(niveles[mision].get(str(numero), {}).get("puntos", 0)),
			"estrellas":estrellas,
			"valido":true,
			"guardado":false,
			"error":str(response.get("error", "Error desconocido."))
		}
	var anterior: Dictionary = niveles[mision].get(str(numero), {})
	var mejor_puntuacion: int = maxi(puntuacion, int(anterior.get("puntos", 0)))
	var mejor_errores: int = fallos
	if not anterior.is_empty() and int(anterior.get("errores", -1)) >= 0:
		mejor_errores = mini(fallos, int(anterior["errores"]))
	var mejor_tiempo: float = maxf(0.0, tiempo)
	if float(anterior.get("tiempo", 0.0)) > 0.0 and tiempo > 0.0:
		mejor_tiempo = minf(tiempo, float(anterior["tiempo"]))
	elif mejor_tiempo == 0.0:
		mejor_tiempo = float(anterior.get("tiempo", 0.0))
	niveles[mision][str(numero)] = {
		"estrellas":maxi(estrellas, int(anterior.get("estrellas", 0))),
		"puntos":mejor_puntuacion,
		"errores":mejor_errores, "tiempo":mejor_tiempo
	}
	completadas[mision] = niveles[mision].has("3")
	seleccionados[mision] = numero
	return {"primera_vez":primera, "puntos":puntuacion, "mejor_puntuacion":mejor_puntuacion, "estrellas":estrellas, "valido":true, "guardado":true}
