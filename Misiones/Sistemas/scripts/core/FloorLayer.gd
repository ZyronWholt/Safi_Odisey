extends Node2D


var grid: Array = []
var theme: String = "lab"


func _draw() -> void:
	var ta: Texture2D = SistemasAssets.tex("floor_%s_a" % theme)
	var tb: Texture2D = SistemasAssets.tex("floor_%s_b" % theme)
	var tw: Texture2D = SistemasAssets.tex("wall_%s" % theme)
	var ts: Texture2D = SistemasAssets.tex("stripe")
	for r in range(grid.size()):
		var row: Array = grid[r]
		for c in range(row.size()):
			var pos: Vector2 = Vector2(c * 32, r * 32)
			var ch: String = row[c]
			if ch == "#":
				draw_texture(tw, pos)
			elif ch == ":":
				draw_texture(ts, pos)
			elif (c + r) % 2 == 0:
				draw_texture(ta, pos)
			else:
				draw_texture(tb, pos)
