extends Node2D

# Misión de cafetería independiente: todos sus recursos están en esta carpeta.
# Mantiene los NPC originales como base, ahora con pedidos, colisiones y mesas.

const NPCClienteTESH = preload("res://Misiones/Administracion/Cafeteria_TESH/npc_cliente.gd")
const NPC_CLIENTE: PackedScene = preload("res://Misiones/Administracion/Cafeteria_TESH/npc_cliente.tscn")
const CATALOGO: String = "res://Misiones/Administracion/Cafeteria_TESH/NPCs_TESH/catalogo_npc.json"
const TAM_CELDA: int = 32
const PRODUCTOS: Array[String] = ["agua", "sandwich", "jugo", "galletas"]
const NOMBRES: Dictionary = {"agua":"Agua", "sandwich":"Sándwich", "jugo":"Jugo", "galletas":"Galletas"}
const COSTOS: Dictionary = {"agua":8, "sandwich":18, "jugo":14, "galletas":10}
const PRECIOS: Dictionary = {"agua":15, "sandwich":32, "jugo":25, "galletas":18}
const MESA_TEX: Texture2D = preload("res://Misiones/Administracion/Cafeteria_TESH/mesa_original_tesh.png")
const BOTE_TEX: Texture2D = preload("res://Misiones/Administracion/Cafeteria_TESH/basurero_original_tesh.png")
const BASURA_TEX: Texture2D = preload("res://Misiones/Administracion/Cafeteria_TESH/basura.png")
const PC_TEX: Texture2D = preload("res://Misiones/Administracion/Cafeteria_TESH/iconos/computadora.png")
const POS_PC: Vector2 = Vector2(1015, 398)
const POS_ALMACEN: Vector2 = Vector2(177, 402)
const POS_BASURERO: Vector2 = Vector2(1350, 743)
const MOSTRADOR: Vector2 = Vector2(1270, 418)
const ENTRADA: Vector2 = Vector2(770, 938)

var mesas: Array[Vector2] = [
	Vector2(282, 473), Vector2(550, 473), Vector2(818, 473),
	Vector2(282, 688), Vector2(550, 688), Vector2(818, 688)
]
var ocupacion: Array = [null, null, null, null, null, null]
var mesas_sucias: Array[bool] = [false, false, false, false, false, false]
var basura_visual: Array[Sprite2D] = []
var rectangulos_solidos: Array[Rect2] = []
var npc_activos: Array[NPCClienteTESH] = []
var perfiles: Array = []
var perfiles_reutilizados: Array[String] = []
var azar: RandomNumberGenerator = RandomNumberGenerator.new()
var grilla: AStarGrid2D
var jugador: CharacterBody2D
var inventario: Dictionary = {"agua":2, "sandwich":1, "jugo":1, "galletas":1}
var monedas_zafi: int = 0
var dinero: int = 180
var ventas: int = 0
var errores: int = 0
var limpiezas: int = 0
var llevando: String = ""
var llevando_basura: bool = false
var segundos_spawn: float = 1.4
var aviso_restante: float = 0.0
var dialogo: String = "Acércate al mostrador, las mesas, el almacén o la computadora."
var tienda_abierta: bool = false
var mision_completa: bool = false
var panel_tienda: PanelContainer
var etiqueta_estadisticas: Label
var etiqueta_inventario: Label
var etiqueta_aviso: Label
var etiqueta_tienda: Label
var etiqueta_objetivo: Label
var botones_tomar: Dictionary = {}
var botones_compra: Dictionary = {}
var nivel: int = 1
var configuracion: Dictionary = {}
var meta_ventas: int = 5
var meta_limpieza: int = 3
var max_clientes: int = 3
var spawn_min: float = 6.0
var spawn_max: float = 8.0
var tiempo_jugado: float = 0.0
var en_pausa: bool = false
var panel_pausa: Control
var panel_resultado: Control
var contenido_resultado: VBoxContainer
var texto_resultado: Label
var boton_siguiente: Button
var boton_devolver: Button
var paneles_centrados: Array[PanelContainer] = []

func _enter_tree() -> void:
	ProgresoAdmin.escala_mision()

func _ready() -> void:
	ProgresoAdmin.activar_perfil()
	configurar_nivel()
	configurar_controles()
	azar.randomize()
	cargar_catalogo()
	crear_escenario()
	crear_navegacion()
	crear_jugador()
	crear_interfaz()
	refrescar_interfaz()
	get_viewport().size_changed.connect(centrar_paneles)
	call_deferred("centrar_paneles")

func configurar_nivel() -> void:
	nivel = ProgresoAdmin.nivel_actual("cafeteria")
	configuracion = ProgresoAdmin.config_nivel("cafeteria", nivel)
	meta_ventas = int(configuracion.get("meta_ventas", 5))
	meta_limpieza = int(configuracion.get("meta_limpieza", 3))
	max_clientes = int(configuracion.get("max_clientes", 3))
	spawn_min = float(configuracion.get("spawn_min", 6.0))
	spawn_max = float(configuracion.get("spawn_max", 8.0))
	dinero = int(configuracion.get("caja_inicial", 180))
	inventario = configuracion.get("inventario", inventario).duplicate(true)
	monedas_zafi = ProgresoAdmin.monedas
	dialogo = "Nivel %d: %s. WASD / flechas: mover · E: interactuar · 1–4: productos · ESC: pausa." % [nivel, str(configuracion.get("nombre", "Primer turno"))]

