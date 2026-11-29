class_name TalkWindow
extends Control
## Talking to a townsperson (E beside a Villager): their portrait and name, what they say
## (Errands: chatter, an errand to offer, hand in or ask after), and buttons. Pauses the game;
## the person stops and faces you while you talk.

signal closed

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
	v.face(get_tree().get_first_node_in_group("player").global_position)
	Events.villager_talked.emit(v.town_id, v.index)
	_face.texture = Visuals.sprite(_still_id(v))
	_who.text = v.display_name
	_say()
	visible = true
	get_tree().paused = true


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
		_bye("Not yet")
		return
	if not q.is_empty():
		_line.text = Errands.reminder_text(q, tid, idx)
		_bye("Goodbye")
		return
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
	var b := UiKit.button(text, close)
	_buttons.add_child(b)
	(_buttons.get_child(0) as Button).grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	if is_instance_valid(villager):
		villager.talking = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()
