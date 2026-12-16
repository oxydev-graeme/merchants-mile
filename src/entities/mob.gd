class_name Mob
extends CharacterBody2D
## A hostile creature defined in data/mobs.json. Simple state machine:
##   WANDER -> (player within sight) -> CHASE -> (out of sight*1.3 for give_up_seconds,
##   or player safe in town) -> WANDER.
## Mobs never enter town safe zones or the circle of a lit campfire. "night" mobs fade away at dawn. Combat is optional by
## design: the player out-sprints most mobs and they give up once they lose you.

enum State { WANDER, CHASE }

var mob_id: String
var def: Dictionary
var hp: float
var state := State.WANDER
var _wander_dir := Vector2.ZERO
var _wander_t := 0.0
var _lost_t := 0.0
var _attack_cd := 0.0
var _windup := 0.0
var _aim := Vector2.ZERO
var _knockback := Vector2.ZERO
var _fading := false
var _facing := Vector2.DOWN
var _sprite: SpriteAnimator
var _player: Player
## A bounty pack's lair (world px): while wandering it drifts back if it strays too far.
var home := Vector2.INF
const HOME_LEASH := 120.0


## The country's danger where it was born (Danger); 0 = work it out from where it stands.
var level := 0


func setup(id: String, p_level: int = 0) -> void:
	mob_id = id
	level = p_level
	def = Content.get_entry("mobs", id)
	hp = float(def.get("hp", 20))


func _ready() -> void:
	if level <= 0:
		level = Danger.level_at(global_position)
	def = Danger.scaled_def(Content.get_entry("mobs", mob_id), level)
	hp = float(def.get("hp", 20))
	add_to_group("mobs")
	collision_layer = 4
	collision_mask = 1
	_sprite = SpriteAnimator.new()
	_sprite.setup(mob_id, def)
	_sprite.self_modulate = Danger.tint(level)
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	shape.position = Vector2(0, -3)
	add_child(shape)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var dark := GameClock.darkness()
	if str(def.get("active", "always")) == "night" and dark < 0.3 and not _fading:
		_fade_out()
	var to_player := _player.global_position - global_position
	var dist := to_player.length()
	var sight := lerpf(float(def.get("sight_day", 60)), float(def.get("sight_night", 100)), dark) * Weather.sight_mult()
	if _player.torch_held():
		# A torch lets you see, and be seen: creatures spot the flame from further off at night.
		sight *= lerpf(1.0, Content.cfg_f("torch.mob_sight_mult", 1.3), dark)
	var safe := GameState.current_town_id != "" or not GameState.camp_at(_player.global_position).is_empty()
	var speed := float(def.get("speed", 50))
	_attack_cd -= delta

	match state:
		State.WANDER:
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(1.0, 3.0)
				_wander_dir = Vector2.ZERO if randf() < 0.3 else Vector2.from_angle(randf() * TAU)
				if home != Vector2.INF and global_position.distance_to(home) > HOME_LEASH:
					_wander_dir = global_position.direction_to(home)
			velocity = _wander_dir * speed * 0.4
			if dist < sight and not safe and not _fading:
				state = State.CHASE
				_lost_t = 0.0
				Events.mob_alerted.emit(mob_id)
		State.CHASE:
			velocity = to_player.normalized() * speed
			if dist > sight * 1.3 or safe:
				_lost_t += delta
				if _lost_t > float(def.get("give_up_seconds", 3.0)):
					state = State.WANDER
					_wander_t = 0.0
			else:
				_lost_t = 0.0
			var reach := float(def.get("reach", 14))
			if safe or _fading:
				_windup = 0.0
			elif _windup > 0.0:
				velocity = Vector2.ZERO
				_windup -= delta
				if _windup <= 0.0:
					_attack_cd = float(def.get("attack_cooldown", 1.0))
					if dist <= reach + 2.0 and (dist < 5.0 or _aim.dot(to_player.normalized()) > 0.45):
						_player.take_damage(float(def.get("damage", 5)), _aim)
			elif dist < reach and _attack_cd <= 0.0:
				_aim = to_player.normalized()
				_windup = float(def.get("windup", 0.32))
			queue_redraw()

	# Keep out of town safe zones.
	var near := GameState.world.nearest_town(global_position)
	if not near.is_empty():
		var safe_r := GameState.world.town_radius_px(near.town)
		var tpos := GameState.world.tile_center(near.town.tile)
		if near.distance < safe_r * 1.1:
			velocity = (global_position - tpos).normalized() * speed
	# ...and out of the light of a lit campfire.
	var camp := GameState.camp_at(global_position, 1.1)
	if not camp.is_empty():
		velocity = (global_position - camp.center).normalized() * speed

	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	if velocity.length() > 1.0:
		_facing = velocity.normalized()
	move_and_slide()
	_sprite.animate(velocity, _facing, delta)
	if dist > Content.cfg_f("mobs.despawn_tiles", 40.0) * GameState.world.tile_size:
		queue_free()


func _draw() -> void:
	if hp <= 0.0:
		return
	if _windup > 0.0:
		draw_arc(Vector2.ZERO, float(def.get("reach", 14)) + 2, _aim.angle() - 1.1, _aim.angle() + 1.1, 12, Color("#ff8d52"), 2.0)
	if hp < float(def.get("hp", 20)) or _windup > 0.0:
		draw_rect(Rect2(-10, -25, 20, 3), Color("#2a171d"))
		draw_rect(Rect2(-9, -24, 18 * hp / float(def.get("hp", 20)), 1), Color("#ff8062"))


func take_hit(dmg: float, dir: Vector2) -> void:
	if hp <= 0.0:
		return
	queue_redraw()
	hp -= dmg
	Events.mob_hit.emit(mob_id)
	_knockback = dir * 220.0
	state = State.CHASE
	_sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
	if hp <= 0.0:
		_die()


func _die() -> void:
	for d in def.get("drops", []):
		if randf() < float(d.get("chance", 1.0)):
			var at := global_position + Vector2.from_angle(randf() * TAU) * randf_range(4.0, 10.0)
			GameState.drop_on_ground(str(d.good), int(d.get("qty", 1)), at, global_position)
	GameState.stats.kills = int(GameState.stats.get("kills", 0)) + 1
	Events.mob_killed.emit(mob_id, global_position)
	queue_free()


func _fade_out() -> void:
	_fading = true
	state = State.WANDER
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 2.0)
	tw.tween_callback(queue_free)
