extends RefCounted
## Optional player data. Old saves acquire a ledger on first use.
const LAND := 1200
const ROOMS := {"Cottage": 600, "Kitchen": 320, "Bedroom": 280, "Library": 420, "Workshop": 650, "Conservatory": 540}
const LIVESTOCK := ["Chicken", "Goat", "Sheep", "Horse"]
const LIVE_LIMIT := 6
const CROP_LIMIT := 8
const INTERVAL := {"Herbs": 3, "Apple": 2, "Sheep": 2}
const INCOME := {"Chicken": 2, "Goat": 4, "Horse": 7}
const YARD := {"Path": 1, "Fence": 3, "Flowers": 5, "Herbs": 90, "Apple": 24, "Pond": 240, "Chicken": 48, "Goat": 96, "Sheep": 96, "Horse": 175}
const GIFTS := ["tea","fish","berries","cloth","ale","herbs","wine","coffee"]
const CATCH := {"Sea":["Mackerel","Sea bass","Silver bream"], "River":["Minnow","Brown trout","Copper barbel"], "Pond":["Carp","Tench","Golden koi"]}
const ANTIQUES := {"Tide clock":"Its hands stopped the night the ferryman vanished.", "Glass apple":"A tiny orchard blooms inside each winter.", "Heron pin":"The last keeper wore it on her final crossing."}

static func book() -> Dictionary:
	if not GameState.player.has("country"):
		GameState.player.country = {"town":"","rooms":{},"yard":{},"friends":{},"mail":[],"fish":{},"relics":[],"story":0,"trust":0}
	return GameState.player.country

static func region(town: Dictionary) -> int:
	if (town.has("id") and Ports.is_port(town.id)) or town.get("biome","") in ["ocean","beach","coast"]:
		return 1
	match str(town.get("biome","")):
		"forest","swamp": return 0
		"mountains","hills": return 2
		"desert": return 3
	return 4

static func bank(tile: Vector2i) -> String:
	var w := GameState.world
	var waters := [Content.index_of("tiles","water"),Content.index_of("tiles","deep_water"),Content.index_of("tiles","bog_water")]
	for y in range(tile.y-2,tile.y+3):
		for x in range(tile.x-2,tile.x+3):
			if w.in_bounds(x,y) and w.ground_at(x,y) in waters:
				return "Sea" if w.biome_id(w.biome_at(x,y)) in ["ocean","deep_ocean","beach"] else "River"
	return ""

static func land_fish(water: String) -> String:
	var roll := randf()
	var species: String = CATCH[water][2 if roll < 0.12 else (1 if roll < 0.5 else 0)]
	if GameClock.is_night() and roll < 0.15:
		species = "Moon eel"
	var cm := randi_range(12,82)
	var catches: Dictionary = book().fish
	catches[species] = maxi(int(catches.get(species,0)),cm)
	if GameState.add_cargo("fish",1) == 0:
		return "%s, %d cm. Pack full, released." % [species,cm]
	return "%s, %d cm. One fresh fish packed." % [species,cm]

static func pay(cost: int, reason: String) -> bool:
	if GameState.gold() < cost:
		return false
	GameState.add_gold(-cost,reason,GameState.current_town_id)
	return true

static func deed(tid: String) -> String:
	var b := book()
	if tid == "" or tid != GameState.current_town_id or b.town != "":
		return "Ask in town about an available plot."
	var w := GameState.world
	var center := w.tile_of(w.town_position(tid))
	var radius := ceili(w.town_radius_px(w.town_by_id[tid])/w.tile_size)+3
	for r in range(radius,radius+14):
		for i in 48:
			var p := center + Vector2i((Vector2.from_angle(i*TAU/48)*r).round())
			if w.in_bounds(p.x,p.y) and w.is_walkable(p) and not w.is_override(p) and not w.is_paved(p):
				if not pay(LAND,"Land"):
					return "Land costs %d gold." % LAND
				b.town = tid
				b.x = p.x
				b.y = p.y
				return "The land is yours. Visit from town or the gate."
	return "No suitable land here."

static func expand(title: String) -> String:
	var b := book()
	if b.town == "" or b.rooms.has(title) or (title != "Cottage" and b.rooms.is_empty()):
		return "Build the cottage first."
	if not pay(ROOMS[title],"Estate / "+title):
		return "Not enough gold."
	b.rooms[title] = {"wing":title,"decor":{},"finish":{},"level":mini(2,b.rooms.size())}
	Sfx.play("build")
	return title+" built."

