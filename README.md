# The Tower of Abbderron — v0.3.1

An original classic graphical roguelike with a storybook-fantasy art direction. This source project is an evolving engine prototype, not the full campaign or a compiled executable.

## Launch on Windows or Linux

1. Install or download **Godot 4.4 or newer (standard edition, not .NET)** from https://godotengine.org/download/ .
2. Extract the entire ZIP to a writable folder. Do not open the project from inside the ZIP.
3. Open Godot Project Manager, choose **Import**, browse to this project's `project.godot`, and choose Import & Edit.
4. Press **F6** only if `main.tscn` is the active scene, or simply press **F5** to run the project.

No external plugins, art packs, accounts or paid assets are required. The default renderer is Compatibility for broad graphics-card support.

## Play the first trial

You awaken in a small fixed test dungeon. Defeat all four monsters, then walk onto the eastern stair in the southern hall to complete the prototype. Restart at any time using the button at the top of the right-hand panel, or press R after death or victory. Optionally enter a name near the bottom of the scrollable character sheet. This is **not** the canonical opening or final ending.

| Control | Action |
|---|---|
| Arrows / WASD | Move in four directions |
| Q, E, Z, C / numeric keypad 1–9 | Diagonal movement (keypad 5 waits) |
| Click an adjacent tile | Move, attack or open a door |
| Move toward enemy | Melee attack |
| Move toward closed door | Open it (one turn), then move through |
| I / Inventory button | Open equipment and inventory |
| H / Drink potion button | Recover up to 15 HP |
| Space / Wait button | Wait a turn |
| Walk onto a potion | Pick it up automatically |
| Hover over a visible creature or item | Inspect name and type |
| R (after death or victory) | Restart the trial |

An attempted move into a wall costs no turn. Diagonal movement cannot cut corners. Enemies accumulate action energy after valid actions; faster creatures can act more often. Fog of war retains explored terrain but hides creatures out of sight. The hero gains XP, gold, and eventually maximum health. The trial freezes on death or victory.

## Project layout

- `project.godot` — project settings
- `main.tscn` — entry scene
- `core/game_state.gd` — state, movement, combat, enemy AI, visibility, XP and turns
- `ui/main.gd` — input and interface
- `ui/dungeon_view.gd` — replaceable tile/creature rendering and mouse interaction
- `content/prototype.json` — test map, player stats and creature definitions
- `tests/smoke_test.gd` — headless engine checks
- `DESIGN.md` — campaign requirements and development roadmap

## Verification and known limits

The map was checked for correct dimensions, closed boundaries, creature counts, and reachability. The Godot engine was not available in the build environment, so GDScript compilation, the headless test suite and graphical gameplay could not be executed there. The original v0.1.0 project was launched and playtested by the user; the user reported all ten v0.1.1 regression checks passed; the user reported all fifteen v0.2.0 combat checks passed. The user opened the v0.3.0 inventory and reported the equipped-slot layout; the full regression suite has not yet been confirmed. v0.3.1 runtime verification is pending. If Godot reports an error, capture the full error and line number from the Output/Debugger panel.

To run the smoke test locally, use the Godot command line from this directory (replace `godot` with your actual executable path if needed):

```
godot --headless --path . --script res://tests/smoke_test.gd
```

The test scene checks movement, collision, door interaction, visibility, potions, waits, victory, resets and XP. Run the UI regression test as well:

```
godot --headless --path . --resolution 1280x800 --script res://tests/ui_test.gd
```

This checks log text, panel bounds, and the restart button signal. A graphical playtest is still necessary.

## v0.1.1 changes

- Pinned restart and trial status above the scrollable character sheet.
- Expanded the adventure log below the map to a 210-pixel minimum panel height, with explicit scrolling and deferred scroll-to-latest behavior.
- Redrew the Crypt Rat and healing potion to distinguish creatures from items. Added hover descriptions to the map.
- Added R shortcut for restarting a completed or failed trial.
- Added regression tests for stationary potions, pickup without combat rewards, and UI layout.
- No combat balance changes or new campaign mechanics. The rat is a hostile creature, not food.


The map is intentionally handcrafted for this release; procedural floors, a full character creator, magic, saved games, town, merchants, journal scrolls, bosses and the curse loop are not yet implemented. Art is temporary vector-style drawing in code. Mana is tracked but spellcasting is not yet implemented. Armor and shields now affect physical damage. Combat balance is provisional. No executable is provided. If exporting later, add `*.json` to the non-resource export include filter so the external content data is packaged.

