# Godot 4 3D Isometric Action Prototype

A small isometric 3D action prototype made in Godot 4 using GDScript.

## Features

- 3D isometric arena
- Third-person/isometric camera
- Player movement relative to world axes
- Melee attack
- Dash
- Enemy AI with FSM:
  - Patrol
  - Chase
  - Attack
  - Hurt
  - Dead
- Multiple enemies
- HP UI
- Kill counter
- Finish zone
- Hit visual effects
- Damage flash
- Scene restart
- Simple clean scene/script structure

## Controls

- **WASD** — move
- **J** — attack
- **K** — dash
- **R** — restart

## Engine

Tested for Godot 4.x.

## How to run

1. Open Godot 4.x.
2. Import/open this project folder.
3. Run `res://scenes/Main.tscn`.

## Project structure

```text
scenes/
  Main.tscn
  Player.tscn
  Enemy.tscn
  HitEffect.tscn

scripts/
  main.gd
  player.gd
  enemy.gd
  hit_effect.gd
```

## Notes

Graphics are intentionally simple placeholder meshes. The focus is gameplay logic, AI behavior, combat loop, and readable GDScript architecture.
