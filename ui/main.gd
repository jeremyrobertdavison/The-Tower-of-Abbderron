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
var trial_status: Label
var theme_main: Theme
var log_panel: PanelContainer
var map_panel: PanelContainer
var weapon_button: Button
var points_label: Label
var attribute_buttons: Dictionary = {}
const InventoryWindow = preload("res://ui/inventory_window.gd")
var inventory_window
var inventory_button: Button

func _ready() -> void:
	build_interface()
	game.new_game()
	map_view.game = game
	inventory_window = InventoryWindow.new()
	inventory_window.game = game
	inventory_window.changed = refresh
	inventory_window.visible = false
	add_child(inventory_window)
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
	map_panel = PanelContainer.new()
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(map_panel)
	map_view = DungeonView.new()
	map_view.custom_minimum_size = Vector2(240, 220)
	map_panel.add_child(map_view)
	map_view.tile_clicked.connect(on_tile_clicked)
	log_panel = PanelContainer.new()
	log_panel.custom_minimum_size.y = 210
	left.add_child(log_panel)
	var log_box = VBoxContainer.new()
	log_panel.add_child(log_box)
	add_label(log_box, "ADVENTURE LOG", 14, Color("d5b47b"))
	activity = RichTextLabel.new()
	activity.size_flags_vertical = Control.SIZE_EXPAND_FILL
	activity.scroll_active = true
	activity.scroll_following = true
	activity.fit_content = false
	activity.custom_minimum_size.y = 150
	activity.add_theme_font_size_override("normal_font_size", 15)
	log_box.add_child(activity)
	var side = PanelContainer.new()
	side.custom_minimum_size.x = 320
	columns.add_child(side)
	var side_layout = VBoxContainer.new()
	side_layout.add_theme_constant_override("separation", 8)
	side.add_child(side_layout)
	# Keep restart outside the scrolling character sheet so it can never be clipped.
	restart_button = Button.new()
	restart_button.text = "Restart trial"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(restart)
	side_layout.add_child(restart_button)
	trial_status = Label.new()
	trial_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trial_status.add_theme_color_override("font_color", Color("e6c384"))
	side_layout.add_child(trial_status)
	weapon_button = Button.new()
	weapon_button.focus_mode = Control.FOCUS_NONE
	weapon_button.pressed.connect(on_weapon_pressed)
	side_layout.add_child(weapon_button)
	inventory_button = Button.new()
	inventory_button.text = "Inventory [I]"
	inventory_button.focus_mode = Control.FOCUS_NONE
	inventory_button.pressed.connect(open_inventory)
	side_layout.add_child(inventory_button)
	var sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_layout.add_child(sheet_scroll)
	var sheet = VBoxContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation", 5)
	sheet_scroll.add_child(sheet)
	add_label(sheet, "CHARACTER", 18, Color("d5b47b"))
	stats = Label.new()
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(stats)
	points_label = Label.new()
	sheet.add_child(points_label)
	var upgrades = GridContainer.new()
	upgrades.columns = 2
	sheet.add_child(upgrades)
	for stat in ["strength", "dexterity", "constitution", "intelligence"]:
		var btn = Button.new()
		btn.text = "+ " + str(stat).substr(0, 3).capitalize()
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(on_attribute_pressed.bind(stat))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrades.add_child(btn)
		attribute_buttons[stat] = btn
	hp = make_bar(sheet, "HEALTH", "a64c43")
	mana = make_bar(sheet, "MANA", "567c9b")
	equipment = Label.new()
	equipment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	add_label(sheet, "NEXT TRIAL NAME (OPTIONAL)", 13, Color("d5b47b"))
	name_input = LineEdit.new()
	name_input.placeholder_text = "Adventurer"
	name_input.max_length = 32
	sheet.add_child(name_input)
	add_label(root, "Arrows / numpad / WASD + QEZC: move or attack  |  Click tile / bow target  |  B: weapon  |  I: inventory  |  H: potion  |  Space: wait  |  R: retry after trial", 13, Color("b3b3a0"))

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
	var background = panel_style("131918", "514a3b")
	background.content_margin_top = 0
	background.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", background)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(color)
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	parent.add_child(bar)
	return bar

