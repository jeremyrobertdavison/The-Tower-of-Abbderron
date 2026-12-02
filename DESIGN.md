# The Tower of Abbderron — Design baseline

## Agreed direction
- Classic Castle of the Winds-inspired operation, original mechanics and campaign.
- Turn-based tile movement, top-down dungeon map, character panel and activity log; illustrated fantasy visual style rather than pixel art.
- Godot 4/GDScript, separate simulation, rendering and external content definitions.
- Player creates their appearance, learns they have died, and accepts Necromancer King Abbderron's offer of a second chance.
- Fifty floors per ascent. Floors 1–9, 11–19, 21–29, 31–39, and 41–49 are procedurally generated. Each tenth floor is a boss floor with a journal scroll.
- Abbderron's journal reveals his own death, imprisonment and decision to trap others.
- Floor 50: defeat Abbderron, approach apparent exit, see mirror, transform into Abbderron, cast a new avatar of the original player to floor 1.
- Reset levels, items, and advancement; preserve the appearance and Scorecard. Scorecard first appears as 1 and increments on each cursed completion. After Scorecard 5, a further ascent leads to waking in a bed, free of the curse. Exact final ascent trigger is not yet specified in code.
- A town is accessible by exiting floor 1. It has vendors for armor, weapons, enchanting, potions, spell teaching, equipment repair and purchasing junk equipment.
- Defeated boss floors reveal both an advancing door and a return-to-town teleport tile. The town shrine returns players to previously defeated boss floors. Floor 50 must preserve the mirror ending trigger.
- Merchant stock is randomized and appropriate to player level each in-game day; services can have daily offerings where applicable.

## Proposed defaults to validate during later development
- Fixed town map and persistent explored dungeon within a single ascent; reset dungeon and checkpoints with the curse.
- Classless four-attribute advancement; weight/volume inventory, item identification, enchantments, curses and durability.
- Daily stock persists between shop visits and refreshes at the new day; a turn-based game clock. Exact time costs, level ranges and rarity rates are balance choices.
- Scorecard cannot be sold, discarded or destroyed.
- First five completions reset, with a sixth ascent leading to freedom. Whether the last ascent requires all fifty floors remains open.

## Roadmap
| Version | Deliverable |
|---|---|
| 0.1 | Engine prototype: movement, collision, turn cycle, visibility, basic melee, monsters and UI |
| 0.2 | Combat: energy scheduling, armor, weapon types, ranged attacks, resistances, conditions, improved AI |
| 0.3 | Items: inventory/equipment slots, containers, durability, item generation, loot, identification |
| 0.4 | Magic: mana costs, spell learning, targeting, status effects, enchanting |
| 0.5 | Dungeon: seeded procedural floors, persistence, doors, traps, transitions, save/load |
| 0.6 | Town: all seven vendors, daily inventory, economy, shrine and checkpoints |
| 0.7 | Campaign: 50 floors, five bosses, journal content and dialogue |
| 0.8 | Curse: Scorecard, full character resets, mirror sequence, final ending |
| 0.9 | Full character creator, illustrated sprites/tiles, music, sound and polish |
| 1.0 | Complete game |

The player-facing story, journal text and final artwork are left open for the author. All test content in v0.1.0 is noncanonical.

## Playtest record
- v0.1.1: user reported 10/10 regression checks passed.
- v0.2.0: user reported 15/15 combat checks passed.
- v0.3.0: inventory source build; pending Godot runtime verification.

- v0.3.1: paper-doll equipment interface; all nine original slots retained, inventory rules unchanged. Runtime verification pending.
