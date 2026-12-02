extends RefCounted
## Pure gameplay state: no rendering, input, or UI dependencies.

const DIRECTIONS = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const VISION = 7
const Combat = preload("res://core/combat.gd")
var weapons: Dictionary = {}
var base_weapons: Dictionary = {}
const Inventory = preload("res://core/inventory.gd")
var inventory = Inventory.new()
var elapsed_energy = 0
var rng = RandomNumberGenerator.new()
var tiles: Array[String] = []
var player = {}
var monsters: Array[Dictionary] = []
var potions: Array[Vector2i] = []
var visible = {}
var explored = {}
var messages: Array[String] = []
var width = 0
var height = 0
var turn = 0
var status = "playing"
var exit_pos = Vector2i.ZERO
var title = ""

func new_game(hero_name: String = "Adventurer", seed_value: int = -1) -> void:
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/prototype.json"))
	title = data.title
	tiles.clear()
	monsters.clear()
	potions.clear()
	visible.clear()
	explored.clear()
	messages.clear()
	turn = 0
	elapsed_energy = 0
	base_weapons = data.weapons
	weapons = base_weapons.duplicate(true)
	inventory.reset()
	status = "playing"
	var base = data.player
	player = {"name": hero_name, "pos": Vector2i.ZERO, "hp": int(base.hp), "max_hp": int(base.hp), "mana": int(base.mana), "max_mana": int(base.mana), "strength": int(base.strength), "dexterity": int(base.dexterity), "constitution": int(base.constitution), "intelligence": int(base.intelligence), "level": 1, "xp": 0, "potions": int(base.potions), "gold": 0}
	for key in ["armor", "evasion", "accuracy", "critical", "speed", "arrows", "resistances", "condition_resistances"]:
		player[key] = base[key] if base[key] is Dictionary else int(base[key])
	player["weapon_id"] = "sword"
	player["conditions"] = {}
	player["attribute_points"] = 0
	for pair in [["sword","main_hand"],["shield","off_hand"],["tunic","body"],["backpack","pack"],["pouch","belt"],["bow","backpack"]]:
		inventory.create(pair[0],pair[1])
	inventory.create("potion","pouch",int(base.potions))
	inventory.create("arrow","backpack",int(base.arrows))
	sync_equipment()
	height = data.map.size()
	width = data.map[0].length()
	for y in range(height):
		var row = ""
		for x in range(width):
			var c: String = data.map[y][x]
			var p = Vector2i(x, y)
			if c == "@":
				player.pos = p
			elif c == "p":
				potions.append(p)
			elif c == ">":
				exit_pos = p
			elif data.monsters.has(c):
				var m: Dictionary = data.monsters[c].duplicate(true)
				m["pos"] = p
				m["hp"] = int(m.hp)
				m["max_hp"] = m.hp
				m["alert"] = false
				m["energy"] = 0.0
				m["conditions"] = {}
				monsters.append(m)
			row += c if c in ["#", "+", ">"] else "."
		tiles.append(row)
	inventory.create("mace","ground",1,Vector2i(6,3))
	inventory.create("ring","ground",1,Vector2i(7,3),1)
	log_line("Death need not be the end of your story.")
	log_line("Press I for inventory. Stand on loot to collect it.")
	log_line("Defeat the four creatures, then reach the eastern stair.")
	update_visibility()

func tile(p: Vector2i) -> String:
	if p.x < 0 or p.y < 0 or p.x >= width or p.y >= height:
		return "#"
	return tiles[p.y][p.x]

func set_tile(p: Vector2i, value: String) -> void:
	var row = tiles[p.y]
	tiles[p.y] = row.substr(0, p.x) + value + row.substr(p.x + 1)

func passable(p: Vector2i) -> bool:
	return tile(p) not in ["#", "+"]

func diagonal_clear(a: Vector2i, b: Vector2i) -> bool:
	var d = b - a
	if absi(d.x) == 1 and absi(d.y) == 1:
		return passable(a + Vector2i(d.x, 0)) and passable(a + Vector2i(0, d.y))
	return true

func monster_at(p: Vector2i) -> int:
	for i in range(monsters.size()):
		if monsters[i].pos == p:
			return i
	return -1

func log_line(message: String) -> void:
	messages.append(message)
	if messages.size() > 100:
		messages.pop_front()

