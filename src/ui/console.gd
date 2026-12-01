class_name Console
extends Control
## Debug console (` or F1): type a command, Enter runs it, Up/Down walk the history, Esc or `
## closes. Pauses the game while open. Commands run against `main` (the composition root).
## Add a command: a line in HELP and a branch in `run()`.

const HELP := [
	"tp <town name|town index>      teleport to a town (name can be partial)",
	"tp <x> <y>                     teleport to a tile (+dx +dy for relative)",
	"find <biome>                   teleport to the nearest stretch of a biome (forest, hills...)",
	"find <tile>                    teleport near the nearest bridge, water, street...",
	"find pedlar                    teleport to the nearest travelling pedlar",
	"pos                            where am I (tile, chunk, biome)",
	"towns                          list towns with index and tile",
	"give <good> [qty]              add goods to your pack (ignores weight)",
	"drop <good> [qty]              leave goods on the ground beside you (they fly back)",
	"strike [n]                     swing n times at the nearest tree/rock/bush (no tool needed)",
	"gold <n>                       set gold",
	"time <hour>                    set the hour today (0-24)",
	"heal                           full health and stamina",
	"god                            toggle taking no damage",
	"mobs <n>                       spawn n creatures nearby",
	"clearmobs                      remove every creature",
	"reveal                         visit every town and learn all prices",
	"seed                           print the world seed",
	"wait <hours>                   let time pass (markets, workshops, traders and towns move on)",
	"standing <points>              set your standing in the nearest town",
	"grow <band>                    set the nearest town's size band (1 village .. 4 great city)",
	"prosper <points>               set the nearest town's prosperity (it changes size next morning)",
	"find trader                    teleport to your nearest hired trader",
	"find ruin|shrine|wreck|abandoned_camp   teleport to the nearest such place",
	"find herb_patch|glowcap|gem_rock|berry_bush   teleport beside the nearest one",
	"weather <clear|overcast|rain|storm|fog|auto>   set the sky (auto follows the seed)",
	"bounty                         take a bounty from the nearest town; prints the lair",
	"find lair                      teleport near your first open bounty's lair",
	"hire                           hire a trader here (free, standing waived): buy what it makes, sell next door",
	"find ford|toll                 teleport to the nearest ford, or onto the road just before the nearest toll bridge",
	"toll                           what the bridges and the nearest town's gate would charge you now",
	"smuggler                       light a campfire beside you, make it night, and bring a smuggler to it",
	"age <good> <days>              age the perishable goods in your pack (fish, berries)",
	"fog [clear]                    how much of the map you've explored; clear hides it all again",
	"errand                         take an errand from someone in the nearest town (finds one)",
	"danger                         the country's danger level here",
	"find port                      teleport onto the quay of the nearest harbour",
	"lanes                          sea lanes from the nearest port: length, danger, coastal or open",
	"sail <port>                    sail from the nearest port to one of its lane neighbours (free, no card)",
	"ship <smack|coaster|cog|carrack>   buy a ship at the nearest port (free, standing waived)",
	"fleet                          list your ships",
	"sink                           sink your first ship (her cargo washes up as a wreck)",
	"chart                          know every sea lane (all charts)",
	"clear                          clear this log",
]
const MAX_LINES := 400  ## kept in the scrollback; the panel shows what fits and scrolls
const SCROLL_STEP := 48

var main: Node  ## main.gd; needs player, cam, pack, world_node, spawner, _update_town_presence()
var _input: LineEdit
var _log: Label
var _scroll: ScrollContainer
var _lines: Array[String] = []
var _history: Array[String] = []
var _hist_i := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var p := UiKit.panel(0.92)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	p.offset_bottom = 420
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	# The log scrolls (mouse wheel, PageUp/PageDown, Ctrl+Home/End) so long output such as
	# help can be read in full; new output jumps back to the bottom.
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	v.add_child(_scroll)
	_log = UiKit.label("", UiKit.BODY, UiKit.MUTED)
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scroll.add_child(_log)
	_input = LineEdit.new()
	_input.placeholder_text = "command (help for a list; wheel or PgUp/PgDn scrolls)"
	_input.add_theme_font_size_override("font_size", UiKit.BODY)
	_input.text_submitted.connect(_submit)
	_input.gui_input.connect(_on_input_key)
	v.add_child(_input)


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	get_tree().paused = true
	_input.clear()
	_input.grab_focus.call_deferred()
	if _lines.is_empty():
		_print("Console. Type help for commands.")


