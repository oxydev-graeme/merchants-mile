extends Control
const C := preload("res://src/world/country.gd")
const Grounds := preload("res://src/ui/grounds.gd")
const Floor := preload("res://src/ui/home_floor.gd")
const Home := preload("res://src/world/home.gd")
var b: Dictionary
var scene
var stage := Control.new()
var menu := VBoxContainer.new()
var note := UiKit.label("")
var heading := UiKit.label("",21,Color("ffcd79"))
var page := ""
var local := false
var site := ""
var manor_type := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	center.add_child(row)
	stage.clip_contents = true
	stage.custom_minimum_size = Vector2(720,600)
	row.add_child(stage)
	var panel := UiKit.panel()
	panel.custom_minimum_size = Vector2(320,600)
	row.add_child(panel)
	var side := VBoxContainer.new()
	panel.add_child(side)
	side.add_child(heading)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 58
	side.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(scroll)
	menu.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(menu)
	side.add_child(UiKit.button("Field book   H",_show.bind("Book")))
	side.add_child(UiKit.button("Return to road   Esc",close))

func open(place: String="",water: String="") -> void:
	b = C.book()
	site = place
	_access()
	get_tree().paused = true
	show()
	if site in ["Stones","Fox","Trader"]:
		_show(site)
		return
	if site == "Manor":
		_show("Manor")
		return
	_show(water if water!="" else ("Garden" if local and site == "Gate" else "Book"))

func _access() -> void:
	local = b.town!="" and (b.town==GameState.current_town_id or site=="Gate")

func close() -> void:
	hide()
	UiKit.clear(stage)
	scene = null
	get_tree().paused = false
	Sfx.set_room("")

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("ui_cancel"):
		close()
	elif e.is_action_pressed("country"):
		_show("Book")
	elif e.is_action_pressed("fish") and page in C.CATCH:
		scene.reel()
	else:
		return
	get_viewport().set_input_as_handled()

func _button(title: String, cb: Callable) -> void:
	menu.add_child(UiKit.button(title,cb))

func _text(s: String) -> void:
	var l := UiKit.label(s)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(l)

func _say(s: String) -> void:
	note.text = s
	heading.text = "%s   ·   %dg" % [page,GameState.gold()]

func _show(title: String) -> void:
	UiKit.clear(stage)
	UiKit.clear(menu)
	page = title
	Sfx.set_room("home" if page in C.ROOMS else "")
	if page in C.ROOMS:
		scene = Floor.new()
		scene.room = b.rooms[page]
		scene.tid = b.town
		stage.add_child(scene.framed())
		scene.interact.connect(func(_s): _show("Garden"))
		scene.place.connect(_place)
		_room()
		return
	if page in ["Stones","Fox","Trader"]:
		_encounter()
		return
	if page=="Manor":
		scene = preload("res://src/ui/manor_hall.gd").new()
		scene.style = manor_type
		stage.add_child(scene)
		_say(["The keeper's nursery","The clockmaker's hall","The winter garden"][manor_type])
		_text(C.folklore("Manor",manor_type))
		if int(b.story)==0:
			_text("Look for the standing stones in the forest, then return to this door.")
		else:
			_text("Heron pin")
			_text(C.ANTIQUES["Heron pin"])
		_button("Leave manor",close)
		return
	if page=="Book":
		scene = null
		_book()
		return
	scene = Grounds.new()
	scene.water = title if title in C.CATCH else ""
	stage.add_child(scene)
	scene.action.connect(_action)
	if title in C.CATCH:
		_say("Click the water or press F to cast and reel. Each cast takes one hour.")
		_button("Cast / reel    F",scene.reel)
		_text("Personal bests    %d / 10" % b.fish.size())
		for species in b.fish:
			_text("%s     %d cm" % [species,b.fish[species]])
		if local:
			_button("Garden",_show.bind("Garden"))
	else:
		_garden()

