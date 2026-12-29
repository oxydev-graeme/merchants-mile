class_name FinchLayer
extends Node
## Shows Copper Finch in the town square and the stranded cart by the road (FirstMile), in the
## y-sorted Entities node. Finch walks over when they have something to say. They only change
## towns while you are too far away to see it.

signal finch_arrived  ## Finch has walked up to the player

const SPEED := 72.0
const TALK_PX := 24.0

var entities: Node2D
var player: Node2D
var finch: Node2D
var cart: Node2D
var _anim: SpriteAnimator
var _route: Array[Vector2] = []
var _think := 0.0
var _shown_at := ""
var _facing := Vector2.DOWN


func _process(delta: float) -> void:
	if player == null or FirstMile.state().is_empty():
		return
	_place_finch()
	if finch:
		_move_finch(delta)
	_place_cart()


func _far(pos: Vector2) -> bool:
	return pos.distance_to(player.global_position) > float(FirstMile.cfg("cart").show_within_tiles) * GameState.world.tile_size


## An open spot in the square of a town, a few steps from where you arrive.
static func spot(tid: String) -> Vector2:
	var w := GameState.world
	var tile := w.tile_of(w.town_position(tid)) + Vector2i(-4, 2)
	Pathfinder._gather_towns(tile - Vector2i(6, 6), tile + Vector2i(6, 6))
	var open := Pathfinder.nearest_open(tile, 6)
	return w.tile_center(open if open != Vector2i.MAX else tile)


func _place_finch() -> void:
	var f := FirstMile.state()
	var at := str(f.get("at", ""))
	var want := FirstMile.wants_town()
	if want != at and (at == "" or _far(spot(at))) and (want == "" or _far(spot(want))):
		f.at = want
		at = want
	if finch and (at != _shown_at or _far(finch.global_position)):
		finch.queue_free()
		finch = null
	if finch == null and at != "":
		var pos := spot(at)
		if not _far(pos):
			finch = Node2D.new()
			finch.name = "CopperFinch"
			_anim = SpriteAnimator.new()
			_anim.setup("copper_finch", {"color": "#c4713b", "size": [12, 16]})
			finch.add_child(_anim)
			finch.position = pos
			entities.add_child(finch)
			_shown_at = at
			_route.clear()


func _move_finch(delta: float) -> void:
	var gap := player.global_position - finch.global_position
	if not FirstMile.calls() or GameState.current_town_id != _shown_at:
		_route.clear()
		if gap.length() < 64.0:
			_facing = gap.normalized()
		_anim.animate(Vector2.ZERO, _facing, delta)
		return
	if gap.length() <= TALK_PX:
		_route.clear()
		_facing = gap.normalized()
		_anim.animate(Vector2.ZERO, _facing, delta)
		finch_arrived.emit()
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.4
		_route.assign(Array(Pathfinder.find_path(finch.global_position, player.global_position)))
	while not _route.is_empty() and finch.global_position.distance_to(_route[0]) < 2.0:
		_route.pop_front()
	var velocity := Vector2.ZERO
	if not _route.is_empty():
		var to := _route[0] - finch.global_position
		_facing = to.normalized()
		velocity = _facing * SPEED
		finch.global_position += (velocity * delta).limit_length(to.length())
	_anim.animate(velocity, _facing, delta)


func _place_cart() -> void:
	var c := FirstMile.cart()
	if c.is_empty() or c.has("gone"):
		return
	var w := GameState.world
	var pos := w.tile_center(Vector2i(int(c.x), int(c.y))) + Vector2(0, w.tile_size / 2.0)
	var far := _far(pos)
	if far and (c.has("choice") or not FirstMile.cart_waits()):
		c.gone = true
	if cart and (far or c.has("gone")):
		cart.queue_free()
		cart = null
	elif cart == null and not far:
		cart = _build_cart(int(c.idx))
		cart.position = pos
		entities.add_child(cart)
	if cart and not c.has("seen") and pos.distance_to(player.global_position) < float(FirstMile.cfg("cart").notice_tiles) * w.tile_size:
		c.seen = true
		Events.message.emit("A cart has lost a wheel beside the road.")


func _build_cart(idx: int) -> Node2D:
	var node := Node2D.new()
	node.name = "StrandedCart"
	var wreck := Sprite2D.new()
	wreck.texture = Visuals.sprite("stranded_cart", {"color": "#8b6540", "size": [28, 18]})
	wreck.offset = Vector2(0, -wreck.texture.get_height() / 2.0)
	node.add_child(wreck)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 9)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	body.add_child(shape)
	node.add_child(body)
	var carter := SpriteAnimator.new()
	carter.setup(["villager_a", "villager_b", "villager_c"][idx % 3])
	carter.position = Vector2(-20, 1)
	node.add_child(carter)
	return node


func finch_near(reach: float) -> bool:
	return finch != null and finch.global_position.distance_to(player.global_position) <= reach


func cart_near(reach: float) -> bool:
	return cart != null and cart.global_position.distance_to(player.global_position) <= reach


## What a click at world `pos` would talk to: "finch", "cart" or "".
func hit(pos: Vector2) -> String:
	if finch and Rect2(finch.global_position + Vector2(-9, -25), Vector2(18, 27)).has_point(pos):
		return "finch"
	if cart and Rect2(cart.global_position + Vector2(-28, -24), Vector2(44, 28)).has_point(pos):
		return "cart"
	return ""