func close() -> void:
	visible = false
	_input.release_focus()
	get_tree().paused = false


func _on_input_key(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed:
		return
	match k.physical_keycode:
		KEY_ESCAPE, KEY_QUOTELEFT, KEY_F1:
			close()
		KEY_UP:
			_step_history(-1)
		KEY_DOWN:
			_step_history(1)
		KEY_PAGEUP:
			_scroll_by(-_page())
		KEY_PAGEDOWN:
			_scroll_by(_page())
		KEY_HOME:
			if not k.ctrl_pressed:
				return
			_scroll.scroll_vertical = 0
		KEY_END:
			if not k.ctrl_pressed:
				return
			_scroll_to_end()
		_:
			return
	_input.accept_event()


func _page() -> int:
	return maxi(SCROLL_STEP, int(_scroll.size.y) - SCROLL_STEP)


func _scroll_by(d: int) -> void:
	_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + d)


func _scroll_to_end() -> void:
	# The label resizes a frame after its text changes, so scroll once that has happened.
	await get_tree().process_frame
	var bar := _scroll.get_v_scroll_bar()
	_scroll.scroll_vertical = int(bar.max_value)


## How many lines are kept (tests).
func line_count() -> int:
	return _lines.size()


func _step_history(d: int) -> void:
	if _history.is_empty():
		return
	_hist_i = clampi(_hist_i + d, 0, _history.size())
	_input.text = _history[_hist_i] if _hist_i < _history.size() else ""
	_input.caret_column = _input.text.length()


func _submit(text: String) -> void:
	_input.clear()
	text = text.strip_edges()
	if text == "":
		return
	_history.append(text)
	_hist_i = _history.size()
	_print("> " + text)
	var out := run(text)
	if out != "":
		_print(out)


func _print(s: String) -> void:
	for line in s.split("\n"):
		_lines.append(line)
	while _lines.size() > MAX_LINES:
		_lines.pop_front()
	_log.text = "\n".join(_lines)


## The mineable thing (Mining.at_tile) nearest to `pos` within 3 tiles, or {}.
static func nearest_mineable(pos: Vector2) -> Dictionary:
	var w := GameState.world
	var c := w.tile_of(pos)
	var best: Dictionary = {}
	var best_d := INF
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var m := Mining.at_tile(c + Vector2i(dx, dy))
			if m.is_empty():
				continue
			var d := (m.rect as Rect2).get_center().distance_to(pos)
			if d < best_d:
				best_d = d
				best = m
	return best


## Runs one command line and returns what to print. Public so tests can drive it.
func run(text: String) -> String:
	var a := text.split(" ", false)
	var cmd := a[0].to_lower()
	var w := GameState.world
	match cmd:
		"help", "?":
			return "\n".join(HELP)
		"danger":
			var lvl := Danger.level_at(main.player.global_position)
			return "Danger here: %d (%s)." % [lvl, Danger.name_of(lvl)]
		"errand":
			var near := w.nearest_town(main.player.global_position)
			var tid := str(near.town.id)
			for day in 10:
				for i in TownNode.villager_count(near.town):
					var q := Errands.offer(tid, i)
					if not q.is_empty():
						var why := GameState.quests.accept(q)
						return why if why != "" else "%s (person %d). %s" % [q.title, i, GameState.quests.describe(q)]
				GameClock.set_time(GameClock.total_hours + 24.0)
			return "Nobody in %s has an errand." % near.town.name
		"zoom":
			if a.size() < 2:
				return "zoom <1-5>  (now %.2f)" % main._zoom_target
			main.set_zoom(float(a[1]))
			return "Zoom %.2f." % main._zoom_target
		"clear":
			_lines.clear()
			_log.text = ""
			return ""
		"tp", "teleport", "goto":
			return _tp(a.slice(1))
		"lanes":
			var lt := _nearest_port(true)
			if lt == "":
				return "No port in this world."
			var rows: Array[String] = ["Lanes from %s (%s):" % [GameState.town_name(lt), Ports.level_name(lt)]]
			for nb in SeaLanes.neighbours(w, lt):
				var ln: Dictionary = w.lanes[int(nb.lane)]
				rows.append("  %-14s %5d tiles  danger %.1f  %s  %s" % [GameState.town_name(str(nb.to)), int(ln.length), Ports.lane_danger(int(nb.lane)),
					"coastal" if ln.coastal else "open sea", "harbour" if Ports.has(str(nb.to), "harbour") else "jetty"])
			return "
