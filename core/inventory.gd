extends RefCounted
## Item instances are independent of definitions. Locations: equipment slot, backpack, pouch, ground.
const SLOTS = ["main_hand", "off_hand", "body", "head", "hands", "feet", "ring", "pack", "belt"]
const STORAGE = ["backpack", "pouch"]
var definitions: Dictionary = {}
var items: Dictionary = {}
var next_id = 1

func reset() -> void:
	definitions = JSON.parse_string(FileAccess.get_file_as_string("res://content/items.json"))
	items.clear()
	next_id = 1

func create(kind: String, location: String, count: int = 1, pos: Vector2i = Vector2i.ZERO, magic: int = 0, cursed: bool = false) -> int:
	var item: Dictionary = definitions[kind].duplicate(true)
	var id = next_id
	next_id += 1
	item.merge({"id":id,"kind":kind,"location":location,"count":count,"pos":pos,"magic":magic,"cursed":cursed,"identified":magic == 0 and not cursed,"max_durability":int(item.get("durability",0))}, true)
	items[id] = item
	return id

func equipped(slot: String) -> Dictionary:
	for item in items.values():
		if item.location == slot:
			return item
	return {}

func at(location: String, pos: Vector2i = Vector2i.ZERO) -> Array:
	var found = []
	for item in items.values():
		if item.location == location and (location != "ground" or item.pos == pos):
			found.append(item)
	return found

func capacity(location: String) -> float:
	var container = equipped("pack" if location == "backpack" else "belt")
	return float(container.get("capacity",0.0))

func volume(location: String) -> float:
	var total = 0.0
	for item in at(location):
		total += float(item.volume) * int(item.count)
	return total

func weight() -> float:
	var total = 0.0
	for item in items.values():
		if item.location != "ground":
			total += float(item.weight) * int(item.count)
	return total

func limit(strength: int) -> float:
	return 10.0 + strength * 2.5

func count(kind: String) -> int:
	var total = 0
	for item in items.values():
		if item.kind == kind and item.location in STORAGE:
			total += int(item.count)
	return total

func consume(kind: String) -> bool:
	for item in items.values():
		if item.kind == kind and item.location in STORAGE:
			item.count -= 1
			if item.count <= 0:
				items.erase(item.id)
			return true
	return false

func name_of(item: Dictionary) -> String:
	if item.is_empty():
		return "Empty"
	if not item.identified:
		return "Unidentified " + str(item.name)
	var suffix = " +%d" % item.magic if item.magic > 0 else ""
	return str(item.name) + suffix + (" [Cursed]" if item.cursed else "")

func effective(item: Dictionary, amount: int) -> int:
	if item.is_empty():
		return 0
	var maximum = int(item.max_durability)
	if maximum == 0:
		return amount
	var durability = int(item.durability)
	if durability == 0:
		return 0
	if durability * 4 < maximum:
		return floori(amount * 0.5)
	if durability * 2 < maximum:
		return floori(amount * 0.75)
	return amount

func wear(item: Dictionary) -> bool:
	if item.is_empty() or int(item.max_durability) == 0 or int(item.durability) == 0:
		return false
	item.durability = maxi(0,int(item.durability)-1)
	return item.durability == 0

func can_store(item: Dictionary, dest: String, extra_volume: float = 0.0) -> bool:
	var added = 0.0 if item.location == dest else float(item.volume) * int(item.count)
	return capacity(dest) > 0.0 and volume(dest) + added + extra_volume <= capacity(dest) + 0.0001

func merge_stack(item: Dictionary) -> void:
	if not item.get("stack",false) or item.location not in STORAGE:
		return
	for other in at(item.location):
		if other.id != item.id and other.kind == item.kind and other.magic == item.magic and other.cursed == item.cursed:
			other.count += item.count
			items.erase(item.id)
			return

# Returns empty string on success; validates before changing any location.
func transfer(id: int, dest: String, pos: Vector2i, strength: int) -> String:
	if not items.has(id):
		return "Item no longer exists."
	var item: Dictionary = items[id]
	var source = str(item.location)
	if source == dest:
		return "Already there."
	if source == "ground" and item.pos != pos:
		return "Stand on the loot tile first."
	if source == "ground" and dest != "ground" and weight() + float(item.weight)*int(item.count) > limit(strength)+0.0001:
		return "Too heavy to carry."
	if source in SLOTS and item.cursed:
		item.identified = true
		return "The curse prevents removing this item."
	if source in ["pack","belt"] and volume("backpack" if source == "pack" else "pouch") > 0.0001:
		return "Empty this container before removing it."
	if dest in STORAGE:
		if (source == "pack" and dest == "backpack") or (source == "belt" and dest == "pouch"):
			return "A container cannot hold itself."
		if not can_store(item,dest):
			return "Not enough container volume."
	elif dest in SLOTS:
		if item.get("slot", "") != dest:
			return "That item does not fit this slot."
		var old = equipped(dest)
		if not old.is_empty():
			if old.cursed:
				old.identified = true
				return "The equipped item is cursed."
			if dest in ["pack","belt"] and volume("backpack" if dest == "pack" else "pouch") > 0.0001:
				return "Empty the equipped container first."
			var target = source if source in STORAGE else "backpack"
			var freed = -float(item.volume)*int(item.count) if source == target else 0.0
			if dest == "pack" and target == "backpack" and source != "ground":
				# Replacement pack must be carried outside the pack being removed.
				return "Move the new pack to the pouch or ground first."
			if dest == "belt" and target == "pouch":
				return "Move the new pouch to the backpack or ground first."
			if (source == "ground" and dest == "pack") or not can_store(old,target,freed):
				# A pack on the ground can replace the equipped pack, leaving it on the ground.
				if source == "ground":
					old.location = "ground"
					old.pos = pos
				else:
					return "No room to store the currently equipped item."
			else:
				old.location = target
	elif dest != "ground":
		return "Invalid destination."
	item.location = dest
	if dest == "ground":
		item.pos = pos
	merge_stack(item)
	return ""

func loot(pos: Vector2i, level: int, rng: RandomNumberGenerator) -> int:
	var pool = ["mace","helm","boots","gloves","gem","potion","arrow","ring"]
	if level >= 2:
		pool.append_array(["mail","axe","large_pack"])
	var kind: String = pool[rng.randi_range(0,pool.size()-1)]
	var magic = 0
	var cursed = false
	if definitions[kind].has("slot") and not definitions[kind].has("capacity") and rng.randi_range(1,100) <= 35:
		magic = rng.randi_range(1,2)
		cursed = rng.randi_range(1,100) <= 20
	return create(kind,"ground",rng.randi_range(3,6) if kind == "arrow" else 1,pos,magic,cursed)
