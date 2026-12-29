extends Node
## Loads every piece of game content from res://data/*.json.
##
## Collection files look like {"<collection>": [ {"id": "...", ...}, ... ]}. Add an entry and it
## is available everywhere by id. Single files (config.json, names.json) are plain objects.
## Cross-references are validated on load; problems land in `errors` and the debugger output.
## See docs/ADDING_CONTENT.md.

const DATA_DIR := "res://data/"
const COLLECTIONS: Array[String] = ["tiles", "biomes", "goods", "town_types", "mobs", "quests", "visuals", "transports", "structures", "market_events", "props", "sites", "ships"]
const SINGLES: Array[String] = ["config", "names", "chatter", "legacies", "travel", "interiors", "finch"]
const REQUIRED_TILES: Array[String] = ["road", "bridge", "town_floor"]

var errors: PackedStringArray = PackedStringArray()
var _db: Dictionary = {}       # collection -> {id -> entry}
var _order: Dictionary = {}    # collection -> [id, ...] in file order
var _index: Dictionary = {}    # collection -> {id -> int}
var _singles: Dictionary = {}  # name -> Dictionary


func _init() -> void:
	reload()


func reload() -> void:
	errors = PackedStringArray()
	_db = {}
	_order = {}
	_index = {}
	_singles = {}
	for s in SINGLES:
		_singles[s] = _read_json(DATA_DIR + s + ".json")
	for c in COLLECTIONS:
		var by_id := {}
		var order: Array = []
		var idx := {}
		var data := _read_json(DATA_DIR + c + ".json")
		var list: Variant = data.get(c, [])
		if typeof(list) != TYPE_ARRAY:
			errors.append("%s.json: '%s' must be a list" % [c, c])
			list = []
		for entry in list:
			if typeof(entry) != TYPE_DICTIONARY:
				errors.append("%s.json: every entry must be an object" % c)
				continue
			var id := str(entry.get("id", ""))
			if id == "":
				errors.append("%s.json: entry without an id" % c)
				continue
			if by_id.has(id):
				errors.append("%s.json: duplicate id '%s'" % [c, id])
				continue
			idx[id] = order.size()
			by_id[id] = entry
			order.append(id)
		_db[c] = by_id
		_order[c] = order
		_index[c] = idx
	_validate()
	for e in errors:
		push_error("Content: " + e)


# --- Lookups -----------------------------------------------------------------

func get_entry(collection: String, id: String) -> Dictionary:
	return _db.get(collection, {}).get(id, {})


func has(collection: String, id: String) -> bool:
	return _db.get(collection, {}).has(id)


func ids(collection: String) -> Array:
	return _order.get(collection, [])


func all(collection: String) -> Array:
	var out: Array = []
	for id in ids(collection):
		out.append(_db[collection][id])
	return out


## Integer index of an id in file order (tiles and biomes use this for compact storage).
func index_of(collection: String, id: String) -> int:
	return int(_index.get(collection, {}).get(id, -1))


func entry_at(collection: String, index: int) -> Dictionary:
	var order: Array = ids(collection)
	if index < 0 or index >= order.size():
		return {}
	return _db[collection][order[index]]


func single(name: String) -> Dictionary:
	return _singles.get(name, {})


## Dotted lookup into config.json, e.g. cfg("player.speed", 64).
func cfg(path: String, default_value: Variant = null) -> Variant:
	var node: Variant = _singles.get("config", {})
	for part in path.split("."):
		if typeof(node) != TYPE_DICTIONARY or not node.has(part):
			return default_value
		node = node[part]
	return node


func cfg_f(path: String, default_value: float = 0.0) -> float:
	return float(cfg(path, default_value))


func cfg_i(path: String, default_value: int = 0) -> int:
	return int(cfg(path, default_value))


