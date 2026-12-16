class_name Player
extends CharacterBody2D
## The player character: eased movement, click-to-walk (A* via Pathfinder), sprint/stamina,
## melee attack, a held torch, taking damage.
## Persistent player data (gold, cargo, health, torch_lit) lives in GameState.player, not here.
##
## Movement eases: the walking velocity chases the wanted velocity exponentially (player.accel
## when speeding up, player.decel when slowing), so starts, stops and turns have weight.
## Click on the ground to walk there round obstacles; click a creature to walk up and strike it.
## Any movement key cancels a click path.

signal died

const FEET_SIZE := Vector2(6, 4)
const FEET_OFFSET := Vector2(0, -FEET_SIZE.y / 2.0)

const TORCH_GOOD := "torch"
const CLICK_MOB_RADIUS := 12.0   ## px from a mob's body that a click counts as "on" it
const REPATH_SECONDS := 0.3      ## how often a path to a moving target (or a dragged click) updates

var facing := Vector2.DOWN
var stamina: float
var exhausted := false
var knockback := Vector2.ZERO
var god_mode := false  ## console "god": take no damage
var can_attack := true  ## false while placing structures (Space/click builds instead)
var path := PackedVector2Array()  ## remaining click-to-walk waypoints (feet anchors)
var _move := Vector2.ZERO         ## eased walking velocity (without knockback)
var _attack_cd := 0.0
var _invuln := 0.0
var _dodge_cd := 0.0
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _chain_left := 0.0
var _chain := 0
var _goal := Vector2.INF          ## where the current click path ends
var _attack_id := 0               ## instance id of a clicked mob we're walking up to (0 = none)
var _mine_rect := Rect2()         ## a clicked rock we're walking up to (empty = none)
## Set by main: world pos -> {} or {"goal", "reached", "use"} (Main.use_at). Clicking a
## townsperson or a town building walks up to it and opens its window.
var use_at: Callable
var _use := {}                    ## the clicked thing we're walking up to use ({} = none)
var _repath_t := 0.0
var _stuck_t := 0.0
var _repaths := 0
var _had_torch := false
var _sprinting := false
var _sprite: SpriteAnimator
var _glow: PointLight2D           ## faint light so you can see your own feet at night
var _torch: Sprite2D
var _torch_light: PointLight2D
var _marker: ClickMarker
var _noise := FastNoiseLite.new()
var _time := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	_sprite = SpriteAnimator.new()
	_sprite.setup("player")
	add_child(_sprite)
	_sprite.stepped.connect(_on_step)
	Events.tavern_drink.connect(func(_t): stamina = Content.cfg_f("player.stamina_max", 100.0))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = FEET_SIZE
	shape.shape = rect
	shape.position = FEET_OFFSET
	add_child(shape)
	_glow = Lights.make(Content.cfg_f("player.night_glow_radius", 34.0), Color("#9fb4d8"))
	_glow.position = Vector2(0, -6)
	add_child(_glow)
	_torch = Sprite2D.new()
	_torch.texture = Visuals.sprite_or_null("torch_held")
	if _torch.texture == null:
		_torch.texture = _placeholder_torch()
	var tw := _torch.texture.get_width()
	_torch.hframes = 3 if tw % 3 == 0 and tw / 3 < _torch.texture.get_height() else 1
	_torch.offset = Vector2(0, -_torch.texture.get_height() / 2.0)
	add_child(_torch)
	_torch_light = Lights.make(Content.cfg_f("torch.light_radius", 120.0), Color("#ffc27a"))
	add_child(_torch_light)
	_marker = ClickMarker.new()
	add_child(_marker)
	_noise.seed = 7
	_noise.frequency = 6.0
	stamina = Content.cfg_f("player.stamina_max", 100.0)
	_had_torch = has_torch()


# --- Torch ---------------------------------------------------------------------------

func has_torch() -> bool:
	return GameState.cargo_qty(TORCH_GOOD) > 0


