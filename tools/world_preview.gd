extends Node
## Renders the macro world map (biomes, roads, towns) to a PNG and prints stats.
## Usage: godot --headless --path . res://tools/world_preview.tscn -- --seed=123 --out=/tmp/map.png


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var seed_value := int(args.get("seed", "12345"))
	var t0 := Time.get_ticks_msec()
	var w := WorldGen.generate(seed_value)
	var ms := Time.get_ticks_msec() - t0
	var img := MapRenderer.render(w, 3)
	var out := str(args.get("out", "user://map.png"))
	img.save_png(out)
	var counts := {}
	for i in w.macro.size():
		var id := w.biome_id(w.macro[i])
		counts[id] = int(counts.get(id, 0)) + 1
	var types := {}
	for t in w.towns:
		types[t.type] = int(types.get(t.type, 0)) + 1
	print("seed %d (used %d) generated in %d ms" % [seed_value, w.world_seed, ms])
	print("towns: %d  roads: %d" % [w.towns.size(), w.roads.size()])
	print("town types: ", types)
	print("biome cells: ", counts)
	print("saved ", out)
	get_tree().quit()
