class_name TalkWindow
extends Control
## Talking to a townsperson (E beside a Villager): their portrait and name, what they say
## (Errands: chatter, an errand to offer, hand in or ask after), and buttons. Pauses the game;
## the person stops and faces you while you talk.

signal closed

const Promises := preload("res://src/quests/promises.gd")
const Stories = preload("res://src/quests/stories.gd")

var nested := false
var villager: Villager
var _who: Label
var _line: Label
var _face: TextureRect
var _buttons: HBoxContainer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_rng.randomize()
	var m := UiKit.modal(Vector2(620, 180))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_face = TextureRect.new()
	_face.custom_minimum_size = Vector2(48, 64)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(_face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	_who = UiKit.label("", 18, UiKit.GOLD)
	col.add_child(_who)
	_line = UiKit.label("", 14)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(520, 0)
	col.add_child(_line)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 10)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(_buttons)


func open(v: Villager) -> void:
	villager = v
	v.talking = true
	if not nested:
		v.face(get_tree().get_first_node_in_group("player").global_position)
	Events.villager_talked.emit(v.town_id, v.index)
	_face.texture = Visuals.sprite(_still_id(v))
	_who.text = v.display_name
	_say()
	visible = true
	get_tree().paused = true


## Talk to someone who isn't a resident (FirstMile). A page is {"line", "buttons": [[text, Callable]],
## ["icon"]}; each button's Callable returns the next page, or {} to close.
func open_named(who: String, sprite: String, page: Dictionary) -> void:
	villager = null
	_face.texture = Visuals.sprite(sprite)
	_who.text = who
	visible = true
	get_tree().paused = true
	_page(page)


func _page(page: Dictionary) -> void:
	if page.is_empty():
		close()
		return
	UiKit.clear(_buttons)
	_line.text = page.line
	if page.has("icon"):
		var icon := TextureRect.new()
		icon.texture = Visuals.item(page.icon)
		icon.custom_minimum_size = Vector2(32, 32)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_buttons.add_child(icon)
	for pair in page.buttons:
		var next: Callable = pair[1]
		_buttons.add_child(UiKit.button(pair[0], func(): _page(next.call())))
	_focus_first.call_deferred()


func _still_id(v: Villager) -> String:
	return v.sprite_id if v.sprite_id != "" else "villager_a"


## Decide what they say: hand-in first, then a pending errand, then an offer, else chatter.
func _say() -> void:
	UiKit.clear(_buttons)
	var tid := villager.town_id
	var idx := villager.index
	var q := Errands.active_with(tid, idx)
	if not q.is_empty() and Errands.can_hand_in(q, tid, idx):
		var item := "the letter" if str(q.data.kind) == "letter" else "%d %s" % [int(q.data.qty), str(Content.get_entry("goods", str(q.data.good)).get("name", "")).to_lower()]
		_line.text = "\"Oh, is that for me?\""
		_buttons.add_child(UiKit.button("Hand over %s" % item, func():
			var pay := GameState.quests.reward_for(q)
			if Errands.hand_in(q, tid, idx):
				_line.text = Errands.thanks_text(q) + "  (+%d gold)" % pay
				UiKit.clear(_buttons)
				_bye("Goodbye")))
		_promise_link(tid, idx)
		_bye("Not yet")
		return
	if not q.is_empty():
		_line.text = Errands.reminder_text(q, tid, idx)
		_promise_link(tid, idx)
		_bye("Goodbye")
		return
	var carter := FirstMile.memory(tid, idx)
	if carter != "":
		FirstMile.cart().heard = true
		_line.text = "\"%s\"" % carter
		_buttons.add_child(UiKit.button("Other news", _say))
		_bye("Goodbye")
		return
	if FirstMile.step() == "road":
		_line.text = "\"%s\"" % FirstMile.say("intro")
		_buttons.add_child(UiKit.button("Who is it?", func():
			UiKit.clear(_buttons)
			_line.text = "\"%s\"" % FirstMile.introduce()
			_bye("Goodbye")))
		_buttons.add_child(UiKit.button("Other news", _ordinary_talk))
		_bye("Not now")
		return
	var memory := Legacies.memory(tid) if idx == 0 else ""
	if memory != "":
		_who.text = villager.display_name + "  /  The Salt Road"
		_line.text = memory
		_buttons.add_child(UiKit.button("Other news", _ordinary_talk))
		_bye("Goodbye")
		return
	_ordinary_talk()


