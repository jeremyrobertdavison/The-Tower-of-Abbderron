extends SceneTree
const GameState = preload("res://core/game_state.gd")
var failures = 0
func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		printerr("FAIL: " + description)

func _initialize() -> void:
	var g = GameState.new()
	g.new_game("Tester",42)
	g.monsters.clear()
	var inv = g.inventory
	check(g.player.armor == 2 and g.player.arrows == 12 and g.player.potions == 2,"Starter loadout")
	check(is_equal_approx(inv.capacity("backpack"),24.0) and is_equal_approx(inv.capacity("pouch"),3.0),"Independent capacities")
	check(g.switch_weapon() and g.player.armor == 1 and g.is_ranged(),"Equipment updates combat")
	check(g.switch_weapon() and g.player.armor == 2,"Shield restored")
	var mace: Dictionary = inv.at("ground",Vector2i(6,3))[0]
	check(not g.transfer_item(mace.id,"backpack"),"Cannot collect remote loot")
	g.player.pos = Vector2i(6,3)
	check(g.transfer_item(mace.id,"main_hand") and g.player.weapon_id == "mace","Equip ground weapon")
	check(inv.equipped("main_hand").id == mace.id,"One unique equipped item")
	check(g.transfer_item(mace.id,"ground") and g.player.weapon_id == "fists","Drop equipped item")
	check(g.transfer_item(mace.id,"backpack"),"Pick up dropped item")
	var huge = inv.create("mail","ground",20,g.player.pos)
	check(not g.transfer_item(huge,"backpack"),"Weight limit rejects overweight pickup")
	var arrow_stack = inv.create("arrow","ground",100,g.player.pos)
	check(not g.transfer_item(arrow_stack,"pouch"),"Volume limit rejects oversized stack")
	var pack_id = inv.equipped("pack").id
	check(not g.transfer_item(pack_id,"ground"),"Nonempty container cannot be removed")
	var arrow = inv.create("arrow","ground",3,g.player.pos)
	check(g.transfer_item(arrow,"backpack") and g.player.arrows == 15 and not inv.items.has(arrow),"Stack merge without duplication")
	var magic = inv.create("helm","ground",1,g.player.pos,2)
	check(not inv.items[magic].identified and g.identify_item(magic) and inv.items[magic].identified,"Identify magic")
	check(g.transfer_item(magic,"head") and g.player.armor == 5,"Magic armor bonus")
	inv.items[magic].durability = 0
	g.sync_equipment()
	check(g.player.armor == 2,"Broken armor contributes nothing")
	var cursed = inv.create("ring","ground",1,g.player.pos,1,true)
	check(g.transfer_item(cursed,"ring") and not g.transfer_item(cursed,"ground") and inv.items[cursed].identified,"Equipped curse blocks removal")
	g.new_game("Tester",42)
	var victim = g.monsters[0]
	g.reward_kill(0)
	check(not inv.at("ground",victim.pos).is_empty(),"Monster drops loot")
	g.new_game("Tester",42)
	check(inv.equipped("ring").is_empty() and g.player.armor == 2 and g.player.arrows == 12,"Restart resets inventory")
	print("Inventory test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