func configurar_controles() -> void:
	# Añade flechas sin borrar otras asignaciones del proyecto.
	var teclas: Dictionary = {
		"cafeteria_izquierda": [KEY_A, KEY_LEFT],
		"cafeteria_derecha": [KEY_D, KEY_RIGHT],
		"cafeteria_arriba": [KEY_W, KEY_UP],
		"cafeteria_abajo": [KEY_S, KEY_DOWN],
		"cafeteria_interactuar": [KEY_E]
	}
	for accion in teclas:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion, 0.2)
		for codigo in teclas[accion]:
			var tecla: InputEventKey = InputEventKey.new()
			tecla.physical_keycode = int(codigo)
			if not InputMap.action_has_event(accion, tecla):
				InputMap.action_add_event(accion, tecla)

func cargar_catalogo() -> void:
	var archivo: FileAccess = FileAccess.open(CATALOGO, FileAccess.READ)
	if archivo == null:
		push_error("No se encuentra NPCs_TESH/catalogo_npc.json")
		return
	var datos: Variant = JSON.parse_string(archivo.get_as_text())
	if datos is Array:
		perfiles = datos

func crear_escenario() -> void:
	# Límites del interior; la entrada de clientes no cambia de escena.
	poner_colision(Rect2(0, 0, 1536, 242))
	poner_colision(Rect2(0, 0, 70, 1024))
	poner_colision(Rect2(1468, 0, 68, 1024))
	poner_colision(Rect2(0, 978, 1536, 46))
	# Mostrador, PC y almacén: colisiones separadas para que SAFI los rodee.
	decorar_rectangulo(Rect2(1118, 293, 333, 65), Color("9c5c42"), Color("503c40"))
	poner_colision(Rect2(1118, 293, 333, 65))
	decorar_rectangulo(Rect2(1127, 295, 310, 12), Color("f1bf7b"), Color("f1bf7b"))
	crear_rotulo(Vector2(1190, 279), "MOSTRADOR", 21)
	decorar_rectangulo(Rect2(118, 309, 132, 61), Color("77624e"), Color("3b3a42"))
	poner_colision(Rect2(118, 309, 132, 61))
	crear_rotulo(Vector2(106, 291), "ALMACÉN", 20)
	# Productos en el estante (elementos gráficos de colores)
	for i in range(4):
		decorar_rectangulo(Rect2(132 + i * 25, 316, 18, 29), Color.from_hsv(float(i) * 0.16 + 0.1, 0.65, 0.92), Color("34323c"))
	# Computadora de compra, alejada del lugar de atención a clientes.
	decorar_rectangulo(Rect2(954, 305, 118, 54), Color("7f665c"), Color("2d3339"))
	poner_colision(Rect2(954, 305, 118, 54))
	var pc: Sprite2D = Sprite2D.new()
	pc.texture = PC_TEX
	pc.scale = Vector2(0.27, 0.27)
	pc.position = Vector2(1017, 302)
	pc.z_index = 4
	add_child(pc)
	crear_rotulo(Vector2(928, 275), "PC • COMPRAS", 18)
	# Mesas y sillas con elementos originales de Tiles/Salones/Utilidades.png.
	for i in range(mesas.size()):
		var centro: Vector2 = mesas[i]
		var mesa_sprite: Sprite2D = Sprite2D.new()
		mesa_sprite.texture = MESA_TEX
		mesa_sprite.scale = Vector2(1.30, 1.26)
		mesa_sprite.position = centro
		mesa_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mesa_sprite.z_index = 2
		add_child(mesa_sprite)
		poner_colision(Rect2(centro.x - 77, centro.y - 34, 154, 67))
		crear_rotulo(centro + Vector2(-34, -71), "MESA %d" % (i + 1), 17)
		var basura: Sprite2D = Sprite2D.new()
		basura.texture = BASURA_TEX
		basura.scale = Vector2(1.0, 1.0)
		basura.position = centro + Vector2(29, -8)
		basura.visible = false
		basura.z_index = 6
		add_child(basura)
		basura_visual.append(basura)
	# Basurero existente del proyecto original.
	var bote: Sprite2D = Sprite2D.new()
	bote.texture = BOTE_TEX
	bote.position = Vector2(1351, 718)
	bote.scale = Vector2(2.0, 2.0)
	bote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bote.z_index = 4
	add_child(bote)
	poner_colision(Rect2(1324, 688, 55, 52))
	crear_rotulo(Vector2(1264, 650), "BASURERO", 22)
	crear_rotulo(Vector2(647, 965), "ENTRADA DE CLIENTES", 19)

func decorar_rectangulo(area: Rect2, relleno: Color, orilla: Color) -> void:
	var borde: ColorRect = ColorRect.new()
	borde.position = area.position - Vector2(4, 4)
	borde.size = area.size + Vector2(8, 8)
	borde.color = orilla
	borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	borde.z_index = 2
	add_child(borde)
	var frente: ColorRect = ColorRect.new()
	frente.position = area.position
	frente.size = area.size
	frente.color = relleno
	frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frente.z_index = 3
	add_child(frente)