".join(rows)
		"sail":
			var from := _nearest_port(false)
			if from == "" or a.size() < 2:
				return "sail <port>  (from the nearest harbour)"
			var q := " ".join(a.slice(1)).to_lower()
			for nb in SeaLanes.neighbours(w, from):
				if GameState.town_name(str(nb.to)).to_lower().begins_with(q):
					var li := int(nb.lane)
					var plan := {"from": from, "to": str(nb.to), "lanes": [li], "depart": GameClock.total_hours, "hours": Ports.voyage_hours(li),
						"insured": false, "bond": false, "ship": "", "smuggle": false, "event": {}}
					var res := Ports.sail(plan)
					main.teleport(Ports.quay_px(str(res.to)))
					return str(res.text)
			return "No lane from %s to '%s'. Try: lanes" % [GameState.town_name(from), q]
		"ship":
			var sp := _nearest_port(false)
			var cls := a[1] if a.size() > 1 else "cog"
			if sp == "" or not Content.has("ships", cls):
				return "ship <%s>" % "|".join(Content.ids("ships"))
			Standing.add(sp, maxf(0.0, 60.0 - Standing.points(sp)))
			GameState.player.gold = GameState.gold() + int(Content.get_entry("ships", cls).price)
			Prosperity.set_band(sp, maxi(Prosperity.band(sp), 3 if cls == "carrack" else 2))
			var level := Ports.level(sp)
			if not level.get("shipyard", false):
				Prosperity.set_band(sp, 3)
			var why := Fleet.buy(sp, cls)
			return why if why != "" else "The %s is moored at %s." % [Fleet.ships()[-1].name, GameState.town_name(sp)]
		"fleet":
			if Fleet.ships().is_empty():
				return "You own no ships."
			return "
