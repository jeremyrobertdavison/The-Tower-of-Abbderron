# The Tower of Abbderron — v0.1.0

An original classic graphical roguelike with a storybook-fantasy art direction. This source project is the first engine prototype, not the full campaign or a compiled executable.

## Launch on Windows or Linux

1. Install or download **Godot 4.4 or newer (standard edition, not .NET)** from https://godotengine.org/download/ .
2. Extract the entire ZIP to a writable folder. Do not open the project from inside the ZIP.
3. Open Godot Project Manager, choose **Import**, browse to this project's `project.godot`, and choose Import & Edit.
4. Press **F6** only if `main.tscn` is the active scene, or simply press **F5** to run the project.

No external plugins, art packs, accounts or paid assets are required. The default renderer is Compatibility for broad graphics-card support.

## Play the first trial

You awaken in a small fixed test dungeon. Defeat all four monsters, then walk onto the eastern stair in the southern hall to complete the prototype. You can restart and optionally enter a character name using the right-hand panel. This is **not** the canonical opening or final ending.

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

An attempted move into a wall costs no turn. Diagonal movement cannot cut corners. Enemies act after valid actions. Fog of war retains explored terrain but hides creatures out of sight. The hero gains XP, gold, and eventually maximum health. The trial freezes on death or victory.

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

The map was checked for correct dimensions, closed boundaries, creature counts, and reachability. The Godot engine was not available in the build environment, so GDScript compilation, the headless test suite and graphical gameplay could not be executed there. The project is an unverified initial source build. If Godot reports an error, capture the full error and line number from the Output/Debugger panel.

To run the smoke test locally, use the Godot command line from this directory (replace `godot` with your actual executable path if needed):

```
godot --headless --path . --script res://tests/smoke_test.gd
```

The test scene checks movement, collision, door interaction, visibility, potions, waits, victory, resets and XP. Run the actual main scene as well; the smoke tests don't cover the UI.

The map is intentionally handcrafted for this release; procedural floors, a full character creator, equipment interactions, magic, saved games, town, merchants, journal scrolls, bosses and the curse loop are not yet implemented. Art is temporary vector-style drawing in code. Mana and shield/armor are displayed but not yet mechanically implemented. Combat balance is provisional. No executable is provided. If exporting later, add `*.json` to the non-resource export include filter so the external content data is packaged.
