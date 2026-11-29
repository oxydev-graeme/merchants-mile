class_name GroundItemLayer
extends Node
## Shows GameState.ground (felled logs, stone, berries, mob drops) as small sprites in the
## y-sorted Entities node, and pulls them to the player: within pickup.magnet_radius, if at
## least one unit fits, a pickup accelerates toward the player and is taken on arrival
## (GameState.pick_up -> Events.item_picked_up -> a soft blip). Pickups in quick succession are
## summed into one log line. Only items near the player get nodes.

const NEAR_TILES := 40.0  ## items closer than this have nodes; the rest wait in GameState

var entities: Node2D
var player: Node2D
var _nodes: Dictionary = {}       ## id -> GroundItem
var _scan := 0.0
var _tally: Dictionary = {}       ## good -> qty picked up since the last log line
var _tally_wait := 0.0
var _full_said := 0.0             ## seconds until "pack is full" may be said again


func setup(p_entities: Node2D, p_player: Node2D) -> void:
	entities = p_entities
	player = p_player
	Events.ground_item_added.connect(_on_added)
	Events.ground_item_removed.connect(_on_removed)
	Events.item_picked_up.connect(_on_picked)
	_sync()


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.5
		_sync()
	_full_said = maxf(0.0, _full_said - delta)
	if not _tally.is_empty():
		_tally_wait -= delta
		if _tally_wait <= 0.0:
			_say_tally()


func node_count() -> int:
	return _nodes.size()


## Creates nodes for items that came near, frees the ones left far behind.
func _sync() -> void:
	if player == null:
		return
	var far := NEAR_TILES * GameState.world.tile_size
	for id in GameState.ground:
		var it: Dictionary = GameState.ground[id]
		var near := player.global_position.distance_to(Vector2(float(it.x), float(it.y))) < far
		if near and not _nodes.has(id):
			_make(id, Vector2.INF, 0.0)
	for id in _nodes.keys():
		if not GameState.ground.has(id) or player.global_position.distance_to(_nodes[id].rest) > far * 1.2:
			_nodes[id].queue_free()
			_nodes.erase(id)


func _make(id: int, from: Vector2, delay: float) -> void:
	var it: Dictionary = GameState.ground[id]
	var n := GroundItem.new()
	n.setup(id, str(it.good), Vector2(float(it.x), float(it.y)), from, delay, self)
	entities.add_child(n)
	_nodes[id] = n


func _on_added(id: int, from: Vector2, delay: float) -> void:
	if GameState.ground.has(id) and entities:
		_make(id, from, delay)


func _on_removed(id: int) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)


func _on_picked(g: String, qty: int) -> void:
	_tally[g] = int(_tally.get(g, 0)) + qty
	_tally_wait = 0.6


func _say_tally() -> void:
	var parts: Array[String] = []
	for g in _tally:
		parts.append("%d %s" % [int(_tally[g]), str(Content.get_entry("goods", g).get("name", g)).to_lower()])
	_tally = {}
	Events.message.emit("Picked up " + ", ".join(parts) + ".")


## Called by a GroundItem the player walked onto without room for it.
func pack_full() -> void:
	if _full_said <= 0.0:
		_full_said = 8.0
		Events.message.emit("Your pack is full. Things stay on the ground until you make room.")
