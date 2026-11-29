extends Node
## Writes and reads the save file (JSON in user://). The world itself is not saved: it is
## regenerated from the seed. Bump VERSION and add a migration in _migrate() whenever the
## save format changes, so old saves keep loading.

var save_path := "user://save_1.json"  ## tests point this elsewhere
const VERSION := 10


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game(player_pos: Vector2, announce: bool = true) -> bool:
	if not GameState.has_game():
		return false
	var game := GameState.to_save()
	game.player["pos"] = [player_pos.x, player_pos.y]
	var data := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"clock": GameClock.total_hours,
		"game": game,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		Events.message.emit("Could not save the game.")
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if announce:
		Events.message.emit("Game saved.")
	return true


## Loads into GameState and GameClock. The caller reloads the scene afterwards.
func load_game() -> bool:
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
	data.version = v
	return data