static func friend(tid: String, idx: int) -> Dictionary:
	var key := tid+"/"+str(idx)
	var friends: Dictionary = book().friends
	if not friends.has(key):
		var year := GameState.Almanac.length()*4
		friends[key] = {"index":idx,"name":Errands.person_name(tid,idx),"town":tid,"gift":GIFTS[hash(key)%GIFTS.size()],"birthday":hash(key+"day")%year+1,"bond":0,"memory":"We've only just met."}
	return friends[key]

static func birthday(f: Dictionary) -> bool:
	return (GameClock.day()-1)%(4*GameState.Almanac.length())+1 == int(f.birthday)

static func social(f: Dictionary, choice: String) -> String:
	var day := GameClock.day()
	if int(f.get(choice,0)) == day:
		return "Already done today."
	match choice:
		"Gift":
			if GameState.remove_cargo(f.gift,1) == 0:
				return "Bring one "+str(f.gift)+"."
			f.bond = int(f.bond)+(3 if birthday(f) else 1)
			f.memory = "You remembered my birthday!" if birthday(f) else "I remember that gift of "+str(f.gift)+"."
		"Dinner":
			if book().rooms.is_empty() or int(f.bond)<1:
				return "Make friends and build a cottage first."
			if GameState.remove_cargo("fish",1)==0:
				return "Bring a fish for supper."
			f.visit = day+1
			f.bond = int(f.bond)+1
			f.memory = "I'll bring bread to your cottage tomorrow."
		"Teach":
			if int(f.bond)<2 or f.has("graduate"):
				return "A new apprentice needs two friendship points."
			if not pay(75,"Apprenticeship"):
				return "Tuition costs 75 gold."
			f.graduate = day+4
			f.memory = "Four days until I open my own stall!"
		"Sell":
			if day<int(f.get("graduate",999999)) or GameState.remove_cargo("fish",1)==0:
				return "My stall buys one fish per day after graduation."
			GameState.add_gold(18,"Former apprentice",f.town)
			f.memory = "Our first lessons still guide my trading."
	f[choice] = day
	return f.memory

static func dawn(day: int) -> void:
	if not GameState.player.has("country"):
		return
	var b := book()
	for f in b.friends.values():
		if int(f.get("graduate",0)) == day:
			f.memory = "My stall is open. Bring me fresh fish!"
		if int(f.get("visit",0)) == day:
			f.memory = "I left fresh bread by your fire." + (" My stall is open!" if int(f.get("graduate",0))==day else "")
			b.bread = int(b.get("bread",0))+1
		elif int(f.get("graduate",0)) != day and (int(f.bond)<1 or day%5 or f.town == GameState.current_town_id):
			continue
		var letter := "%s from %s, day %d\n%s" % [f.name,GameState.town_name(f.town),day,f.memory]
		b.mail.push_front(letter)
		b.mail.resize(mini(24,b.mail.size()))
		Events.message.emit("Letter from %s  [H]" % f.name)

static func folklore(action: String, variant: int = 0) -> String:
	var b := book()
	match action:
		"Stones":
			b.story = maxi(1,int(b.story))
			var w := GameState.world
			var here := w.tile_of(GameState.player_px)
			var nearest := Vector2i.MAX
			var distance := INF
			for door: Vector2i in w.manor_doors:
				if here.distance_to(door)<distance:
					nearest = door
					distance = here.distance_to(door)
			if nearest!=Vector2i.MAX:
				var bearing: String = ["east","southeast","south","southwest","west","northwest","north","northeast"][posmod(roundi(Vector2(nearest-here).angle()*4/PI),8)]
				var clue := "Manor %d tiles %s, at %d, %d." % [roundi(distance),bearing,nearest.x,nearest.y]
				b.direction = clue
				return clue
			return "Three names are carved into the stones."
		"Manor":
			if int(b.story)==0:
				return "A seal of three stones bars the way."
			if int(b.story)==1:
				b.story = 2
				b.relics.append("Heron pin")
				return "The keeper ferried the last children to safety. Her pin lies in %s." % ["an empty cradle","the clock case","a cracked planter"][variant]
			return ["The cradle rocks gently in the empty house.","The long clock ticks without a key.","The vines bloom even in winter."][variant]
		"Fox":
			if int(b.trust)>=3:
				return "The white fox greets you like an old friend."
			if int(b.get("fed",0))==GameClock.day() or GameState.remove_cargo("berries",1)==0:
				return "Leave berries once a day."
			b.fed = GameClock.day()
			b.trust = int(b.trust)+1
			return "The fox follows you home." if int(b.trust)>=3 else "The white fox comes a little closer."
		_:
			if GameClock.day()%8 or not GameClock.is_night() or not ANTIQUES.has(action) or action in b.relics:
				return "The moon trader has gone."
			if not pay(90,"Moon trader"):
				return "The price is 90 gold."
			b.relics.append(action)
			return ANTIQUES[action]
