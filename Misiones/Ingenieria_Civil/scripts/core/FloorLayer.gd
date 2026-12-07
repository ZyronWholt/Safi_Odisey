
extends Node2D

var grid: Array = []
var theme: String = "lab"

const TILE_SIZE: int = 32


func _draw() -> void:
	if grid.is_empty():
		return

	var ta: Texture2D = CivilAssets.tex("floor_%s_a" % theme)
	var tb: Texture2D = CivilAssets.tex("floor_%s_b" % theme)
	var tw: Texture2D = CivilAssets.tex("wall_%s" % theme)
	var ts: Texture2D = CivilAssets.tex("stripe")

	for r in range(grid.size()):
		var row: Array = grid[r]

		for c in range(row.size()):
			var pos := Vector2(c * TILE_SIZE, r * TILE_SIZE)
			var ch: String = str(row[c])

			if ch == "#":
				draw_texture(tw, pos)
			elif ch == ":":
				draw_texture(ts, pos)
			elif (c + r) % 2 == 0:
				draw_texture(ta, pos)
			else:
				draw_texture(tb, pos)


func set_grid(new_grid: Array) -> void:
	grid = new_grid
	queue_redraw()


func set_theme(new_theme: String) -> void:
	theme = new_theme
	queue_redraw()