func move_player(delta: Vector2i) -> bool:
	if status != "playing" or delta not in DIRECTIONS:
		return false
	var p: Vector2i = player.pos + delta
	if not diagonal_clear(player.pos, p) or tile(p) == "#":
		return false
	if skip_if_stunned():
		return true
	var cost = 100
	if tile(p) == "+":
		set_tile(p, ".")
		log_line("You open the heavy wooden door.")
	elif monster_at(p) >= 0:
		if is_ranged():
			return shoot_at(p)
		cost = int(weapons[player.weapon_id].cost)
		attack(monster_at(p))
	else:
		player.pos = p
		if p in potions:
			var id = inventory.create("potion","ground",1,p)
			var error = inventory.transfer(id,"pouch",p,int(player.strength))
			if error != "":
				error = inventory.transfer(id,"backpack",p,int(player.strength))
			potions.erase(p)
			if error == "":
				log_line("You collect a healing potion.")
			else:
				log_line("No room for the healing potion. It remains on the floor.")
			sync_equipment()
		if not inventory.at("ground",p).is_empty():
			log_line("There is loot here. Open inventory [I] to collect it.")
		if p == exit_pos:
			if monsters.is_empty():
				turn += 1
				status = "won"
				log_line("The stair is clear. Your first trial is complete.")
				update_visibility()
				return true
			log_line("The stair is sealed until every creature falls.")
	advance_turn(cost)
	return true

func attack(index: int) -> void:
	var m = monsters[index]
	m.alert = true
	var result = Combat.resolve(player, m, weapons[player.weapon_id], rng)
	if not result.hit:
		log_line("You miss the %s (%d%% hit chance)." % [m.name, result.chance])
		return
	m.hp = maxi(0, int(m.hp) - int(result.damage))
	var held = inventory.equipped("main_hand")
	if inventory.wear(held):
		log_line("Your %s breaks!" % inventory.name_of(held))
	sync_equipment()
	log_line("You strike the %s for %d %s damage%s. (%d absorbed)" % [m.name, result.damage, result.type, " — critical!" if result.critical else "", maxi(0, int(result.raw) - int(result.damage))])
	if m.hp <= 0:
		reward_kill(index)

func reward_kill(index: int) -> void:
	var m = monsters[index]
	player.xp += int(m.xp)
	var reward = rng.randi_range(4, 12)
	player.gold += reward
	log_line("The %s falls. +%d XP, +%d gold." % [m.name, m.xp, reward])
	monsters.remove_at(index)
	var loot_id = inventory.loot(m.pos, int(player.level), rng)
	log_line("The creature drops %s." % inventory.name_of(inventory.items[loot_id]))
	while player.xp >= player.level * 40:
		player.xp -= player.level * 40
		player.level += 1
		var gain = maxi(1, 3 + Combat.modifier(int(player.constitution)))
		player.max_hp += gain
		player.hp = mini(player.max_hp, player.hp + gain)
		player.max_mana += 2
		player.mana = mini(player.max_mana, player.mana + 2)
		player.attribute_points += 1
		log_line("You reach level %d. +%d maximum HP, +2 mana, +1 attribute point." % [player.level, gain])

func spend_attribute(stat: String) -> bool:
	if status != "playing" or stat not in ["strength", "dexterity", "constitution", "intelligence"] or player.attribute_points <= 0:
		return false
	player.attribute_points -= 1
	player[stat] += 1
	if stat == "constitution":
		player.max_hp += 2
		player.hp += 2
	elif stat == "intelligence":
		player.max_mana += 2
		player.mana += 2
	sync_equipment()
	log_line("Your %s increases to %d." % [stat, player[stat]])
	return true

func is_ranged() -> bool:
	return int(weapons[player.weapon_id].range) > 1

func sync_equipment() -> void:
	weapons = base_weapons.duplicate(true)
	var held = inventory.equipped("main_hand")
	var key = str(held.get("weapon","fists"))
	if not held.is_empty() and int(held.durability) == 0:
		key = "fists"
	player.weapon_id = key
	if key != "fists":
		var weapon: Dictionary = weapons[key]
		weapon.name = inventory.name_of(held)
		weapon.bonus = int(held.magic) if not held.cursed else -1
		if int(held.durability)*2 < int(held.max_durability):
			weapon.bonus -= 1
		if int(held.durability)*4 < int(held.max_durability):
			weapon.bonus -= 1
	player.armor = 0
	for slot in ["off_hand","body","head","hands","feet","ring"]:
		if slot == "off_hand" and not held.is_empty() and held.get("two_handed",false) and key != "fists":
			continue
		var item = inventory.equipped(slot)
		if not item.is_empty():
			player.armor += inventory.effective(item,maxi(0,int(item.get("armor",0)) + (int(item.magic) if not item.cursed else -1)))
	player.potions = inventory.count("potion")
	player.arrows = inventory.count("arrow")
	player.speed = 100 if inventory.weight() <= inventory.limit(int(player.strength))*0.75 else 80

