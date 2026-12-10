extends Control

const VISTA_TAMANO := Vector2i(576, 474)

var jugador: Node2D
var _vista_mapa: SubViewport
var _origen: Vector2 = Vector2.ZERO
var _extension: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crear_vista_mapa()


func _crear_vista_mapa() -> void:
	if not is_instance_valid(jugador):
		push_error("Minimapa: no se asignó el jugador.")
		return

	var escena: Node = jugador.get_tree().current_scene

	if escena == null:
		push_error("Minimapa: no se encontró la escena actual del campus.")
		return

	var capas_principales: Node = escena.get_node_or_null("Node2D")
	var naturaleza_base: Node = null
	var objetos: Node = escena.get_node_or_null("Objetos_YSort")

	for hijo in escena.get_children():
		if hijo.name == "Objetos_YSort#Naturaleza_Base":
			naturaleza_base = hijo
			break

	if capas_principales == null or naturaleza_base == null or objetos == null:
		push_error("Minimapa: no se encontraron todas las capas del mapa del campus.")
		return

	var fuentes: Array[Node] = [capas_principales, naturaleza_base, objetos]

	var capas: Array[TileMapLayer] = []
	for fuente in fuentes:
		_recoger_capas(fuente, capas)

	var capas_validas: Array[TileMapLayer] = []
	var hay_limites := false

	for capa in capas:
		if not capa.is_visible_in_tree() or capa.tile_set == null:
			continue

		var celdas: Rect2i = capa.get_used_rect()

		if celdas.size == Vector2i.ZERO:
			continue

		var tamano_celda := Vector2(capa.tile_set.tile_size)
		var esquina_local := capa.map_to_local(celdas.position) - tamano_celda * 0.5
		var fin_local := capa.map_to_local(celdas.position + celdas.size) - tamano_celda * 0.5
		var esquina := capa.to_global(esquina_local)
		var fin := capa.to_global(fin_local)

		if not hay_limites:
			_origen = esquina
			_extension = fin - esquina
			hay_limites = true
		else:
			var limite_actual := _origen + _extension
			var nuevo_origen := Vector2(
				minf(_origen.x, esquina.x),
				minf(_origen.y, esquina.y)
			)
			var nuevo_fin := Vector2(
				maxf(limite_actual.x, fin.x),
				maxf(limite_actual.y, fin.y)
			)
			_origen = nuevo_origen
			_extension = nuevo_fin - nuevo_origen

		capas_validas.append(capa)

	if capas_validas.is_empty() or _extension.x <= 0.0 or _extension.y <= 0.0:
		push_error("Minimapa: no se encontraron capas de mapa con celdas.")
		return

	_vista_mapa = SubViewport.new()
	_vista_mapa.size = VISTA_TAMANO
	_vista_mapa.transparent_bg = true
	_vista_mapa.disable_3d = true
	_vista_mapa.world_2d = World2D.new()

	var raiz_mapa := Node2D.new()
	_vista_mapa.add_child(raiz_mapa)

	for fuente in fuentes:
		var copia := fuente.duplicate()

		if copia == null:
			push_error("Minimapa: no se pudo duplicar la capa %s." % fuente.name)
			_vista_mapa.free()
			_vista_mapa = null
			return

		if fuente == capas_principales:
			var sombras := copia.get_node_or_null("SombrasDiurnas")
			if sombras != null:
				copia.remove_child(sombras)
				sombras.free()

		if fuente.name == "Objetos_YSort":
			var jugador_copia := copia.get_node_or_null("Jugador")

			if jugador_copia != null:
				copia.remove_child(jugador_copia)
				jugador_copia.free()

		raiz_mapa.add_child(copia)

		if fuente is Node2D and copia is Node2D:
			(copia as Node2D).global_transform = (fuente as Node2D).global_transform

	var camara := Camera2D.new()
	camara.position = _origen + _extension * 0.5
	var zoom: float = minf(
		float(VISTA_TAMANO.x) / _extension.x,
		float(VISTA_TAMANO.y) / _extension.y
	)
	camara.zoom = Vector2.ONE * zoom
	_vista_mapa.add_child(camara)
	add_child(_vista_mapa)
	_vista_mapa.render_target_update_mode = SubViewport.UPDATE_ONCE


func _recoger_capas(nodo: Node, capas: Array[TileMapLayer]) -> void:
	if nodo.name == "SombrasDiurnas":
		return

	var capa := nodo as TileMapLayer

	if capa != null:
		capas.append(capa)

	for hijo in nodo.get_children():
		_recoger_capas(hijo, capas)


func _process(_delta: float) -> void:
	if visible and is_visible_in_tree():
		queue_redraw()


func _posicion(p: Vector2, area: Rect2) -> Vector2:
	var uv := ((p - _origen) / _extension).clamp(Vector2.ZERO, Vector2.ONE)
	return area.position + uv * area.size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("142f27"))

	if _vista_mapa == null or _extension.x <= 0.0 or _extension.y <= 0.0:
		return

	var escala: float = minf(size.x / _extension.x, size.y / _extension.y)
	var dimensiones := _extension * escala
	var area := Rect2((size - dimensiones) * 0.5, dimensiones)
	draw_texture_rect(_vista_mapa.get_texture(), area, false)

	if is_instance_valid(jugador):
		var pos := _posicion(jugador.global_position, area)
		draw_circle(pos, 6.0, Color("102b25"))
		draw_circle(pos, 4.0, Color("d7f0d9"))
