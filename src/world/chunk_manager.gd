class_name ChunkManager
extends Node2D
## Streams terrain around the player into two TileMapLayers: ground, and objects (trees,
## rocks: transparent tiles drawn over the ground; base building will add to this layer). Chunks within
## world.view_radius_chunks are loaded (a few per frame, nearest first) and chunks beyond
## radius + 1 are erased. Tile data comes from WorldModel.chunk_tiles(), a pure function,
## so moving generation onto WorkerThreadPool later is straightforward.

var world: WorldModel
var layer: TileMapLayer          ## ground
var object_layer: TileMapLayer   ## trees, rocks, (later) player-built structures
var _loaded: Dictionary = {}
var _queue: Array[Vector2i] = []
var _center := Vector2i(1 << 30, 0)


func setup(w: WorldModel) -> void:
	world = w
	var ts := TilePalette.build()
	layer = TileMapLayer.new()
	layer.tile_set = ts
	add_child(layer)
	object_layer = TileMapLayer.new()
	object_layer.tile_set = ts
	add_child(object_layer)


func chunk_of_pos(pos: Vector2) -> Vector2i:
	var cs := float(world.chunk_size * world.tile_size)
	return Vector2i(floori(pos.x / cs), floori(pos.y / cs))


func update_center(pos: Vector2, immediate: bool = false) -> void:
	var c := chunk_of_pos(pos)
	if c != _center:
		_center = c
		var r := Content.cfg_i("world.view_radius_chunks", 3)
		for k in _loaded.keys():
			if absi(k.x - c.x) > r + 1 or absi(k.y - c.y) > r + 1:
				_unload(k)
		_queue.clear()
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dy)
				if not _loaded.has(k):
					_queue.append(k)
		_queue.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	if immediate:
		while not _queue.is_empty():
			_load(_queue.pop_front())


func _process(_delta: float) -> void:
	for i in Content.cfg_i("world.chunks_per_frame", 2):
		if _queue.is_empty():
			return
		_load(_queue.pop_front())


func _load(c: Vector2i) -> void:
	if _loaded.has(c):
		return
	var cs := world.chunk_size
	var tiles := world.chunk_tiles(c)
	var ground: PackedInt32Array = tiles[0]
	var objects: PackedInt32Array = tiles[1]
	var ox := c.x * cs
	var oy := c.y * cs
	for ly in cs:
		for lx in cs:
			var x := ox + lx
			var y := oy + ly
			var variant := int(WorldModel.hash2(x, y, 991) * TilePalette.VARIANTS)
			var i := ly * cs + lx
			layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, ground[i]))
			if objects[i] >= 0:
				object_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, objects[i]))
	_loaded[c] = true


func _unload(c: Vector2i) -> void:
	var cs := world.chunk_size
	for ly in cs:
		for lx in cs:
			layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
			object_layer.erase_cell(Vector2i(c.x * cs + lx, c.y * cs + ly))
	_loaded.erase(c)


func loaded_count() -> int:
	return _loaded.size()