# --- Loading and validation --------------------------------------------------

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("missing file " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("could not parse " + path + " (invalid JSON?)")
		return {}
	return parsed


func _ref(owner: String, collection: String, id: String) -> void:
	if not has(collection, id):
		errors.append("%s refers to unknown %s '%s'" % [owner, collection, id])


func _validate() -> void:
	for t in REQUIRED_TILES:
		if not has("tiles", t):
			errors.append("tiles.json must define '%s'" % t)
	if ids("biomes").is_empty():
		errors.append("biomes.json must define at least one biome")
	for b in all("biomes"):
		var owner := "biome '%s'" % b.id
		_ref(owner, "tiles", str(b.get("tile", "")))
		for s in b.get("scatter", []):
			_ref(owner + " scatter", "tiles", str(s.get("tile", "")))
		for s in b.get("props", []):
			_ref(owner + " props", "props", str(s.get("id", "")))
	for p in all("props"):
		var fp: Array = p.get("footprint", [1, 1])
		if int(fp[0]) >= WorldModel.PROP_CELL or int(fp[1]) >= WorldModel.PROP_CELL:
			errors.append("prop '%s' footprint must be smaller than WorldModel.PROP_CELL" % p.id)
	for t in all("town_types"):
		var owner := "town type '%s'" % t.id
		for g in t.get("produces", {}):
			_ref(owner + " produces", "goods", g)
		for g in t.get("consumes", {}):
			_ref(owner + " consumes", "goods", g)
		for b in t.get("biome_weights", {}):
			_ref(owner + " biome_weights", "biomes", b)
	for m in all("mobs"):
		var owner := "mob '%s'" % m.id
		for b in m.get("biomes", []):
			_ref(owner, "biomes", b)
		for d in m.get("drops", []):
			_ref(owner + " drops", "goods", str(d.get("good", "")))
		if not ["day", "night", "always"].has(str(m.get("active", "always"))):
			errors.append(owner + ": 'active' must be day, night or always")
	for tr in all("transports"):
		var owner := "transport '%s'" % tr.id
		for tt in tr.get("sold_by", []):
			_ref(owner + " sold_by", "town_types", str(tt))
		if float(tr.get("capacity", 0)) <= 0.0 or int(tr.get("price", 0)) <= 0:
			errors.append(owner + ": needs a positive capacity and price")
	for si in all("sites"):
		var owner := "site '%s'" % si.id
		for b in si.get("biomes", []):
			_ref(owner, "biomes", b)
		for g in si.get("loot", {}):
			_ref(owner + " loot", "goods", g)
		for g in si.get("chance", {}):
			_ref(owner + " chance", "goods", g)
		if si.has("night_wakes"):
			_ref(owner + " night_wakes", "mobs", str(si.night_wakes[0]))
	for st in all("structures"):
		var owner := "structure '%s'" % st.id
		if typeof(st.get("cost", {})) != TYPE_DICTIONARY or st.get("cost", {}).is_empty():
			errors.append(owner + ": needs a cost {good: qty}")
		for g in st.get("cost", {}):
			_ref(owner + " cost", "goods", str(g))
		if st.has("fuel_good"):
			_ref(owner + " fuel_good", "goods", str(st.fuel_good))
		if st.has("storage") and float(st.storage) <= 0.0:
			errors.append(owner + ": storage must be positive")
		if st.has("workshop"):
			var r: Dictionary = st.workshop
			if typeof(r.get("inputs", null)) != TYPE_DICTIONARY or r.inputs.is_empty():
				errors.append(owner + " workshop: needs inputs {good: qty}")
			for g in r.get("inputs", {}):
				_ref(owner + " workshop inputs", "goods", str(g))
			_ref(owner + " workshop output", "goods", str(r.get("output", "")))
			if float(r.get("hours", 0)) <= 0.0 or int(r.get("qty", 0)) <= 0 or int(r.get("cap", 0)) < int(r.get("qty", 0)):
				errors.append(owner + " workshop: needs positive hours and qty, and cap >= qty")
	for ev in all("market_events"):
		var owner := "market event '%s'" % ev.id
		for g in ev.get("goods", []):
			_ref(owner + " goods", "goods", str(g))
		for tt in ev.get("town_types", []):
			_ref(owner + " town_types", "town_types", str(tt))
		if not ["dear", "cheap", "scarce"].has(str(ev.get("effect", ""))):
			errors.append(owner + ": 'effect' must be dear, cheap or scarce")
		if not ["any", "used", "made"].has(str(ev.get("needs", "any"))):
			errors.append(owner + ": 'needs' must be any, used or made")
		var add: Variant = ev.get("cons_add", 0)
		if typeof(add) == TYPE_DICTIONARY:
			for g in add:
				_ref(owner + " cons_add", "goods", str(g))
		if typeof(ev.get("days", [])) != TYPE_ARRAY or ev.get("days", []).is_empty():
			errors.append(owner + ": needs 'days': [min, max]")
	for q in all("quests"):
		var path := str(q.get("script", ""))
		if not ResourceLoader.exists(path):
			errors.append("quest '%s' script not found: %s" % [q.id, path])
	for key in ["loan", "tip", "cart", "lines", "letter"]:
		if not single("finch").has(key):
			errors.append("finch.json needs '%s'" % key)
	var names := single("names")
	if names.get("town_prefixes", []).is_empty() or names.get("town_suffixes", []).is_empty():
		errors.append("names.json needs town_prefixes and town_suffixes")
