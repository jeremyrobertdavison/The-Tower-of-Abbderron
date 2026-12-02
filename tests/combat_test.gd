extends SceneTree
const GameState = preload("res://core/game_state.gd")
const Combat = preload("res://core/combat.gd")
var failures = 0

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	var g = GameState.new()
	g.new_game("Tester", 42)
	check(Combat.modifier(9) == -1 and Combat.modifier(14) == 2, "Attribute modifiers")
	check(Combat.damage_after_defense(8, "slashing", {"armor": 2}) == 6, "Physical armor absorbs damage")
	check(Combat.damage_after_defense(8, "fire", {"armor": 2}) == 8, "Fire bypasses physical armor")
	check(Combat.damage_after_defense(9, "piercing", {"armor": 1, "resistances": {"piercing": 50}}) == 4, "Armor then resistance")
	check(Combat.damage_after_defense(8, "bludgeoning", {"resistances": {"bludgeoning": -25}}) == 10, "Vulnerability increases damage")
	check(Combat.damage_after_defense(8, "poison", {"resistances": {"poison": 100}}) == 0, "Immunity")
	var chance = Combat.accuracy(g.player, g.monsters[0], g.weapons.sword)
	g.player.conditions["blinded"] = 2
	check(Combat.accuracy(g.player, g.monsters[0], g.weapons.sword) == chance - 25, "Blindness reduces accuracy")
	g.player.conditions.clear()
	check(not Combat.apply_condition({"condition_resistances": {"poisoned": 100}}, "poisoned", 3, g.rng), "Condition immunity")
	g.monsters.clear()
	g.player.conditions["poisoned"] = 2
	g.wait_turn()
	check(g.player.hp == 28 and g.player.conditions.poisoned == 1, "Poison damage and duration")
	g.wait_turn()
	check(g.player.hp == 26 and not g.player.conditions.has("poisoned"), "Poison expires")
	var pos = g.player.pos
	g.player.conditions["stunned"] = 1
	g.move_player(Vector2i(1, 0))
	check(g.player.pos == pos and not g.player.conditions.has("stunned"), "Stun consumes one action without movement")
	g.new_game("Tester", 42)
	var rat = g.monsters[1]
	g.monsters.clear()
	g.monsters.append(rat)
	rat.pos = Vector2i(8, 3)
	rat.alert = true
	g.wait_turn()
	check(is_equal_approx(float(rat.energy), 20.0), "Fast creature retains extra action energy")
	g.new_game("Tester", 42)
	var skeleton = g.monsters[0]
	g.monsters.clear()
	g.monsters.append(skeleton)
	skeleton.pos = Vector2i(7, 3)
	g.update_visibility()
	check(g.switch_weapon() and g.player.weapon_id == "bow" and g.player.armor == 1, "Bow stows shield")
	var ammo = g.player.arrows
	var energy = g.elapsed_energy
	check(not g.shoot_at(Vector2i(20, 15)) and g.player.arrows == ammo, "Invalid shot costs no ammo")
	check(g.shoot_at(skeleton.pos) and g.player.arrows == ammo - 1 and g.elapsed_energy == energy + 120, "Ranged attack spends ammo and energy")
	g.new_game("Tester", 42)
	g.player.xp = 39
	g.reward_kill(0)
	check(g.player.level == 2 and g.player.attribute_points == 1, "Level grants point")
	var old_hp = g.player.max_hp
	check(g.spend_attribute("constitution") and g.player.constitution == 15 and g.player.max_hp == old_hp + 2, "Spend constitution point")
	check(not g.spend_attribute("strength"), "Cannot overspend points")
	g.new_game("Tester", 42)
	check(g.player.weapon_id == "sword" and g.player.attribute_points == 0 and g.player.conditions.is_empty() and g.elapsed_energy == 0, "Restart resets combat state")
	print("Combat test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
