extends Node
## Carga y cachea las texturas de res://Misiones/Ingenieria_Mecatronica/assets/sprites.
## Si una textura aún no fue importada por el editor, la lee directo del disco.

var _cache: Dictionary = {}


func tex(tex_name: String) -> Texture2D:
	if _cache.has(tex_name):
		return _cache[tex_name]
	var path: String = "res://Misiones/Ingenieria_Mecatronica/assets/sprites/%s.png" % tex_name
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			t = ImageTexture.create_from_image(img)
	if t == null:
		push_warning("Textura no encontrada: " + tex_name)
		t = _placeholder()
	_cache[tex_name] = t
	return t


func _placeholder() -> Texture2D:
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1, 1))
	return ImageTexture.create_from_image(img)