func crear_rotulo(posicion: Vector2, contenido: String, tamano: int) -> void:
	var texto: Label = Label.new()
	texto.position = posicion
	texto.text = contenido
	texto.add_theme_font_size_override("font_size", tamano)
	texto.add_theme_color_override("font_color", Color("202633"))
	texto.z_index = 5
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(texto)

func poner_colision(area: Rect2) -> void:
	rectangulos_solidos.append(area)
	var solido: StaticBody2D = StaticBody2D.new()
	solido.position = area.get_center()
	solido.collision_layer = 1
	solido.collision_mask = 0
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = area.size
	forma.shape = rect
	solido.add_child(forma)
	add_child(solido)

func crear_navegacion() -> void:
	grilla = AStarGrid2D.new()
	grilla.region = Rect2i(2, 8, 44, 22)  # Navegable: x64..1472, y256..960.
	grilla.cell_size = Vector2(TAM_CELDA, TAM_CELDA)
	grilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grilla.update()
	for y in range(grilla.region.position.y, grilla.region.end.y):
		for x in range(grilla.region.position.x, grilla.region.end.x):
			var punto: Vector2 = Vector2(x * TAM_CELDA + 16, y * TAM_CELDA + 16)
			for area in rectangulos_solidos:
				if area.grow(15).has_point(punto):
					grilla.set_point_solid(Vector2i(x, y))
					break

func crear_jugador() -> void:
	jugador = CharacterBody2D.new()
	jugador.name = "Jugador"
	jugador.collision_layer = 1
	jugador.collision_mask = 3  # Colisiona con muebles Y clientes.
	jugador.position = Vector2(766, 859)
	jugador.set_script(preload("res://Misiones/Administracion/Cafeteria_TESH/jugador.gd"))
	var animaciones: SpriteFrames = SpriteFrames.new()
	if animaciones.has_animation("default"):
		animaciones.remove_animation("default")
	var direcciones: Dictionary = {
		"Frontal": "res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/SISTSAFI_Frontal-Sheet.png",
		"Espalda": "res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/SISTSAFI_Espaldal-Sheet.png",
		"Lateral_1": "res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/SISTSAFI_Lateral1-Sheet.png",
		"Lateral_2": "res://Misiones/Administracion/Cafeteria_TESH/Jugadores/SIST_SAFI/SISTSAFI_Lateral2-Sheet.png"
	}
	for nombre in direcciones.keys():
		var textura: Texture2D = load(str(direcciones[nombre])) as Texture2D
		animaciones.add_animation(str(nombre))
		animaciones.set_animation_speed(str(nombre), 8.0)
		animaciones.set_animation_loop(str(nombre), true)
		for i in range(5):
			var region: AtlasTexture = AtlasTexture.new()
			region.atlas = textura
			region.region = Rect2(i * 64, 0, 64, 64)
			animaciones.add_frame(str(nombre), region)
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = animaciones
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 6
	jugador.add_child(sprite)
	var forma: CollisionShape2D = CollisionShape2D.new()
	forma.position = Vector2(0, 14)
	var capsula: CapsuleShape2D = CapsuleShape2D.new()
	capsula.radius = 10.0
	capsula.height = 28.0
	forma.shape = capsula
	jugador.add_child(forma)
	var camara: Camera2D = Camera2D.new()
	camara.name = "Camera2D"
	camara.zoom = Vector2(0.86, 0.86)
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = 1536
	camara.limit_bottom = 1024
	jugador.add_child(camara)
	add_child(jugador)