func _ordinary_talk() -> void:
	UiKit.clear(_buttons)
	var tid := villager.town_id
	var idx := villager.index
	var contact := Errands.memory(tid, idx)
	if not contact.is_empty():
		_who.text = villager.display_name + "  /  " + Promises.bond(contact)
		_line.text = "Good to see you again. " + str(contact.detail)
		if contact.has("shop"):
			if int(contact.sales) >= int(GameState.Community.cfg().shop_sales):
				_line.text += " I used to wonder how to pay for a stall. Now customers ask for my cloth by name."
			else:
				_line.text += " Your gold paid for my stall. I need wool on the market to keep weaving."

		for id in Stories.definitions():
			if Stories.available(id, tid, idx):
				if Stories.records().has(id):
					var d: Dictionary = Stories.definitions()[id]
					var s: Dictionary = Stories.records()[id]
					if Stories.stage(id) == "ending":
						_line.text = d.options[s.choice].later
					elif Stories.stage(id) in ["middle", "choice"]:
						_line.text = "I'm glad you're here. I need your advice about something."
				_buttons.add_child(UiKit.button("Personal", _personal))
				break
		if Promises.status(contact) in ["open", "late"]:
			_line.text = (Promises.memory(contact) + " " + Promises.reminder(contact)).strip_edges()
		_promise_link(tid, idx)
		_buttons.add_child(UiKit.button("Market news", func(): _line.text = Errands.market_tip(tid, idx)))
		_buttons.add_child(UiKit.button("Need a hand?", _ask_for_work.bind(tid, idx)))
		_bye("Goodbye")
		return
	_ask_for_work(tid, idx)


func _promise_link(tid: String, idx: int) -> void:
	var p := Errands.memory(tid, idx)
	if p.is_empty():
		return
	var label := "Promise"
	match Promises.status(p):
		"late": label = "Make amends"
		"open": label = "Deliver promise"
		"kept", "mended": label = "Our history"
	_buttons.add_child(UiKit.button(label, _promise))


func _promise() -> void:
	UiKit.clear(_buttons)
	var p := Errands.memory(villager.town_id, villager.index)
	_who.text = villager.display_name + "  /  " + Promises.bond(p)
	var cfg := Promises.cfg()
	_line.text = (Promises.memory(p) + " " + Promises.reminder(p)).strip_edges()
	match Promises.status(p):
		"offer":
			var r := Promises.request(p)
			_line.text = "%s Can you bring %d %s by the end of day %d? There's no pay. If you're late, I'll need %d extra before I can help you again." % [r.ask, r.qty, r.good, GameClock.day() + int(cfg.days), cfg.extra]
			_buttons.add_child(UiKit.button("I promise", _promise_action.bind("accept")))
		"open", "late":
			var late := Promises.status(p) == "late"
			_line.text += "  You carry %d." % GameState.cargo_qty(p.promise.good)
			_buttons.add_child(UiKit.button("Make amends" if late else "Deliver", _promise_action.bind("repair" if late else "deliver")))
	_bye("Later")


func _promise_action(action: String) -> void:
	UiKit.clear(_buttons)
	_line.text = Promises.act(villager.town_id, villager.index, action)
	_who.text = villager.display_name + "  /  " + Promises.bond(Errands.memory(villager.town_id, villager.index))
	_buttons.add_child(UiKit.button("Keep talking", _say))
	_bye("Goodbye")


func _personal() -> void:
	UiKit.clear(_buttons)
	_line.text = "Starting a story ties it to " + villager.display_name + ". Each friend can tell one story."
	for id in Stories.definitions():
		if Stories.available(id, villager.town_id, villager.index):
			if Stories.records().has(id):
				_story(id)
				return
			_buttons.add_child(UiKit.button(Stories.definitions()[id].title, _story.bind(id)))
	_bye("Later")


