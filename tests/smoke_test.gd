extends SceneTree
## Run: godot --headless --path . --script res://tests/smoke_test.gd
const GameState = preload("res://core/game_state.gd")
var failures = 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + description)
	else:
		print("PASS: " + description)

func _initialize() -> void:
	var g = GameState.new()
	g.new_game("Tester", 42)
	check(g.width == 25 and g.height == 18, "Map dimensions")
	check(g.monsters.size() == 4, "Four monsters")
	check(g.monsters.size() == 4 and g.potions.size() == 2, "Separate creature and item collections")
	check(g.monster_at(Vector2i(5, 5)) == -1, "First-room potion is not a creature")
	check(g.monster_at(Vector2i(3, 9)) >= 0, "Crypt rat starts in second room")
	check(g.visible.has(g.player.pos), "Player visible")
	check(not g.explored.has(g.exit_pos), "Distant stair hidden")
	check(g.move_player(Vector2i(1, 0)) and g.player.pos == Vector2i(4, 3) and g.turn == 1, "Move and advance turn")
	g.player.pos = Vector2i(1, 1)
	var before = g.turn
	check(not g.move_player(Vector2i(-1, 0)) and g.turn == before, "Wall blocks without consuming turn")
	g.player.pos = Vector2i(9, 3)
	check(g.move_player(Vector2i(1, 0)) and g.tile(Vector2i(10, 3)) == "." and g.player.pos == Vector2i(9, 3), "Open door without entering")
	g.new_game("Tester", 42)
	var potion_positions = g.potions.duplicate()
	g.wait_turn()
	check(g.potions == potion_positions, "Ground potions do not move on enemy turns")
	g.player.pos = Vector2i(4, 5)
	var initial_gold = g.player.gold
	var initial_xp = g.player.xp
	var initial_potions = g.player.potions
	check(g.move_player(Vector2i(1, 0)) and g.player.pos == Vector2i(5, 5), "Walk onto potion rather than attack it")
	check(g.player.potions == initial_potions + 1 and not g.potions.has(Vector2i(5, 5)), "Potion collected exactly once")
	check(g.player.gold == initial_gold and g.player.xp == initial_xp, "Potion does not grant XP or gold")
	check(g.messages.has("You collect a healing potion."), "Pickup appears in adventure log")
	g.new_game("Tester", 42)
	g.player.hp = 10
	check(g.drink_potion() and g.player.hp == 25 and g.player.potions == 1, "Healing consumes a potion")
	check(g.wait_turn() and g.turn == 2, "Wait advances time")
	g.monsters.clear()
	g.player.pos = Vector2i(20, 15)
	check(g.move_player(Vector2i(1, 0)) and g.status == "won", "Clear stair wins prototype")
	check(not g.wait_turn(), "Victory freezes simulation")
	g.new_game("Tester", 42)
	check(g.status == "playing" and g.turn == 0 and g.monsters.size() == 4, "Restart resets state")
	var m = g.monsters[0]
	m.hp = 1
	g.player.pos = m.pos + Vector2i(-1, 0)
	for i in range(20):
		if g.monster_at(m.pos) < 0:
			break
		g.attack(g.monster_at(m.pos))
	check(g.monsters.size() == 3 and g.player.xp > 0 and g.player.gold > 0, "Kill grants XP and gold")
	print("Smoke test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