## True while the player is holding a lit torch (they must still own one).
func torch_held() -> bool:
	return bool(GameState.player.get("torch_lit", false)) and has_torch()


func toggle_torch() -> void:
	if torch_held():
		GameState.player.torch_lit = false
		Events.message.emit("You put the torch away.")
	elif has_torch():
		GameState.player.torch_lit = true
		Sfx.play("swing", -12.0, 0.1)
		Events.message.emit("You light a torch. Creatures will see you from further off.")
	else:
		Events.message.emit("You have no torch. Most markets sell them for a few coins.")


func _update_torch(delta: float) -> void:
	_time += delta
	var dark := GameClock.darkness()
	var held := torch_held()
	var owns := has_torch()
	if owns and not _had_torch:
		Events.message.emit("You have a torch. Press T to hold it up.")
	_had_torch = owns
	_torch.visible = held
	_glow.energy = dark * 0.5
	if not held:
		_torch_light.energy = 0.0
		return
	# Hand position per facing row (down, left, right, up), bobbing with the stride.
	var r := _sprite.row()
	var hand: Vector2 = [Vector2(-5, -4), Vector2(-5, -5), Vector2(5, -5), Vector2(5, -6)][r]
	hand.y += _stride_bob()
	_torch.position = hand
	# Held up behind the body when walking away from the camera.
	move_child(_torch, 0 if r == 3 else _sprite.get_index() + 1)
	if _torch.hframes > 1:
		_torch.frame = int(_time * 9.0) % 3
	var n := _noise.get_noise_1d(_time * 10.0)
	_torch_light.position = hand + Vector2(n * 0.6, -_torch.texture.get_height() + 2.0)
	_torch_light.energy = (0.2 + dark * 0.8) * (0.9 + 0.12 * n)
	_torch_light.texture_scale = Content.cfg_f("torch.light_radius", 120.0) * 2.0 / 256.0 * (1.0 + 0.03 * n)


## -1, 0 or +1 px with the walk cycle (body rises and dips).
func _stride_bob() -> float:
	if _move.length() < 4.0:
		return 0.0
	var c := _sprite.column()
	if _sprite.cols > 3:
		var phase := c % (_sprite.cols / 2)  # contact, down, passing, up
		return 1.0 if phase == 1 else (-1.0 if phase == 3 else 0.0)
	return -1.0 if c != 1 else 0.0


func _placeholder_torch() -> Texture2D:
	var img := Image.create_empty(15, 12, false, Image.FORMAT_RGBA8)
	var flames := [[Color("#ffd36b"), Color("#f08a2a")], [Color("#ffe58f"), Color("#e9772a")], [Color("#ffd36b"), Color("#f59a32")]]
	for f in 3:
		var x0 := f * 5
		for y in range(6, 12):
			img.set_pixel(x0 + 2, y, Color("#6b4426"))
		img.set_pixel(x0 + 1, 6, Color("#3a2a20"))
		img.set_pixel(x0 + 3, 6, Color("#3a2a20"))
		var tall := 5 if f == 1 else 4
		for y in range(6 - tall, 6):
			var outer: Color = flames[f][1]
			var inner: Color = flames[f][0]
			img.set_pixel(x0 + 2, y, inner)
			if y > 6 - tall + 1:
				img.set_pixel(x0 + 1, y, outer)
				img.set_pixel(x0 + 3, y, outer)
	return ImageTexture.create_from_image(img)