func _book() -> void:
	_say("H opens this book anywhere. Fish with F beside water or click your pond.")
	var paper := UiKit.panel()
	paper.position = Vector2(38,32)
	paper.size = Vector2(636,535)
	stage.add_child(paper)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	var letters := VBoxContainer.new()
	letters.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(letters)
	letters.add_child(UiKit.label("Letters & keepsakes",24,Color("ffcd79")))
	for msg in b.relics+b.mail:
		var l := UiKit.label(msg if msg not in C.ANTIQUES else msg+"  ·  "+C.ANTIQUES[msg])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		letters.add_child(l)
	if b.mail.is_empty():
		letters.add_child(UiKit.label("Meet neighbours and offer a favourite gift to start a friendship."))
	letters.add_child(UiKit.label("Angler's log   ·   %d / 10" % b.fish.size(),20))
	for species in b.fish:
		letters.add_child(UiKit.label("%s     %d cm" % [species,b.fish[species]]))
	if not b.friends.is_empty():
		letters.add_child(UiKit.label("Friends & birthdays",20))
		for f in b.friends.values():
			var date := int(f.birthday)
			var line := UiKit.label("%s   /   %s   /   %s %d   /   %s" % [f.name,GameState.town_name(f.town),GameState.Almanac.season(date).name,GameState.Almanac.date(date),f.gift])
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			letters.add_child(line)
	if b.town=="":
		_text("Buy a plot outside your current town. A cottage costs another %dg." % C.ROOMS.Cottage)
		if GameState.current_town_id!="":
			_button("Buy land    %dg" % C.LAND,_buy)
	else:
		_text("Estate near %s   ·   gate %d, %d" % [GameState.town_name(b.town),b.x,b.y])
		if local:
			_button("Visit estate",_show.bind("Garden"))
	if b.has("direction"):
		_text("Standing stones")
		_text(b.direction)
	if not b.relics.is_empty() and local:
		_text("Display on your mantel")
		for relic in b.relics:
			_button(relic,_display.bind(relic))
	_text("Watch for blue mushrooms in woodland. On full moons, look for the trader in the town square. Next full moon day %d." % (GameClock.day()+posmod(-GameClock.day(),8)))
	_text("White fox trust   %d / 3" % mini(3,int(b.trust)))

func _display(relic: String) -> void:
	b.display = relic
	_say(C.ANTIQUES[relic])