func _story(id: String) -> void:
	if not Stories.begin(id, villager.town_id, villager.index):
		_ordinary_talk()
		return
	UiKit.clear(_buttons)
	var d: Dictionary = Stories.definitions()[id]
	var s: Dictionary = Stories.records().get(id, {})
	_who.text = villager.display_name + "  /  " + str(d.title)
	match Stories.stage(id):
		"offer":
			_line.text = d.opening + "  " + Stories.hint(id)
			_buttons.add_child(UiKit.button("Give " + Stories.delivery(id), _story_action.bind(id, "give")))
		"waiting":
			_line.text = Stories.hint(id)
			if s.has("choice"):
				_line.text = d.options[s.choice].reply + "  " + _line.text
			elif not s.has("approach"):
				_line.text = d.thanks + "  " + _line.text
		"middle":
			_line.text = d.middle
			_buttons.add_child(UiKit.button("%s (%d days)" % [d.wait, int(d.delay)], _story_action.bind(id, "patient")))
			_buttons.add_child(UiKit.button("%s (%dg, 1 day)" % [d.rush, int(d.cost)], _story_action.bind(id, "paid")))
		"choice":
			_line.text = d[s.approach] + " " + d.dilemma
			for key in d.options:
				_buttons.add_child(UiKit.button(d.options[key].label, _preview_choice.bind(id, key)))
		"ending":
			var option: Dictionary = d.options[s.choice]
			_line.text = option.later + "  " + option.effect
			if option.has("service") and int(s.get("tea", -1)) != GameClock.day():
				_buttons.add_child(UiKit.button(option.service, _story_action.bind(id, "tea")))
	_bye("Later")


func _preview_choice(id: String, key: String) -> void:
	UiKit.clear(_buttons)
	var option: Dictionary = Stories.definitions()[id].options[key]
	_line.text = option.label + "?  " + option.effect + "  This decision is permanent."
	_buttons.add_child(UiKit.button("Go back", _story.bind(id)))
	_buttons.add_child(UiKit.button("Confirm", _story_action.bind(id, key)))
	_bye("Later")


func _story_action(id: String, key: String) -> void:
	UiKit.clear(_buttons)
	_line.text = Stories.act(id, villager.town_id, villager.index, key)
	_bye("Goodbye")


func _ask_for_work(tid: String, idx: int) -> void:
	UiKit.clear(_buttons)
	var offer := Errands.offer(tid, idx)
	if not offer.is_empty():
		_line.text = Errands.ask_text(offer)
		_buttons.add_child(UiKit.button("I'll do it", func():
			var why := GameState.quests.accept(offer)
			if why != "":
				_line.text = why
			else:
				_line.text = "\"Thank you! I'll be here.\"" if str(offer.data.kind) == "fetch" else "\"Bless you. Mind you don't lose it.\""
			UiKit.clear(_buttons)
			_bye("Goodbye")))
		_bye("Not today")
		return
	_line.text = Errands.chatter(tid, _rng)
	_bye("Goodbye")


func _bye(text: String) -> void:
	_buttons.add_child(UiKit.button("Friendship", _friendship))
	var b := UiKit.button(text, close)
	_buttons.add_child(b)
	_focus_first.call_deferred()


const Country := preload("res://src/world/country.gd")

func _friendship(msg: String="") -> void:
	var f := Country.friend(villager.town_id,villager.index)
	var date := int(f.birthday)
	_line.text = "Birthday  %s %d%s    Friendship  %d\n%s" % [GameState.Almanac.season(date).name,GameState.Almanac.date(date)," (today)" if Country.birthday(f) else "",f.bond,f.memory if msg=="" else msg]
	UiKit.clear(_buttons)
	for choice in ["Gift","Dinner","Sell" if f.has("graduate") else "Teach"]:
		var caption: String = {"Gift":"Give "+str(f.gift),"Dinner":"Invite for fish","Teach":"Teach 75g","Sell":"Sell fish 18g"}[choice]
		_buttons.add_child(UiKit.button(caption,func(): _friendship(Country.social(f,choice))))
	_buttons.add_child(UiKit.button("Back",_say))

func _focus_first() -> void:
	if not visible:
		return
	for child in _buttons.get_children():
		if child is Button:
			child.grab_focus()
			return


func close() -> void:
	if not visible:
		return
	visible = false
	if is_instance_valid(villager):
		villager.talking = false
	get_tree().paused = nested
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()