func restart() -> void:
	var hero_name = name_input.text.strip_edges()
	game.new_game(hero_name if not hero_name.is_empty() else str(game.player.name))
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
	var weapon: Dictionary = game.weapons[p.weapon_id]
	var inv = game.inventory
	var held = inv.equipped("main_hand")
	var shield = "Shield stowed" if held.get("two_handed",false) and p.weapon_id != "fists" else inv.name_of(inv.equipped("off_hand"))
	var effects: Array[String] = []
	for kind in p.conditions:
		effects.append("%s (%d)" % [str(kind).capitalize(), p.conditions[kind]])
	equipment.text = "HP: %d / %d     Mana: %d / %d\n\nCOMBAT\nArmor: %d damage reduction\nEvasion: %d\nSpeed: %d\nConditions: %s\n\nEQUIPMENT\nMain hand: %s (%dd%d %s)\nOff hand: %s\nArmor: %s\nArrows: %d\n\nGold: %d     Potions: %d\nCreatures remaining: %d" % [p.hp, p.max_hp, p.mana, p.max_mana, p.armor, int(p.evasion) + GameState.Combat.modifier(int(p.dexterity)) * 3, p.speed, ", ".join(PackedStringArray(effects)) if not effects.is_empty() else "None", weapon.name, weapon.dice, weapon.sides, weapon.type, shield, inv.name_of(inv.equipped("body")), p.arrows, p.gold, p.potions, game.monsters.size()]
	weapon_button.text = "Equip sword [B]" if game.is_ranged() else "Equip bow [B] (%d arrows)" % p.arrows
	inventory_button.text = "Inventory [I] — %.1f / %.1f kg" % [inv.weight(),inv.limit(int(p.strength))]
	inventory_button.disabled = game.status != "playing"
	weapon_button.disabled = game.status != "playing"
	weapon_button.tooltip_text = "Switching weapons uses a turn. With bow equipped, click a visible enemy within six tiles."
	points_label.text = "Attribute points: %d" % p.attribute_points
	for btn in attribute_buttons.values():
		btn.disabled = game.status != "playing" or p.attribute_points <= 0
	potion_button.text = "Drink potion [H] (%d)" % p.potions
	potion_button.disabled = game.status != "playing" or p.potions == 0 or p.hp == p.max_hp
	wait_button.disabled = game.status != "playing"
	trial_status.text = "TRIAL COMPLETE — Prototype cleared." if game.status == "won" else ("YOU HAVE FALLEN — Restart to try again." if game.status == "dead" else "Objective: defeat all creatures and reach the stair.")
	restart_button.text = "Restart trial [R]" if game.status != "playing" else "Restart trial"
	activity.text = "\n".join(PackedStringArray(game.messages))
	# RichTextLabel calculates its line layout after a refresh. Scroll after that.
	call_deferred("scroll_log_to_end")
	map_view.queue_redraw()

func scroll_log_to_end() -> void:
	activity.scroll_to_line(maxi(0, activity.get_line_count() - 1))

func open_inventory() -> void:
	if game.status == "playing":
		inventory_window.open_inventory()

func on_weapon_pressed() -> void:
	game.switch_weapon()
	refresh()

func on_attribute_pressed(stat: String) -> void:
	game.spend_attribute(stat)
	refresh()

func on_potion_pressed() -> void:
	game.drink_potion()
	refresh()

func on_wait_pressed() -> void:
	game.wait_turn()
	refresh()

func on_tile_clicked(p: Vector2i) -> void:
	name_input.release_focus()
	if game.is_ranged() and game.monster_at(p) >= 0:
		if game.shoot_at(p):
			refresh()
		return
	var d: Vector2i = p - game.player.pos
	if d in GameState.DIRECTIONS and game.move_player(d):
		refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or name_input.has_focus():
		return
	var delta = Vector2i.ZERO
	match event.keycode:
		KEY_R:
			if game.status != "playing":
				restart()
				get_viewport().set_input_as_handled()
			return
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
		KEY_I:
			open_inventory()
			get_viewport().set_input_as_handled()
			return
		KEY_B:
			on_weapon_pressed()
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
