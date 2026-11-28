class_name PackFollower
extends Node2D
## The player's pack animal or cart, trotting along behind. Purely visual: capacity and speed
## come from GameState.transport(). Follows a trail of the player's recent positions so it
## takes the same path (no collision, so it never gets stuck). Hidden when on foot.

const GAP := 14.0  ## distance behind the player along the trail, in pixels

var target: Node2D
var _sprite: SpriteAnimator
var _trail: Array[Vector2] = []
var _facing := Vector2.DOWN


func _ready() -> void:
	Events.transport_changed.connect(_rebuild)
	_rebuild(GameState.transport_id())


func _rebuild(id: String) -> void:
	if _sprite:
		_sprite.queue_free()
		_sprite = null
	visible = id != ""
	if id == "":
		return
	_sprite = SpriteAnimator.new()
	_sprite.setup(id, Content.get_entry("transports", id))
	add_child(_sprite)
	snap()


## Jump straight behind the target (after respawn, load or teleport).
func snap() -> void:
	if target == null:
		return
	_trail = [target.global_position]
	global_position = target.global_position + Vector2(0, -GAP)


func _physics_process(delta: float) -> void:
	if target == null or _sprite == null:
		return
	var head: Vector2 = target.global_position
	if _trail.is_empty() or _trail[-1].distance_to(head) > 2.0:
		_trail.append(head)
	if head.distance_to(global_position) > GAP * 8.0:
		snap()
		return
	# Walk the trail back from the head until GAP pixels are covered: that point is our goal.
	var goal := global_position
	var left := GAP
	for i in range(_trail.size() - 1, 0, -1):
		var seg := _trail[i].distance_to(_trail[i - 1])
		if seg >= left:
			goal = _trail[i].lerp(_trail[i - 1], left / seg)
			while i > 1:  # drop trail points we're past
				_trail.pop_front()
				i -= 1
			break
		left -= seg
	var step := goal - global_position
	var vel := step / maxf(delta, 0.0001)
	if step.length() > 0.3:
		_facing = step.normalized()
	global_position = goal
	_sprite.animate(vel if step.length() > 0.3 else Vector2.ZERO, _facing, delta)
