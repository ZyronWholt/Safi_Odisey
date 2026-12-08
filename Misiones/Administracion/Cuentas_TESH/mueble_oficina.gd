extends Node2D
## Mobiliario de la oficina dibujado a píxel; sus cuerpos físicos los crea la escena.
var tipo: String = "mesa"
var acento: Color = Color("b99a54")
var documentos: int = 1
var revisados: int = 0
var activo: bool = false
var pulso: float = 0.0
var indicador_desplazamiento: Vector2 = Vector2(0,-168)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _rect(x: float, y: float, w: float, h: float, c: String) -> void:
	draw_rect(Rect2(x,y,w,h), Color(c))

func _draw() -> void:
	match tipo:
		"archivo": _archivo()
		"silla": _silla()
		_:
			var ancho: float = 214.0
			if tipo == "recepcion": ancho = 300.0
			elif tipo == "pc" or tipo == "cierre": ancho = 258.0
			_escritorio(ancho)
			if tipo == "mesa":
				for i in range(documentos):
					_carpeta(Vector2(-72 + i * 55,-91 + (i % 2) * 8), i < revisados)
				_lapicero(Vector2(79,-78))
			elif tipo == "pc":
				_computadora()
				_carpeta(Vector2(61,-88),false)
			elif tipo == "recepcion":
				_libro(Vector2(-118,-83),Color("5c7658"))
				_carpeta(Vector2(-18,-77),true)
				_lampara(Vector2(111,-94))
			elif tipo == "cierre":
				_libro(Vector2(-85,-94),Color("5b7162"))
				_calculadora(Vector2(65,-84))
				_lapicero(Vector2(106,-86))
	if activo:
		draw_set_transform(indicador_desplazamiento)
		draw_rect(Rect2(-26,0,52,32),Color("1b3734"))
		draw_rect(Rect2(-26,0,52,32),Color("dbc38f"),false,2)
		draw_string(ThemeDB.fallback_font,Vector2(-6,23),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("fff3d4"))
		draw_set_transform(Vector2.ZERO)

func _escritorio(ancho: float) -> void:
	var izq: float = -ancho / 2.0
	_rect(izq-7,-58,ancho+18,69,"33282455")
	_rect(izq+6,-65,18,73,"342a26")
	_rect(-izq-24,-65,18,73,"342a26")
	_rect(izq+11,-60,6,63,"7e5336")
	_rect(-izq-20,-60,6,63,"7e5336")
	_rect(izq,-81,ancho,70,"3a2b25")
	_rect(izq+4,-76,ancho-8,59,"805338")
	_rect(izq+9,-70,ancho-18,10,"9e6e46")
	_rect(izq+13,-53,ancho-26,3,"603b29")
	_rect(izq+13,-31,ancho-26,3,"603b29")
	for x in range(3):
		_rect(izq+30+x*(ancho-70)/3.0,-46,24,5,"c49b56")
		_rect(izq+30+x*(ancho-70)/3.0,-41,24,2,"4c3826")
	_rect(izq-7,-114,ancho+14,42,"3c2c26")
	_rect(izq-3,-111,ancho+6,32,"a87b51")
	_rect(izq,-108,ancho,5,"cfaa73")
	_rect(izq,-84,ancho,5,"6f4a33")
	for x in range(8):
		var gx: float = izq+8+x*(ancho-24)/8.0
		_rect(gx,-99,18+(x%3)*6,2,"956745")
		_rect(gx+5,-91,11+(x%2)*9,1,"bb8e5b")

func _carpeta(p: Vector2, completa: bool) -> void:
	draw_rect(Rect2(p+Vector2(-2,4),Vector2(43,35)),Color("392d2766"))
	draw_rect(Rect2(p+Vector2(0,-5),Vector2(17,7)),acento.darkened(0.18))
	draw_rect(Rect2(p,Vector2(41,32)),acento.darkened(0.2))
	draw_rect(Rect2(p+Vector2(2,2),Vector2(37,26)),acento)
	draw_rect(Rect2(p+Vector2(8,-3),Vector2(26,23)),Color("ece4c9"))
	for j in range(3):
		draw_rect(Rect2(p+Vector2(12,3+j*5),Vector2(17-j*2,2)),Color("918574"))
	if completa:
		draw_rect(Rect2(p+Vector2(25,18),Vector2(14,12)),Color("347661"))
		draw_line(p+Vector2(28,23),p+Vector2(31,26),Color("f4efcf"),2)
		draw_line(p+Vector2(31,26),p+Vector2(37,20),Color("f4efcf"),2)

