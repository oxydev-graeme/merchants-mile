class_name VoyageWindow
extends Control
## The voyage card: shown when a passage is booked or you sail on your own ship. First what
## happens at sea (pirates ask you to choose; everything else just happens), then the outcome,
## then "Go ashore" puts you on the far port's quay (Events.player_sailed). Pauses the game.

var _title: Label
var _text: Label
var _buttons: HBoxContainer
var _plan: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(620, 260))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_title = UiKit.label("", 22, UiKit.GOLD)
	v.add_child(_title)
	_text = UiKit.label("", 15)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	v.add_child(_buttons)
	Events.voyage_booked.connect(func(plan: Dictionary): open.call_deferred(plan))


func open(plan: Dictionary) -> void:
	_plan = plan
	var to := GameState.town_name(str(plan.to))
	var ship := Fleet.by_id(int(plan.ship)) if str(plan.get("ship", "")) != "" else {}
	_title.text = "Aboard the %s, bound for %s" % [ship.name, to] if not ship.is_empty() else "Passage to %s" % to
	var wait := maxf(0.0, float(plan.depart) - GameClock.total_hours)
	var head := "She sails %s. About %d hours at sea.\n\n" % [HarbourPanel.when_text(float(plan.depart)) if wait > 0.6 else "at once", ceili(float(plan.hours))]
	_text.text = head + Ports.event_text(plan)
	UiKit.clear(_buttons)
	if Ports.needs_choice(plan):
		_buttons.add_child(UiKit.button("Pay them off", func(): _resolve("tribute")))
		_buttons.add_child(UiKit.button("Run for it", func(): _resolve("run")))
	else:
		_buttons.add_child(UiKit.button("Set sail", func(): _resolve("")))
	visible = true
	get_tree().paused = true
	Sfx.play("rigging")
	if _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).grab_focus()


func _resolve(choice: String) -> void:
	var res := Ports.sail(_plan, choice)
	if str(_plan.get("ship", "")) != "":
		var tr := Fleet.by_id(int(_plan.ship))
		if not tr.is_empty():
			Fleet.after_own_voyage(tr, _plan)
	_text.text = "%s\n\nYou come ashore at %s. %s." % [str(res.text), GameState.town_name(str(res.to)), GameClock.time_string()]
	UiKit.clear(_buttons)
	var to := str(res.to)
	var b := UiKit.button("Go ashore", func():
		visible = false
		get_tree().paused = false
		Events.player_sailed.emit(to))
	_buttons.add_child(b)
	b.grab_focus()


func is_open() -> bool:
	return visible
