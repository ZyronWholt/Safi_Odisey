extends RefCounted

# Paleta de cocina: crema, mostaza, jitomate, albahaca y chocolate.
const C_TEXT: Color = Color(1.0, 0.96, 0.9)
const C_ACCENT: Color = Color(1.0, 0.8, 0.27)
const C_GOOD: Color = Color(0.58, 0.92, 0.46)
const C_BAD: Color = Color(1.0, 0.46, 0.38)
const C_INFO: Color = Color(1.0, 0.74, 0.52)
const C_PANEL: Color = Color(0.17, 0.1, 0.07, 0.97)
const C_PANEL2: Color = Color(0.24, 0.15, 0.1, 0.97)
const C_BORDER: Color = Color(0.86, 0.52, 0.26)
const C_TOMATO: Color = Color(0.62, 0.17, 0.14)
const C_CREAM: Color = Color(0.97, 0.93, 0.85)
const C_WOOD: Color = Color(0.42, 0.26, 0.15)


static func label(text: String, size: int = 18, color: Color = C_TEXT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func outlined(l: Label, outline: int = 4) -> Label:
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.92))
	return l


static func wrap(l: Label, width: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.size = Vector2(width, 0)
	return l


static func rect(pos: Vector2, rect_size: Vector2, color: Color) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.position = pos
	r.size = rect_size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func box(bg: Color, border: Color, radius: int = 10, border_w: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func panel(pos: Vector2, panel_size: Vector2, bg: Color, border: Color) -> Panel:
	var p: Panel = Panel.new()
	p.position = pos
	p.size = panel_size
	p.add_theme_stylebox_override("panel", box(bg, border, 12, 3))
	return p


static func button(text: String, btn_size: Vector2 = Vector2(260, 52), font_size: int = 22) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = btn_size
	b.size = btn_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.9))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.52, 0.45))
	b.add_theme_stylebox_override("normal", box(Color(0.62, 0.17, 0.14), Color(0.95, 0.68, 0.3)))
	b.add_theme_stylebox_override("hover", box(Color(0.76, 0.24, 0.18), Color(1.0, 0.84, 0.5)))
	b.add_theme_stylebox_override("pressed", box(Color(0.48, 0.12, 0.1), Color(0.95, 0.68, 0.3)))
	b.add_theme_stylebox_override("focus", box(Color(0.76, 0.24, 0.18), Color(1.0, 0.86, 0.3), 10, 4))
	b.add_theme_stylebox_override("disabled", box(Color(0.3, 0.22, 0.18), Color(0.45, 0.35, 0.28)))
	return b


static func green_button(text: String, btn_size: Vector2 = Vector2(260, 52), font_size: int = 22) -> Button:
	var b: Button = button(text, btn_size, font_size)
	b.add_theme_stylebox_override("normal", box(Color(0.24, 0.45, 0.2), Color(0.7, 0.92, 0.45)))
	b.add_theme_stylebox_override("hover", box(Color(0.3, 0.56, 0.25), Color(0.85, 1.0, 0.6)))
	b.add_theme_stylebox_override("pressed", box(Color(0.18, 0.36, 0.15), Color(0.7, 0.92, 0.45)))
	b.add_theme_stylebox_override("focus", box(Color(0.3, 0.56, 0.25), Color(1.0, 0.86, 0.3), 10, 4))
	return b


static func danger_button(text: String, btn_size: Vector2 = Vector2(260, 52), font_size: int = 22) -> Button:
	var b: Button = button(text, btn_size, font_size)
	b.add_theme_stylebox_override("normal", box(Color(0.3, 0.16, 0.12), Color(0.95, 0.42, 0.36)))
	b.add_theme_stylebox_override("hover", box(Color(0.42, 0.2, 0.15), Color(1.0, 0.6, 0.55)))
	b.add_theme_stylebox_override("pressed", box(Color(0.24, 0.12, 0.09), Color(0.95, 0.42, 0.36)))
	b.add_theme_stylebox_override("focus", box(Color(0.42, 0.2, 0.15), Color(1.0, 0.86, 0.3), 10, 4))
	return b
