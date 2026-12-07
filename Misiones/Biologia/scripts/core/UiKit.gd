extends RefCounted
## Utilidades para construir interfaz por código.

const C_TEXT: Color = Color(0.91, 0.95, 1.0)
const C_ACCENT: Color = Color(1.0, 0.82, 0.25)
const C_GOOD: Color = Color(0.45, 0.95, 0.55)
const C_BAD: Color = Color(1.0, 0.42, 0.38)
const C_INFO: Color = Color(0.5, 0.82, 1.0)
const C_PANEL: Color = Color(0.06, 0.09, 0.17, 0.97)
const C_BORDER: Color = Color(0.36, 0.7, 1.0)
const DESIGN_SIZE: Vector2 = Vector2(1280.0, 720.0)


static func design_scale(viewport_size: Vector2) -> float:
	return minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y)


static func fit_design_canvas(control: Control) -> void:
	var viewport_size: Vector2 = control.get_viewport_rect().size
	var scale_factor: float = design_scale(viewport_size)
	control.position = (viewport_size - DESIGN_SIZE * scale_factor) / 2.0
	control.size = DESIGN_SIZE
	control.scale = Vector2.ONE * scale_factor


static func label(text: String, size: int = 18, color: Color = Color(0.91, 0.95, 1.0)) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func outlined(l: Label, outline: int = 4) -> Label:
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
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


static func box(bg: Color, border: Color, radius: int = 8, border_w: int = 2) -> StyleBoxFlat:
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
	p.add_theme_stylebox_override("panel", box(bg, border))
	return p


static func button(text: String, btn_size: Vector2 = Vector2(260, 52), font_size: int = 22) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = btn_size
	b.size = btn_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.65))
	b.add_theme_stylebox_override("normal", box(Color(0.14, 0.25, 0.42), Color(0.37, 0.7, 1.0)))
	b.add_theme_stylebox_override("hover", box(Color(0.19, 0.33, 0.56), Color(0.62, 0.83, 1.0)))
	b.add_theme_stylebox_override("pressed", box(Color(0.1, 0.18, 0.31), Color(0.37, 0.7, 1.0)))
	b.add_theme_stylebox_override("focus", box(Color(0.19, 0.33, 0.56), Color(1.0, 0.82, 0.25), 8, 3))
	b.add_theme_stylebox_override("disabled", box(Color(0.15, 0.19, 0.26), Color(0.23, 0.28, 0.37)))
	return b


static func danger_button(text: String, btn_size: Vector2 = Vector2(260, 52), font_size: int = 22) -> Button:
	var b: Button = button(text, btn_size, font_size)
	b.add_theme_stylebox_override("normal", box(Color(0.42, 0.13, 0.15), Color(0.95, 0.4, 0.38)))
	b.add_theme_stylebox_override("hover", box(Color(0.55, 0.17, 0.2), Color(1.0, 0.6, 0.55)))
	b.add_theme_stylebox_override("pressed", box(Color(0.32, 0.09, 0.11), Color(0.95, 0.4, 0.38)))
	b.add_theme_stylebox_override("focus", box(Color(0.55, 0.17, 0.2), Color(1.0, 0.82, 0.25), 8, 3))
	return b