func transfer_item(id: int, dest: String) -> bool:
	if status != "playing":
		return false
	if not inventory.items.has(id):
		return false
	var item: Dictionary = inventory.items[id]
	var name = inventory.name_of(item)
	if skip_if_stunned():
		return true
	var error = inventory.transfer(id,dest,player.pos,int(player.strength))
	if error != "":
		log_line(error)
		return false
	sync_equipment()
	log_line("You move %s to %s." % [name,dest.replace("_"," ")])
	advance_turn(100)
	return true

func identify_item(id: int) -> bool:
	if status != "playing" or not inventory.items.has(id):
		return false
	var item: Dictionary = inventory.items[id]
	if item.identified or (item.location == "ground" and item.pos != player.pos):
		return false
	if skip_if_stunned():
		return true
	item.identified = true
	log_line("You identify %s." % inventory.name_of(item))
	sync_equipment()
	advance_turn(100)
	return true

func switch_weapon() -> bool:
	if status != "playing":
		return false
	var target = "sword" if is_ranged() else "bow"
	for item in inventory.items.values():
		if item.kind == target and item.location in Inventory.STORAGE and int(item.durability) > 0:
			return transfer_item(item.id,"main_hand")
	if target == "sword":
		for item in inventory.items.values():
			if item.has("weapon") and item.location in Inventory.STORAGE and int(item.durability) > 0 and int(base_weapons[item.weapon].range) == 1:
				return transfer_item(item.id,"main_hand")
	log_line("No usable %s in your containers." % target)
	return false

func shoot_at(p: Vector2i) -> bool:
	if status != "playing" or not is_ranged() or player.arrows <= 0:
		return false
	var index = monster_at(p)
	if index < 0 or not visible.has(p) or not line_of_sight(player.pos, p) or player.pos.distance_to(p) > float(weapons[player.weapon_id].range):
		return false
	# Other creatures block the shot. The target itself is excluded.
	var start: Vector2i = player.pos
	var distance = maxi(absi(p.x - start.x), absi(p.y - start.y))
	for i in range(1, distance):
		var between = Vector2i(Vector2(start).lerp(Vector2(p), float(i) / distance).round())
		if monster_at(between) >= 0:
			return false
	if skip_if_stunned():
		return true
	var cost = int(weapons[player.weapon_id].cost)
	inventory.consume("arrow")
	sync_equipment()
	attack(index)
	advance_turn(cost)
	return true

func skip_if_stunned() -> bool:
	if player.conditions.has("stunned"):
		log_line("You are stunned and lose your action.")
		advance_turn(100)
		return true
	return false

func tick_conditions(actor: Dictionary, is_player: bool) -> void:
	var conditions: Dictionary = actor.conditions
	var actor_name = "You" if is_player else str(actor.name)
	for kind in conditions.keys():
		if kind == "poisoned":
			var damage = Combat.damage_after_defense(2, "poison", actor)
			actor.hp = maxi(0, int(actor.hp) - damage)
			log_line("%s suffer%s %d poison damage." % [actor_name, "" if is_player else "s", damage])
		conditions[kind] -= 1
		if conditions[kind] <= 0:
			conditions.erase(kind)
			log_line("%s: %s wears off." % [actor_name, kind])
	if is_player and actor.hp <= 0:
		mark_dead()

func mark_dead() -> void:
	if status == "playing":
		status = "dead"
		log_line("You have fallen. Begin a new trial to try again.")

func drink_potion() -> bool:
	if status != "playing" or player.potions <= 0 or player.hp >= player.max_hp:
		return false
	if skip_if_stunned():
		return true
	inventory.consume("potion")
	sync_equipment()
	var heal = mini(15, player.max_hp - player.hp)
	player.hp += heal
	log_line("You drink a potion and recover %d HP." % heal)
	advance_turn()
	return true

