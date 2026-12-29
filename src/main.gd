extends Node2D
## Composition root: builds the scene tree in code from GameState and wires systems together.
##
##   Main
##   ├─ ChunkManager (TileMapLayer terrain)
##   ├─ Entities (y-sorted): TownNodes, StructureNodes, Player (+Camera2D), PackFollower, Mobs
##   ├─ StructureLayer (keeps StructureNodes in sync with GameState.structures)
##   ├─ MobSpawner
##   ├─ DayNight (CanvasModulate)
##   ├─ Vignette (CanvasLayer 5: screen darkening, hard at night, eased back by a torch)
##   ├─ UI CanvasLayer 10 (always processes): Hud, TradeWindow, MapWindow, JournalWindow, BuildWindow, StorageWindow,
##   │     InventoryWindow (I), PauseMenu (Esc). The pixel-font theme (UiKit.theme) is merged into Godot's default theme.
##   └─ BuildMode (placement ghost; last child so it sees input before the player)
##
## Command-line options (after `--`), used for screenshots and testing:
##   --new (ignore the save and start a new world)  --seed=N  --hour=H  --town=I (start at the I-th town)  --offset=X,Y (tiles from there)
##   --mobs=N (spawn N mobs nearby)  --open=harbour|shipyard|warehouse|customs|voyage|trade|map|journal|notices|stable|inn|tavern|workshop|traders|build|storage|camp_workshop|pack|menu|settings|controls|load|save_slots|pedlar|smuggler
##   --build=id@dx,dy+id@dx,dy (place structures, tiles from the player, materials free)  --place=id (enter build mode)
##   --event=id[@I] (start a market event in the start town, or the I-th town, and hear of it)
##   --mile (with --shot: start the guided opening; every other new game has it)  --know-road (skip it)
##   --cmd="tp 100 200;give stone 5" (run console commands)  --zoom=Z (camera zoom; 3 is normal)
##   --torch (give a torch and hold it up)  --walk=left|right|up|down (walking when the shot is taken)  --give=good:qty,...  --transport=id  --gold=N  --shot=/abs/path.png  --frames=N (wait before shot)

var world_node: ChunkManager
var entities: Node2D
var player: Player
var pack: PackFollower
var ground_items: GroundItemLayer
var spawner: MobSpawner
var ui: CanvasLayer
var hud: Hud
var trade: TradeWindow
var map_window: MapWindow
var journal: JournalWindow
var build_window: BuildWindow
var storage_window: StorageWindow
var inventory: InventoryWindow
var pause_menu: PauseMenu
var console: Console
var pedlars: PedlarLayer
var pedlar_window: PedlarWindow
var talk_window: TalkWindow
var voyage_window: VoyageWindow
var traders: TraderLayer
var finches: FinchLayer
var workshop_window: WorkshopWindow
var build_mode: BuildMode
var structure_layer: StructureLayer
var _args: Dictionary = {}
var cam: Camera2D


var country_window := preload("res://src/ui/country_window.gd").new()
var countryside := preload("res://src/world/backcountry.gd").new()