func _encounter() -> void:
	scene = null
	var card := UiKit.panel()
	card.position = Vector2(46,54)
	card.size = Vector2(628,492)
	stage.add_child(card)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",22)
	card.add_child(column)
	var title := UiKit.label("",26,UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 192
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	column.add_child(picture)
	var story := UiKit.label("",18)
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(story)
	match page:
		"Stones":
			title.text = "The standing stones"
			picture.texture = preload("res://art/hd/woodland/standing_stones.png")
			story.text = "Three names lie hidden under the moss.\nBelow them, a heron holds a key in its beak.\n\nWhere the keeper sheltered the children,\nthree stones shall open the door."
			var clue := C.folklore("Stones")
			_say(clue)
			if b.has("direction"):
				_text("Manor location recorded in your field book.")
			if int(b.story)==1:
				_text("The seal has lifted. Press E at the manor door to investigate.")
			else:
				_text("The heron matches the keeper's pin you found.")
		"Fox":
			title.text = "The white fox"
			var fox := AtlasTexture.new()
			fox.atlas = preload("res://art/hd/woodland/estate_animals.png")
			fox.region = Rect2(240,0,48,72)
			picture.texture = fox
			story.text = "A white tail slips between the ferns.\nThe fox pauses, one paw raised, and sniffs the air."
			_say("White fox trust   %d / 3" % mini(3,int(b.trust)))
			if int(b.trust)>=3:
				_text("The fox greets you like an old friend.")
			elif int(b.get("fed",0))==GameClock.day():
				_text("The fox has eaten today. Come back tomorrow.")
			elif GameState.cargo_qty("berries")>0:
				_button("Offer one berry",_lore.bind("Fox"))
			else:
				_text("Bring a berry to earn its trust. You can feed it once a day.")
		"Trader":
			title.text = "The moon trader"
			picture.texture = preload("res://art/hd/sprites/hired_trader.png")
			story.text = "Beneath the lantern, a velvet cloth lies open.\nThe trader looks up. 'Only until dawn, friend.'"
			_say("Choose a keepsake for your estate.")
			var sold_out := true
			for relic in ["Tide clock","Glass apple"]:
				if relic not in b.relics:
					sold_out = false
					_text(C.ANTIQUES[relic])
					_button("Buy %s   90g" % relic,_lore.bind(relic))
			if sold_out:
				_text("You own both keepsakes.")

func _lore(item: String) -> void:
	var result := C.folklore(item)
	_show(page)
	_say(result)

func _buy() -> void:
	var result := C.deed(GameState.current_town_id)
	_access()
	if local:
		_show("Garden")
	_say(result)

func _action(s: String) -> void:
	if s in C.ROOMS or s=="Pond":
		_show(s)
	else:
		_say(s)
		if page in C.CATCH and scene.cast<0:
			var water := page
			_show(water)
			_say(s)

func _garden() -> void:
	_say("Click to walk or use the movement keys. Click any wing or pond to enter.")
	_button("Gather produce",_harvest)
	_button("Garden & animals",_tools)
	for title in C.ROOMS:
		if title in b.rooms:
			_button("Enter "+title,_show.bind(title))
		elif title=="Cottage" or not b.rooms.is_empty():
			_button("Build %s   %dg" % [title,C.ROOMS[title]],_build.bind(title))

func _tools() -> void:
	_say("Room for %d animals and %d productive beds. Fruit takes 2 days, herbs 3." % [C.LIVE_LIMIT,C.CROP_LIMIT])
	UiKit.clear(menu)
	_button("Done",_show.bind("Garden"))
	for item in C.YARD:
		_button("%s   %dg" % [item,C.YARD[item]],_brush.bind(item))
	_button("Remove",_brush.bind("Remove"))

func _brush(item: String) -> void:
	scene.brush = item
	_say(item+" selected. Click a tile to apply.")

func _build(title: String) -> void:
	var msg := C.expand(title)
	_show("Garden")
	_say(msg)

func _harvest() -> void:
	var n := 0
	var goods := {"Herbs":"herbs","Apple":"berries","Sheep":"wool"}
	for item in b.yard.values():
		if GameClock.day()-int(item.day)<int(C.INTERVAL.get(item.kind,1)):
			continue
		if item.kind in goods:
			if not GameState.add_cargo(goods[item.kind],1):
				continue
		elif item.kind in C.INCOME:
			GameState.add_gold(C.INCOME[item.kind],"Farm sales",b.town)
		else:
			continue
		item.day = GameClock.day()
		n+=1
	_say("%d collected. Herbs take 3 days, fruit and wool 2, other animals 1." % n)

func _room() -> void:
	_say("Choose a furnishing, then click a floor tile. Pack it away to move it.")
	_button("Back to garden",_show.bind("Garden"))
	var activities := {"Cottage":"Eat gifted bread","Kitchen":"Smoke a fish","Bedroom":"Rest until morning","Library":"Study market news","Workshop":"Forge tools (timber + ore)","Conservatory":"Gather herbs"}
	_button(activities[page],_use)
	for tool in ["","pack","rotate","dye"]:
		_button("Walk" if tool=="" else tool.capitalize(),_brush.bind(tool))
	for item in Content.single("travel").furniture:
		_button("%s   %dg" % [item.capitalize(),0 if int(scene.room.get("furniture",{}).get(item,0))>0 else Content.single("travel").furniture[item]],_brush.bind(item))
	for f in b.friends.values():
		if int(f.get("visit",0))==GameClock.day():
			_text(f.name+" is visiting. "+f.memory)

func _place(p: Vector2i) -> void:
	var room: Dictionary = scene.room
	var k := str(p)
	var tool: String = scene.brush
	if tool in ["rotate","dye"]:
		if room.decor.has(k):
			var style: Dictionary = room.finish.get(k,{})
			style[tool] = (int(style.get(tool,0))+1)%4
			room.finish[k] = style
		return
	var msg := Home.arrange_room(b.town,room,p,tool,scene.feet)
	if not room.decor.has(k):
		room.finish.erase(k)
	UiKit.clear(menu)
	_room()
	_say(msg)

func _use() -> void:
	var room: Dictionary = scene.room
	if int(room.get("used",0))==GameClock.day():
		_say("Available again tomorrow.")
		return
	match page:
		"Bedroom":
			room.used = GameClock.day()
			GameClock.skip_to_hour(7)
			GameState.heal(40)
			_say("Rested until morning.")
			return
		"Cottage":
			if int(b.get("bread",0))<=0:
				_say("Invite a neighbour for dinner first.")
				return
			b.bread -= 1
			GameState.heal(20)
		"Library":
			GameState.hear_news(b.town)
		"Conservatory":
			if not GameState.add_cargo("herbs",1):
				_say("Pack full.")
				return
		_:
			var material := "fish" if page=="Kitchen" else "timber"
			if page=="Workshop" and GameState.cargo_qty("iron_ore")<1:
				_say("Bring one iron ore and one timber.")
				return
			if GameState.cargo_qty(material)<1:
				_say("Bring one "+material+".")
				return
			var product := "smoked_fish" if page=="Kitchen" else "tools"
			if GameState.free_capacity()+float(Content.get_entry("goods",material).weight)<float(Content.get_entry("goods",product).weight):
				_say("Pack full.")
				return
			GameState.remove_cargo(material,1)
			if page=="Workshop":
				GameState.remove_cargo("iron_ore",1)
			GameState.add_cargo(product,1)
	room.used = GameClock.day()
	_say("Done for today.")