func crear_interfaz() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.name = "HUD_Mision"
	add_child(capa)
	var marco: PanelContainer = PanelContainer.new()
	marco.position = Vector2(12, 10)
	marco.custom_minimum_size = Vector2(520, 0)
	capa.add_child(marco)
	var columna: VBoxContainer = VBoxContainer.new()
	columna.add_theme_constant_override("separation", 5)
	marco.add_child(columna)
	var titulo: Label = Label.new()
	titulo.text = "CAFETERÍA  •  NIVEL %d/3 — %s" % [nivel, str(configuracion.get("nombre", "Primer turno")).to_upper()]
	titulo.add_theme_font_size_override("font_size", 16)
	columna.add_child(titulo)
	etiqueta_estadisticas = Label.new()
	columna.add_child(etiqueta_estadisticas)
	etiqueta_objetivo = Label.new()
	columna.add_child(etiqueta_objetivo)
	etiqueta_inventario = Label.new()
	columna.add_child(etiqueta_inventario)
	var banda: HBoxContainer = HBoxContainer.new()
	columna.add_child(banda)
	for item in PRODUCTOS:
		var boton: Button = Button.new()
		boton.text = str(NOMBRES[item])
		boton.tooltip_text = "Acércate al almacén para tomar este producto"
		boton.pressed.connect(tomar_producto.bind(item))
		banda.add_child(boton)
		botones_tomar[item] = boton
	boton_devolver = Button.new()
	boton_devolver.text = "Devolver a almacén"
	boton_devolver.pressed.connect(devolver_producto)
	columna.add_child(boton_devolver)
	var boton_pausa: Button = Button.new()
	boton_pausa.text = "Pausa / menú [ESC]"
	boton_pausa.position = Vector2(get_viewport_rect().size.x - 190, 12)
	boton_pausa.size = Vector2(174, 35)
	boton_pausa.pressed.connect(abrir_pausa)
	capa.add_child(boton_pausa)
	get_viewport().size_changed.connect(func(): boton_pausa.position.x = get_viewport_rect().size.x - 190)
	var barra_inferior: PanelContainer = PanelContainer.new()
	barra_inferior.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra_inferior.offset_left = 24
	barra_inferior.offset_right = -24
	barra_inferior.offset_top = -88
	barra_inferior.offset_bottom = -18
	capa.add_child(barra_inferior)
	etiqueta_aviso = Label.new()
	etiqueta_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_aviso.add_theme_font_size_override("font_size", 17)
	barra_inferior.add_child(etiqueta_aviso)
	panel_tienda = PanelContainer.new()
	panel_tienda.position = Vector2(198, 65)
	panel_tienda.custom_minimum_size = Vector2(555, 370)
	panel_tienda.visible = false
	capa.add_child(panel_tienda)
	var columna_tienda: VBoxContainer = VBoxContainer.new()
	columna_tienda.add_theme_constant_override("separation", 10)
	panel_tienda.add_child(columna_tienda)
	var titulo_tienda: Label = Label.new()
	titulo_tienda.text = "COMPUTADORA • PROVEEDOR DE LA CAFETERÍA"
	titulo_tienda.add_theme_font_size_override("font_size", 18)
	columna_tienda.add_child(titulo_tienda)
	etiqueta_tienda = Label.new()
	columna_tienda.add_child(etiqueta_tienda)
	for item in PRODUCTOS:
		var linea: HBoxContainer = HBoxContainer.new()
		columna_tienda.add_child(linea)
		var texto: Label = Label.new()
		texto.text = "%s  •  Costo: $%d" % [NOMBRES[item], COSTOS[item]]
		texto.custom_minimum_size = Vector2(305, 38)
		linea.add_child(texto)
		var comprar: Button = Button.new()
		comprar.text = "Comprar +1"
		comprar.pressed.connect(comprar_producto.bind(item))
		linea.add_child(comprar)
		botones_compra[item] = comprar
	var cerrar: Button = Button.new()
	cerrar.text = "Cerrar computadora [ESC]"
	cerrar.pressed.connect(cerrar_tienda)
	columna_tienda.add_child(cerrar)
	crear_paneles_nivel(capa)

func _process(delta: float) -> void:
	# Una pausa o una compra detiene también clientes, consumo y temporizadores.
	if tienda_abierta or en_pausa or mision_completa:
		return
	tiempo_jugado += delta
	aviso_restante = maxf(0.0, aviso_restante - delta)
	segundos_spawn -= delta
	if segundos_spawn <= 0.0 and npc_activos.size() < max_clientes and not perfiles.is_empty():
		generar_cliente()
		segundos_spawn = azar.randf_range(spawn_min, spawn_max)
	for npc in npc_activos.duplicate():
		if not is_instance_valid(npc):
			npc_activos.erase(npc)
			continue
		if npc.estado == "comiendo":
			npc.consume_en -= delta
			if npc.consume_en <= 0.0:
				terminar_consumo(npc)
	if jugador != null and is_instance_valid(jugador):
		actualizar_contexto()
	actualizar_botonera()

func generar_cliente() -> void:
	if mision_completa or en_pausa or tienda_abierta or perfiles.is_empty():
		return
	var libre: int = mesa_disponible()
	var mostrador_ocupado: bool = false
	for otro in npc_activos:
		if is_instance_valid(otro) and otro.modo_pedido == "mostrador" and not otro.atendido:
			mostrador_ocupado = true
			break
	var quiere_mesa: bool = azar.randf() < 0.57 or mostrador_ocupado
	if quiere_mesa and libre < 0:
		if mostrador_ocupado:
			return
		quiere_mesa = false
	if not quiere_mesa and mostrador_ocupado:
		if libre < 0:
			return
		quiere_mesa = true
	var opciones: Array = []
	for entrada in perfiles:
		if entrada is Dictionary and not perfiles_reutilizados.has(str(entrada.get("id", ""))):
			opciones.append(entrada)
	if opciones.is_empty():
		perfiles_reutilizados.clear()
		opciones = perfiles.duplicate()
	var perfil: Dictionary = opciones[azar.randi_range(0, opciones.size() - 1)]
	perfiles_reutilizados.append(str(perfil.get("id", "")))
	var npc: NPCClienteTESH = NPC_CLIENTE.instantiate() as NPCClienteTESH
	add_child(npc)
	npc.position = ENTRADA + Vector2(float(azar.randi_range(-55, 55)), 0)
	npc.configurar(perfil, [])
	npc.modo_pedido = "mesa" if quiere_mesa else "mostrador"
	npc.pedido = PRODUCTOS[azar.randi_range(0, PRODUCTOS.size() - 1)]
	npc.llegada.connect(cliente_llego)
	npc.atascado.connect(cliente_atascado)
	npc_activos.append(npc)
	if quiere_mesa:
		npc.estado = "hacia_mesa"
		npc.mesa = libre
		ocupacion[libre] = npc
		navegar(npc, asiento(libre))
	else:
		npc.estado = "hacia_mostrador"
		navegar(npc, MOSTRADOR)

func mesa_disponible() -> int:
	var libres: Array[int] = []
	for i in range(mesas.size()):
		if ocupacion[i] == null and not mesas_sucias[i]:
			libres.append(i)
	if libres.is_empty():
		return -1
	return libres[azar.randi_range(0, libres.size() - 1)]

