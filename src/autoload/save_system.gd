extends Node
## Writes and reads save files (JSON in user://). The world itself is not saved: it is
## regenerated from the seed. Bump VERSION and add a migration in _migrate() whenever the
## save format changes, so old saves keep loading.
##
## Several saved games live side by side in slots 1..MAX_SLOTS (user://save_N.json; slot 1 is
## the file older builds wrote). Saving, autosaves and loading all use the current slot; the
## title and the Esc menu pick which one that is.

const VERSION := 25
const MAX_SLOTS := 8

var slot: int = 1
var save_path := "user://save_1.json"  ## tests point this elsewhere
var slot_prefix := "user://save_"  ## tests point this elsewhere too, so they never touch real saves


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func slot_path(n: int) -> String:
	return "%s%d.json" % [slot_prefix, n]


func use_slot(n: int) -> void:
	flush_pending()
	slot = n
	save_path = slot_path(n)


func slot_used(n: int) -> bool:
	return FileAccess.file_exists(slot_path(n))


func has_any_save() -> bool:
	return latest_slot() > 0


## The most recently written slot, or 0 when there are no saves.
func latest_slot() -> int:
	var best := 0
	var best_t := -1
	for n in range(1, MAX_SLOTS + 1):
		if slot_used(n):
			var t := int(FileAccess.get_modified_time(slot_path(n)))
			if t > best_t:
				best_t = t
				best = n
	return best


## The first empty slot, or 0 when every slot holds a save.
func free_slot() -> int:
	for n in range(1, MAX_SLOTS + 1):
		if not slot_used(n):
			return n
	return 0


func delete_slot(n: int) -> void:
	flush_pending()
	if slot_used(n):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))


## What the slot lists show: {slot, used, day, gold, town, seed, modified (unix)}.
func slot_info(n: int) -> Dictionary:
	var info := {"slot": n, "used": slot_used(n)}
	if not info.used:
		return info
	info["modified"] = int(FileAccess.get_modified_time(slot_path(n)))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(n)))
	if typeof(parsed) != TYPE_DICTIONARY:
		info["damaged"] = true
		return info
	var data: Dictionary = parsed
	var game: Dictionary = data.get("game", {})
	var player: Dictionary = game.get("player", {})
	var summary: Dictionary = data.get("summary", {})
	info["day"] = floori(float(data.get("clock", 8.0)) / 24.0) + 1
	info["gold"] = int(player.get("gold", 0))
	info["town"] = str(summary.get("town", ""))
	info["seed"] = int(game.get("seed", 0))
	return info


var _writer: Thread
var _queued: Dictionary = {}


func _snapshot(player_pos: Vector2) -> Dictionary:
	var game := GameState.to_save()
	game.player["pos"] = [player_pos.x, player_pos.y]
	var town_id := str(GameState.player.get("last_town", ""))
	var data := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"clock": GameClock.total_hours,
		"summary": {"town": GameState.town_name(town_id) if town_id != "" else ""},
		"game": game,
	}
	return data


# Only detached dictionaries and a captured destination cross the thread boundary.
static func _write(path: String, data: Dictionary) -> bool:
	var temp := path + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return false
	var bytes := JSON.stringify(data, "", false).to_utf8_buffer()
	var ok := f.store_buffer(bytes)
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(temp, path) == OK


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _writer and not _writer.is_alive():
		_finish()


func _finish() -> void:
	var ok: bool = _writer.wait_to_finish()
	_writer = null
	if not ok:
		Events.message.emit("Autosave failed. Check disk space.")
	if not _queued.is_empty():
		var job := _queued
		_queued = {}
		_start(job)


func _start(job: Dictionary) -> void:
	_writer = Thread.new()
	if _writer.start(_write.bind(job.path, job.data), Thread.PRIORITY_LOW) != OK:
		_writer = null
		Events.message.emit("Could not start autosave.")


func autosave(player_pos: Vector2) -> void:
	if not GameState.has_game():
		return
	var start := Time.get_ticks_usec()
	var job := {"path": ProjectSettings.globalize_path(save_path), "data": _snapshot(player_pos)}
	if _writer:
		_queued = job
	else:
		_start(job)
	var elapsed := Time.get_ticks_usec() - start
	if elapsed > 16000:
		print("Slow autosave snapshot (ms): ", elapsed / 1000.0)


func flush_pending() -> void:
	while _writer:
		_finish()


func _exit_tree() -> void:
	flush_pending()