func _ready() -> void:
	Controls.ensure()
	UiKit.install_theme()
	Settings.load_and_apply()
	_args = _parse_args()
	if not GameState.has_game():
		# Continue the saved game on launch unless told otherwise.
		var fresh_requested := _args.has("seed") or _args.has("new") or _args.has("shot")
		if SaveSystem.latest_slot() > 0:
			SaveSystem.use_slot(SaveSystem.latest_slot())
		if fresh_requested or not SaveSystem.has_save() or not SaveSystem.load_game():
			if fresh_requested and SaveSystem.has_save() and SaveSystem.free_slot() > 0:
				SaveSystem.use_slot(SaveSystem.free_slot())  # a fresh world doesn't save over the last one
			GameState.new_game(int(_args.get("seed", "-1")))
			if _args.has("know-road"):
				FirstMile.by_letter(int(Content.single("finch").letter_day))
			elif not _args.has("shot") or _args.has("mile"):
				FirstMile.begin()
		else:
			Events.message.emit.call_deferred("Welcome back. Your game was loaded (start fresh with --new).")
	var w := GameState.world

	if _args.has("shot") and _args.get("yard", "") in ["depot", "smokehouse"] and Legacies.begin() == "":
		GameState.legacy.yard = _args.yard
		GameState.legacy.step = 4
		_args.town = w.towns.find(w.town_by_id[GameState.legacy.port])
	world_node = ChunkManager.new()
	add_child(world_node)
	w.prepare_manors()
	world_node.setup(w)

	# Under the y-sorted entities: footfall dust and ripples, water glints, birds on the ground.
	FxLayer.ground = FxLayer.new()
	FxLayer.ground.name = "FxGround"
	add_child(FxLayer.ground)
	var life_low := Node2D.new()
	life_low.name = "LifeLow"
	add_child(life_low)

	add_child(countryside)
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	world_node.prop_parent = entities
	countryside.place_manors(entities)
	for t in w.towns:
		var tn := TownNode.new()
		tn.setup(t, w)
		entities.add_child(tn)
	for s in w.sites:
		var sn := SiteNode.new()
		sn.setup(s, w)
		entities.add_child(sn)
	for b in w.bridges:  # a toll keeper's hut by each road bridge (Tolls)
		var spot := _booth_spot(w, b)
		if spot != Vector2i.MAX:
			var hut := Sprite2D.new()
			hut.name = "TollBooth"
			hut.texture = Visuals.sprite("toll_booth")
			hut.offset = Vector2(0, -hut.texture.get_height() / 2.0)
			hut.position = w.tile_center(spot) + Vector2(0, w.tile_size / 2.0)
			entities.add_child(hut)

	player = Player.new()
	entities.add_child(player)
	player.global_position = _start_position()
	player.died.connect(_on_player_died, CONNECT_DEFERRED)
	player.use_at = use_at
	world_node.focus = player
	pack = PackFollower.new()
	pack.target = player
	entities.add_child(pack)
	var companion := preload("res://src/entities/companion.gd").new()
	companion.target = player
	entities.add_child(companion)
	cam = Camera2D.new()
	var z := Content.cfg_f("camera.zoom", 3.0)
	if float(Settings.get_value("zoom")) > 0.0:
		z = clampf(float(Settings.get_value("zoom")), Content.cfg_f("camera.min_zoom", 2.0), Content.cfg_f("camera.max_zoom", 5.0))
	_zoom_target = z
	cam.zoom = Vector2.ONE * _cam_zoom()
	get_viewport().size_changed.connect(func(): set_zoom(_zoom_target))
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)

	pedlars = PedlarLayer.new()
	pedlars.entities = entities
	pedlars.player = player
	add_child(pedlars)

	traders = TraderLayer.new()
	traders.entities = entities
	traders.player = player
	add_child(traders)
	finches = FinchLayer.new()
	finches.entities = entities
	finches.player = player
	add_child(finches)
	finches.finch_arrived.connect(_talk_finch)
	var traffic := preload("res://src/entities/traffic.gd").new()
	traffic.entities = entities
	traffic.player = player
	add_child(traffic)

	# Over the entities: chips and smoke, leaves, butterflies, birds in flight, cloud shadows, and
	# fireflies (unshaded, so they glow through the night tint).
	FxLayer.air = FxLayer.new()
	FxLayer.air.name = "FxAir"
	add_child(FxLayer.air)
	var life := AmbientLife.new()
	life.player = player
	life.low = life_low
	life.high = Node2D.new()
	life.high.name = "LifeHigh"
	add_child(life.high)
	life.clouds = ColorRect.new()
	life.clouds.name = "CloudShadows"
	add_child(life.clouds)
	life.glow = Node2D.new()
	life.glow.name = "LifeGlow"
	add_child(life.glow)
	add_child(life)
	Events.rock_struck.connect(func(t: Vector2i, broke: bool, material: String):
		FxLayer.chips(GameState.world.tile_center(t) + Vector2(0, 2), material, broke))

	var glow := GlowLayer.new()
	glow.player = player
	add_child(glow)

	ground_items = GroundItemLayer.new()
	add_child(ground_items)
	ground_items.setup(entities, player)

	structure_layer = StructureLayer.new()
	add_child(structure_layer)
	structure_layer.setup(entities)

	spawner = MobSpawner.new()
	add_child(spawner)
	spawner.setup(entities, player)

	add_child(DayNight.new())
	var weather := WeatherLayer.new()
	weather.player = player
	add_child(weather)
	var fire := preload("res://src/world/brush_fire.gd").new()
	fire.name = "BrushFire"
	add_child(fire)
	weather.lightning.connect(fire.lightning)
	var vignette := Vignette.new()
	vignette.player = player
	add_child(vignette)

	ui = CanvasLayer.new()
	ui.layer = 10
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	hud = Hud.new()
	hud.player = player
	ui.add_child(hud)
	trade = TradeWindow.new()
	ui.add_child(trade)
	trade.closed.connect(FirstMile.settle)
	map_window = MapWindow.new()
	ui.add_child(map_window)
	journal = JournalWindow.new()
	ui.add_child(journal)
	build_window = BuildWindow.new()
	ui.add_child(build_window)
	storage_window = StorageWindow.new()
	ui.add_child(storage_window)
	workshop_window = WorkshopWindow.new()
	ui.add_child(workshop_window)
	inventory = InventoryWindow.new()
	inventory.player = player
	ui.add_child(inventory)
	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	pause_menu.save_requested.connect(func(): SaveSystem.save_game(player.global_position))
	pause_menu.save_as_requested.connect(_save_as)
	pause_menu.load_requested.connect(_load_slot)
	pause_menu.new_game_requested.connect(_new_world)
	pause_menu.quit_requested.connect(_quit)
	pause_menu.title_requested.connect(_to_title)
	pedlar_window = PedlarWindow.new()
	ui.add_child(pedlar_window)
	talk_window = TalkWindow.new()
	ui.add_child(talk_window)
	voyage_window = VoyageWindow.new()
	ui.add_child(voyage_window)
	Events.player_sailed.connect(_on_sailed)
	Events.site_added.connect(func(site: Dictionary):
		var sn := SiteNode.new()
		sn.setup(site, GameState.world)
		entities.add_child(sn))
	console = Console.new()
	console.main = self
	ui.add_child(country_window)
	ui.add_child(console)
	hud.pack_pressed.connect(func(): if not get_tree().paused: inventory.open())
	hud.menu_pressed.connect(func(): if not get_tree().paused: pause_menu.open())

	build_mode = BuildMode.new()
	build_mode.player = player
	add_child(build_mode)
	build_window.picked.connect(build_mode.start)

	world_node.update_center(player.global_position, true)
	var fresh := GameState.visited.is_empty()
	_update_town_presence()
	if fresh:
		var next := "Someone in a plumed hat is walking over." if FirstMile.active() else "Open J to start The Salt Road."
		Events.message.emit("You arrive in %s with %d gold and an empty pack. %s" % [GameState.town_name(GameState.current_town_id), GameState.gold(), next])
	if not Content.errors.is_empty():
		Events.message.emit("Content has %d errors; see the debugger output." % Content.errors.size())
	Fog.reveal(player.global_position, Content.cfg_f("fog.sight_tiles", 40.0))
	_run_debug_args()


## A clear tile beside a bridge's first bank, off the road, for the toll keeper's hut.
static func _booth_spot(w: WorldModel, b: Dictionary) -> Vector2i:
	var side := Vector2i(1, 0) if b.vertical else Vector2i(0, 1)
	var from: Vector2i = b.from
	for k in [3, 4, 5, -3, -4, -5]:
		var q: Vector2i = from + side * int(k)
		if w.is_walkable(q) and not w.is_override(q) and w.is_walkable(q + Vector2i(0, 1)):
			return q
	return Vector2i.MAX