func asiento(numero: int) -> Vector2:
	return mesas[numero] + Vector2(0, 90)

func celda_de(posicion: Vector2) -> Vector2i:
	return Vector2i(int(floorf(posicion.x / float(TAM_CELDA))), int(floorf(posicion.y / float(TAM_CELDA))))

func celda_libre(posicion: Vector2i) -> Vector2i:
	var p: Vector2i = posicion
	if grilla.is_in_boundsv(p) and not grilla.is_point_solid(p):
		return p
	for radio in range(1, 7):
		for y in range(p.y - radio, p.y + radio + 1):
			for x in range(p.x - radio, p.x + radio + 1):
				var intento: Vector2i = Vector2i(x, y)
				if grilla.is_in_boundsv(intento) and not grilla.is_point_solid(intento):
					return intento
	return grilla.region.position + Vector2i(3, 3)

func navegar(npc: NPCClienteTESH, destino: Vector2) -> void:
	var origen_celda: Vector2i = celda_libre(celda_de(npc.global_position))
	var destino_celda: Vector2i = celda_libre(celda_de(destino))
	# Evita que dos clientes intenten atravesarse por el mismo pasillo.
	# Sólo bloquea estas celdas durante el cálculo; los muebles no cambian.
	var celdas_temporales: Array[Vector2i] = []
	for otro in npc_activos:
		if not is_instance_valid(otro) or otro == npc:
			continue
		var celda_otro: Vector2i = celda_de(otro.global_position)
		if celda_otro == origen_celda or celda_otro == destino_celda:
			continue
		if grilla.is_in_boundsv(celda_otro) and not grilla.is_point_solid(celda_otro):
			grilla.set_point_solid(celda_otro, true)
			celdas_temporales.append(celda_otro)
	var ruta_ids: Array[Vector2i] = grilla.get_id_path(origen_celda, destino_celda)
	for celda_temporal in celdas_temporales:
		grilla.set_point_solid(celda_temporal, false)
	if ruta_ids.is_empty():
		ruta_ids = grilla.get_id_path(origen_celda, destino_celda)
	var puntos: Array[Vector2] = []
	for identificador in ruta_ids:
		puntos.append(Vector2(identificador.x * TAM_CELDA + 16, identificador.y * TAM_CELDA + 16))
	puntos.append(destino)
	npc.navegar(puntos, destino)

func cliente_atascado(npc: NPCClienteTESH) -> void:
	if is_instance_valid(npc) and (npc.estado.begins_with("hacia_") or npc.estado == "saliendo"):
		navegar(npc, npc.destino)

func cliente_llego(npc: NPCClienteTESH) -> void:
	if not is_instance_valid(npc):
		return
	match npc.estado:
		"hacia_mostrador":
			npc.estado = "pidiendo_mostrador"
			npc.poner_globo("Quiero %s [E]" % NOMBRES[npc.pedido])
		"hacia_mesa":
			npc.estado = "pidiendo_mesa"
			npc.imagen.animation = "Frontal"
			npc.imagen.stop()
			npc.poner_globo("Mesa %d: %s [E]" % [npc.mesa + 1, NOMBRES[npc.pedido]])
		"hacia_mesa_despues":
			comenzar_consumo(npc)
		"saliendo":
			if npc.mesa >= 0 and ocupacion[npc.mesa] == npc:
				ocupacion[npc.mesa] = null
			npc_activos.erase(npc)
			npc.queue_free()

func comenzar_consumo(npc: NPCClienteTESH) -> void:
	npc.estado = "comiendo"
	npc.consume_en = azar.randf_range(8.0, 13.0)
	npc.imagen.animation = "Frontal"
	npc.imagen.stop()
	npc.poner_globo("¡Gracias! Estoy comiendo.")

func terminar_consumo(npc: NPCClienteTESH) -> void:
	if npc.mesa >= 0:
		mesas_sucias[npc.mesa] = true
		basura_visual[npc.mesa].visible = true
		if ocupacion[npc.mesa] == npc:
			ocupacion[npc.mesa] = null
		npc.mesa = -1
	comenzar_salida(npc)

func comenzar_salida(npc: NPCClienteTESH) -> void:
	npc.atendido = true
	npc.poner_globo("")
	npc.estado = "saliendo"
	navegar(npc, ENTRADA)

func recibir_pedido(npc: NPCClienteTESH) -> void:
	if mision_completa or en_pausa or tienda_abierta or not is_instance_valid(npc):
		return
	if npc.atendido:
		return
	if llevando_basura:
		mostrar_mensaje("Primero deposita la basura en el basurero.")
		return
	if llevando.is_empty():
		mostrar_mensaje("Pedido: %s. Ve al almacén, toma el producto y regresa con este cliente." % NOMBRES[npc.pedido])
		return
	if llevando != npc.pedido:
		errores += 1
		mostrar_mensaje("¡Entrega incorrecta! +1 error. Pide %s; llevas %s. Devuélvelo al almacén." % [NOMBRES[npc.pedido], NOMBRES[llevando]])
		return
	# El producto ya se descontó al tomarlo del almacén.
	llevando = ""
	ventas += 1
	dinero += int(PRECIOS[npc.pedido])
	npc.atendido = true
	mostrar_mensaje("Pedido correcto: +$%d por %s. ¡Bien hecho!" % [PRECIOS[npc.pedido], NOMBRES[npc.pedido]])
	if npc.modo_pedido == "mostrador":
		var libre: int = mesa_disponible()
		if libre >= 0:
			npc.mesa = libre
			ocupacion[libre] = npc
			npc.estado = "hacia_mesa_despues"
			npc.poner_globo("")
			navegar(npc, asiento(libre))
		else:
			comenzar_salida(npc)
	else:
		comenzar_consumo(npc)
	evaluar_fin()

