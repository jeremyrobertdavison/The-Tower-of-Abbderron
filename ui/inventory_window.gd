extends Window
const ItemButton = preload("res://ui/item_button.gd")
const EquipmentDoll = preload("res://ui/equipment_doll.gd")
const SLOT_LABELS = {"head":"Head", "main_hand":"Main hand", "hands":"Hands", "ring":"Ring", "feet":"Feet", "pack":"Backpack", "body":"Body", "off_hand":"Off hand", "belt":"Belt pouch"}
var equipment_doll
var game
var changed: Callable
var selected = -1
var contents: HBoxContainer
var summary: Label
var details: Label
var action_row: HBoxContainer
var feedback: Label

func _ready() -> void:
	title = "Inventory & Equipment"
	size = Vector2i(1160,700)
	min_size = Vector2i(960,620)
	transient = true
	exclusive = true
	close_requested.connect(hide)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,12)
	var root = VBoxContainer.new()
	margin.add_child(root)
	summary = Label.new()
	root.add_child(summary)
	var hint = Label.new()
	hint.text = "Drag items onto a slot or container, or select an item and use the buttons below. Each action uses a turn."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)
	contents = HBoxContainer.new()
	contents.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(contents)
	details = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size.y = 74
	root.add_child(details)
	action_row = HBoxContainer.new()
	root.add_child(action_row)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.add_theme_color_override("font_color",Color("d5b47b"))
	root.add_child(feedback)
	var close = Button.new()
	close.text = "Close [Esc]"
	close.pressed.connect(hide)
	root.add_child(close)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_I]:
		hide()
		get_viewport().set_input_as_handled()

func open_inventory() -> void:
	selected = -1
	feedback.text = ""
	rebuild()
	popup_centered(Vector2i(1160,700))

func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func make_column(caption: String) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_child(panel)
	var column = VBoxContainer.new()
	panel.add_child(column)
	var label = Label.new()
	label.text = caption
	label.add_theme_color_override("font_color",Color("d5b47b"))
	column.add_child(label)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list

func make_item(parent: Control, item: Dictionary, prefix: String, dest: String = "", paper_slot: bool = false) -> Button:
	var b = ItemButton.new()
	b.destination = dest
	b.receiver = move_item
	b.text = prefix + game.inventory.name_of(item)
	if not item.is_empty():
		b.item_id = int(item.id)
		if item.count > 1:
			b.text += " ×%d" % item.count
		b.pressed.connect(select_item.bind(int(item.id)))
		if selected == int(item.id):
			b.modulate = Color("d5b47b")
	else:
		b.pressed.connect(move_selected.bind(dest))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size.y = 32
	b.tooltip_text = b.text
	if paper_slot:
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 14)
		parent.call("add_slot", dest, b)
		# Use compact padding to fit both the slot label and item name.
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style = b.get_theme_stylebox(state).duplicate()
			style.content_margin_left = 5
			style.content_margin_right = 5
			style.content_margin_top = 3
			style.content_margin_bottom = 3
			b.add_theme_stylebox_override(state, style)
		if item.is_empty():
			b.add_theme_color_override("font_color", Color("b1b4a8"))
	else:
		parent.add_child(b)
	return b

func make_target(parent: Control, caption: String, dest: String) -> void:
	var b = ItemButton.new()
	b.text = caption
	b.destination = dest
	b.receiver = move_item
	b.pressed.connect(move_selected.bind(dest))
	parent.add_child(b)

func rebuild() -> void:
	if game == null:
		return
	clear_children(contents)
	clear_children(action_row)
	var inv = game.inventory
	if not inv.items.has(selected):
		selected = -1
	summary.text = "Weight %.2f / %.2f kg   |   Backpack %.2f / %.2f L   |   Pouch %.2f / %.2f L   |   Gold %d" % [inv.weight(),inv.limit(int(game.player.strength)),inv.volume("backpack"),inv.capacity("backpack"),inv.volume("pouch"),inv.capacity("pouch"),game.player.gold]
	var equip_panel = PanelContainer.new()
	equip_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_panel.size_flags_stretch_ratio = 2.0
	contents.add_child(equip_panel)
	var equip = VBoxContainer.new()
	equip_panel.add_child(equip)
	var equip_title = Label.new()
	equip_title.text = "EQUIPMENT"
	equip_title.add_theme_color_override("font_color", Color("d5b47b"))
	equip.add_child(equip_title)
	equipment_doll = EquipmentDoll.new()
	equipment_doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equip.add_child(equipment_doll)
	for slot in inv.SLOTS:
		make_item(equipment_doll, inv.equipped(slot), str(SLOT_LABELS[slot]) + "\n", slot, true)
	var pack = make_column("CONTAINERS")
	for location in inv.STORAGE:
		make_target(pack,"Move to "+location,location)
		for item in inv.at(location):
			make_item(pack,item,"",location)
	var ground = make_column("GROUND — YOUR TILE")
	make_target(ground,"Drop here","ground")
	for item in inv.at("ground",game.player.pos):
		make_item(ground,item,"")
	if selected < 0:
		details.text = "Select an item to inspect its properties."
		return
	var item: Dictionary = inv.items[selected]
	details.text = "%s | %d unit(s) | %.2f kg | %.2f L" % [inv.name_of(item),item.count,float(item.weight)*int(item.count),float(item.volume)*int(item.count)]
	if item.identified:
		details.text += " | Base value %d gold each" % item.value
	else:
		details.text += " | Magical properties unknown"
	if int(item.max_durability)>0:
		details.text += "\nDurability %d / %d" % [item.durability,item.max_durability]
	if item.has("weapon"):
		var w: Dictionary = game.base_weapons[item.weapon]
		details.text += " | %dd%d %s" % [w.dice,w.sides,w.type]
	if item.has("armor"):
		details.text += " | Base armor %d" % item.armor
	if item.has("capacity"):
		details.text += " | Capacity %.1f L" % item.capacity
	if item.has("slot"):
		add_action("Equip",move_selected.bind(str(item.slot)))
	add_action("Backpack",move_selected.bind("backpack"))
	add_action("Pouch",move_selected.bind("pouch"))
	if item.location != "ground":
		add_action("Drop",move_selected.bind("ground"))
	if not item.identified:
		add_action("Identify",identify_selected)
	if item.kind == "potion" and item.location in inv.STORAGE:
		add_action("Drink potion",drink)

func add_action(label: String, action: Callable) -> void:
	var button = Button.new()
	button.text = label
	button.disabled = game.status != "playing"
	button.pressed.connect(action)
	action_row.add_child(button)

func select_item(id: int) -> void:
	selected = id
	call_deferred("rebuild")

func move_selected(dest: String) -> void:
	if selected >= 0:
		move_item(selected,dest)

func move_item(id: int, dest: String) -> void:
	game.transfer_item(id,dest)
	selected = id
	after_action()

func identify_selected() -> void:
	game.identify_item(selected)
	after_action()

func drink() -> void:
	game.drink_potion()
	after_action()

func after_action() -> void:
	feedback.text = str(game.messages.back()) if not game.messages.is_empty() else ""
	if changed.is_valid():
		changed.call()
	if game.status != "playing":
		hide()
	else:
		call_deferred("rebuild")