func _libro(p: Vector2, color: Color) -> void:
	draw_rect(Rect2(p+Vector2(0,2),Vector2(80,40)),Color("342c28"))
	draw_rect(Rect2(p,Vector2(80,34)),color)
	draw_rect(Rect2(p+Vector2(5,-4),Vector2(33,30)),Color("f0e9d2"))
	draw_rect(Rect2(p+Vector2(42,-4),Vector2(33,30)),Color("e4ddc3"))
	for j in range(4):
		draw_rect(Rect2(p+Vector2(11,2+j*5),Vector2(22,1)),Color("a89d82"))
		draw_rect(Rect2(p+Vector2(48,2+j*5),Vector2(22,1)),Color("a89d82"))
	draw_rect(Rect2(p+Vector2(39,-4),Vector2(2,35)),Color("a99c7c"))

func _lapicero(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(0,-15),Vector2(3,20)),Color("b18e4d"))
	draw_rect(Rect2(p+Vector2(5,-19),Vector2(3,24)),Color("253e40"))
	draw_rect(Rect2(p+Vector2(-3,-1),Vector2(15,17)),Color("4b6558"))
	draw_rect(Rect2(p+Vector2(0,2),Vector2(3,12)),Color("7b9480"))

func _computadora() -> void:
	_rect(-82,-164,115,70,"242b2c")
	_rect(-78,-160,107,59,"526966")
	_rect(-74,-156,99,51,"b3d6b4")
	_rect(-74,-156,99,8,"315c54")
	for i in range(4):
		_rect(-68,-142+i*9,76,2,"79a18b")
		_rect(-68,-139+i*9,33,1,"d0e1bd")
	_rect(-30,-99,15,17,"303d3b")
	_rect(-49,-83,53,6,"303d3b")
	_rect(-77,-77,104,20,"354541")
	_rect(-73,-74,96,13,"a0aba0")
	for x in range(12):
		_rect(-70+x*7,-72,4,3,"667367")
		_rect(-70+x*7,-67,4,3,"667367")
	_rect(35,-73,11,15,"c1c6b2")

func _calculadora(p: Vector2) -> void:
	draw_rect(Rect2(p,Vector2(30,43)),Color("283b39"))
	draw_rect(Rect2(p+Vector2(3,3),Vector2(24,10)),Color("c4d2ab"))
	for y in range(4):
		for x in range(3):
			draw_rect(Rect2(p+Vector2(4+x*8,18+y*6),Vector2(5,4)),Color("97a294") if x<2 else Color("c09e5d"))

func _lampara(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(-16,0),Vector2(33,7)),Color("b58d4a"))
	draw_rect(Rect2(p+Vector2(-3,-48),Vector2(6,49)),Color("a58046"))
	draw_rect(Rect2(p+Vector2(-27,-63),Vector2(54,19)),Color("315d49"))
	draw_rect(Rect2(p+Vector2(-22,-67),Vector2(44,8)),Color("547c57"))
	draw_rect(Rect2(p+Vector2(-28,-46),Vector2(56,4)),Color("cba660"))

func _archivo() -> void:
	_rect(-73,-52,151,59,"30272155")
	_rect(-69,-174,138,176,"302b26")
	_rect(-65,-170,130,166,"56645b")
	_rect(-65,-170,130,8,"91a08a")
	for i in range(4):
		_rect(-60,-156+i*39,120,33,"35483f")
		_rect(-57,-153+i*39,114,27,"687969")
		_rect(-23,-146+i*39,46,11,"b9ac83")
		_rect(-18,-143+i*39,36,5,"e7ddbd")
		_rect(-13,-129+i*39,26,3,"273e34")
	_rect(-60,-2,10,9,"302b26")
	_rect(50,-2,10,9,"302b26")

func _silla() -> void:
	_rect(-32,-17,64,26,"332b2555")
	_rect(-26,-62,52,55,"2c3933")
	_rect(-22,-58,44,40,"5c7562")
	_rect(-19,-55,38,4,"8d9b76")
	_rect(-29,-20,58,24,"374b3d")
	_rect(-26,-20,52,17,"6c8769")
	_rect(-22,2,6,15,"47372a")
	_rect(16,2,6,15,"47372a")
