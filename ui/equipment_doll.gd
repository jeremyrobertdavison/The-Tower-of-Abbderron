extends Control
## Presentation-only equipment diagram. Real ItemButtons handle selection and transfers.
const LEFT = ["head", "main_hand", "hands", "ring", "feet"]
const RIGHT = ["pack", "body", "off_hand", "belt"]
const TARGETS = {
	"head": Vector2(0.42, 0.15), "main_hand": Vector2(0.13, 0.49),
	"hands": Vector2(0.20, 0.55), "ring": Vector2(0.17, 0.58),
	"feet": Vector2(0.39, 0.94), "pack": Vector2(0.64, 0.29),
	"body": Vector2(0.58, 0.40), "off_hand": Vector2(0.87, 0.53),
	"belt": Vector2(0.64, 0.59)
}
var slots: Dictionary = {}

func _ready() -> void:
	custom_minimum_size = Vector2(440, 300)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout_slots)
	layout_slots()

func add_slot(slot: String, button: Button) -> void:
	slots[slot] = button
	button.name = "Slot_" + slot
	add_child(button)
	layout_slots()

func slot_rect(slot: String) -> Rect2:
	var left_side = slot in LEFT
	var side: Array = LEFT if left_side else RIGHT
	var row_height = (size.y - 8.0) / 5.0
	var box_width = floorf(size.x * 0.31)
	var box_height = minf(66.0, row_height - 6.0)
	var x = 2.0 if left_side else size.x - box_width - 2.0
	# Right side has four equally spaced slots, matching the reference layout.
	var center_y = 4.0 + (size.y - 8.0) * (float(side.find(slot)) + 0.5) / float(side.size())
	return Rect2(Vector2(x, center_y - box_height / 2.0), Vector2(box_width, box_height))

func layout_slots() -> void:
	if size.x < 440.0 or size.y < 300.0:
		return
	for slot in slots:
		var button: Button = slots[slot]
		var rect = slot_rect(slot)
		button.position = rect.position
		button.size = rect.size
	queue_redraw()

func figure_rect() -> Rect2:
	var w = minf(size.x * 0.35, size.y * 0.56)
	var h = minf(size.y * 0.92, w / 0.42)
	return Rect2(Vector2((size.x - w) / 2.0, (size.y - h) / 2.0), Vector2(w, h))

func point(rect: Rect2, x: float, y: float) -> Vector2:
	return rect.position + Vector2(x, y) * rect.size

func _draw() -> void:
	if size.x < 440.0 or size.y < 300.0:
		return
	var body = figure_rect()
	var silhouette = Color("85887b")
	var outline = Color("545b51")
	# Neutral silhouette: head, shoulders, arms, torso, legs and boots.
	var shape = PackedVector2Array()
	for xy in [Vector2(0.34,0.24),Vector2(0.66,0.24),Vector2(0.79,0.28),Vector2(0.97,0.52),Vector2(0.82,0.58),Vector2(0.70,0.40),Vector2(0.69,0.55),Vector2(0.76,0.64),Vector2(0.65,0.72),Vector2(0.70,0.93),Vector2(0.79,0.98),Vector2(0.53,0.98),Vector2(0.50,0.75),Vector2(0.47,0.98),Vector2(0.21,0.98),Vector2(0.30,0.93),Vector2(0.35,0.72),Vector2(0.24,0.64),Vector2(0.31,0.55),Vector2(0.30,0.40),Vector2(0.18,0.58),Vector2(0.03,0.52),Vector2(0.21,0.28)]:
		shape.append(body.position + xy * body.size)
	draw_colored_polygon(shape, silhouette)
	var closed = shape.duplicate()
	closed.append(shape[0])
	draw_polyline(closed, outline, 1.5, true)
	var head = point(body, 0.5, 0.13)
	var radius = minf(body.size.x * 0.28, body.size.y * 0.105)
	draw_circle(head, radius, silhouette, true, -1.0, true)
	draw_arc(head, radius, 0, TAU, 40, outline, 1.5, true)
	for slot in slots:
		var rect = slot_rect(slot)
		var start = Vector2(rect.end.x if slot in LEFT else rect.position.x, rect.get_center().y)
		var target = body.position + TARGETS[slot] * body.size
		draw_line(start, target, Color("b2ad94"), 1.1, true)
		draw_circle(target, 2.0, Color("d5b47b"))
