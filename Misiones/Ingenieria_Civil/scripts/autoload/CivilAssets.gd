extends Node

const SPRITE_PATHS: Array[String] = [
	"res://Misiones/Ingenieria_Civil/assets/sprites/",
	"res://Misiones/Ingenieria_Civil/sprites/",
	"res://assets/sprites/",
	"res://sprites/"
]

var _cache: Dictionary = {}


func _ready() -> void:
	print("CivilAssets iniciado correctamente")


func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]

	for folder in SPRITE_PATHS:
		var path: String = folder + name + ".png"

		if ResourceLoader.exists(path):
			var resource = load(path)

			if resource is Texture2D:
				_cache[name] = resource
				print("[OK] Recurso cargado: ", name)
				return resource

	push_error("CivilAssets: No se encontró: " + name + ".png")
	return null


func has_texture(name: String) -> bool:
	return tex(name) != null


func clear_cache() -> void:
	_cache.clear()


func check_resources() -> void:
	print("===== REVISIÓN DE RECURSOS CIVIL =====")

	var files: Array[String] = [
		"player_down_0",
		"player_down_1",
		"player_down_2",
		"player_down_3",
		"player_down_4",
		"player_up_0",
		"player_up_1",
		"player_left_0",
		"player_right_0",
		"npc_prof",
		"heart",
		"heart_empty",
		"check_on",
		"check_off",
		"civil_blueprint",
		"civil_bricks",
		"civil_cement",
		"civil_concrete_mixer",
		"civil_crane",
		"civil_excavator",
		"civil_rebar",
		"civil_scaffold",
		"civil_water"
	]

	for file in files:
		if tex(file) != null:
			print("[OK] ", file)
		else:
			print("[FALTA] ", file)

	print("===== FIN DE REVISIÓN =====")
