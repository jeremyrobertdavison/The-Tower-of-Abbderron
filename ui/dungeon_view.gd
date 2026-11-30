extends Control
## Replaceable map presentation. The simulation does not depend on these drawings.
signal tile_clicked(position: Vector2i)
var game
var cell = 30.0
var offset = Vector2.ZERO
const INK = Color("24221e")
const GOLD = Color("d5b47b")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and game != null:
		var p = Vector2i(((event.position - offset) / cell).floor())
		if p.x >= 0 and p.y >= 0 and p.x < game.width and p.y < game.height:
			tile_clicked.emit(p)
			accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101416"))
	if game == null or game.width == 0:
		return
	cell = maxf(1.0, floorf(minf((size.x - 16.0) / game.width, (size.y - 16.0) / game.height)))
	offset = ((size - Vector2(game.width, game.height) * cell) / 2.0).floor()
	for y in range(game.height):
		for x in range(game.width):
			var p = Vector2i(x, y)
			var r = Rect2(offset + Vector2(p) * cell, Vector2.ONE * cell)
			if not game.explored.has(p):
				continue
			var k = (x * 23 + y * 37) % 5
			var t = game.tile(p)
			if t == "#":
				draw_rect(r, Color("414846").lightened(k * 0.025))
				draw_rect(r.grow(-1), Color("343b39").lightened(k * 0.024), false, 1.0)
				draw_line(r.position + Vector2(0, cell * 0.53), r.position + Vector2(cell, cell * 0.53), Color("252e2d"), 1.5)
				draw_line(r.position + Vector2(cell * 0.42, 0), r.position + Vector2(cell * 0.42, cell * 0.53), Color("252e2d"), 1.0)
			else:
				draw_rect(r, Color("726858").lightened(k * 0.024))
				draw_rect(r.grow(-0.8), Color("9b8b71"), false, 0.8)
				draw_line(r.position + Vector2(cell * 0.12, cell * 0.78), r.position + Vector2(cell * 0.53, cell * 0.91), Color("625b50"), 1.0)
				if t == "+":
					draw_rect(r.grow(-cell * 0.10), Color("62462f"))
					for i in range(1, 4):
						var px = r.position.x + cell * i / 4.0
						draw_line(Vector2(px, r.position.y + 3), Vector2(px, r.end.y - 3), Color("382a22"), 1.5)
					draw_circle(r.position + Vector2(cell * 0.76, cell * 0.53), cell * 0.06, GOLD)
				elif t == ">":
					draw_rect(r.grow(-2), Color("353934"))
					for i in range(5):
						draw_rect(Rect2(r.position + Vector2(3 + i, 4 + i * cell * 0.15), Vector2(cell - 6 - 2 * i, cell * 0.12)), GOLD.darkened(i * 0.09))
			if not game.visible.has(p):
				draw_rect(r, Color(0.035, 0.045, 0.05, 0.66))
	for p in game.potions:
		if game.visible.has(p):
			var c = center(p)
			draw_circle(c + Vector2(0, cell * 0.08), cell * 0.22, Color("9f4441"))
			draw_rect(Rect2(c + Vector2(-cell * 0.07, -cell * 0.24), Vector2(cell * 0.14, cell * 0.19)), GOLD)
			draw_circle(c + Vector2(-cell * 0.07, 0), cell * 0.045, Color("f6c9a3"))
	for m in game.monsters:
		if game.visible.has(m.pos):
			draw_creature(m)
	draw_hero(center(game.player.pos))

func center(p: Vector2i) -> Vector2:
	return offset + (Vector2(p) + Vector2(0.5, 0.5)) * cell

func poly(points: Array, color: Color, c: Vector2) -> void:
	var arr = PackedVector2Array()
	for point in points:
		arr.append(c + point * cell)
	draw_colored_polygon(arr, color)

func draw_hero(c: Vector2) -> void:
	draw_circle(c + Vector2(0, cell * 0.15), cell * 0.39, Color(0.1, 0.1, 0.08, 0.7))
	draw_arc(c, cell * 0.44, 0, TAU, 32, GOLD, 1.5, true)
	poly([Vector2(0,-0.3),Vector2(-0.27,0.31),Vector2(0.28,0.31)], Color("48686b"), c)
	poly([Vector2(0,-0.15),Vector2(-0.17,0.17),Vector2(0.17,0.17)], Color("b5b1a0"), c)
	draw_circle(c + Vector2(0, -cell * 0.23), cell * 0.15, Color("d9b48c"))
	draw_arc(c + Vector2(0, -cell * 0.23), cell * 0.16, PI, TAU, 12, Color("b8bdba"), 3.0, true)
	draw_line(c + Vector2(cell * 0.25, cell * 0.21), c + Vector2(cell * 0.37, -cell * 0.25), Color("d8ded8"), 2.5, true)
	draw_line(c + Vector2(cell * 0.17, cell * 0.09), c + Vector2(cell * 0.35, cell * 0.14), GOLD, 2.0, true)
	draw_circle(c + Vector2(-cell * 0.24, cell * 0.05), cell * 0.14, Color("62482f"))
	draw_arc(c + Vector2(-cell * 0.24, cell * 0.05), cell * 0.13, 0, TAU, 16, GOLD, 1.0, true)

func draw_creature(m: Dictionary) -> void:
	var c = center(m.pos)
	draw_circle(c + Vector2(0, cell * 0.12), cell * 0.33, Color(0.1, 0.08, 0.08, 0.6))
	if m.name == "Crypt rat":
		draw_circle(c, cell * 0.23, Color("766052"))
		draw_circle(c + Vector2(cell * 0.17, -cell * 0.09), cell * 0.14, Color("9b7b64"))
		draw_circle(c + Vector2(cell * 0.16, -cell * 0.21), cell * 0.07, Color("a98a79"))
		draw_line(c - Vector2(cell * 0.12, 0), c + Vector2(-cell * 0.38, cell * 0.18), Color("ba9781"), 2.0, true)
	else:
		var bone = Color("d7cfb5") if m.name == "Skeleton" else Color("a6af8f")
		if m.name == "Grave sentinel":
			poly([Vector2(0,-0.38),Vector2(-0.33,0.31),Vector2(0.33,0.31)], Color("723f43"), c)
		draw_circle(c + Vector2(0,-cell*0.2), cell*0.16, bone)
		for x in [-0.06, 0.06]:
			draw_circle(c + Vector2(x,-0.22)*cell, cell*0.035, INK)
		draw_line(c + Vector2(0,-0.06)*cell, c + Vector2(0,0.19)*cell, bone, 2.0, true)
		for y in [0.0,0.08,0.15]:
			draw_line(c+Vector2(-0.12,y)*cell,c+Vector2(0.12,y)*cell,bone,2.0,true)
		for x in [-0.2,0.2]:
			draw_line(c+Vector2(0,0.17)*cell,c+Vector2(x,0.32)*cell,bone,2.0,true)
			draw_line(c+Vector2(0,-0.02)*cell,c+Vector2(x,0.12)*cell,bone,2.0,true)
	var bar = Rect2(c + Vector2(-0.33, 0.39)*cell, Vector2(0.66, 0.065)*cell)
	draw_rect(bar, Color("40292a"))
	bar.size.x *= float(m.hp) / float(m.max_hp)
	draw_rect(bar, Color("b75a50"))
