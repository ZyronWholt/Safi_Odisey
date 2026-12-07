extends Node2D


var grid: Array = []
var theme: String = "lab"


func _draw() -> void:
	var ta: Texture2D = Assets.tex("floor_%s_a" % theme)
	var tb: Texture2D = Assets.tex("floor_%s_b" % theme)
	var tw: Texture2D = Assets.tex("wall_%s" % theme)
	var ts: Texture2D = Assets.tex("stripe")
	for r in range(grid.size()):
		var row: Array = grid[r]
		for c in range(row.size()):
			var pos: Vector2 = Vector2(c * 32, r * 32)
			var ch: String = row[c]
			if ch == "#":
				draw_texture(tw, pos)
			elif ch == ":":
				draw_texture(ts, pos)
			# El piso lo proporciona industrial_mission_bg.png.
			# Aquí solo se dibujan paredes y franjas del mapa lógico.
