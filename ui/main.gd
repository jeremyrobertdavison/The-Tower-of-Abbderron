extends Control

const GameState = preload("res://core/game_state.gd")
const DungeonView = preload("res://ui/dungeon_view.gd")
var game = GameState.new()
var map_view
var stats: Label
var hp: ProgressBar
var mana: ProgressBar
var activity: RichTextLabel
var heading: Label
var equipment: Label
var potion_button: Button
var wait_button: Button
var restart_button: Button
var name_input: LineEdit
var result: Label
var theme_main: Theme

func _ready() -> void:
	build_interface()
	game.new_game()
	map_view.game = game
	refresh()

func panel_style(bg: String, border_color: String) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(bg)
	style.border_color = Color(border_color)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func build_interface() -> void:
	theme_main = Theme.new()
	theme_main.default_font_size = 17
	theme_main.set_color("font_color", "Label", Color("e1d9c7"))
	theme_main.set_color("default_color", "RichTextLabel", Color("ddd4bf"))
	theme_main.set_stylebox("panel", "PanelContainer", panel_style("202725", "73684f"))
	theme_main.set_stylebox("normal", "Button", panel_style("39433c", "8b795b"))
	theme_main.set_stylebox("hover", "Button", panel_style("4d594b", "d5b47b"))
	theme_main.set_stylebox("pressed", "Button", panel_style("292f2b", "d5b47b"))
	theme_main.set_stylebox("disabled", "Button", panel_style("262c29", "4e5147"))
	theme = theme_main
	var bg = ColorRect.new()
	bg.color = Color("131918")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	var root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	var header = HBoxContainer.new()
	root.add_child(header)
	var title = Label.new()
	title.text = "THE TOWER OF ABBDERRON"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("d5b47b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	heading = Label.new()
	header.add_child(heading)
	var columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	root.add_child(columns)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 9)
	columns.add_child(left)
	var map_panel = PanelContainer.new()
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(map_panel)
	map_view = DungeonView.new()
	map_view.custom_minimum_size = Vector2(300, 300)
	map_panel.add_child(map_view)
	map_view.tile_clicked.connect(on_tile_clicked)
	var log_panel = PanelContainer.new()
	log_panel.custom_minimum_size.y = 147
	left.add_child(log_panel)
	var log_box = VBoxContainer.new()
	log_panel.add_child(log_box)
	add_label(log_box, "ADVENTURE LOG", 14, Color("d5b47b"))
	activity = RichTextLabel.new()
	activity.size_flags_vertical = Control.SIZE_EXPAND_FILL
	activity.scroll_following = true
	log_box.add_child(activity)
	var side = PanelContainer.new()
	side.custom_minimum_size.x = 290
	columns.add_child(side)
	var sheet = VBoxContainer.new()
	sheet.add_theme_constant_override("separation", 7)
	side.add_child(sheet)
	add_label(sheet, "CHARACTER", 18, Color("d5b47b"))
	stats = Label.new()
	sheet.add_child(stats)
	hp = make_bar(sheet, "HEALTH", "a64c43")
	mana = make_bar(sheet, "MANA", "567c9b")
	equipment = Label.new()
	sheet.add_child(equipment)
	potion_button = Button.new()
	potion_button.focus_mode = Control.FOCUS_NONE
	potion_button.pressed.connect(on_potion_pressed)
	sheet.add_child(potion_button)
	wait_button = Button.new()
	wait_button.text = "Wait a turn [Space]"
	wait_button.focus_mode = Control.FOCUS_NONE
	wait_button.pressed.connect(on_wait_pressed)
	sheet.add_child(wait_button)
	result = Label.new()
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_color_override("font_color", Color("e6c384"))
	sheet.add_child(result)
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(spacer)
	add_label(sheet, "NEW TRIAL", 14, Color("d5b47b"))
	name_input = LineEdit.new()
	name_input.placeholder_text = "Adventurer"
	name_input.max_length = 32
	sheet.add_child(name_input)
	restart_button = Button.new()
	restart_button.text = "Begin / restart trial"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(restart)
	sheet.add_child(restart_button)
	add_label(root, "Arrow keys / numpad / WASD + QEZC: move or attack  |  Click adjacent tile  |  H: potion  |  Space: wait", 15, Color("b3b3a0"))