func tomar_producto(item: String) -> void:
	if tienda_abierta or en_pausa or mision_completa or not PRODUCTOS.has(item):
		return
	if jugador.global_position.distance_to(POS_ALMACEN) > 118.0:
		mostrar_mensaje("Acércate al almacén para tomar mercancía.")
		return
	if llevando_basura:
		mostrar_mensaje("Deposita la basura antes de cargar mercancía.")
		return
	if not llevando.is_empty():
		mostrar_mensaje("Ya llevas %s. Devuélvelo antes de tomar otro producto." % NOMBRES[llevando])
		return
	if int(inventario.get(item, 0)) <= 0:
		mostrar_mensaje("No queda %s. Ve a la PC y compra existencias." % NOMBRES[item])
		return
	inventario[item] = int(inventario[item]) - 1
	llevando = item
	mostrar_mensaje("Llevas %s. Ahora entrégalo al cliente correcto. Si te equivocas, puedes devolverlo." % NOMBRES[item])

func devolver_producto() -> void:
	if tienda_abierta or en_pausa or mision_completa:
		return
	if llevando.is_empty():
		mostrar_mensaje("No llevas productos para devolver.")
		return
	if jugador.global_position.distance_to(POS_ALMACEN) > 118.0:
		mostrar_mensaje("Regresa al almacén para devolver el producto sin penalización.")
		return
	inventario[llevando] = int(inventario[llevando]) + 1
	mostrar_mensaje("Devolviste %s al almacén. No se registró error." % NOMBRES[llevando])
	llevando = ""

func comprar_producto(item: String) -> void:
	if not tienda_abierta or en_pausa or mision_completa or not PRODUCTOS.has(item):
		return
	if dinero < int(COSTOS[item]):
		mostrar_mensaje("Saldo insuficiente para comprar %s." % NOMBRES[item])
		return
	dinero -= int(COSTOS[item])
	inventario[item] = int(inventario.get(item, 0)) + 1
	mostrar_mensaje("Compraste 1 %s por $%d. Ya está en tu almacén." % [NOMBRES[item], COSTOS[item]])

func abrir_tienda() -> void:
	if mision_completa or en_pausa:
		return
	panel_tienda.visible = true
	tienda_abierta = true
	actualizar_pausa_mundo()
	refrescar_interfaz()

func cerrar_tienda() -> void:
	tienda_abierta = false
	panel_tienda.visible = false
	actualizar_pausa_mundo()

func limpiar_mesa(numero: int) -> void:
	if tienda_abierta or en_pausa or mision_completa:
		return
	if numero < 0 or numero >= mesas_sucias.size() or not mesas_sucias[numero]:
		return
	if llevando_basura:
		mostrar_mensaje("Ya recogiste basura. Llévala al basurero.")
		return
	if not llevando.is_empty():
		mostrar_mensaje("Devuelve el producto al almacén antes de limpiar.")
		return
	mesas_sucias[numero] = false
	basura_visual[numero].visible = false
	llevando_basura = true
	mostrar_mensaje("Recogiste la basura de la mesa %d. Deposítala en el basurero." % (numero + 1))

func depositar_basura() -> void:
	if tienda_abierta or en_pausa or mision_completa:
		return
	if not llevando_basura:
		mostrar_mensaje("El basurero está vacío. Busca mesas sucias.")
		return
	llevando_basura = false
	limpiezas += 1
	mostrar_mensaje("¡Mesa limpia! %d / %d basuras depositadas." % [limpiezas, meta_limpieza])
	evaluar_fin()

func evaluar_fin() -> void:
	if mision_completa or ventas < meta_ventas or limpiezas < meta_limpieza:
		return
	mision_completa = true
	var resultado: Dictionary = ProgresoAdmin.registrar_nivel("cafeteria", nivel, errores, tiempo_jugado)
	monedas_zafi = ProgresoAdmin.monedas
	actualizar_pausa_mundo()
	var recompensa: int = int(resultado.get("recompensa", 0))
	var estrellas: int = int(resultado.get("estrellas", 1))
	var premio: String = "+%d Zafi Coins · +%d XP" % [recompensa, [25,40,60][nivel-1]] if bool(resultado.get("primera_vez", false)) else "Nivel repetido: conservas tus monedas y tu mejor resultado."
	texto_resultado.text = "NIVEL %d COMPLETADO
%s

Pedidos atendidos: %d / %d
Basuras depositadas: %d / %d
Entregas incorrectas: %d  ·  Caja final: $%d
Calificación: %d de 3 estrellas · Tiempo: %02d:%02d

