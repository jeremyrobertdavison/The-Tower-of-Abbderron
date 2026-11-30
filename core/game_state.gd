extends RefCounted
## Pure gameplay state: no rendering, input, or UI dependencies.

const DIRECTIONS = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const VISION = 7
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
	status = "playing"
	var base = data.player
	player = {"name": hero_name, "pos": Vector2i.ZERO, "hp": int(base.hp), "max_hp": int(base.hp), "mana": int(base.mana), "max_mana": int(base.mana), "strength": int(base.strength), "dexterity": int(base.dexterity), "constitution": int(base.constitution), "intelligence": int(base.intelligence), "level": 1, "xp": 0, "potions": int(base.potions), "gold": 0}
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
				m["max_hp"] = m.hp
				m["alert"] = false
				monsters.append(m)
			row += c if c in ["#", "+", ">"] else "."
		tiles.append(row)
	log_line("Death need not be the end of your story.")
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
	if tile(p) == "+":
		set_tile(p, ".")
		log_line("You open the heavy wooden door.")
	elif monster_at(p) >= 0:
		attack(monster_at(p))
	else:
		player.pos = p
		if p in potions:
			potions.erase(p)
			player.potions += 1
			log_line("You collect a healing potion.")
		if p == exit_pos:
			if monsters.is_empty():
				turn += 1
				status = "won"
				log_line("The stair is clear. Your first trial is complete.")
				update_visibility()
				return true
			log_line("The stair is sealed until every creature falls.")
	advance_turn()
	return true

func attack(index: int) -> void:
	var m = monsters[index]
	m.alert = true
	var hit_chance = clampi(78 + (player.dexterity - 10) * 2, 10, 95)
	if rng.randi_range(1, 100) > hit_chance:
		log_line("You miss the %s." % m.name)
		return
	var damage = rng.randi_range(1, 8) + maxi(0, int((player.strength - 10) / 2.0))
	if rng.randi_range(1, 100) <= 8:
		damage *= 2
		log_line("Critical strike!")
	m.hp -= damage
	log_line("You strike the %s for %d damage." % [m.name, damage])
	if m.hp <= 0:
		player.xp += int(m.xp)
		var reward = rng.randi_range(4, 12)
		player.gold += reward
		log_line("The %s falls. +%d XP, +%d gold." % [m.name, m.xp, reward])
		monsters.remove_at(index)
		while player.xp >= player.level * 40:
			player.xp -= player.level * 40
			player.level += 1
			player.max_hp += 5
			player.hp = mini(player.max_hp, player.hp + 5)
			log_line("You reach level %d. Maximum health increased." % player.level)

func drink_potion() -> bool:
	if status != "playing" or player.potions <= 0 or player.hp >= player.max_hp:
		return false
	player.potions -= 1
	var heal = mini(15, player.max_hp - player.hp)
	player.hp += heal
	log_line("You drink a potion and recover %d HP." % heal)
	advance_turn()
	return true

func wait_turn() -> bool:
	if status != "playing":
		return false
	log_line("You wait.")
	advance_turn()
	return true

func advance_turn() -> void:
	turn += 1
	for m in monsters:
		if status != "playing":
			break
		var p: Vector2i = m.pos
		var d: Vector2i = player.pos - p
		if maxi(absi(d.x), absi(d.y)) <= VISION and line_of_sight(p, player.pos):
			m.alert = true
		if not m.alert:
			continue
		if maxi(absi(d.x), absi(d.y)) == 1 and diagonal_clear(p, player.pos):
			if rng.randi_range(1, 100) <= int(m.accuracy):
				var damage = rng.randi_range(1, int(m.damage))
				player.hp = maxi(0, player.hp - damage)
				log_line("The %s hits you for %d damage." % [m.name, damage])
				if player.hp <= 0:
					status = "dead"
					log_line("You have fallen. Begin a new trial to try again.")
			else:
				log_line("The %s misses you." % m.name)
		else:
			var step = path_step(p, player.pos)
			if step != p and step != player.pos:
				m.pos = step
	update_visibility()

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