func add_label(parent: Control, value: String, font_size: int, color: Color) -> void:
	var l = Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)

func make_bar(parent: Control, label: String, color: String) -> ProgressBar:
	add_label(parent, label, 13, Color("b8b29e"))
	var bar = ProgressBar.new()
	bar.custom_minimum_size.y = 21
	bar.add_theme_stylebox_override("background", panel_style("131918", "514a3b"))
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(color)
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	parent.add_child(bar)
	return bar

func restart() -> void:
	var hero_name = name_input.text.strip_edges()
	game.new_game(hero_name if not hero_name.is_empty() else "Adventurer")
	name_input.release_focus()
	refresh()

func refresh() -> void:
	var p = game.player
	heading.text = "Floor 1  |  %s  |  Turn %d" % [game.title, game.turn]
	stats.text = "%s  ·  Level %d\nXP: %d / %d\n\nStrength           %d\nDexterity          %d\nConstitution    %d\nIntelligence     %d" % [p.name, p.level, p.xp, p.level * 40, p.strength, p.dexterity, p.constitution, p.intelligence]
	hp.max_value = p.max_hp
	hp.value = p.hp
	hp.tooltip_text = "%d / %d HP" % [p.hp, p.max_hp]
	mana.max_value = p.max_mana
	mana.value = p.mana
	mana.tooltip_text = "%d / %d mana" % [p.mana, p.max_mana]
	equipment.text = "HP: %d / %d     Mana: %d / %d\n\nEQUIPMENT\nMain hand: Iron sword (1d8)\nOff hand: Wooden shield (visual)\nArmor: Traveler's tunic (visual)\n\nGold: %d     Potions: %d\nCreatures remaining: %d" % [p.hp, p.max_hp, p.mana, p.max_mana, p.gold, p.potions, game.monsters.size()]
	potion_button.text = "Drink potion [H] (%d)" % p.potions
	potion_button.disabled = game.status != "playing" or p.potions == 0 or p.hp == p.max_hp
	wait_button.disabled = game.status != "playing"
	result.text = "TRIAL COMPLETE — Prototype cleared." if game.status == "won" else ("YOU HAVE FALLEN — Restart to try again." if game.status == "dead" else "Objective: defeat all creatures and reach the stair.")
	activity.clear()
	activity.add_text("\n".join(PackedStringArray(game.messages)))
	activity.scroll_to_line(maxi(0, activity.get_line_count()-1))
	map_view.queue_redraw()

func on_potion_pressed() -> void:
	game.drink_potion()
	refresh()

func on_wait_pressed() -> void:
	game.wait_turn()
	refresh()

func on_tile_clicked(p: Vector2i) -> void:
	name_input.release_focus()
	var d: Vector2i = p - game.player.pos
	if d in GameState.DIRECTIONS and game.move_player(d):
		refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or name_input.has_focus():
		return
	var delta = Vector2i.ZERO
	match event.keycode:
		KEY_UP, KEY_W, KEY_KP_8: delta = Vector2i(0,-1)
		KEY_DOWN, KEY_S, KEY_KP_2: delta = Vector2i(0,1)
		KEY_LEFT, KEY_A, KEY_KP_4: delta = Vector2i(-1,0)
		KEY_RIGHT, KEY_D, KEY_KP_6: delta = Vector2i(1,0)
		KEY_Q, KEY_KP_7: delta = Vector2i(-1,-1)
		KEY_E, KEY_KP_9: delta = Vector2i(1,-1)
		KEY_Z, KEY_KP_1: delta = Vector2i(-1,1)
		KEY_C, KEY_KP_3: delta = Vector2i(1,1)
		KEY_SPACE, KEY_KP_5:
			game.wait_turn()
			refresh()
			get_viewport().set_input_as_handled()
			return
		KEY_H:
			game.drink_potion()
			refresh()
			get_viewport().set_input_as_handled()
			return
	if delta != Vector2i.ZERO:
		if game.move_player(delta):
			refresh()
		get_viewport().set_input_as_handled()