## v0.2.0 — Advanced combat

- Shared combat rules in `core/combat.gd`: accuracy, critical hits, typed damage, flat physical armor, percentage resistance/vulnerability and condition resistance.
- Hit chance is clamped to 5–95%. Attribute modifiers are floor((score−10)/2). Physical armor is applied before resistance; zero damage is possible. Critical hits double raw damage before mitigation.
- Press B (or use the pinned weapon button) to switch between sword and shortbow. Switching costs a turn; the bow stows the shield. The temporary loadout starts with 12 arrows. Click a visible enemy within six tiles to shoot. Shots cost 120 energy vs 100 for standard actions. Invalid shots cost nothing.
- Monsters have distinct speeds, defenses and attacks: rat 120, skeleton 90, sentinel 75 relative to hero 100. Alert creatures accumulate energy and act at 100 energy per action.
- Rat attacks can poison (2 damage per action for three actions); sentinel attacks can stun (lose one action). Blindness is implemented in combat rules but has no natural source in this trial.
- Leveling grants one attribute point; use the + buttons in the character panel. Constitution also increases maximum HP by 2 per point and Intelligence maximum mana by 2. Allocation costs no turn.
- In v0.2.0 armor and weapons were a fixed loadout; v0.3.0 replaces that implementation with actual item instances. All values are provisional.

Additional local test:

```
godot --headless --path . --script res://tests/combat_test.gd
```

All three original test scripts are included but have not been executed in Godot in the build environment.

## v0.3.0 — Inventory & equipment

Open the inventory with **I**, or the sidebar button. Close with Escape or Close. The window shows equipped slots, two real containers, and loot on the tile where you stand. Drag an item onto a compatible slot or a container header, or select it and use the explicit buttons. Inspecting or opening/closing is free; successful transfers, identifying items and consuming potions use one turn, and enemies may act. Do not manage gear in the middle of a dangerous fight unless you are prepared for this.

Two test drops (iron mace and unidentified magical ring) are in the starting room at map coordinates (6,3) and (7,3), zero-based. Monsters drop randomized physical loot in addition to XP and gold. Ground loot remains stationary and can be collected from its own tile. Map hover identifies the loot pile. Existing potion tiles still auto-collect if room exists; if full, the potion becomes ordinary ground loot. Arrows and potions stack in each container; stacks move as a whole. B still switches bow/sword (or another carried melee weapon when no sword is available), and H drinks a potion from carried supplies.

Weight limit = 10 + 2.5 × Strength kg; over 75% of that limit reduces speed from 100 to 80. Backpack and pouch have independent volumes (24 L and 3 L). Worn/equipped objects count toward weight, not container volume. You may remove an empty container but not one containing items. Two-handed weapons stow the shield automatically. If swapping gear, the old item goes into the source container if possible; when picking up directly from the ground it goes to the backpack or ground if the pack is full. Empty main hand uses unarmed combat.

Magical loot may have +1 or +2 bonuses or a curse. The temporary Identify action reveals the magic without a spell or merchant. A cursed equipped item cannot be removed until restart (curse removal is future work). Weapon bonuses affect damage; armor/ring bonuses affect armor. Successful weapon hits and incoming physical hits wear the weapon and protective gear respectively. Below half or quarter durability, gear loses effectiveness; broken weapons fall back to unarmed combat, broken armor supplies no protection. Repair comes with the town milestone. Prices, durability, capacity, rarity and loot tables are provisional. The full tower, vendors, spellcasting, final art, stack splitting and save/load are not yet implemented.

Additional test: `godot --headless --path . --script res://tests/inventory_test.gd`. All tests require Godot; runtime checks remain to be performed locally.

## v0.3.1 — Paper-doll equipment layout

All nine equipped slots are now arranged around a neutral vector character silhouette. Slot labels and equipped names are shown together; full names remain available in tooltips. Feet are retained below Ring. The equipment diagram has no scrollbar; containers and ground lists still scroll independently. Click occupied slots to inspect, drag items onto slots to equip or swap, and click empty slots to equip the selected item. No simulation or item data changed. The inventory opens at 1160 × 700 with a resizable layout.

Run `godot --headless --path . --resolution 1280x800 --script res://tests/ui_test.gd` to check slot layout and existing UI behavior.