".join(Fleet.ships().map(func(t): return "%s (%s): %s; %s" % [t.name, t.cls, Fleet.status(t), TradingHouse.route_text(t)]))
		"sink":
			if Fleet.ships().is_empty():
				return "You own no ships."
			var st: Dictionary = Fleet.ships()[0]
			var nm := str(st.name)
			Fleet._sink(st, "been sunk by the console", Fleet.leg_lanes(st, str(st.from), str(st.to)))
			return "The %s is gone. Wrecks: %d." % [nm, Ports.sea().wrecks.size()]
		"chart":
			for li in w.lanes.size():
				Ports.sea().sailed[li] = true
			return "All %d sea lanes are on your map." % w.lanes.size()
		"find":
			if a.size() >= 2 and a[1] == "port":
				var fp := _nearest_port(false)
				if fp == "":
					return "No harbour in this world."
				main.teleport(Ports.quay_px(fp))
				return "On the quay at %s (%s)." % [GameState.town_name(fp), Ports.level_name(fp)]
			if a.size() >= 2 and a[1] == "trader":
				if GameState.traders.is_empty():
					return "You have no hired traders."
				var near: Dictionary = GameState.traders[0]
				for tr in GameState.traders:
					if TradingHouse.position(tr).distance_to(main.player.global_position) < TradingHouse.position(near).distance_to(main.player.global_position):
						near = tr
				var tt := w.tile_of(TradingHouse.position(near) + Vector2(0, 20))
				return _tp([str(tt.x), str(tt.y)]) + " %s is here." % near.name
			if a.size() >= 2 and a[1] == "pedlar":
				var best := -1
				var best_d := INF
				for i in Pedlars.count():
					var d: float = (Pedlars.state(i, GameClock.total_hours).pos as Vector2).distance_to(main.player.global_position)
					if d < best_d:
						best_d = d
						best = i
				if best < 0:
					return "No pedlars in this world."
				var pp: Vector2 = Pedlars.state(best, GameClock.total_hours).pos
				var pt := w.tile_of(pp + Vector2(0, 20))
				return _tp([str(pt.x), str(pt.y)]) + " %s is here." % Pedlars.name_of(best)
			if a.size() >= 2 and a[1] == "ford":
				var bf := Vector2i.MAX
				for f in w.fords:
					if bf == Vector2i.MAX or Vector2(f).distance_to(Vector2(w.tile_of(main.player.global_position))) < Vector2(bf).distance_to(Vector2(w.tile_of(main.player.global_position))):
						bf = f
				if bf == Vector2i.MAX:
					return "No fords in this world."
				return _tp([str(bf.x), str(bf.y)]) + " A ford."
			if a.size() >= 2 and a[1] == "toll":
				var bb: Dictionary = {}
				for b in w.bridges:
					if bb.is_empty() or Vector2(b.from).distance_to(Vector2(w.tile_of(main.player.global_position))) < Vector2(bb.from).distance_to(Vector2(w.tile_of(main.player.global_position))):
						bb = b
				if bb.is_empty():
					return "No bridges in this world."
				var away: Vector2i = bb.from - (bb.to - bb.from).sign() * 4
				return _tp([str(away.x), str(away.y)]) + " The toll bridge is just ahead."
			if a.size() >= 2 and a[1] == "lair":
				for q in GameState.quests.active:
					if str(q.template) == "bounty":
						var lt := w.tile_of(BountyQuest.lair_pos(q))
						return _tp([str(lt.x + 10), str(lt.y)])
				return "No open bounty."
			if a.size() >= 2 and Content.has("sites", a[1]):
				var bs: Dictionary = {}
				for s in w.sites:
					if str(s.type) == a[1] and (bs.is_empty() or Sites.base_of(s).distance_to(main.player.global_position) < Sites.base_of(bs).distance_to(main.player.global_position)):
						bs = s
				if bs.is_empty():
					return "No %s in this world." % a[1]
				return _tp([str(bs.tile.x), str(bs.tile.y + 2)]) + " " + Sites.name_of(bs) + "."
			if a.size() >= 2 and Content.has("tiles", a[1]) and str(Content.get_entry("tiles", a[1]).get("layer", "")) == "object":
				var ot := find_object(w, w.tile_of(main.player.global_position), Content.index_of("tiles", a[1]))
				if ot == Vector2i.MAX:
					return "No %s within 250 tiles." % a[1]
				return _tp([str(ot.x), str(ot.y + 1)])
			if a.size() >= 2 and Content.has("tiles", a[1]) and not Content.has("biomes", a[1]):
				var ft := find_tile(w, w.tile_of(main.player.global_position), Content.index_of("tiles", a[1]))
				if ft == Vector2i.MAX:
					return "No %s in the overrides (roads, rivers, towns)." % a[1]
				return _tp([str(ft.x), str(ft.y + 2)])
			if a.size() < 2 or not Content.has("biomes", a[1]):
				return "find <biome>. Biomes: " + ", ".join(Content.ids("biomes"))
			var c := find_biome(w, w.chunk_of_tile(w.tile_of(main.player.global_position)), Content.index_of("biomes", a[1]))
			if c == Vector2i.MAX:
				return "No %s found." % a[1]
			return _tp([str(c.x * w.chunk_size + w.chunk_size / 2), str(c.y * w.chunk_size + w.chunk_size / 2)])
		"weather":
			var wid := a[1] if a.size() > 1 else "auto"
			if wid != "auto" and not Weather.STATES.has(wid):
				return "weather " + "|".join(Weather.STATES.keys()) + "|auto"
			Weather.forced = "" if wid == "auto" else wid
			return "Weather: %s." % Weather.now().id
		"bounty":
			var tid: String = w.nearest_town(main.player.global_position).town.id
			var bt := GameState.quests.template("bounty")
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([tid, GameClock.total_hours])
			var q: Dictionary = bt.generate({"town": w.town_by_id[tid], "market": GameState.markets[tid], "world": w, "rng": rng})
			if q.is_empty():
				return "No bounty to be had here."
			q["template"] = "bounty"
			q["town_id"] = tid
			q["state"] = "offer"
			var why := GameState.quests.accept(q)
			return why if why != "" else "%s Lair at %d,%d." % [q.title, int(q.data.lair[0]), int(q.data.lair[1])]
		"wait":
			var hrs := float(a[1]) if a.size() > 1 else 1.0
			GameClock.advance(hrs)
			return "%s." % GameClock.time_string()
		"standing":
			var tid: String = w.nearest_town(main.player.global_position).town.id
			Standing.add(tid, (float(a[1]) if a.size() > 1 else 0.0) - Standing.points(tid))
			return "%s: %s." % [GameState.town_name(tid), Standing.summary(tid)]
		"grow":
			var tid: String = w.nearest_town(main.player.global_position).town.id
			Prosperity.set_band(tid, int(a[1]) if a.size() > 1 else Prosperity.band(tid) + 1)
			return "%s is %s." % [GameState.town_name(tid), Prosperity.summary(tid)]
		"hire":
			var tid: String = w.nearest_town(main.player.global_position).town.id
			var other := ""
			for r in w.roads:
				if r.a == tid:
					other = r.b
				elif r.b == tid:
					other = r.a
			var m: Market = GameState.markets[tid]
			var buy := ""
			for g in m.goods():
				if m.is_producer(g) and Content.get_entry("goods", g).get("tradeable", true):
					buy = g
					break
			if other == "" or buy == "":
				return "No route from here."
			Standing.add(tid, maxf(0.0, 60.0 - Standing.points(tid)))
			GameState.player.gold = GameState.gold() + 300 + TradingHouse.hire_fee()
			var why := TradingHouse.hire(tid, [{"town": tid, "buy": buy, "max": 999}, {"town": other, "buy": "", "max": 0}], 300, false)
			return why if why != "" else "Hired: %s, %s." % [GameState.traders[-1].name, TradingHouse.route_text(GameState.traders[-1])]
		"prosper":
			var tid: String = w.nearest_town(main.player.global_position).town.id
			Prosperity._entry(tid).p = float(a[1]) if a.size() > 1 else 0.0
			return "%s is %s." % [GameState.town_name(tid), Prosperity.summary(tid)]
		"pos", "where":
			var t := w.tile_of(main.player.global_position)
			return "tile %d,%d  chunk %d,%d  %s" % [t.x, t.y, w.chunk_of_tile(t).x, w.chunk_of_tile(t).y, w.biome_id(w.biome_at(t.x, t.y))]
		"towns":
			var rows: Array[String] = []
			for i in w.towns.size():
				var tw: Dictionary = w.towns[i]
				rows.append("%2d %-14s %-16s %d,%d" % [i, tw.name, GameState.town_type_name(tw.id), tw.tile.x, tw.tile.y])
			return "\n".join(rows)
		"give":
			if a.size() < 2 or Content.get_entry("goods", a[1]).is_empty():
				return "give <good> [qty]. Goods: " + ", ".join(Content.ids("goods"))
			var qty := int(a[2]) if a.size() > 2 else 1
			GameState.player.cargo[a[1]] = GameState.cargo_qty(a[1]) + qty
			Events.inventory_changed.emit()
			return "Gave %d %s." % [qty, a[1]]
		"drop":
			if a.size() < 2 or Content.get_entry("goods", a[1]).is_empty():
				return "drop <good> [qty]"
			var dq := int(a[2]) if a.size() > 2 else 1
			var at: Vector2 = main.player.global_position + Vector2(48, 0)
			for i in dq:
				GameState.drop_on_ground(a[1], 1, at + Vector2(randf_range(-10, 10), randf_range(-8, 8)), at)
			return "Dropped %d %s." % [dq, a[1]]
		"strike":
			var m := nearest_mineable(main.player.global_position)
			if m.is_empty():
				return "Nothing to strike within 3 tiles."
			var tool := str(m.def.get("tool", ""))
			var lent := tool != "" and GameState.cargo_qty(tool) == 0
			if lent:
				GameState.player.cargo[tool] = 1
			var out := ""
			for i in (int(a[1]) if a.size() > 1 else 1):
				out = Mining.strike(m, main.player.global_position)
				if out != "":
					break
			if lent:
				GameState.player.cargo.erase(tool)
				Gear.tidy()
			return out if out != "" else "Struck the %s." % m.name
		"gold":
			if a.size() < 2:
				return "gold <n>"
			GameState.player.gold = int(a[1])
			Events.inventory_changed.emit()
			return "Gold set to %d." % int(a[1])
		"time", "hour":
			if a.size() < 2:
				return "time <hour>"
			GameClock.set_time((GameClock.day() - 1) * 24.0 + clampf(float(a[1]), 0.0, 23.99))
			return "It is now %s." % GameClock.time_string()
		"heal":
			GameState.player.health = Content.cfg_f("player.health_max", 100.0)
			main.player.stamina = Content.cfg_f("player.stamina_max", 100.0)
			return "Healed."
		"god":
			main.player.god_mode = not main.player.god_mode
			return "God mode %s." % ("on" if main.player.god_mode else "off")
		"mobs":
			var n := int(a[1]) if a.size() > 1 else 3
			var made := 0
			for i in 500:
				if made >= n:
					break
				if main.spawner.try_spawn(4.0, 9.0):
					made += 1
			return "Spawned %d." % made
		"clearmobs", "killall":
			var n := 0
			for m in get_tree().get_nodes_in_group("mobs"):
				m.queue_free()
				n += 1
			return "Removed %d creatures." % n
		"reveal":
			for tw in w.towns:
				GameState.visited[tw.id] = true
				GameState.record_prices(tw.id)
			GameState.explored.fill(1)
			return "Visited %d towns and lifted the fog." % w.towns.size()
		"fog":
			if a.size() > 1 and a[1] == "clear":
				Fog.reset()
				Fog.reveal(main.player.global_position, Content.cfg_f("fog.sight_tiles", 40.0))
				return "The map is hidden again, all but here."
			return "%d%% of the land explored (%d chunks)." % [roundi(Fog.explored_fraction() * 100.0), Fog.explored_count()]
		"toll":
			var nt: Dictionary = w.nearest_town(main.player.global_position).town
			return "Bridges charge you %d gold now. %s: %s. Contraband carried: %d." % [Tolls.bridge_due(), nt.name,
				("gate toll %d" % Tolls.gate_due(nt.id)) if Tolls.gated(nt.id) else "no gate", Tolls.contraband_units()]
		"smuggler":
			var pt := w.tile_of(main.player.global_position) + Vector2i(2, 0)
			var fire := Vector2i.MAX
			for ft in GameState.fire_tiles():
				if Vector2(ft).distance_to(Vector2(pt)) < 6.0:
					fire = ft
			if fire == Vector2i.MAX:
				for g in Content.get_entry("structures", "campfire").get("cost", {}):
					GameState.add_cargo(g, int(Content.get_entry("structures", "campfire").cost[g]))
				var why := ""
				for off in [Vector2i(0, 0), Vector2i(-4, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 3), Vector2i(-3, 3), Vector2i(2, 4), Vector2i(-2, -4)]:
					why = GameState.build("campfire", pt + off)
					if why == "":
						fire = pt + off
						break
				if why != "":
					return "Couldn't light a fire here: " + why
			GameState.structures[fire].lit_until = GameClock.total_hours + 24.0
			if Smugglers.night_of(GameClock.total_hours) < 0:
				GameClock.set_time((GameClock.day() - 1) * 24.0 + 22.0)
			Smugglers.forced = true
			main._update_smuggler()
			return "%s sits by your fire. E to deal." % Smugglers.name_of(fire, Smugglers.night_of(GameClock.total_hours))
		"age":
			if a.size() < 3 or not Perish.is_perishable(a[1]):
				return "age <good> <days>. Perishable: " + ", ".join(Content.ids("goods").filter(func(g): return Perish.is_perishable(g)))
			if GameState.cargo_qty(a[1]) < 1:
				return "You carry no %s." % a[1]
			Perish.pack()[a[1]] = Perish.made_of(Perish.pack(), a[1]) - float(a[2]) * 24.0
			Events.inventory_changed.emit()
			return Perish.status(a[1])
		"seed":
			return "Seed %d." % w.world_seed
	return "Unknown command '%s'. Type help." % cmd


