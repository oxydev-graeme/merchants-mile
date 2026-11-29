class_name PedlarLayer
extends Node
## Shows the travelling pedlars (Pedlars) who are near the player as sprites in the y-sorted
## Entities node, moving them to where their timetable says they are each frame. Pedlars far
## away exist only as maths.

var entities: Node2D
var player: Node2D
var _nodes: Dictionary = {}  ## i -> Node2D (with a SpriteAnimator child)


func _process(delta: float) -> void:
	if player == null:
		return
	var show := Content.cfg_f("pedlars.show_within_tiles", 40.0) * GameState.world.tile_size
	for i in Pedlars.count():
		var st := Pedlars.state(i, GameClock.total_hours)
		var pos: Vector2 = st.pos
		var near := pos.distance_to(player.global_position) < show
		if near and not _nodes.has(i):
			var n := Node2D.new()
			n.name = "Pedlar%d" % i
			var anim := SpriteAnimator.new()
			anim.setup("pedlar")
			n.add_child(anim)
			n.position = pos
			entities.add_child(n)
			_nodes[i] = n
		elif not near and _nodes.has(i):
			_nodes[i].queue_free()
			_nodes.erase(i)
		if _nodes.has(i):
			var n: Node2D = _nodes[i]
			var v := (pos - n.position) / maxf(delta, 0.001)
			n.position = pos
			var anim: SpriteAnimator = n.get_child(0)
			anim.animate(Vector2.ZERO if st.resting or v.length() > 400.0 else v, st.dir, delta)


## Index of a pedlar within `reach` px of `pos`, or -1.
func near(pos: Vector2, reach: float) -> int:
	for i in _nodes:
		if (_nodes[i] as Node2D).global_position.distance_to(pos) <= reach:
			return i
	return -1


func shown_count() -> int:
	return _nodes.size()
