extends Button
var item_id = -1
var destination = ""
var receiver: Callable

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_id < 0:
		return null
	var preview = Label.new()
	preview.text = text
	set_drag_preview(preview)
	return {"inventory_item":item_id}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return destination != "" and data is Dictionary and data.has("inventory_item")

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if receiver.is_valid():
		receiver.call(int(data.inventory_item),destination)
