class_name GroundItem
extends Node2D
## One pickup lying on the ground (a view of a GameState.ground entry; GroundItemLayer owns it).
## It hops out of whatever dropped it (`from`) after `delay` seconds, bobs while it waits, and
## flies to the player once they are within pickup.magnet_radius and it fits in the pack.

const HOP_SECONDS := 0.35
const TAKE_DISTANCE := 7.0

var id := 0
var good := ""
var rest := Vector2.ZERO   ## where it lies (GameState's x, y)
var _layer: GroundItemLayer
var _sprite: Sprite2D
var _shadow: Sprite2D
var _from := Vector2.ZERO
var _delay := 0.0
var _hop := 1.0            ## 0..1 through the hop out; 1 = landed
var _pull := false
var _speed := 0.0
var _t := 0.0


func setup(p_id: int, p_good: String, p_rest: Vector2, from: Vector2, delay: float, layer: GroundItemLayer) -> void:
	id = p_id
	good = p_good
	rest = p_rest
	_layer = layer
	_delay = delay
	_from = rest if from == Vector2.INF else from
	_hop = 1.0 if from == Vector2.INF else 0.0
	position = rest if _hop >= 1.0 else _from
	_t = randf() * TAU
	_shadow = Sprite2D.new()
	_shadow.texture = Visuals.placeholder("pickup_shadow", Color(0, 0, 0, 0.28), [8, 3])
	_shadow.position = Vector2(0, 1)
	add_child(_shadow)
	_sprite = Sprite2D.new()
	var hd := Visuals.pickup(good)
	if hd:  # HD pickup art: 12 world px, already the right size, with its own tiny shadow
		_sprite.texture = hd
		_sprite.offset = Vector2(0, -hd.get_height() / 2.0)
		_shadow.visible = false
	else:
		_sprite.texture = Visuals.icon(good)
		_sprite.scale = Vector2(0.75, 0.75)  # 16x16 icons at 12 px: smaller than the player, still legible
		_sprite.offset = Vector2(0, -8)
	add_child(_sprite)
	visible = _delay <= 0.0


func _physics_process(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		if _delay > 0.0:
			return
		visible = true
	if _hop < 1.0:
		_hop = minf(1.0, _hop + delta / HOP_SECONDS)
		position = _from.lerp(rest, _hop)
		_sprite.position.y = -sin(_hop * PI) * 10.0
		return
	var player: Node2D = _layer.player if _layer else null
	if player == null:
		return
	var to := player.global_position - global_position
	var radius := Content.cfg_f("pickup.magnet_radius", 40.0)
	if not _pull and to.length() < radius:
		if GameState.can_pick_up(id):
			_pull = true
		elif to.length() < TAKE_DISTANCE * 2.0:
			_layer.pack_full()
	if _pull:
		_speed = minf(_speed + Content.cfg_f("pickup.magnet_accel", 900.0) * delta, 420.0)
		_sprite.position.y = move_toward(_sprite.position.y, -4.0, 40.0 * delta)
		if to.length() <= maxf(TAKE_DISTANCE, _speed * delta):
			if GameState.pick_up(id) <= 0:  # filled up on the way: drop back where it lay
				_pull = false
				_speed = 0.0
				position = rest
			return
		global_position += to.normalized() * _speed * delta
		_shadow.visible = false
	else:
		_t += delta * 3.0
		_sprite.position.y = -1.0 - (sin(_t) + 1.0)  # a slow 2 px bob says "pick me up"
