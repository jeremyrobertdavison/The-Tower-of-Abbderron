# The Tower of Abbderron — v0.2.0

An original classic graphical roguelike with a storybook-fantasy art direction. This source project is the first engine prototype, not the full campaign or a compiled executable.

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

The map was checked for correct dimensions, closed boundaries, creature counts, and reachability. The Godot engine was not available in the build environment, so GDScript compilation, the headless test suite and graphical gameplay could not be executed there. The original v0.1.0 project was launched and playtested by the user; the user reported all ten v0.1.1 regression checks passed; v0.2.0 has not been runtime-tested in the build environment. If Godot reports an error, capture the full error and line number from the Output/Debugger panel.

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


The map is intentionally handcrafted for this release; procedural floors, a full character creator, equipment interactions, magic, saved games, town, merchants, journal scrolls, bosses and the curse loop are not yet implemented. Art is temporary vector-style drawing in code. Mana is tracked but spellcasting is not yet implemented. Armor and shields now affect physical damage. Combat balance is provisional. No executable is provided. If exporting later, add `*.json` to the non-resource export include filter so the external content data is packaged.

## v0.2.0 — Advanced combat

- Shared combat rules in `core/combat.gd`: accuracy, critical hits, typed damage, flat physical armor, percentage resistance/vulnerability and condition resistance.
- Hit chance is clamped to 5–95%. Attribute modifiers are floor((score−10)/2). Physical armor is applied before resistance; zero damage is possible. Critical hits double raw damage before mitigation.
- Press B (or use the pinned weapon button) to switch between sword and shortbow. Switching costs a turn; the bow stows the shield. The temporary loadout starts with 12 arrows. Click a visible enemy within six tiles to shoot. Shots cost 120 energy vs 100 for standard actions. Invalid shots cost nothing.
- Monsters have distinct speeds, defenses and attacks: rat 120, skeleton 90, sentinel 75 relative to hero 100. Alert creatures accumulate energy and act at 100 energy per action.
- Rat attacks can poison (2 damage per action for three actions); sentinel attacks can stun (lose one action). Blindness is implemented in combat rules but has no natural source in this trial.
- Leveling grants one attribute point; use the + buttons in the character panel. Constitution also increases maximum HP by 2 per point and Intelligence maximum mana by 2. Allocation costs no turn.
- Armor and weapon statistics are temporary fixed loadout data, not the full inventory system. All values are provisional.

Additional local test:

```
godot --headless --path . --script res://tests/combat_test.gd
```

All three test scripts are included but have not been executed in Godot in the build environment.
