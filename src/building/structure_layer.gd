class_name StructureLayer
extends Node
## Keeps one StructureNode per entry in GameState.structures, as children of the y-sorted
## entities node. Listens for Events.structure_built / structure_removed.

var entities: Node2D
var _nodes: Dictionary = {}  ## tile -> StructureNode


func setup(p_entities: Node2D) -> void:
	entities = p_entities
	for t in GameState.structures:
		_add(t)
	Events.structure_built.connect(_add)
	Events.structure_removed.connect(_remove)


func _add(t: Vector2i) -> void:
	if _nodes.has(t) or GameState.structure_at(t).is_empty():
		return
	var n := StructureNode.new()
	n.setup(t, GameState.world)
	entities.add_child(n)
	_nodes[t] = n


func _remove(t: Vector2i) -> void:
	if _nodes.has(t):
		_nodes[t].queue_free()
		_nodes.erase(t)


func node_count() -> int:
	return _nodes.size()


## The interactable structure (one with storage, fuel or rest) nearest `pos` within `reach_px`.
## Returns its tile, or Vector2i.MAX if none.
func interactable_near(pos: Vector2, reach_px: float) -> Vector2i:
	var best := Vector2i.MAX
	var best_d := reach_px
	var w := GameState.world
	var c := w.tile_of(pos)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := c + Vector2i(dx, dy)
			var d := GameState.structure_def(t)
			if d.is_empty() or not (d.has("storage") or d.has("fuel_good") or d.has("workshop") or d.get("rest", false)):
				continue
			var dist := pos.distance_to(w.tile_center(t))
			if dist < best_d:
				best_d = dist
				best = t
	return best
