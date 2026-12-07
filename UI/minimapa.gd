extends Control
## Plano esquemático generado a partir de las celdas del campus, no una imagen inventada.
const PLANO = preload("res://UI/minimapa.png")
const ORIGEN := Vector2(-320,-2624)
const EXTENSION := Vector2(5440,3904)
var jugador: Node2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if visible and is_visible_in_tree(): queue_redraw()

func _posicion(p: Vector2, area: Rect2) -> Vector2:
	var uv := (p-ORIGEN)/EXTENSION
	return area.position + uv.clamp(Vector2.ZERO,Vector2.ONE)*area.size

func _draw() -> void:
	var escala: float = minf(size.x/float(PLANO.get_width()),size.y/float(PLANO.get_height()))
	var dimensiones := PLANO.get_size()*escala
	var area := Rect2((size-dimensiones)*0.5,dimensiones)
	draw_rect(Rect2(Vector2.ZERO,size),Color("18374a"))
	draw_texture_rect(PLANO,area,false)
	if is_instance_valid(jugador):
		var pos := _posicion(jugador.global_position,area)
		draw_circle(pos,5.5,Color("102538"))
		draw_circle(pos,3.6,Color("74dfc2"))
