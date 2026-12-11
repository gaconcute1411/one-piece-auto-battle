# One Piece Auto Battle

A Godot 2D pixel-art auto-battle prototype with a character roster, battle scenes, and animation assets.

## Run the project

1. Install the Godot version listed in `project.godot` (Godot 4.7).
2. In Godot Project Manager, import this folder by selecting `project.godot`.
3. Open the project and run the main scene (`scenes/title_screen.tscn`).

## Project contents

- `scenes/` — lobby, battle, training, summon, and other game screens
- `scripts/` — gameplay and UI logic
- `data/` — character and skill data
- `animations/` and `assets/` — character frames and visual assets
- `docs/` — design and integration notes

Godot's generated `.godot/` cache and the older nested project copy are excluded from version control.

## Character data

Each character's stats, battle skills and descriptions live in `data/characters/<id>.tres`.
See `data/characters/README.md` (Vietnamese) for how to edit or add characters.

## Battle simulator

`BattleSimulator.simulate(team_a, team_b, seed)` (`scripts/battle_simulator.gd`) runs a whole battle
instantly with the same logic as `battle.gd`, without visuals, rewards or saving. The same teams and
seed always produce the same battle. The in-game **Bỏ qua** button uses the same instant mode.

Balance report (thousands of simulated battles, written to `tools/reports/balance_report.md`):

```
godot --headless --path . res://tools/balance_report.tscn
```

## Tests

```
godot --headless --path . res://tests/combat_power_test.tscn
godot --headless --path . res://tests/formation_slots_test.tscn
godot --headless --path . res://tests/skill_alignment_test.tscn
godot --headless --path . res://tests/battle_simulation_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/battle_parity_test.tscn
```

`battle_parity_test` plays full animated battles and checks they match the simulator move for move;
run it after any change to `battle.gd`.