func save_game(player_pos: Vector2, announce: bool = true) -> bool:
	if not GameState.has_game():
		return false
	flush_pending()
	if not _write(ProjectSettings.globalize_path(save_path), _snapshot(player_pos)):
		Events.message.emit("Could not save the game.")
		return false
	if announce:
		Events.message.emit("Game saved.")
	return true


## Loads into GameState and GameClock. The caller reloads the scene afterwards.
func load_game() -> bool:
	flush_pending()
	if not has_save():
		Events.message.emit("No saved game found.")
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		Events.message.emit("The save file is damaged.")
		return false
	var data: Dictionary = _migrate(parsed)
	GameState.from_save(data.game)
	GameClock.set_time(float(data.get("clock", 8.0)))
	return true


func _migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("version", 1))
	if v < 2:  # v2: pack animals and carts
		data.game.player["transport"] = ""
		v = 2
	if v < 3:  # v3: base building
		data.game["structures"] = []
		v = 3
	if v < 4:  # v4: market events (shortages, gluts, festivals)
		data.game["market_events"] = {}
		v = 4
	if v < 5:  # v5: mined rocks and boulders
		data.game["mined"] = []
		v = 5
	if v < 6:  # v6: things lying on the ground, bushes regrowing
		data.game["ground"] = []
		data.game["regrowing"] = []
		v = 6
	if v < 7:  # v7: price ages, town standing and credit, growing towns, workshops, hired traders
		var kp: Dictionary = data.game.get("known_prices", {})
		for tid in kp:  # the hour each price was seen, from the day and hour already stored
			kp[tid]["t"] = (int(kp[tid].get("day", 1)) - 1) * 24.0 + float(kp[tid].get("hour", 0))
		data.game.player["standing"] = {}
		data.game.player["debts"] = {}
		data.game["growth"] = {}
		data.game["plots"] = {}
		data.game["traders"] = []
		v = 7
	if v < 8:  # v8: ruins, shrines, wrecks and camps found and searched
		data.game["sites"] = {}
		v = 8
	if v < 9:  # v9: map fog (explored chunks), perishables' ages, maps bought, contraband fenced
		# No "explored": GameState.from_save reveals round the towns you'd visited. Goods already
		# in the pack count as fresh from the moment you load.
		data.game.player["fresh"] = {}
		data.game.player["maps"] = {}
		v = 9
	if v < 10:  # v10: average paid per good in the pack (the All button stops at cost). Market
		# stock is now saved divided by economy.market_depth; old saves were made at depth 1, so
		# their stock already reads right.
		data.game.player["paid"] = {}
		v = 10
	if v < 11:  # v11: the sea (ports, passage, ships, warehouses). Ships live in "traders" with
		# "kind": "ship"; everything else in "sea". Islands and harbour towns appear in old worlds.
		data.game["sea"] = {}
		v = 11
	if v < 12:
		data.game["legacy"] = {}
		v = 12
	if v < 13:
		# Daily supply notices now survive reloads, including partial deliveries.
		data.game.get("quests", {})["offers"] = {}
		v = 13
	if v < 14:
		data.game["accounts"] = []
		v = 14
	if v < 15:
		data.game["contacts"] = {}
		v = 15
	if v < 16:
		data.game["community"] = {}
		v = 16
	if v < 17:
		var village: Dictionary = data.game.get("player", {}).get("village", {})
		if not village.is_empty():
			village.homes = []
			village.stock = {}
		v = 17
	if v < 18:
		if not data.game.has("community"):
			data.game.community = {}
		data.game.community.stories = {}
		v = 18
	if v < 19:
		data.game.cleared = []
		v = 19
	if v < 20:
		if data.game.has("player"):
			data.game.player.merge({"relics": {}, "worn_relics": {}, "rooms": {}})
		v = 20
	if v < 21:
		if data.game.has("player"):
			data.game.player.merge({"dog": ""})
		v = 21
	if v < 22:
		if data.game.has("player"):
			data.game.player.merge({"company": {}})
		v = 22
	if v < 23:
		# Old sites have no expedition records. Searched towers keep their loot state.
		for site in data.game.get("sites", {}).values():
			if site is Dictionary:
				site.merge({"explored": false, "cache": false, "passage": false})
		v = 23
	if v < 24:
		for person in data.game.get("contacts", {}).values():
			if person is Dictionary:
				person.merge({"promise": {}})
		v = 24
	if v < 25:  # v25: Copper Finch. Older games owe nothing and get a letter at the next dawn.
		if data.game.has("player"):
			data.game.player.merge({"finch": {"mode": "letter", "day": 0, "sent": false}})
		v = 25
	data.version = v
	return data