# --- Movement ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO:
		cancel_path()
	var on_paved := GameState.world.is_paved_near(global_position, Content.cfg_f("player.road_margin_px", 12.0))
	var speed := Content.cfg_f("player.speed", 64.0) * GameState.speed_mult(on_paved)
	# Wading a ford is slow, and slower with a cart.
	speed *= GameState.world.ground_speed(GameState.world.tile_of(global_position), bool(GameState.transport().get("wheels", false)))
	var smax := Content.cfg_f("player.stamina_max", 100.0)
	var want := input
	if input == Vector2.ZERO:
		want = _follow_path(delta)
	var sprinting := Input.is_action_pressed("sprint") and want != Vector2.ZERO and not exhausted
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
	var target := want * speed
	if not path.is_empty() and path.size() == 1:
		# Ease into the final click point instead of braking hard on it.
		target = target.limit_length(maxf(12.0, global_position.distance_to(path[0]) * 7.0))
	var rate := Content.cfg_f("player.accel", 12.0) if target.length() >= _move.length() else Content.cfg_f("player.decel", 14.0)
	_move = _move.lerp(target, 1.0 - exp(-rate * delta))
	if target == Vector2.ZERO and _move.length() < 1.0:
		_move = Vector2.ZERO
	if want != Vector2.ZERO:
		facing = want.normalized()
	_dodge_cd -= delta
	_chain_left -= delta
	if _chain_left <= 0.0:
		_chain = 0
	velocity = _move + knockback
	if _dodge_left > 0.0:
		velocity = _dodge_dir * 165.0
		_dodge_left -= delta
	knockback = knockback.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	# Don't keep pushing full speed into a wall once we've stopped wanting to.
	if get_slide_collision_count() > 0 and want == Vector2.ZERO:
		_move = _move.move_toward(Vector2.ZERO, 300.0 * delta)
	_sprite.animate(_move, facing, delta)
	_sprinting = sprinting

	_attack_cd -= delta
	_invuln -= delta
	_sprite.modulate.a = 0.5 if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0 else 1.0
	var regen := Content.cfg_f("player.health_regen", 0.5)
	if GameState.current_town_id != "":
		regen = Content.cfg_f("player.health_regen_town", 5.0)
	elif not GameState.camp_at(global_position).is_empty():
		regen = Content.cfg_f("player.health_regen_camp", 2.0)
	GameState.heal(regen * delta)
	_update_torch(delta)



func _on_step() -> void:
	var t := GameState.world.tile_of(global_position)
	var on_paved := GameState.world.is_paved(t)
	# Paving rings a little brighter than earth.
	var ground := str(Content.ids("tiles")[GameState.world.ground_at(t.x, t.y)])
	Sfx.play_step(str(Content.get_entry("tiles", ground).get("step", "")), -4.0 if on_paved else -6.0)
	var surface := str(Content.get_entry("tiles", ground).get("step", ""))
	match surface:
		"water":
			FxLayer.ripple(global_position)
		"sand":
			FxLayer.dust(global_position, Color(0.9, 0.82, 0.62, 0.6), 2 if not _sprinting else 4)
		"dirt":
			if _sprinting or randf() < 0.35:
				FxLayer.dust(global_position, Color(0.72, 0.6, 0.45, 0.55), 2 if not _sprinting else 4)
		"leaves":
			if randf() < 0.3:
				FxLayer.leaves(global_position)
		_:
			if _sprinting and not on_paved:
				_dust()


