extends RefCounted


static func configurar(boton: Button, texto: String, tipo: String) -> void:
	var normal := Color("255f4b")
	var hover := Color("347e62")
	var presionado := Color("194634")
	var borde := Color("8fd0a9")
	var texto_color := Color("f6fff8")

	match tipo:
		"ayuda":
			normal = Color("315b70")
			hover = Color("42758b")
			presionado = Color("234452")
			borde = Color("a6cdd9")
		"google":
			normal = Color("374e64")
			hover = Color("4a6982")
			presionado = Color("293c4e")
			borde = Color("b0c9d8")
		"registro":
			normal = Color("e6bd69")
			hover = Color("f6d68d")
			presionado = Color("bd9550")
			borde = Color("ffe6ac")
			texto_color = Color("253127")
		"volver":
			normal = Color("704b3c")
			hover = Color("93654f")
			presionado = Color("53362c")
			borde = Color("e4b49a")

	boton.text = texto
	boton.flat = false
	boton.add_theme_font_size_override("font_size", 14)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		boton.add_theme_color_override(estado, texto_color)
	boton.add_theme_color_override("font_disabled_color", Color("c3ccc6"))
	boton.add_theme_stylebox_override("normal", _estilo(normal, borde))
	boton.add_theme_stylebox_override("hover", _estilo(hover, borde))
	boton.add_theme_stylebox_override("pressed", _estilo(presionado, borde))
	boton.add_theme_stylebox_override("disabled", _estilo(Color("4a5750"), Color("78867e")))

	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.border_color = Color("fff3c9")
	foco.set_border_width_all(2)
	foco.set_corner_radius_all(9)
	boton.add_theme_stylebox_override("focus", foco)


static func _estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(9)
	estilo.content_margin_left = 8
	estilo.content_margin_right = 8
	estilo.content_margin_top = 5
	estilo.content_margin_bottom = 5
	return estilo
