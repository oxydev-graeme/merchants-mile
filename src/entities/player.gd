class_name Player
extends CharacterBody2D
## The player character: movement, sprint/stamina, melee attack, lantern, taking damage.
## Persistent player data (gold, cargo, health) lives in GameState.player, not here.

signal died

var facing := Vector2.DOWN
var stamina: float
var exhausted := false
var knockback := Vector2.ZERO
var can_attack := true  ## false while placing structures (Space/click builds instead)
var _attack_cd := 0.0
var _invuln := 0.0
var _step_t := 0.0
var _sprite: SpriteAnimator
var _lantern: PointLight2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	_sprite = SpriteAnimator.new()
	_sprite.setup("player")
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	add_child(shape)
	_lantern = Lights.make(Content.cfg_f("player.lantern_radius", 90.0), Color("#ffe2a8"))
	_lantern.position = Vector2(0, -8)
	add_child(_lantern)
	stamina = Content.cfg_f("player.stamina_max", 100.0)


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var on_paved := GameState.world.is_paved(GameState.world.tile_of(global_position))
	var speed := Content.cfg_f("player.speed", 64.0) * GameState.speed_mult(on_paved)
	var smax := Content.cfg_f("player.stamina_max", 100.0)
	var sprinting := Input.is_action_pressed("sprint") and input != Vector2.ZERO and not exhausted
	if sprinting:
		speed *= Content.cfg_f("player.sprint_multiplier", 1.75)
		stamina -= Content.cfg_f("player.stamina_drain", 20.0) * delta
		if stamina <= 0.0:
			stamina = 0.0
			exhausted = true
	else:
		stamina = minf(smax, stamina + Content.cfg_f("player.stamina_regen", 15.0) * delta)
		if exhausted and stamina >= smax * Content.cfg_f("player.exhausted_recover_fraction", 0.3):
			exhausted = false
	if input != Vector2.ZERO:
		facing = input.normalized()
	velocity = input * speed + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	_sprite.animate(input * speed, facing, delta)
	if input != Vector2.ZERO:
		_step_t -= delta * (1.6 if sprinting else 1.0)
		if _step_t <= 0.0:
			_step_t = Content.cfg_f("audio.step_interval", 0.32)
			# Paving rings a little brighter than earth.
			Sfx.play("step", -4.0 if on_paved else -8.0, 0.15)
	else:
		_step_t = 0.0

	_attack_cd -= delta
	_invuln -= delta
	_sprite.modulate.a = 0.5 if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0 else 1.0
	var regen := Content.cfg_f("player.health_regen", 0.5)
	if GameState.current_town_id != "":
		regen = Content.cfg_f("player.health_regen_town", 5.0)
	elif not GameState.camp_at(global_position).is_empty():
		regen = Content.cfg_f("player.health_regen_camp", 2.0)
	GameState.heal(regen * delta)
	_lantern.energy = GameClock.darkness() * 1.2


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack") and can_attack:
		attack()


func attack() -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = Content.cfg_f("player.attack_cooldown", 0.4)
	var reach := Content.cfg_f("player.attack_range", 22.0)
	var dmg := Content.cfg_f("player.attack_damage", 10.0)
	_swing_fx(reach)
	Sfx.play("swing", -3.0)
	for m in get_tree().get_nodes_in_group("mobs"):
		var to: Vector2 = m.global_position - global_position
		if to.length() <= reach and (to.length() < 8.0 or facing.dot(to.normalized()) > 0.3):
			m.take_hit(dmg, to.normalized())


func take_damage(amount: float, from_dir: Vector2) -> void:
	if _invuln > 0.0 or GameState.current_town_id != "":
		return
	_invuln = 0.6
	knockback = from_dir * 160.0
	if GameState.damage_player(amount):
		died.emit()


func _swing_fx(reach: float) -> void:
	var arc := Polygon2D.new()
	var pts := PackedVector2Array([Vector2.ZERO])
	var a0 := facing.angle() - 0.9
	for i in 7:
		pts.append(Vector2.from_angle(a0 + i * 0.3) * reach)
	arc.polygon = pts
	arc.color = Color(1, 1, 1, 0.45)
	arc.position = Vector2(0, -6)
	add_child(arc)
	var tw := create_tween()
	tw.tween_property(arc, "modulate:a", 0.0, 0.15)
	tw.tween_callback(arc.queue_free)
