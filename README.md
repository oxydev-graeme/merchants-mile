# Pixel RPG (working title)

A top-down pixel-art trading RPG. Buy goods cheap where they're made, haul them across a large
procedurally generated continent, and sell them where they're wanted. Night falls every ten
minutes, and the roads get dangerous. Fight if you like, but you can always run.

Built with Godot 4.7 (GDScript). Art by Codex. See `docs/` for everything else.

## Play
```bash
godot --path .            # continues your saved game, or starts a new one
godot --path . -- --new   # new world
```

| Key | Action |
|---|---|
| WASD / arrows | Move |
| Shift | Sprint (uses stamina) |
| Space / left click | Attack |
| E | Town window: market, notices, stable, inn |
| M | Map |
| J | Journal |
| F5 / F9 | Save / load (also autosaves when you enter a town) |
| F8 | Sound on/off |
| Esc | Close window |

## Develop
- `tools/test.sh`: run all tests headless
- `tools/shot.sh name --seed=777 --hour=22`: screenshot
- `docs/STATUS.md`: where things stand
- `docs/ADDING_CONTENT.md`: add towns, goods, mobs, quests