func wait_turn() -> bool:
	if status != "playing":
		return false
	if skip_if_stunned():
		return true
	log_line("You wait.")
	advance_turn()
	return true

func advance_turn(cost: int = 100) -> void:
	turn += 1
	elapsed_energy += cost
	# Conditions already active on the hero tick before enemies inflict new ones.
	tick_conditions(player, true)
	for m in monsters.duplicate():
		if status != "playing":
			break
		var p: Vector2i = m.pos
		var d: Vector2i = player.pos - p
		if maxi(absi(d.x), absi(d.y)) <= VISION and line_of_sight(p, player.pos):
			m.alert = true
		if not m.alert:
			continue
		m.energy += float(m.speed) * cost / float(player.speed)
		while m.energy >= 100.0 and status == "playing":
			m.energy -= 100.0
			if m.conditions.has("stunned"):
				log_line("The %s is stunned." % m.name)
			else:
				monster_action(m)
			tick_conditions(m, false)
			if m.hp <= 0:
				var index = monsters.find(m)
				if index >= 0:
					reward_kill(index)
				break
	update_visibility()

func monster_action(m: Dictionary) -> void:
	var p: Vector2i = m.pos
	var d: Vector2i = player.pos - p
	if maxi(absi(d.x), absi(d.y)) == 1 and diagonal_clear(p, player.pos):
		var result = Combat.resolve(m, player, m.weapon, rng)
		if not result.hit:
			log_line("The %s misses you." % m.name)
			return
		player.hp = maxi(0, int(player.hp) - int(result.damage))
		if result.type in Combat.PHYSICAL:
			for slot in ["off_hand","body","head","hands","feet"]:
				var item = inventory.equipped(slot)
				var main = inventory.equipped("main_hand")
				if slot == "off_hand" and main.get("two_handed",false) and player.weapon_id != "fists":
					continue
				if inventory.wear(item):
					log_line("Your %s breaks!" % inventory.name_of(item))
			sync_equipment()
		log_line("The %s hits you for %d %s damage%s. (%d absorbed)" % [m.name, result.damage, result.type, " — critical!" if result.critical else "", maxi(0, int(result.raw) - int(result.damage))])
		if player.hp <= 0:
			mark_dead()
			return
		if result.damage > 0 and m.weapon.has("condition") and rng.randi_range(1, 100) <= int(m.weapon.condition_chance):
			var kind = str(m.weapon.condition)
			if Combat.apply_condition(player, kind, int(m.weapon.duration), rng):
				log_line("You are %s!" % kind)
			else:
				log_line("You resist %s." % kind)
	else:
		var step = path_step(p, player.pos)
		if step != p and step != player.pos:
			m.pos = step

func path_step(start: Vector2i, goal: Vector2i) -> Vector2i:
	if start == goal:
		return start
	var frontier: Array[Vector2i] = [start]
	var previous = {}
	previous[start] = start
	var head = 0
	while head < frontier.size():
		var current = frontier[head]
		head += 1
		if current == goal:
			var step = goal
			while previous[step] != start:
				step = previous[step]
			return step
		for delta in DIRECTIONS:
			var next: Vector2i = current + delta
			if previous.has(next) or not passable(next) or not diagonal_clear(current, next):
				continue
			if next != goal and monster_at(next) >= 0:
				continue
			previous[next] = current
			frontier.append(next)
	return start

func line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var x = a.x
	var y = a.y
	var dx = absi(b.x - x)
	var dy = -absi(b.y - y)
	var sx = 1 if x < b.x else -1
	var sy = 1 if y < b.y else -1
	var err = dx + dy
	while x != b.x or y != b.y:
		var old = Vector2i(x, y)
		var e2 = 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy
		var p = Vector2i(x, y)
		if not diagonal_clear(old, p):
			return false
		if p == b:
			return true
		if not passable(p):
			return false
	return true

func update_visibility() -> void:
	visible.clear()
	var origin: Vector2i = player.pos
	for y in range(maxi(0, origin.y - VISION), mini(height, origin.y + VISION + 1)):
		for x in range(maxi(0, origin.x - VISION), mini(width, origin.x + VISION + 1)):
			var p = Vector2i(x, y)
			if origin.distance_to(p) <= VISION and line_of_sight(origin, p):
				visible[p] = true
				explored[p] = true
