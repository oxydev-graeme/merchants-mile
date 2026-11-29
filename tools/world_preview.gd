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
	var decks := {}
	var bi := Content.index_of("tiles", "bridge")
	var be := Content.index_of("tiles", "bridge_ew")
	var n_bridge := 0
	for c in w.overrides:
		for t in w.overrides[c]:
			if w.overrides[c][t] == bi or w.overrides[c][t] == be:
				n_bridge += 1
	var seen := {}
	var sizes: Array[int] = []
	for c in w.overrides:
		for t in w.overrides[c]:
			var v: int = w.overrides[c][t]
			if (v == bi or v == be) and not seen.has(t):
				var stack: Array[Vector2i] = [t]
				seen[t] = true
				var k := 0
				while not stack.is_empty():
					var q: Vector2i = stack.pop_back()
					k += 1
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var r: Vector2i = q + d
						var rv := w.tile_at(r.x, r.y)
						if (rv == bi or rv == be) and w.is_override(r) and not seen.has(r):
							seen[r] = true
							stack.append(r)
				sizes.append(k)
	sizes.sort()
	sizes.reverse()
	print("bridge tiles: %d in %d bridges, largest %s" % [n_bridge, sizes.size(), sizes.slice(0, 8)])
	print("towns: %d  roads: %d  rivers: %d (%s chunks long)" % [w.towns.size(), w.roads.size(), w.rivers.size(), w.rivers.map(func(r): return r.cells.size())])
	print("town types: ", types)
	print("biome cells: ", counts)
	print("saved ", out)
	get_tree().quit()
