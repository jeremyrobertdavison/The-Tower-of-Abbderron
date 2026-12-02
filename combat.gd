extends RefCounted
## Shared deterministic combat rules. Resistance is a percentage; negative values are vulnerabilities.
const PHYSICAL = ["slashing", "piercing", "bludgeoning"]

static func modifier(score: int) -> int:
	return floori((score - 10) / 2.0)

static func accuracy(attacker: Dictionary, defender: Dictionary, weapon: Dictionary) -> int:
	var attack_bonus = int(attacker.get("accuracy", 70)) + modifier(int(attacker.get("dexterity", 10))) * 4
	var evasion = int(defender.get("evasion", 0)) + modifier(int(defender.get("dexterity", 10))) * 3
	var penalty = 25 if attacker.get("conditions", {}).has("blinded") else 0
	return clampi(attack_bonus + int(weapon.get("accuracy", 0)) - evasion - penalty, 5, 95)

static func damage_after_defense(raw: int, kind: String, defender: Dictionary) -> int:
	var resistance = clampi(int(defender.get("resistances", {}).get(kind, 0)), -100, 100)
	var reduced = maxi(0, raw - int(defender.get("armor", 0))) if kind in PHYSICAL else maxi(0, raw)
	return maxi(0, floori(reduced * (100 - resistance) / 100.0))

static func resolve(attacker: Dictionary, defender: Dictionary, weapon: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var chance = accuracy(attacker, defender, weapon)
	var kind = str(weapon.get("type", "slashing"))
	var result = {"hit": false, "critical": false, "chance": chance, "raw": 0, "damage": 0, "type": kind}
	if rng.randi_range(1, 100) > chance:
		return result
	result.hit = true
	var raw = 0
	for i in range(int(weapon.get("dice", 1))):
		raw += rng.randi_range(1, maxi(1, int(weapon.get("sides", 4))))
	var stat = str(weapon.get("stat", "strength"))
	raw = maxi(1, raw + modifier(int(attacker.get(stat, 10))) + int(weapon.get("bonus", 0)))
	result.critical = rng.randi_range(1, 100) <= clampi(int(attacker.get("critical", 5)), 0, 100)
	if result.critical:
		raw *= 2
	result.raw = raw
	result.damage = damage_after_defense(raw, kind, defender)
	return result

static func apply_condition(target: Dictionary, kind: String, duration: int, rng: RandomNumberGenerator) -> bool:
	if kind not in ["poisoned", "stunned", "blinded"] or duration <= 0:
		return false
	var resist = clampi(int(target.get("condition_resistances", {}).get(kind, 0)), 0, 100)
	if resist > 0 and rng.randi_range(1, 100) <= resist:
		return false
	var conditions: Dictionary = target.get("conditions", {})
	conditions[kind] = maxi(duration, int(conditions.get(kind, 0)))
	target["conditions"] = conditions
	return true
