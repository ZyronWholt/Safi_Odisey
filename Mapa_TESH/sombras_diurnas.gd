extends Node2D

const SOMBRA_SHADER = preload("res://Mapa_TESH/sombra_diurna.gdshader")
const DESPLAZAMIENTO := Vector2(13, 14)


func _ready() -> void:
	var campus := get_parent().get_parent()
	var material_sombra := ShaderMaterial.new()
	material_sombra.shader = SOMBRA_SHADER

	for ruta in [
		"Node2D/Capa_Edificios",
		"Objetos_YSort#Naturaleza_Base",
		"Objetos_YSort/Naturaleza"
	]:
		var capa := campus.get_node_or_null(ruta) as TileMapLayer
		if capa == null:
			push_warning("No se encontró la capa para la sombra diurna: " + ruta)
			continue

		var sombra := capa.duplicate(0) as TileMapLayer
		if sombra == null:
			push_warning("No se pudo crear la sombra diurna de: " + ruta)
			continue

		sombra.name = "Sombra_" + capa.name
		sombra.collision_enabled = false
		sombra.navigation_enabled = false
		sombra.occlusion_enabled = false
		sombra.y_sort_enabled = false
		sombra.material = material_sombra
		sombra.use_parent_material = false
		sombra.transform = global_transform.affine_inverse() * capa.global_transform
		sombra.position += DESPLAZAMIENTO
		add_child(sombra)
