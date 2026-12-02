extends SceneTree
## Run: godot --headless --path . --resolution 1280x800 --script res://tests/ui_test.gd
var failures = 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + description)
	else:
		print("PASS: " + description)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var ui = load("res://main.tscn").instantiate()
	root.add_child(ui)
	for i in range(4):
		await process_frame
	var bounds: Rect2 = ui.get_viewport_rect()
	check(bounds.encloses(ui.restart_button.get_global_rect()), "Restart button inside viewport")
	check(bounds.encloses(ui.log_panel.get_global_rect()), "Full log panel inside viewport")
	check(ui.log_panel.size.y >= 210, "Expanded adventure log")
	check(ui.log_panel.get_global_rect().position.y >= ui.map_panel.get_global_rect().end.y, "Log located below map")
	check(ui.activity.text.contains("Death need not be the end"), "Opening log is populated")
	var before = ui.game.turn
	ui.open_inventory()
	await process_frame
	check(ui.inventory_window.visible and ui.inventory_window.summary.text.contains("Backpack"), "Inventory window opens with capacity summary")
	check(ui.game.turn == before, "Opening inventory costs no time")
	for i in range(3):
		await process_frame
	var doll = ui.inventory_window.equipment_doll
	check(doll.slots.size() == 9, "All nine paper-doll equipment slots exist")
	var slots_fit = true
	var overlap = false
	var seen_rects: Array[Rect2] = []
	for slot in ui.game.inventory.SLOTS:
		var button = doll.slots[slot]
		var rect = Rect2(button.position, button.size)
		if not Rect2(Vector2.ZERO, doll.size).encloses(rect):
			slots_fit = false
		for old in seen_rects:
			if old.intersects(rect):
				overlap = true
		seen_rects.append(rect)
		check(button.destination == slot, "Correct drop target: " + slot)
	check(slots_fit and not overlap, "All equipment slots fit without overlap")
	check(doll.slots["head"].text.contains("Empty") and doll.slots["main_hand"].text.contains("Iron sword"), "Empty and occupied slots display correctly")
	var sword_id = doll.slots["main_hand"].item_id
	check(doll.slots["head"]._can_drop_data(Vector2.ZERO, {"inventory_item": sword_id}), "Paper-doll slots receive item drags; engine validates compatibility")
	doll.slots["main_hand"].pressed.emit()
	for i in range(3):
		await process_frame
	check(ui.inventory_window.selected == sword_id and ui.inventory_window.details.text.contains("Iron sword"), "Click equipped item to inspect")
	check(ui.game.turn == before, "Inspection costs no time")
	ui.inventory_window.hide()
	await process_frame
	ui.on_wait_pressed()
	await process_frame
	check(ui.activity.text.contains("You wait."), "Log updates after a turn")
	ui.game.player.hp = 0
	ui.game.status = "dead"
	ui.refresh()
	await process_frame
	check(not ui.restart_button.disabled and bounds.encloses(ui.restart_button.get_global_rect()), "Restart remains accessible after death")
	ui.restart_button.pressed.emit()
	await process_frame
	check(ui.game.status == "playing" and ui.game.player.hp == ui.game.player.max_hp and ui.game.turn == 0, "Restart button resets dead player")
	check(not ui.activity.text.contains("You wait."), "Restart clears previous log")
	ui.queue_free()
	print("UI test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