func _start_position() -> Vector2:
	var w := GameState.world
	var pos: Array = GameState.player.get("pos", [])
	if pos.size() == 2:
		return Pathfinder.restore_position(Vector2(float(pos[0]), float(pos[1])))
	var tid := str(GameState.player.get("last_town", w.towns[0].id))
	return w.town_position(tid) + Vector2(0, 24)


func _process(delta: float) -> void:
	GameState.player_px = player.global_position
	world_node.update_center(player.global_position)
	_check_bridge_toll()
	_update_town_presence()
	hud.context_prompt = build_mode.prompt() if build_mode.is_active() else _structure_prompt()
	if GameState.current_town_id != "" and not build_mode.is_active():
		hud.context_prompt = _town_prompt()
	if hud.context_prompt == "" and GameState.current_town_id == "":
		var site := Sites.near(player.global_position)
		hud.context_prompt = Sites.prompt(site) if not site.is_empty() else Mining.prompt(player.global_position, player.facing)
	if not build_mode.is_active():
		if countryside.place == "Gate":
			hud.context_prompt = "[H] "+countryside.place
		elif hud.context_prompt == "" and countryside.water != "":
			hud.context_prompt = "[F] Fish"
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.5
		for s in Sites.look_around(player.global_position):
			Events.message.emit("You come across %s." % _a(Sites.name_of(s).to_lower()))
		Fog.reveal(player.global_position, Content.cfg_f("fog.sight_tiles", 40.0))
		_update_smuggler()
	if _smuggler_node:
		(_smuggler_node.get_child(0) as SpriteAnimator).animate(Vector2.ZERO, Vector2.RIGHT, delta)
	var pi := pedlars.near(player.global_position, REACH_PX)
	hud.priority_prompt = "[E] Trade with %s, a travelling pedlar" % Pedlars.name_of(pi) if pi >= 0 else ""
	if hud.priority_prompt == "" and _smuggler_in_reach():
		hud.priority_prompt = "[E] Deal with %s, a smuggler" % Smugglers.name_of(_smuggler.tile, int(_smuggler.night))
	if not build_mode.is_active() and finches.finch_near(TALK_PX):
		hud.priority_prompt = "[E] Talk to Copper Finch"
	elif not build_mode.is_active() and finches.cart_near(TALK_PX + 8.0):
		hud.priority_prompt = "[E] Talk to the carter"
	elif not build_mode.is_active():
		if countryside.place in COUNTRY_ACTIONS:
			hud.priority_prompt = "[E] " + COUNTRY_ACTIONS[countryside.place]
		elif countryside.near_manor(player.global_position):
			hud.priority_prompt = "[E] Investigate abandoned manor"
	_prev_pos = player.global_position
	_update_cursor()


const REACH_PX := 22.0
const TALK_PX := 30.0  ## Copper Finch and the carter
var _zoom_target := 3.0
var _zoom_tween: Tween


