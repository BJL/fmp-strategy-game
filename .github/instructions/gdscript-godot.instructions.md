---
description: "Use when writing, editing, or reviewing GDScript (.gd) files in Godot 4. Covers typing, node lifecycle, signals, scene composition, naming conventions, and performance. Apply for any Godot game scripting task."
applyTo: "**/*.gd"
---

# GDScript & Godot 4 Best Practices

## Typing — always use static types

- Declare explicit types for every variable, parameter, and return value.
- Use inferred typing (`:=`) only when the right-hand-side type is immediately obvious.
- Use typed arrays `Array[MyType]` rather than plain `Array` when the element type is known.

```gdscript
# Good
var speed: float = 5.0
var tiles: Array[HexTile] = []
func get_tile(q: int, r: int) -> HexTile:

# Avoid
var speed = 5.0
var tiles = []
func get_tile(q, r):
```

## Class declarations

- Add `class_name ClassName` at the top of every reusable script (nodes, resources, data objects).
- Omit `class_name` for one-off scene scripts that are never referenced by other scripts.
- One class per file; inner classes only for small, tightly coupled helpers.

## Naming conventions

| Element | Style | Example |
|---|---|---|
| Variables & functions | `snake_case` | `tile_count`, `get_neighbours()` |
| Constants | `SCREAMING_SNAKE_CASE` | `HEX_SIZE`, `MAP_RADIUS` |
| Classes & enums | `PascalCase` | `HexTile`, `TerrainType` |
| Private members | `_snake_case` | `_mesh_instance`, `_build_visual()` |
| Signals | `snake_case` past-tense or noun phrase | `tile_selected`, `turn_ended` |

## Node lifecycle

- Use `_ready()` for one-time setup (wiring signals, caching `@onready` refs).
- Use `_process(delta)` only when continuous per-frame logic is required; call `set_process(false)` when idle.
- Use `_physics_process(delta)` for movement and collision; never mix with `_process`.
- Use `_input(event)` / `_unhandled_input(event)` instead of polling `Input` inside `_process` for event-driven input.

## Node references

- Cache child nodes with `@onready` — never call `get_node()` repeatedly inside loops or `_process`.
- Use typed `@onready` declarations:

```gdscript
# Good
@onready var grid: HexGrid = $HexGrid

# Avoid
func _process(_delta):
    get_node("HexGrid").do_something()
```

## Signals

- Declare custom signals at the top of the class, before variables.
- Emit using `signal_name.emit(args)` (Godot 4 syntax); never use the legacy `emit_signal("name")` string form.
- Connect in `_ready()` using `signal_name.connect(callable)`; avoid connecting inside `_process`.

```gdscript
signal tile_selected(tile: HexTile)

# emit
tile_selected.emit(my_tile)

# connect
hex_grid.tile_selected.connect(_on_tile_selected)
```

## Scene composition over inheritance

- Prefer adding child nodes (composition) over deep inheritance chains.
- Use `Resource` subclasses for pure data (no Node overhead).
- Use `RefCounted` for pure logic helpers with no scene presence (e.g., `MapGenerator`).

## Resources and instantiation

- Use `preload("res://path.tscn")` for assets known at compile time; use `load()` only for dynamic/runtime paths.
- When sharing a `Resource` between instances is unintentional, call `.duplicate()`.
- Instantiate packed scenes with `scene.instantiate()`, not `new()`.

## Constants and configuration

- Declare all magic numbers as typed `const` or `@export` variables — never inline literals in logic.
- Expose tunable values with `@export` so they are editable in the Godot Inspector without code changes.

```gdscript
@export var map_radius: int = 9
@export var map_seed: int = 42
```

## Error handling and logging

- Use `push_error("message")` for unrecoverable errors, `push_warning("message")` for recoverable ones.
- Reserve `print()` for development-only debugging; prefix with the system name: `print("[HexGrid] …")`.
- Use `assert(condition, "message")` to validate invariants in development builds.

## Performance

- Avoid object allocation (`.new()`, `[]`, `{}`) inside `_process` or tight loops; pre-allocate or pool.
- Batch visual changes: modify mesh/material properties in one pass rather than per-frame.
- Prefer `for item: Type in collection` over index-based loops for readability.
- Use `@tool` only when editor-time execution is genuinely required.

## GDScript 4 features to prefer

- Lambda functions: `var fn := func(x: int) -> int: return x * 2`
- Typed `for` loops: `for tile: HexTile in tiles`
- Pattern matching `match` over long `if/elif` chains for enum dispatch.
- `super()` calls when overriding virtual methods that have meaningful base behaviour.

## Project structure conventions (this project)

- `game_data.gd` — global enums, constants, lookup tables (no Node, no class_name needed elsewhere).
- `hex_tile.gd` — single tile visual; extends `Node3D`.
- `hex_grid.gd` — grid container and coordinate math; extends `Node3D`.
- `map_generator.gd` — pure generation logic; extends `RefCounted`.
- `camera_controller.gd` — camera; extends `Camera3D`.
- `world.gd` — scene root bootstrap; extends `Node3D`.
