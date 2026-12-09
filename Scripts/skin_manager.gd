extends Node

const DEFAULT_SKIN := "tesh"
const SKIN_ORDER := [
	"tesh",
	"administracion",
	"biologia",
	"civil",
	"gastronomia",
	"industrial",
	"mecatronica",
	"sistemas"
]
const DIRECTIONS := ["Frontal", "Espalda", "Lateral_1", "Lateral_2"]
const SKINS := {
	"tesh": {
		"name":"TESH SAFI",
		"Frontal":"res://Safis/Tesh_Safi/TESHFAFI_Frontal-Sheet.png",
		"Espalda":"res://Safis/Tesh_Safi/TESHFAFI_Espalda-Sheet.png",
		"Lateral_1":"res://Safis/Tesh_Safi/TESHFAFI_Lateral1-Sheet.png",
		"Lateral_2":"res://Safis/Tesh_Safi/TESHFAFI_Lateral2-Sheet.png"
	},
	"administracion": {
		"name":"Administración",
		"Frontal":"res://Safis/Safi_Administracion/Safi_Admin_Frontal.png",
		"Espalda":"res://Safis/Safi_Administracion/Safi_Admin_Espalda.png",
		"Lateral_1":"res://Safis/Safi_Administracion/Safi_Admin_Lateral1.png",
		"Lateral_2":"res://Safis/Safi_Administracion/Safi_Admin_Lateral2.png"
	},
	"biologia": {
		"name":"Biología",
		"Frontal":"res://Safis/Safi_Biologia/BIOSafi_Frontal-Sheet.png",
		"Espalda":"res://Safis/Safi_Biologia/BIOSafi_Espaldal-Sheet.png",
		"Lateral_1":"res://Safis/Safi_Biologia/BIOSafi_Lateral1.-Sheet.png",
		"Lateral_2":"res://Safis/Safi_Biologia/BIOSafi_Lateral2.-Sheet.png"
	},
	"civil": {
		"name":"Ingeniería Civil",
		"Frontal":"res://Safis/Safi_Civil/Safi_Civil_Frontal.png",
		"Espalda":"res://Safis/Safi_Civil/Safi_Civil_Espalda.png",
		"Lateral_1":"res://Safis/Safi_Civil/Safi_Civil_Lateral1.png",
		"Lateral_2":"res://Safis/Safi_Civil/Safi_Civil_Lateral2.png"
	},
	"gastronomia": {
		"name":"Gastronomía",
		"Frontal":"res://Safis/Safi_Gastronomia/Safi_Chef_Frontal.png",
		"Espalda":"res://Safis/Safi_Gastronomia/Safi_Chef_Espalda.png",
		"Lateral_1":"res://Safis/Safi_Gastronomia/Safi_Chef_Lateral1.png",
		"Lateral_2":"res://Safis/Safi_Gastronomia/Safi_Chef_Lateral2.png"
	},
	"industrial": {
		"name":"Ingeniería Industrial",
		"Frontal":"res://Safis/Safi_Industrial/Safi_Industrial_Frontal.png",
		"Espalda":"res://Safis/Safi_Industrial/Safi_Industrial_Espalda.png",
		"Lateral_1":"res://Safis/Safi_Industrial/Safi_Industrial_Lateral1.png",
		"Lateral_2":"res://Safis/Safi_Industrial/Safi_Industrial_Lateral2.png"
	},
	"mecatronica": {
		"name":"Ingeniería Mecatrónica",
		"Frontal":"res://Safis/Safi_Mecatronica/Safi_Meca_Frontal.png",
		"Espalda":"res://Safis/Safi_Mecatronica/Safi_Meca_Espalda.png",
		"Lateral_1":"res://Safis/Safi_Mecatronica/Safi_Meca_Lateral1.png",
		"Lateral_2":"res://Safis/Safi_Mecatronica/Safi_Meca_Lateral2.png"
	},
	"sistemas": {
		"name":"Sistemas",
		"Frontal":"res://Safis/Sist_Safi/SISTSAFI_Frontal-Sheet.png",
		"Espalda":"res://Safis/Sist_Safi/SISTSAFI_Espaldal-Sheet.png",
		"Lateral_1":"res://Safis/Sist_Safi/SISTSAFI_Lateral1-Sheet.png",
		"Lateral_2":"res://Safis/Sist_Safi/SISTSAFI_Lateral2-Sheet.png"
	}
}

signal skin_changed(skin_code: String)

var equipped_skin := DEFAULT_SKIN
var owned_skins: Array[String] = [DEFAULT_SKIN]
var catalog: Dictionary = {}

func _ready() -> void:
	SupabaseManager.logged_out.connect(_reset_session)

func load_state() -> Dictionary:
	var response: Dictionary = await SupabaseManager.get_player_skin_state()
	if not bool(response.get("ok", false)):
		return response
	return _accept_state(response)

func purchase_skin(skin_code: String) -> Dictionary:
	if not SKINS.has(skin_code) or skin_code == DEFAULT_SKIN:
		return {"ok":false, "error":"Esta skin no se puede comprar."}
	if not is_skin_available(skin_code):
		return {"ok":false, "error":"Esta skin no está disponible porque le faltan recursos gráficos."}
	if owned_skins.has(skin_code):
		return {"ok":false, "error":"Ya tienes esta skin."}
	var response: Dictionary = await SupabaseManager.purchase_player_skin(skin_code)
	if not bool(response.get("ok", false)):
		return response
	return _accept_state(response)