## The window fills any screen with no bars (stretch mode "disabled"), so the UI keeps its pixel
## size whatever the window. The world scales instead: zoom is multiplied by window height over
## the design height (720), so a maximised window shows the same stretch of country, just
## bigger (a wider screen sees a little more to the sides). Keeps spawn ranges honest.
func _view_scale() -> float:
	var design := float(ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	return maxf(0.25, get_viewport().get_visible_rect().size.y / design)


## The camera zoom for the chosen zoom level at this window size.
func _cam_zoom() -> float:
	return _zoom_target * _view_scale()


## Mouse wheel zoom for the game view, in config "camera.zoom_step" steps between min_zoom and
## max_zoom (half steps can shimmer a little on pixel art; whole numbers are crispest). Eased,
## and remembered in Settings. `z` is the level at the design height (see _view_scale).
func set_zoom(z: float, smooth: bool = false) -> void:
	_zoom_target = clampf(z, Content.cfg_f("camera.min_zoom", 2.0), Content.cfg_f("camera.max_zoom", 5.0))
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	if smooth:
		_zoom_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_zoom_tween.tween_property(cam, "zoom", Vector2.ONE * _cam_zoom(), 0.15)
	else:
		cam.zoom = Vector2.ONE * _cam_zoom()
	if not _args.has("shot"):
		Settings.set_value("zoom", _zoom_target)


func _zoom_step(dir: float) -> void:
	set_zoom(_zoom_target + dir * Content.cfg_f("camera.zoom_step", 0.5), true)
var _look_t := 0.0
var _prev_pos := Vector2.INF  ## where the player was last frame (tolls turn you back to it)
var _toll_bridge := -1        ## the bridge already paid for (until you're well away from it)
var _toll_msg_ms := 0
var _smuggler: Dictionary = {}  ## Smugglers.near: the smuggler at a fire near you, or {}
var _smuggler_node: Node2D
var _smugglers_met: Dictionary = {}


# --- Tolls (Tolls) -------------------------------------------------------------------

## True if the player walked here since last frame (not teleported, respawned or loaded).
func _stepped() -> bool:
	return _prev_pos != Vector2.INF and _prev_pos.distance_to(player.global_position) < 2.0 * GameState.world.tile_size


func _turn_back(msg: String) -> void:
	player.global_position = _prev_pos
	player.cancel_path()
	if Time.get_ticks_msec() - _toll_msg_ms > 2500:
		_toll_msg_ms = Time.get_ticks_msec()
		Events.message.emit(msg)


func _check_bridge_toll() -> void:
	var w := GameState.world
	var pos := player.global_position
	var bi := w.bridge_at(w.tile_of(pos))
	if bi >= 0 and bi != _toll_bridge:
		if not _stepped() or GameState.current_town_id != "":
			_toll_bridge = bi
			return
		var near := w.nearest_town(pos)
		var r := Tolls.pay(Tolls.bridge_due(), "the bridge", str(near.town.id) if not near.is_empty() else "", randf())
		if not r.ok:
			_turn_back(str(r.msg))
			return
		_toll_bridge = bi
		if str(r.msg) != "":
			Events.message.emit(str(r.msg))
	elif bi < 0 and _toll_bridge >= 0:
		var mid := w.tile_center(w.bridges[_toll_bridge].mid)
		if pos.distance_to(mid) > Content.cfg_f("tolls.rearm_tiles", 14.0) * w.tile_size:
			_toll_bridge = -1


# --- Smugglers at camps (Smugglers) ----------------------------------------------------

func _update_smuggler() -> void:
	_smuggler = Smugglers.near(player.global_position, Content.cfg_f("smugglers.show_within_tiles", 16.0))
	if _smuggler.is_empty():
		if _smuggler_node:
			_smuggler_node.queue_free()
			_smuggler_node = null
		return
	var key := "%s:%d" % [str(_smuggler.tile), int(_smuggler.night)]
	if _smuggler_node == null:
		_smuggler_node = Node2D.new()
		_smuggler_node.name = "Smuggler"
		var anim := SpriteAnimator.new()
		anim.setup("smuggler")
		_smuggler_node.add_child(anim)
		entities.add_child(_smuggler_node)
	_smuggler_node.position = _smuggler.pos
	if not _smugglers_met.has(key):
		_smugglers_met[key] = true
		Events.message.emit("A hooded figure steps into your firelight: %s, a smuggler, with goods that have paid no duty." % Smugglers.name_of(_smuggler.tile, int(_smuggler.night)))


func _smuggler_in_reach() -> bool:
	return _smuggler_node != null and not _smuggler.is_empty() and _smuggler_node.global_position.distance_to(player.global_position) <= REACH_PX + 8.0


static func _a(noun: String) -> String:
	return ("an " if "aeiou".contains(noun.left(1)) else "a ") + noun


func _enter_expedition(site: Dictionary) -> void:
	var view := preload("res://src/ui/expedition_window.gd").new()
	view.trip.setup(site)
	view.leave.connect(func(destination: Dictionary):
		view.queue_free()
		get_tree().paused = false
		if not destination.is_empty():
			teleport(GameState.world.tile_center(destination.tile + Vector2i.DOWN))
			Events.message.emit("The tunnel opens beneath another tower. Passage added to the Atlas."))
	ui.add_child(view)


## Search a ruin, wreck or camp, or rest at a shrine. False if there's no site in reach.
func _interact_site() -> bool:
	if GameState.current_town_id != "":
		return false
	var site := Sites.near(player.global_position)
	if site.is_empty():
		return false
	if Sites.is_spent(site) and preload("res://src/world/expedition.gd").eligible(site):
		_enter_expedition(site)
		return true
	var r := Sites.use(site)
	Events.message.emit(str(r.msg))
	if r.get("rest", false):
		player.stamina = Content.cfg_f("player.stamina_max", 100.0)
	if r.has("wake"):
		var wake: Array = r.wake
		for i in int(wake[1]):
			var mob := Mob.new()
			mob.setup(str(wake[0]))
			mob.position = Sites.base_of(site) + Vector2.from_angle(TAU * i / float(wake[1]) + 0.4) * 30.0
			entities.add_child(mob)
	return true


func _structure_prompt() -> String:
	if GameState.current_town_id != "":
		return ""
	var t := structure_layer.interactable_near(player.global_position, REACH_PX)
	if t == Vector2i.MAX:
		return ""
	var d := GameState.structure_def(t)
	if d.has("storage"):
		if GameState.Community.protected_tile(t):
			return "[E] Public waystation"
		return "[E] Open the chest (%d / %d)" % [roundi(GameState.storage_weight(t)), int(GameState.storage_capacity(t))]
	if d.has("workshop"):
		var ws: Dictionary = GameState.structure_at(t).workshop
		Workshops.update(d.workshop, ws)
		return "[E] %s: %s" % [d.name, Workshops.status_text(d.workshop, ws)]
	if d.id == "cottage":
		return "[E] " + GameState.Settlement.title() + " market"
	if d.has("fuel_good"):
		var fuel := str(Content.get_entry("goods", str(d.fuel_good)).get("name", "")).to_lower()
		if GameState.is_lit(t):
			return "[E] Feed the fire (1 %s, %.1f h left; you have %d)" % [fuel, GameState.fuel_hours_left(t), GameState.cargo_qty(str(d.fuel_good))]
		return "[E] Relight the fire (1 %s; you have %d)" % [fuel, GameState.cargo_qty(str(d.fuel_good))]
	if d.get("rest", false):
		return "[E] Sleep in the tent until morning"
	return ""


func _interact_structure() -> bool:
	var t := structure_layer.interactable_near(player.global_position, REACH_PX)
	if t == Vector2i.MAX:
		return false
	var d := GameState.structure_def(t)
	if d.has("storage"):
		if GameState.Community.protected_tile(t):
			Events.message.emit("Travellers rest here. Nearby trading routes are safer at night.")
			return true
		storage_window.open(t)
	elif d.has("workshop"):
		workshop_window.open(t)
	elif d.id == "cottage":
		journal.open_settlement(player.global_position)
	elif d.has("fuel_good"):
		var was_lit := GameState.is_lit(t)
		var why := GameState.feed_fire(t)
		Events.message.emit(why if why != "" else ("The fire burns higher: %.1f hours of fuel." % GameState.fuel_hours_left(t) if was_lit else "The fire catches again."))
	elif d.get("rest", false):
		var threatened := false
		for m in get_tree().get_nodes_in_group("mobs"):
			if m.state == Mob.State.CHASE:
				threatened = true
		var why := GameState.rest_in_tent(t, threatened)
		if why != "":
			Events.message.emit(why)
		else:
			for m in get_tree().get_nodes_in_group("mobs"):
				m.queue_free()
			Events.message.emit("You sleep by the fire and wake rested. %s." % GameClock.time_string())
	return true


## The townsperson within reach you could talk to, or null.
func villager_near(reach: float = REACH_PX + 6.0) -> Villager:
	var best: Villager = null
	var best_d := reach
	for v in get_tree().get_nodes_in_group("villagers"):
		var vil := v as Villager
		if vil.town_id != GameState.current_town_id or not vil.available():
			continue
		var d := vil.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = vil
	return best


## What a click at world `pos` would use: a townsperson, else a town building with a service.
## {} if nothing. Otherwise {"goal": Callable -> Vector2 (where to walk), "reached": Callable ->
## bool (close enough to use it), "use": Callable (open its window)}. The player walks up and
## uses it (Player.click_at), so in a crowd you pick exactly who you mean.
func use_at(pos: Vector2) -> Dictionary:
	if build_mode.is_active():
		return {}
	var who := finches.hit(pos)
	if who != "":
		var figure := finches.finch if who == "finch" else finches.cart
		var stand := Vector2.ZERO if who == "finch" else Vector2(-20, 6)
		return {
			"goal": func() -> Vector2: return figure.global_position + stand if is_instance_valid(figure) else player.global_position,
			"reached": func() -> bool: return finches.finch_near(TALK_PX) if who == "finch" else finches.cart_near(TALK_PX + 8.0),
			"use": _talk_finch if who == "finch" else _talk_carter,
		}
	var w := GameState.world
	var near := w.nearest_town(pos)
	if near.is_empty() or near.distance > w.town_radius_px(near.town) + 2.0 * w.tile_size:
		return {}
	var town: Dictionary = near.town
	var tid := str(town.id)
	var vil := _villager_at(tid, pos)
	if vil:
		return {
			"goal": func() -> Vector2: return vil.global_position,
			"reached": func() -> bool: return is_instance_valid(vil) and vil.available() and GameState.current_town_id == tid and vil.global_position.distance_to(player.global_position) <= REACH_PX + 6.0,
			"use": func() -> void: _talk_to(vil),
		}
	for s in TownNode.services(town):
		var r: Rect2 = s.rect
		if r.has_point(pos):
			var tab := str(s.tab)
			var door := TownNode.door_of(r)
			return {
				"marker": pos,
				"goal": func() -> Vector2: return door,
				"reached": func() -> bool: return GameState.current_town_id == tid and str(TownNode.service_near(town, player.global_position).get("tab", "")) == tab,
				"use": func() -> void: trade.visit(tid, tab),
			}
	return {}


func _talk_finch() -> void:
	if not get_tree().paused:
		player.cancel_path()
		talk_window.open_named(str(Content.single("finch").name), "copper_finch", FirstMile.finch_page())


func _talk_carter() -> void:
	if not get_tree().paused:
		var sprite: String = ["villager_a", "villager_b", "villager_c"][int(FirstMile.cart().idx) % 3]
		talk_window.open_named(FirstMile.carter_name() + "  /  Carter", sprite, FirstMile.carter_page())


func _talk_to(vil: Villager) -> void:
	if is_instance_valid(vil) and vil.available():
		talk_window.open(vil)


## The townsperson of town `tid` drawn under world point `pos`, nearest first, or null.
func _villager_at(tid: String, pos: Vector2) -> Villager:
	var best: Villager = null
	var best_d := INF
	for v in get_tree().get_nodes_in_group("villagers"):
		var vil := v as Villager
		if vil.town_id != tid or not vil.available():
			continue
		var body := Rect2(vil.global_position + Vector2(-8, -24), Vector2(16, 26))
		if body.has_point(pos):
			var d := (vil.global_position + Vector2(0, -10)).distance_to(pos)
			if d < best_d:
				best_d = d
				best = vil
	return best


## A pointing hand over anything a click would use.
var _cursor_hand := false
func _update_cursor() -> void:
	var hand := not get_tree().paused and not use_at(get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_mouse_position()).is_empty()
	if hand != _cursor_hand:
		_cursor_hand = hand
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


## E in town: talk to whoever's beside you, else use the building you're at (TownNode.SERVICES).
func _interact_town() -> void:
	var tid := GameState.current_town_id
	var v := villager_near()
	if v:
		talk_window.open(v)
		return
	var s := TownNode.service_near(GameState.world.town_by_id[tid], player.global_position)
	if not s.is_empty():
		trade.visit(tid, str(s.tab))
		return
	Events.message.emit("Walk up to a building to use it: the market stall, notice board, inn, tavern, smithy, trading house%s." % (" or stable" if TownNode.has_stable(GameState.world.town_by_id[tid]) else ""))


## The HUD prompt in town: who you'd talk to, or which building you're at.
func _town_prompt() -> String:
	var tid := GameState.current_town_id
	var v := villager_near()
	if v:
		var q := Errands.active_with(tid, v.index)
		if not q.is_empty() and Errands.can_hand_in(q, tid, v.index):
			return "[E] Talk to %s (hand over the errand)" % v.display_name
		return "[E] Talk to %s" % v.display_name
	var s := TownNode.service_near(GameState.world.town_by_id[tid], player.global_position)
	if not s.is_empty():
		return "[E] %s" % TownNode.service_title(str(s.tab))
	return ""


func _update_town_presence() -> void:
	var w := GameState.world
	var near := w.nearest_town(player.global_position)
	var inside := ""
	if not near.is_empty() and near.distance < w.town_radius_px(near.town):
		inside = near.town.id
	if inside == GameState.current_town_id:
		return
	var toll_msg := ""
	if inside != "" and _stepped() and Tolls.gated(inside):
		if w.is_paved(w.tile_of(player.global_position)):  # by the gate: pay, or be turned away
			var r := Tolls.pay(Tolls.gate_due(inside), "the gate of " + GameState.town_name(inside), inside, randf())
			if not r.ok:
				_turn_back(str(r.msg))
				return
			toll_msg = str(r.msg)
		else:  # across the fields: no toll, unless the watch sees you
			toll_msg = Tolls.sneak_in(inside, randf())
	var left := GameState.current_town_id
	GameState.current_town_id = inside
	if left != "":
		Events.player_left_town.emit(left)
	if inside != "":
		var first := not GameState.visited.has(inside)
		GameState.visited[inside] = true
		GameState.player.last_town = inside
		Events.player_entered_town.emit(inside)
		if not _args.has("shot") and bool(Settings.get_value("autosave")):
			SaveSystem.autosave(player.global_position)
		Events.message.emit("%s %s, a %s." % ["You discover" if first else "You enter", GameState.town_name(inside), GameState.town_type_name(inside).to_lower()])
		if toll_msg != "":
			Events.message.emit(toll_msg)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and bool(Settings.get_value("pause_on_focus_loss")) 			and not get_tree().paused and pause_menu and not _args.has("shot"):
		pause_menu.open()


const COUNTRY_ACTIONS := {
	"Stones": "Examine standing stones",
	"Fox": "Approach white fox",
	"Trader": "Trade with moon trader",
}


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and not get_tree().paused and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_step(1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
		get_viewport().set_input_as_handled()
		return
	if not get_tree().paused and not build_mode.is_active() and event.is_action_pressed("country"):
		country_window.open("Gate" if countryside.place == "Gate" else "")
	elif not get_tree().paused and not build_mode.is_active() and event.is_action_pressed("fish"):
		var water := preload("res://src/world/country.gd").bank(GameState.world.tile_of(player.global_position))
		if water=="":
			Events.message.emit("Stand within two tiles of water to fish.")
		else:
			country_window.open("",water)
	elif event.is_action_pressed("console") and not get_tree().paused:
		console.open()
	elif event.is_action_pressed("interact") and not build_mode.is_active() and finches.finch_near(TALK_PX):
		_talk_finch()
	elif event.is_action_pressed("interact") and not build_mode.is_active() and finches.cart_near(TALK_PX + 8.0):
		_talk_carter()
	elif event.is_action_pressed("interact") and not get_tree().paused and not build_mode.is_active() and countryside.place in COUNTRY_ACTIONS:
		country_window.open(countryside.place)
	elif event.is_action_pressed("interact") and not build_mode.is_active() and countryside.near_manor(player.global_position):
		country_window.manor_type = countryside.manor_type
		country_window.open("Manor")
	elif event.is_action_pressed("interact") and pedlars.near(player.global_position, REACH_PX) >= 0:
		pedlar_window.open(pedlars.near(player.global_position, REACH_PX))
	elif event.is_action_pressed("interact") and GameState.current_town_id == "" and _smuggler_in_reach():
		pedlar_window.open_smuggler(_smuggler)
	elif event.is_action_pressed("interact") and GameState.current_town_id != "":
		_interact_town()
	elif event.is_action_pressed("interact") and not build_mode.is_active() and _interact_structure():
		pass
	elif event.is_action_pressed("interact") and not build_mode.is_active() and _interact_site():
		pass
	elif event.is_action_pressed("scythe") and not get_tree().paused:
		Events.message.emit(GameState.scythe(build_mode.player_tile()))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build"):
		build_window.open()
	elif event.is_action_pressed("map"):
		map_window.open(player.global_position)
	elif event.is_action_pressed("journal"):
		journal.open(player.global_position)
	elif event.is_action_pressed("inventory"):
		inventory.open()
	elif event.is_action_pressed("ui_cancel"):
		pause_menu.open()
	elif event.is_action_pressed("save"):
		SaveSystem.save_game(player.global_position)
	elif event.is_action_pressed("mute"):
		Sfx.toggle_mute()
	elif event.is_action_pressed("load"):
		_load_game()
	else:
		return
	get_viewport().set_input_as_handled()


## Move the player instantly (console tp): drops any click path, snaps camera, pack and terrain.
func teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.cancel_path()
	cam.reset_smoothing()
	pack.snap()
	world_node.update_center(pos, true)
	_update_town_presence()
	Fog.reveal(pos, Content.cfg_f("fog.sight_tiles", 40.0))


## Off the boat: onto the far port's quay, with the world loaded round you.
func _on_sailed(town_id: String) -> void:
	GameState.player.last_town = town_id
	teleport(Ports.quay_px(town_id))
	if not _args.has("shot") and bool(Settings.get_value("autosave")):
		SaveSystem.autosave(player.global_position)


func _load_game() -> void:
	if SaveSystem.load_game():
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		Events.message.emit("There's no save to load yet.")


## Load another slot; from then on saves go there.
func _load_slot(n: int) -> void:
	var was := SaveSystem.slot
	SaveSystem.use_slot(n)
	if not SaveSystem.load_game():
		SaveSystem.use_slot(was)
		return
	get_tree().paused = false
	get_tree().reload_current_scene()


## Save into slot n and carry on playing from it (the old slot keeps its last save).
func _save_as(n: int) -> void:
	SaveSystem.use_slot(n)
	SaveSystem.save_game(player.global_position)
	pause_menu.close()


func _new_world(n: int) -> void:
	SaveSystem.use_slot(n)
	SaveSystem.delete_slot(n)  # the player agreed to replace it; Continue mustn't bring it back
	get_tree().paused = false
	GameState.new_game(-1)
	if pause_menu.know_road:
		FirstMile.by_letter(int(Content.single("finch").letter_day))
	else:
		FirstMile.begin()
	get_tree().reload_current_scene()


## Save, forget the world (so Continue on the title reloads it from disk), show the title.
const TITLE_SCENE := "res://scenes/title.tscn"
func _to_title() -> void:
	SaveSystem.save_game(player.global_position, false)
	get_tree().paused = false
	GameState.world = null
	if ResourceLoader.exists(TITLE_SCENE):
		get_tree().change_scene_to_file(TITLE_SCENE)
	else:
		get_tree().reload_current_scene()


func _quit(save_first: bool) -> void:
	if save_first:
		SaveSystem.save_game(player.global_position, false)
	get_tree().quit()


func _on_player_died() -> void:
	GameState.handle_death()
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	var tid := str(GameState.player.last_town)
	player.global_position = GameState.world.town_position(tid) + Vector2(0, 24)
	player.stamina = Content.cfg_f("player.stamina_max", 100.0)
	player.cancel_path()
	cam.reset_smoothing()
	pack.snap()
	GameClock.skip_to_hour(Content.cfg_f("time.wake_hour", 7.0))
	Events.message.emit("You were found unconscious and carried to %s. Your cargo is gone." % GameState.town_name(tid))


# --- Debug / screenshot support ------------------------------------------------------

func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else "true"
	return out


func _run_debug_args() -> void:
	if _args.is_empty():
		return
	var w := GameState.world
	if _args.has("town"):
		var t: Dictionary = w.towns[clampi(int(_args.town), 0, w.towns.size() - 1)]
		player.global_position = w.town_position(t.id) + Vector2(0, 24)
	if _args.has("offset"):
		var o: PackedStringArray = str(_args.offset).split(",")
		player.global_position += Vector2(float(o[0]), float(o[1])) * w.tile_size
	if _args.has("cmd"):
		for c in str(_args.cmd).split(";"):
			print("cmd %s: %s" % [c, console.run(c)])
	if _args.has("zoom"):
		cam.zoom = Vector2.ONE * float(_args.zoom)
	if _args.has("shot") and _args.has("day"):
		GameClock.set_time((maxi(1, int(_args.day)) - 1) * 24.0 + GameClock.hour_f())
	if _args.has("hour"):
		GameClock.set_time((GameClock.day() - 1) * 24.0 + float(_args.hour))
	if _args.has("gold"):
		GameState.player.gold = int(_args.gold)
	if _args.has("give"):
		for pair in str(_args.give).split(","):
			var gq := pair.split(":")
			GameState.add_cargo(gq[0], int(gq[1]) if gq.size() > 1 else 1)
	if _args.has("torch"):
		GameState.add_cargo("torch", 1)
		GameState.player.torch_lit = true
	if _args.has("transport"):
		GameState.player.transport = str(_args.transport)
		Events.transport_changed.emit(GameState.transport_id())
	if _args.has("build"):
		var pt := w.tile_of(player.global_position + Player.FEET_OFFSET)
		for spec in str(_args.build).split("+"):
			var parts := spec.split("@")
			var off := parts[1].split(",") if parts.size() > 1 else PackedStringArray(["0", "1"])
			var cost: Dictionary = Content.get_entry("structures", parts[0]).get("cost", {})
			for g in cost:
				GameState.add_cargo(g, int(cost[g]))
			var why := GameState.build(parts[0], pt + Vector2i(int(off[0]), int(off[1])))
			if why != "":
				print("--build %s: %s" % [spec, why])
	if _args.has("event"):
		var parts := str(_args.event).split("@")
		var tid: String = w.nearest_town(player.global_position).town.id if parts.size() < 2 else w.towns[int(parts[1])].id
		var ev := {"uid": str(9000 + GameState.market_events.active.size()), "id": parts[0], "town_id": tid,
			"goods": GameState.market_events._goods_for(Content.get_entry("market_events", parts[0]), GameState.markets[tid]),
			"start_day": GameClock.day(), "end_day": GameClock.day() + 4}
		if not Content.get_entry("market_events", parts[0]).get("all_goods", false):
			ev.goods = ev.goods.slice(0, 1)
		if ev.goods.is_empty():
			print("--event %s: no goods fit %s" % [parts[0], tid])
		else:
			GameState.market_events.start_event(ev)
			GameState.market_events.heard[ev.uid] = true
	if _args.has("place"):
		build_mode.start(str(_args.place))
	cam.reset_smoothing()
	pack.snap()
	world_node.update_center(player.global_position, true)
	_update_town_presence()
	if _args.has("mobs"):
		var n := int(_args.mobs)
		var tries := 0
		while n > 0 and tries < 500:
			tries += 1
			if spawner.try_spawn(3.0, 7.0):
				n -= 1
	if not _args.has("shot"):
		return
	if _args.has("dog"):
		GameState.player.dog = "Pip"
		GameState.player.dog_home = false
	if _args.has("freight") and Legacies.begin() == "":
		var story := GameState.legacy
		story.exchange_day = GameClock.day()
		story.voyage_day = GameClock.day()
		var at_sea := str(_args.freight) == "sea"
		if at_sea:
			player.hide()
			ui.hide()
		var road := SeaLanes.route(story.gate, story.isle) if at_sea else TradingHouse.path(story.port, story.farm)
		if not road.is_empty():
			var distance := preload("res://src/entities/traffic.gd").progress(GameClock.hour_f()) * float(road.length)
			var tile: Vector2 = SeaLanes.along(road.points, distance) if at_sea else Pedlars._along(road.points, distance)[0]
			player.global_position = w.tile_center(Vector2i.ZERO) + tile * w.tile_size + Vector2(0, 36)
			cam.reset_smoothing()
			world_node.update_center(player.global_position, true)
	if _args.has("strike"):
		var center := w.tile_of(player.global_position)
		for dx in range(3, 10):
			if get_node("BrushFire").strike(center + Vector2i(dx, 0)):
				break
	if _args.has("walk"):
		Input.action_press("move_" + str(_args.walk))
	for i in int(_args.get("frames", "30")):
		await get_tree().process_frame
	match str(_args.get("open", "")):
		"cave", "islet", "atlas":
			for s in w.sites:
				if (s.type == "ruin" and _args.open != "islet") or (str(s.id).begins_with("isle_wreck_") and _args.open == "islet"):
					Sites.state(s.id).seen = true
					Sites.state(s.id).looted = true
					if _args.open == "atlas":
						map_window.open(player.global_position)
						map_window.show_atlas()
					else:
						_enter_expedition(s)
					break
		"home":
			var tid := GameState.current_town_id
			GameState.Almanac.buy_room(tid)
			if _args.has("estate") and GameState.player.rooms.has(tid):
				GameState.player.gold = 1800
				for purchase in ["upgrade", "upgrade", "orchard", "dog"]:
					GameState.Home.purchase(tid, purchase)
				GameState.player.dog_home = true
				for entry in [[3, 4, "fern"], [10, 5, "table"], [10, 6, "stool"], [4, 2, "bookcase"], [9, 2, "bookcase"], [12, 7, "lamp"]]:
					GameState.Home.arrange(tid, Vector2i(entry[0], entry[1]), entry[2], Vector2i(7, 8))
				for site in w.sites:
					if site.type == "ruin":
						GameState.Almanac.discover(site)
						GameState.player.rooms[tid].display = site.id
						break
			trade.open(tid, "Inn")
			trade.enter_home()
			if _args.has("page") and trade._home:
				trade._home.select_page(str(_args.page).capitalize())
		"trade", "notices", "inn", "stable", "tavern", "workshop", "traders", "smithy":
			var tid := GameState.current_town_id
			if tid == "":
				tid = w.nearest_town(player.global_position).town.id
			if _args.has("garden") and _args.open == "inn":
				GameState.Almanac.buy_room(tid)
				GameState.add_cargo("grain", 1)
				GameState.Almanac.plant(tid, "grain")
				for i in range(1, 5):
					GameState.Almanac.grow(GameClock.day() + i)
			trade.open(tid)
			trade._tabs.current_tab = {"trade": 0, "notices": 1, "stable": 2, "inn": 3, "tavern": 4, "workshop": 5, "traders": 6, "smithy": 7}[str(_args.open)]
			if _args.open == "traders" and _args.get("page") == "company":
				GameState.Company.found("Oak & Anchor")
				if _args.has("preview"):
					trade._company_page("", str(_args.preview))
				else:
					GameState.Company.manage(tid, "Brewery")
					GameState.Company.manage(tid, "Hire")
					trade._company_page()
		"harbour", "shipyard", "warehouse", "customs":
			var ptid := GameState.current_town_id
			if ptid == "":
				ptid = w.nearest_town(player.global_position).town.id
			trade.open(ptid, str(_args.open).capitalize())
		"voyage":
			var vt := GameState.current_town_id
			var deps := Ports.departures(vt) if vt != "" else []
			if not deps.is_empty():
				var vp := Ports.book(vt, deps[0], {"animal": true})
				vp["event"] = {"id": "pirates"}
				if not vp.has("why"):
					voyage_window.open(vp)
		"map":
			map_window.open(player.global_position)
			if _args.has("mapzoom"):
				map_window._canvas.zoom_at.call_deferred(float(_args.mapzoom), Vector2.ZERO)
				map_window._canvas.centre_on.call_deferred(player.global_position / GameState.world.tile_size)
		"promises", "friend":
			for v in get_tree().get_nodes_in_group("villagers"):
				if v.town_id == GameState.current_town_id:
					Errands._record(v.town_id, v.index, "You delivered my letter.")
					if _args.open == "friend":
						talk_window.open(v)
						talk_window._promise()
					else:
						GameState.Community.Promises.act(v.town_id, v.index, "accept")
						journal.open(player.global_position)
						journal._show_public()
					break
		"journal", "ledger", "accounts", "records":
			journal.open(player.global_position)
			if str(_args.open) == "ledger":
				journal._show_ledger()
			elif str(_args.open) == "accounts":
				journal._show_accounts()
			elif str(_args.open) == "records":
				journal._switch_page(true)
		"build":
			build_window.open()
		"pack", "calendar", "relics":
			if _args.open == "relics":
				for site in GameState.world.sites:
					if GameState.player.relics.size() >= 5:
						break
					GameState.Almanac.discover(site)
			inventory.open()
			if _args.open != "pack":
				inventory.show_page(str(_args.open).capitalize())
		"menu", "settings", "controls", "load", "save_slots":
			pause_menu.open()
			if str(_args.open) == "settings":
				pause_menu._show_settings()
			elif str(_args.open) == "controls":
				pause_menu._show_controls()
			elif str(_args.open) == "load":
				pause_menu._show_slots("load")
			elif str(_args.open) == "save_slots":
				pause_menu._show_slots("save")
		"pedlar":
			var pi := pedlars.near(player.global_position, 80.0)
			if pi >= 0:
				pedlar_window.open(pi)
		"smuggler":
			_update_smuggler()
			if not _smuggler.is_empty():
				pedlar_window.open_smuggler(_smuggler)
		"storage", "camp_workshop":
			var st := structure_layer.interactable_near(player.global_position, 64.0)
			if st != Vector2i.MAX:
				if GameState.structure_at(st).has("workshop"):
					workshop_window.open(st)
				else:
					storage_window.open(st)
	for i in 8:
		await get_tree().process_frame
	print("props shown: %d, chunks: %d, fps: %d" % [world_node.prop_count(), world_node.loaded_count(), Engine.get_frames_per_second()])
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args.shot))
	print("screenshot saved: ", _args.shot)
	get_tree().quit()