%s
%s" % [
		nivel, str(configuracion.get("nombre", "")), ventas, meta_ventas,
		limpiezas, meta_limpieza, errores, dinero, estrellas, int(tiempo_jugado/60.0), int(tiempo_jugado)%60, premio,
		"El siguiente nivel ya está disponible." if nivel < 3 else "¡Completaste los tres turnos de la cafetería!"
	]
	boton_siguiente.visible = nivel < 3
	panel_resultado.visible = true
	refrescar_interfaz()
	call_deferred("centrar_paneles")
	if boton_siguiente.visible:
		boton_siguiente.grab_focus()

func actualizar_contexto() -> void:
	if tienda_abierta or en_pausa or mision_completa:
		return
	if aviso_restante > 0.0:
		etiqueta_aviso.text = dialogo
		refrescar_interfaz()
		return
	var p: Vector2 = jugador.global_position
	var texto: String = dialogo
	var cercano: NPCClienteTESH = cliente_cercano()
	if cercano != null:
		texto = "[E] ATENDER %s • Pide: %s" % ["EN MESA" if cercano.modo_pedido == "mesa" else "EN MOSTRADOR", NOMBRES[cercano.pedido]]
	elif p.distance_to(POS_PC) < 115:
		texto = "[E] Abrir computadora de compras • Comprar mercancía para el negocio"
	elif p.distance_to(POS_ALMACEN) < 118:
		texto = "[E] Almacén • [1-4] Tomar producto • Botón para devolver mercancía"
	elif p.distance_to(POS_BASURERO) < 110:
		texto = "[E] Basurero • Depositar lo que recogiste de las mesas"
	else:
		for i in range(mesas.size()):
			if mesas_sucias[i] and p.distance_to(asiento(i)) < 94.0:
				texto = "[E] Recoger basura de la mesa %d" % (i + 1)
				break
	etiqueta_aviso.text = texto
	refrescar_interfaz()

func actualizar_botonera() -> void:
	if not is_instance_valid(jugador):
		return
	var en_almacen: bool = jugador.global_position.distance_to(POS_ALMACEN) <= 118.0 and not tienda_abierta and not en_pausa and not mision_completa
	for producto in PRODUCTOS:
		var boton: Button = botones_tomar[producto]
		boton.disabled = not en_almacen or not llevando.is_empty() or llevando_basura or int(inventario.get(producto, 0)) < 1
	if boton_devolver != null:
		boton_devolver.disabled = not en_almacen or llevando.is_empty()
	for producto in PRODUCTOS:
		var boton_compra: Button = botones_compra[producto]
		boton_compra.disabled = not tienda_abierta or en_pausa or mision_completa or dinero < int(COSTOS[producto])

func refrescar_interfaz() -> void:
	if etiqueta_estadisticas == null:
		return
	etiqueta_estadisticas.text = "Caja: $%d  |  Ventas: %d  |  Errores: %d  |  Limpiezas: %d  |  Zafi Coins: %d" % [dinero, ventas, errores, limpiezas, monedas_zafi]
	etiqueta_objetivo.text = "Objetivo: pedidos %d/%d · basuras depositadas %d/%d %s" % [mini(meta_ventas, ventas), meta_ventas, mini(meta_limpieza, limpiezas), meta_limpieza, "✓ COMPLETADO" if mision_completa else ""]
	var carga: String = "basura" if llevando_basura else (NOMBRES[llevando] if not llevando.is_empty() else "nada")
	etiqueta_inventario.text = "Inventario: Agua %d  |  Sándwich %d  |  Jugo %d  |  Galletas %d  |  Llevas: %s" % [inventario.get("agua", 0), inventario.get("sandwich", 0), inventario.get("jugo", 0), inventario.get("galletas", 0), carga]
	if etiqueta_tienda != null:
		etiqueta_tienda.text = "Dinero disponible: $%d  •  Compra cada producto por unidad" % dinero

func mostrar_mensaje(contenido: String) -> void:
	aviso_restante = 4.0
	dialogo = contenido
	if etiqueta_aviso != null:
		etiqueta_aviso.text = contenido
	refrescar_interfaz()

func cliente_cercano() -> NPCClienteTESH:
	var menor: float = 85.0
	var elegido: NPCClienteTESH = null
	for npc in npc_activos:
		if not is_instance_valid(npc) or npc.atendido:
			continue
		if not npc.estado.begins_with("pidiendo"):
			continue
		var d: float = npc.global_position.distance_to(jugador.global_position)
		if d < menor:
			menor = d
			elegido = npc
	return elegido

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if tienda_abierta:
				cerrar_tienda()
			elif en_pausa:
				cerrar_pausa()
			elif not mision_completa:
				abrir_pausa()
			get_viewport().set_input_as_handled()
			return
		if tienda_abierta or en_pausa or mision_completa:
			return
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			tomar_producto(PRODUCTOS[event.keycode - KEY_1])
			get_viewport().set_input_as_handled()
			return
	if tienda_abierta or en_pausa or mision_completa or not event.is_action_pressed("cafeteria_interactuar"):
		return
	var p: Vector2 = jugador.global_position
	# Primero el cliente, para que SAFI pueda atender tanto en mesa como en mostrador.
	var npc: NPCClienteTESH = cliente_cercano()
	if npc != null:
		recibir_pedido(npc)
	elif p.distance_to(POS_PC) < 115:
		abrir_tienda()
	elif p.distance_to(POS_ALMACEN) < 118:
		if not llevando.is_empty():
			devolver_producto()
		else:
			mostrar_mensaje("Selecciona Agua, Sándwich, Jugo o Galletas con los botones o teclas 1-4.")
	elif p.distance_to(POS_BASURERO) < 110:
		depositar_basura()
	else:
		for i in range(mesas.size()):
			if mesas_sucias[i] and p.distance_to(asiento(i)) < 94.0:
				limpiar_mesa(i)
				break
	get_viewport().set_input_as_handled()