## A couple of pixels of kicked-up dust behind the feet.
func _dust() -> void:
	var d := Polygon2D.new()
	d.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	d.color = Color(0.85, 0.78, 0.62, 0.7)
	d.top_level = true
	d.global_position = global_position - facing * 4.0 + Vector2(randf_range(-2, 2), -1)
	d.z_index = -1
	add_child(d)
	var tw := d.create_tween().set_parallel()
	tw.tween_property(d, "global_position", d.global_position + Vector2(randf_range(-3, 3), -3), 0.35)
	tw.tween_property(d, "scale", Vector2(2, 2), 0.35)
	tw.tween_property(d, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(d.queue_free)


## Direction (unit or zero) along the click path; pops waypoints as they're reached.
func _follow_path(delta: float) -> Vector2:
	var target_mob := _attack_mob()
	if target_mob:
		_repath_t -= delta
		var to := target_mob.global_position - global_position
		if to.length() <= Content.cfg_f("player.attack_range", 22.0) * 0.8:
			facing = to.normalized()
			cancel_path()
			attack()
			return Vector2.ZERO
		if _repath_t <= 0.0:
			_repath_t = REPATH_SECONDS
			_set_path(target_mob.global_position, false)
	elif _attack_id != 0:
		cancel_path()  # it died or despawned
	elif not _use.is_empty():
		var u := _use
		if (u.reached as Callable).call():
			cancel_path()
			(u.use as Callable).call()
			return Vector2.ZERO
		_repath_t -= delta
		if _repath_t <= 0.0:  # townsfolk wander: follow them
			_repath_t = REPATH_SECONDS
			var goal: Vector2 = (u.goal as Callable).call()
			if not path.is_empty() and goal.distance_to(_goal) > 6.0 and not _set_path(goal, false):
				cancel_path()
				return Vector2.ZERO
		if path.is_empty():  # got as close as we could and still not there
			cancel_path()
			return Vector2.ZERO
	elif _mine_rect.has_area():
		var r := _mine_rect
		var near := Vector2(clampf(global_position.x, r.position.x, r.end.x), clampf(global_position.y, r.position.y, r.end.y))
		if near.distance_to(global_position) <= Mining.REACH * 0.9:
			facing = (r.get_center() - global_position).normalized()
			cancel_path()
			attack()
			return Vector2.ZERO
	elif Input.is_action_pressed("click") and _goal != Vector2.INF:
		# Holding the button down steers: the goal follows the cursor.
		_repath_t -= delta
		var m := get_global_mouse_position()
		if _repath_t <= 0.0 and m.distance_to(_goal) > 10.0:
			_repath_t = REPATH_SECONDS
			_set_path(m, false)
	if path.is_empty():
		return Vector2.ZERO
	var to_wp := path[0] - global_position
	var last := path.size() == 1
	if to_wp.length() < (1.0 if last else 4.0):
		path.remove_at(0)
		if path.is_empty():
			_goal = Vector2.INF
			_marker.hide_marker()
			return Vector2.ZERO
		to_wp = path[0] - global_position
	# Stuck on something (a mob, a pack animal, a corner)? Re-plan, then give up.
	if get_real_velocity().length() < 6.0 and _move.length() > 20.0:
		_stuck_t += delta
		if _stuck_t > 0.4:
			_stuck_t = 0.0
			_repaths += 1
			if _repaths > 2 or not _set_path(_goal, false):
				cancel_path()
				return Vector2.ZERO
	else:
		_stuck_t = 0.0
	return to_wp.normalized()


## Plan a path to `pos`. Returns false (and shows a "can't" marker if `announce`) when there's none.
func _set_path(pos: Vector2, announce: bool) -> bool:
	var p := Pathfinder.find_path(global_position, pos)
	if p.is_empty():
		if announce:
			_marker.show_at(pos, false)
		return false
	path = p
	_goal = p[p.size() - 1]
	if _attack_id == 0:
		_marker.show_at(_use.get("marker", _goal), true)
	return true


func cancel_path() -> void:
	_mine_rect = Rect2()
	_use = {}
	path = PackedVector2Array()
	_goal = Vector2.INF
	_attack_id = 0
	_repaths = 0
	_stuck_t = 0.0
	_marker.hide_marker()


## Left click in the world: strike a creature under the cursor (walking up to it if needed),
## swing at a rock or boulder (with a pickaxe), otherwise walk to the spot.
func click_at(pos: Vector2) -> void:
	cancel_path()
	var rock := Mining.at_tile(GameState.world.tile_of(pos)) if can_attack else {}
	if not rock.is_empty() and Mining.has_tool(rock.def):
		var r: Rect2 = rock.rect
		var near := Vector2(clampf(global_position.x, r.position.x, r.end.x), clampf(global_position.y, r.position.y, r.end.y))
		if near.distance_to(global_position) <= Mining.REACH:
			facing = (r.get_center() - global_position).normalized()
			attack()
			return
		_mine_rect = r
		_repath_t = REPATH_SECONDS
		_set_path(r.get_center(), true)
		return
	var mob := _mob_at(pos)
	if mob and can_attack:
		var to := mob.global_position - global_position
		if to.length() <= Content.cfg_f("player.attack_range", 22.0):
			facing = to.normalized()
			attack()
			return
		_attack_id = mob.get_instance_id()
		_repath_t = REPATH_SECONDS
		_set_path(mob.global_position, true)
		return
	var it: Dictionary = use_at.call(pos) if use_at.is_valid() else {}
	if not it.is_empty():
		if (it.reached as Callable).call():
			(it.use as Callable).call()
			return
		_use = it
		_repath_t = REPATH_SECONDS
		if not _set_path((it.goal as Callable).call(), true):
			_use = {}
		return
	_repath_t = REPATH_SECONDS
	_set_path(pos, true)


## The mob we're walking up to strike, or null if there's none (or it died).
func _attack_mob() -> Node2D:
	if _attack_id == 0:
		return null
	var o := instance_from_id(_attack_id)
	return o as Node2D if is_instance_valid(o) and not o.is_queued_for_deletion() else null


func _mob_at(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := CLICK_MOB_RADIUS
	for m in get_tree().get_nodes_in_group("mobs"):
		var d: float = (m.global_position + Vector2(0, -5)).distance_to(pos)
		if d < best_d:
			best = m
			best_d = d
	return best


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dodge") and can_attack:
		dodge(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	elif event.is_action_pressed("attack") and can_attack:
		attack()
	elif event.is_action_pressed("click"):
		click_at(get_global_mouse_position())
	elif event.is_action_pressed("torch"):
		toggle_torch()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Combat --------------------------------------------------------------------------

func dodge(dir: Vector2) -> void:
	if _dodge_cd > 0.0 or exhausted or stamina < 25.0:
		return
	cancel_path()
	stamina -= 25.0
	_dodge_dir = dir.normalized() if dir != Vector2.ZERO else -facing
	_dodge_left = 0.16
	_dodge_cd = 0.75
	_invuln = maxf(_invuln, 0.2)
	Sfx.play("swing", -9.0)


func attack() -> void:
	if _attack_cd > 0.0 or _dodge_left > 0.0:
		return
	_attack_cd = Content.cfg_f("player.attack_cooldown", 0.4)
	var reach := Content.cfg_f("player.attack_range", 22.0)
	var dmg := Content.cfg_f("player.attack_damage", 10.0) + Gear.weapon_bonus()
	if _chain == 2:
		dmg *= 1.65
		reach *= 1.15
	_swing_fx(reach)
	Sfx.play("swing", -3.0)
	var hit_mob := false
	for m in get_tree().get_nodes_in_group("mobs"):
		var to: Vector2 = m.global_position - global_position
		if to.length() <= reach and (to.length() < 8.0 or facing.dot(to.normalized()) > 0.3):
			m.take_hit(dmg, to.normalized())
			hit_mob = true
	if hit_mob:
		_chain = (_chain + 1) % 3
		_chain_left = 1.0
		var worn := Gear.use("weapon")
		if worn != "":
			Events.message.emit(worn)
	if not hit_mob:
		var rock := Mining.target(global_position, facing)
		if not rock.is_empty():
			var msg := Mining.strike(rock, global_position)
			if msg != "":
				Events.message.emit(msg)


func take_damage(amount: float, from_dir: Vector2) -> void:
	if _invuln > 0.0 or god_mode or GameState.current_town_id != "":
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
	arc.color = Color(1, 0.75, 0.22, 0.7) if _chain == 2 else Color(1, 1, 1, 0.45)
	arc.position = Vector2(0, -6)
	add_child(arc)
	var tw := create_tween()
	tw.tween_property(arc, "modulate:a", 0.0, 0.15)
	tw.tween_callback(arc.queue_free)