## The nearest town with a harbour (or, with `jetty`, any harbour quarter at all), or "".
func _nearest_port(jetty: bool) -> String:
	var w := GameState.world
	var best := ""
	var best_d := INF
	for t in w.towns:
		if not Ports.has(str(t.id), "jetty" if jetty else "harbour"):
			continue
		var d := w.town_position(t.id).distance_to(main.player.global_position)
		if d < best_d:
			best_d = d
			best = str(t.id)
	return best


func _tp(a: Array) -> String:
	var w := GameState.world
	if a.is_empty():
		return "tp <town> or tp <x> <y>"
	var target := Vector2i.MAX
	var label := ""
	if a.size() >= 2 and _is_num(a[0]) and _is_num(a[1]):
		var here := w.tile_of(main.player.global_position)
		var x := int(a[0])
		var y := int(a[1])
		var rel := false  # negative coords are off the map, so a sign means "relative"
		for s in [str(a[0]), str(a[1])]:
			rel = rel or s.begins_with("+") or s.begins_with("-")
		target = here + Vector2i(x, y) if rel else Vector2i(x, y)
		label = "%d,%d" % [target.x, target.y]
	else:
		var q := " ".join(a).to_lower()
		var found: Dictionary = {}
		if q.is_valid_int() and int(q) >= 0 and int(q) < w.towns.size():
			found = w.towns[int(q)]
		else:
			for tw in w.towns:
				if str(tw.name).to_lower() == q:
					found = tw
					break
			for pass_no in 2:  # prefix matches beat matches mid-name
				for tw in w.towns:
					var n := str(tw.name).to_lower()
					if found.is_empty() and (n.begins_with(q) if pass_no == 0 else n.contains(q)):
						found = tw
		if found.is_empty():
			return "No town matches '%s'. Try: towns" % q
		target = w.tile_of(w.town_position(found.id) + Vector2(0, 24))
		label = str(found.name)
	if not w.in_bounds(target.x, target.y):
		return "%s is outside the world (0..%d)." % [label, w.size_tiles() - 1]
	var spot := nearest_walkable(w, target, 40)
	if spot == Vector2i.MAX:
		return "Nowhere to stand near %s." % label
	main.teleport(w.tile_center(spot))
	return "Teleported to %s%s." % [label, "" if spot == target else " (nearest dry land %d,%d)" % [spot.x, spot.y]]