func equip_skin(skin_code: String) -> Dictionary:
	if not SKINS.has(skin_code):
		return {"ok":false, "error":"La skin seleccionada no existe."}
	if not is_skin_available(skin_code):
		return {"ok":false, "error":"Esta skin no está disponible porque le faltan recursos gráficos."}
	if skin_code != DEFAULT_SKIN and not owned_skins.has(skin_code):
		return {"ok":false, "error":"Debes comprar esta skin antes de equiparla."}
	var response: Dictionary = await SupabaseManager.equip_player_skin(skin_code)
	if not bool(response.get("ok", false)):
		return response
	return _accept_state(response)

func shop_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for skin_code in SKIN_ORDER:
		var details: Dictionary = SKINS[skin_code]
		var server_details: Dictionary = catalog.get(skin_code, {})
		items.append({
			"code":skin_code,
			"name":str(server_details.get("display_name", details["name"])),
			"price":int(server_details.get("price", 0)),
			"purchasable":bool(server_details.get("purchasable", false)),
			"owned":owned_skins.has(skin_code),
			"equipped":equipped_skin == skin_code,
			"available":is_skin_available(skin_code)
		})
	return items

func front_texture(skin_code: String) -> Texture2D:
	if not SKINS.has(skin_code):
		return null
	var path := str(SKINS[skin_code]["Frontal"])
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as Texture2D

func is_skin_available(skin_code: String) -> bool:
	if not SKINS.has(skin_code):
		return false
	var details: Dictionary = SKINS[skin_code]
	for direction in DIRECTIONS:
		if not ResourceLoader.exists(str(details[direction])):
			return false
	return true

func create_sprite_frames(skin_code: String = "") -> SpriteFrames:
	var selected_skin := equipped_skin if skin_code.is_empty() else skin_code
	if not is_skin_available(selected_skin):
		push_error("No se pueden cargar los recursos completos de la skin: " + selected_skin)
		return null
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var details: Dictionary = SKINS[selected_skin]
	for direction in DIRECTIONS:
		var texture := ResourceLoader.load(str(details[direction])) as Texture2D
		if texture == null or texture.get_height() < 64 or texture.get_width() < 64 or texture.get_width() % 64 != 0:
			push_error("La textura de la skin no tiene fotogramas de 64x64 válidos: " + str(details[direction]))
			return null
		frames.add_animation(direction)
		frames.set_animation_speed(direction, 8.0)
		frames.set_animation_loop(direction, true)
		for index in range(int(texture.get_width() / 64)):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(index * 64, 0, 64, 64)
			frames.add_frame(direction, atlas)
	return frames

func apply_to_sprite(sprite: AnimatedSprite2D) -> bool:
	if sprite == null:
		return false
	var frames := create_sprite_frames()
	if frames == null:
		return false
	var animation := sprite.animation
	var previous_frame := sprite.frame
	var was_playing := sprite.is_playing()
	sprite.sprite_frames = frames
	if not frames.has_animation(animation):
		animation = &"Frontal"
	sprite.animation = animation
	sprite.frame = clampi(previous_frame, 0, frames.get_frame_count(animation) - 1)
	if was_playing:
		sprite.play(animation)
	return true

func _accept_state(response: Dictionary) -> Dictionary:
	var data: Variant = response.get("data")
	if not data is Dictionary:
		return {"ok":false, "error":"Supabase devolvió el catálogo de skins en un formato inválido."}
	var catalog_rows: Variant = data.get("catalog")
	if not catalog_rows is Array:
		return {"ok":false, "error":"Supabase no devolvió el catálogo de skins."}
	var next_catalog: Dictionary = {}
	for row: Variant in catalog_rows:
		if not row is Dictionary:
			return {"ok":false, "error":"Supabase devolvió una skin inválida en el catálogo."}
		var code := str(row.get("skin_code", ""))
		if not SKINS.has(code):
			return {"ok":false, "error":"El catálogo contiene una skin desconocida: " + code}
		next_catalog[code] = row.duplicate(true)
	for code in SKIN_ORDER:
		if not next_catalog.has(code):
			return {"ok":false, "error":"Falta la skin %s en el catálogo de Supabase." % code}
	var owned_rows: Variant = data.get("owned_skins")
	if not owned_rows is Array:
		return {"ok":false, "error":"Supabase devolvió la colección de skins en un formato inválido."}
	var next_owned: Array[String] = []
	for value: Variant in owned_rows:
		var code := str(value)
		if not SKINS.has(code):
			return {"ok":false, "error":"La cuenta contiene una skin desconocida: " + code}
		if not next_owned.has(code):
			next_owned.append(code)
	if not next_owned.has(DEFAULT_SKIN):
		return {"ok":false, "error":"La skin TESH SAFI debe estar disponible en todas las cuentas."}
	var next_equipped := str(data.get("equipped_skin", ""))
	if not next_owned.has(next_equipped):
		return {"ok":false, "error":"Supabase indicó una skin equipada que la cuenta no posee."}
	if not is_skin_available(next_equipped):
		return {"ok":false, "error":"La skin equipada no tiene todos sus recursos gráficos instalados."}
	var credit_value: Variant = data.get("credits")
	if typeof(credit_value) not in [TYPE_INT, TYPE_FLOAT] or int(credit_value) < 0:
		return {"ok":false, "error":"Supabase devolvió un saldo de créditos inválido."}
	catalog = next_catalog
	owned_skins = next_owned
	equipped_skin = next_equipped
	Progreso.monedas = int(credit_value)
	skin_changed.emit(equipped_skin)
	return {"ok":true, "data":data}

func _reset_session() -> void:
	equipped_skin = DEFAULT_SKIN
	owned_skins = [DEFAULT_SKIN]
	catalog.clear()
	skin_changed.emit(equipped_skin)
