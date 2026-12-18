class_name TraderLayer
extends Node
## Shows your hired traders (TradingHouse) who are near the player as walking figures in the
## y-sorted Entities node, placed each frame where their timetable says they are. Like
## PedlarLayer; traders far away exist only as data.

var entities: Node2D
var player: Node2D
var _nodes: Dictionary = {}  ## trader id -> Node2D (with a SpriteAnimator child)


func _ready() -> void:
	Events.traders_changed.connect(_prune)


func _process(delta: float) -> void:
	if player == null:
		return
	var show := Content.cfg_f("traders.show_within_tiles", 40.0) * GameState.world.tile_size
	for tr in GameState.traders + GameState.community.get("routes", []):
		if Fleet.is_ship(tr):
			continue
		var id := int(tr.id)
		var pos := TradingHouse.position(tr)
		var near := pos.distance_to(player.global_position) < show
		if near and not _nodes.has(id):
			var n := Node2D.new()
			n.name = "Trader%d" % id
			var anim := SpriteAnimator.new()
			anim.setup("hired_trader" if Visuals.sprite_or_null("hired_trader") else "pedlar")
			n.add_child(anim)
			var trailer := preload("res://src/entities/freight.gd").new()
			trailer.position = Vector2(-13, 0)
			n.add_child(trailer)
			n.position = pos
			entities.add_child(n)
			_nodes[id] = n
		elif not near and _nodes.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
		if _nodes.has(id):
			var n: Node2D = _nodes[id]
			var v := (pos - n.position) / maxf(delta, 0.001)
			n.position = pos
			var trailer := n.get_child(1)
			trailer.visible = not tr.cargo.is_empty()
			if v.length() > 0.1:
				trailer.position = trailer.position.lerp(-v.normalized() * 14, minf(1, delta * 12))
			var anim: SpriteAnimator = n.get_child(0)
			anim.animate(Vector2.ZERO if str(tr.state) == "rest" or v.length() > 400.0 else v, v.normalized() if v.length() > 0.1 else Vector2.DOWN, delta)


## Drop figures for traders who were dismissed or quit.
func _prune() -> void:
	var ids := {}
	for tr in GameState.traders + GameState.community.get("routes", []):
		ids[int(tr.id)] = true
	for id in _nodes.keys():
		if not ids.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)


func shown_count() -> int:
	return _nodes.size()