static func _is_num(s: String) -> bool:
	return s.trim_prefix("+").is_valid_int()


## Nearest chunk whose 3x3 neighbourhood is all biome `bi` (from the macro map), or MAX.
static func find_biome(w: WorldModel, from: Vector2i, bi: int) -> Vector2i:
	for r in range(0, w.size_chunks):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := from + Vector2i(dx, dy)
				var ok := true
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						ok = ok and w.macro_biome(c + Vector2i(ox, oy)) == bi
				if ok:
					return c
	return Vector2i.MAX


## Nearest object tile (herbs, glowcaps, crystal...) of type `ti` within 250 tiles, or MAX.
static func find_object(w: WorldModel, from: Vector2i, ti: int) -> Vector2i:
	for r in range(1, 251):
		for dy in range(-r, r + 1):
			for dx in [-r, r] if absi(dy) != r else range(-r, r + 1):
				var t: Vector2i = from + Vector2i(dx, dy)
				if w.in_bounds(t.x, t.y) and not w.is_override(t) and w.base_object_at(t.x, t.y) == ti:
					return t
	return Vector2i.MAX


## Nearest override tile (roads, bridges, rivers, streets) of type `ti`, or MAX.
static func find_tile(w: WorldModel, from: Vector2i, ti: int) -> Vector2i:
	var best := Vector2i.MAX
	var best_d := INF
	for c in w.overrides:
		for t in w.overrides[c]:
			if w.overrides[c][t] == ti:
				var d := Vector2(t - from).length_squared()
				if d < best_d:
					best_d = d
					best = t
	return best


## Closest walkable tile to `t` within `radius` (ring search), or Vector2i.MAX.
static func nearest_walkable(w: WorldModel, t: Vector2i, radius: int) -> Vector2i:
	if w.is_walkable(t):
		return t
	for r in range(1, radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q := t + Vector2i(dx, dy)
				if w.is_walkable(q):
					return q
	return Vector2i.MAX