# Los paneles añadidos pertenecen a la progresión. El interior y sus muebles
# conservan la escena y los recursos de la cafetería beta.
func crear_paneles_nivel(capa: CanvasLayer) -> void:
	panel_pausa = crear_cubierta(capa)
	var columna_pausa: VBoxContainer = crear_caja_centrada(panel_pausa, 570)
	var texto_pausa: Label = Label.new()
	texto_pausa.text = "PAUSA · NIVEL %d

WASD / flechas: mover
E: interactuar · 1–4: tomar productos

Al reiniciar o volver al menú se pierde este intento.
Los niveles desbloqueados y tus monedas se conservan." % nivel
	texto_pausa.custom_minimum_size.x = 522
	texto_pausa.add_theme_font_size_override("font_size", 19)
	texto_pausa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna_pausa.add_child(texto_pausa)
	agregar_boton_panel(columna_pausa, "Continuar [ESC]", cerrar_pausa)
	agregar_boton_panel(columna_pausa, "Reiniciar este intento", reiniciar_nivel)
	agregar_boton_panel(columna_pausa, "Salir del intento y volver al menú", volver_menu)
	panel_resultado = crear_cubierta(capa)
	contenido_resultado = crear_caja_centrada(panel_resultado, 600)
	texto_resultado = Label.new()
	texto_resultado.custom_minimum_size.x = 552
	texto_resultado.add_theme_font_size_override("font_size", 20)
	texto_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido_resultado.add_child(texto_resultado)
	boton_siguiente = agregar_boton_panel(contenido_resultado, "Siguiente nivel", siguiente_nivel)
	agregar_boton_panel(contenido_resultado, "Repetir este nivel", reiniciar_nivel)
	agregar_boton_panel(contenido_resultado, "Volver al menú de cafetería", volver_menu)

func crear_cubierta(capa: CanvasLayer) -> Control:
	var cubierta: Control = Control.new()
	cubierta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cubierta.mouse_filter = Control.MOUSE_FILTER_STOP
	capa.add_child(cubierta)
	var sombra: ColorRect = ColorRect.new()
	sombra.color = Color(0.025, 0.06, 0.075, 0.80)
	sombra.mouse_filter = Control.MOUSE_FILTER_STOP
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cubierta.add_child(sombra)
	cubierta.visible = false
	return cubierta

func crear_caja_centrada(cubierta: Control, ancho: float) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = ancho
	panel.size = Vector2(ancho, 0)
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color("213d40")
	estilo.border_color = Color("e3bb77")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 24
	estilo.content_margin_right = 24
	estilo.content_margin_top = 22
	estilo.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", estilo)
	cubierta.add_child(panel)
	var columna: VBoxContainer = VBoxContainer.new()
	columna.custom_minimum_size.x = ancho - 48
	columna.add_theme_constant_override("separation", 12)
	columna.add_theme_color_override("font_color", Color("fff0d1"))
	panel.add_child(columna)
	paneles_centrados.append(panel)
	panel.resized.connect(centrar_paneles)
	return columna

func agregar_boton_panel(columna: VBoxContainer, texto: String, accion: Callable) -> Button:
	var boton: Button = Button.new()
	boton.text = texto
	boton.custom_minimum_size.y = 38
	boton.add_theme_font_size_override("font_size", 18)
	boton.pressed.connect(accion)
	columna.add_child(boton)
	return boton

func centrar_paneles() -> void:
	for panel in paneles_centrados:
		if is_instance_valid(panel):
			panel.position = (get_viewport_rect().size - panel.size) * 0.5

func actualizar_pausa_mundo() -> void:
	var activo: bool = not tienda_abierta and not en_pausa and not mision_completa
	if is_instance_valid(jugador):
		jugador.set_physics_process(activo)
		if not activo:
			jugador.velocity = Vector2.ZERO
			var sprite: AnimatedSprite2D = jugador.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			if sprite != null:
				sprite.pause()
	for npc in npc_activos:
		if is_instance_valid(npc):
			npc.set_physics_process(activo)
			if not activo:
				npc.velocity = Vector2.ZERO
				npc.imagen.pause()
	actualizar_botonera()

func abrir_pausa() -> void:
	if mision_completa or tienda_abierta:
		return
	en_pausa = true
	panel_pausa.visible = true
	actualizar_pausa_mundo()
	centrar_paneles()

func cerrar_pausa() -> void:
	en_pausa = false
	panel_pausa.visible = false
	actualizar_pausa_mundo()

func reiniciar_nivel() -> void:
	ProgresoAdmin.seleccionar_nivel("cafeteria", nivel)
	get_tree().reload_current_scene()

func siguiente_nivel() -> void:
	if nivel < 3:
		ProgresoAdmin.preparar_nivel("cafeteria", nivel + 1)

func volver_menu() -> void:
	ProgresoAdmin.volver_administracion()
