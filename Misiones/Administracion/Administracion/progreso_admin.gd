extends Node
## Estado de las misiones de Administración durante la sesión actual.
## Monedas, experiencia y perfil son compartidos con la UI del equipo.
const MISIONES := ["cafeteria", "cuentas", "presupuesto"]
const PREMIOS := [10, 15, 20]
const CAFE := [
	{"nombre":"Primer turno", "meta_ventas":5, "meta_limpieza":3, "max_clientes":3, "spawn_min":6.0, "spawn_max":8.0, "caja_inicial":180, "inventario":{"agua":2,"sandwich":1,"jugo":1,"galletas":1}, "recompensa":10},
	{"nombre":"Hora del recreo", "meta_ventas":8, "meta_limpieza":5, "max_clientes":4, "spawn_min":4.0, "spawn_max":6.0, "caja_inicial":130, "inventario":{"agua":1,"sandwich":1,"jugo":1,"galletas":1}, "recompensa":15},
	{"nombre":"Turno completo", "meta_ventas":12, "meta_limpieza":8, "max_clientes":6, "spawn_min":3.0, "spawn_max":4.5, "caja_inicial":100, "inventario":{"agua":1,"sandwich":1,"jugo":1,"galletas":1}, "recompensa":20}
]
const CUENTAS := [
	{"nombre":"Primer expediente", "documentos":3, "diferencias":1, "recompensa":10},
	{"nombre":"Registro alterado", "documentos":5, "diferencias":1, "recompensa":15},
	{"nombre":"Cierre de auditoría", "documentos":7, "diferencias":2, "recompensa":20}
]

const PRESUPUESTO := [
	{"nombre":"Material para la feria", "recompensa":10},
	{"nombre":"Evento académico", "recompensa":15},
	{"nombre":"Expo tecnológica", "recompensa":20}
]
const RUTAS := {"cafeteria":"res://Misiones/Administracion/Cafeteria_TESH/cafeteria_tesh.tscn", "cuentas":"res://Misiones/Administracion/Cuentas_TESH/cuentas_tesh.tscn", "presupuesto":"res://Misiones/Administracion/Presupuesto_TESH/presupuesto.tscn"}
const MENU := "res://Misiones/Administracion/Administracion/menu_admin.tscn"
const CAMPUS := "res://Mapa_TESH/mapa_tesh.tscn"
var perfil_activo := ""
var zona := "administracion"
var pagina_admin := "inicio"
var mision_admin := "cuentas"
var nivel_admin: int = 1
var ultimo_premio: Dictionary = {}
var completadas: Dictionary = {}
var niveles: Dictionary = {"cafeteria":{}, "cuentas":{}, "presupuesto":{}}
var seleccionados: Dictionary = {"cafeteria":1, "cuentas":1, "presupuesto":1}
var error_guardado := ""
var monedas: int:
	get:
		return Progreso.monedas

func _ready() -> void:
	SupabaseManager.logged_out.connect(_al_salir)

func _al_salir() -> void:
	perfil_activo = ""
	_resetear()

func _resetear() -> void:
	zona = "administracion"
	pagina_admin = "inicio"
	mision_admin = "cuentas"
	nivel_admin = 1
	ultimo_premio.clear()
	completadas.clear()
	for mision in MISIONES:
		niveles[mision] = {}
		seleccionados[mision] = 1
	error_guardado = ""

func activar_perfil() -> void:
	Progreso.activar_perfil()
	if perfil_activo == Progreso.perfil_activo:
		return
	_resetear()
	perfil_activo = Progreso.perfil_activo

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
	activar_perfil()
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

func xp_total() -> int:
	return Progreso.xp_total()

func nivel_jugador() -> int:
	return Progreso.nivel_jugador()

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
		return {"primera_vez":false, "recompensa":0, "estrellas":0, "monedas":monedas, "valido":false}
	var fallos: int = maxi(0, errores)
	var estrellas: int = 3 if fallos == 0 else (2 if fallos <= 2 else 1)
	var primera: bool = not niveles[mision].has(str(numero))
	var premio: int = PREMIOS[numero - 1] if primera else 0
	var anterior: Dictionary = niveles[mision].get(str(numero), {})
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
		"errores":mejor_errores, "tiempo":mejor_tiempo
	}
	Progreso.monedas += premio
	if primera:
		Progreso.experiencia += [25, 40, 60][numero - 1]
	completadas[mision] = niveles[mision].has("3")
	seleccionados[mision] = numero
	var guardado_ok: bool = true
	if primera:
		ultimo_premio = {"mision":mision,"nivel":numero,"monedas":premio,"xp":[25,40,60][numero-1]}
	return {"primera_vez":primera, "recompensa":premio, "estrellas":estrellas, "monedas":monedas, "guardado":guardado_ok, "valido":true}
