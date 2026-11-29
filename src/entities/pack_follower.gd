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
var _vel := Vector2.ZERO  ## smoothed, for the walk animation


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
	global_position = target.global_position + Vector2(0, -GAP)
	_trail = [global_position, target.global_position]  # exactly GAP of trail, so no lurch on the first step
	_vel = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if target == null or _sprite == null:
		return
	var head: Vector2 = target.global_position
	if _trail.is_empty() or _trail[-1].distance_to(head) > 2.0:
		_trail.append(head)
	if head.distance_to(global_position) > GAP * 8.0:
		snap()
		return
	var goal := _goal(head)
	var step := goal - global_position
	global_position = goal
	# Smooth the velocity the animation sees, and turn with some hysteresis, so a diagonal walk
	# doesn't flick between the side and front rows every tick.
	_vel = _vel.lerp(step / maxf(delta, 0.0001), 0.3)
	if step.length() > 0.05:
		_turn(step)
	_sprite.animate(_vel if _vel.length() > 4.0 else Vector2.ZERO, _facing, delta)


## The point GAP pixels back along the trail, measured from the player's actual position (not
## the last trail point, which lags by up to 2 px: steering to that made the follower stop and
## lurch, worst for slow transports). Drops trail points it has passed.
func _goal(head: Vector2) -> Vector2:
	var left := GAP
	var prev := head
	for i in range(_trail.size() - 1, -1, -1):
		var p := _trail[i]
		var seg := prev.distance_to(p)
		if seg >= left and seg > 0.0:
			if i > 0:
				_trail = _trail.slice(i)
			return prev.lerp(p, left / seg)
		left -= seg
		prev = p
	return global_position  # trail shorter than GAP (player backed into us): wait


func _turn(step: Vector2) -> void:
	var d := step.normalized()
	var was_side := absf(_facing.x) > absf(_facing.y)
	var side := absf(d.x) > absf(d.y) * (1.25 if not was_side else 0.8)
	if side:
		_facing = Vector2(signf(d.x), 0.0)
	else:
		_facing = Vector2(0.0, signf(d.y) if d.y != 0.0 else signf(_facing.y + 0.0001))
