class_name PedlarWindow
extends Control
## Trading with a travelling pedlar (see Pedlars), or with a smuggler at your campfire (see
## Smugglers): what they carry, and what they'll give for the things in your pack (the text
## avoids he/she). Pauses the game while open; Esc or E closes. Shift = 10 at a time.

var _i := -1
var _st: Dictionary = {}
var _sm: Dictionary = {}  ## the smuggler (Smugglers.near), when trading with one
var _v: VBoxContainer
var _msg := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var m := UiKit.modal(Vector2(760, 480))
	add_child(m[0])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(740, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	(m[1] as VBoxContainer).add_child(scroll)
	_v = VBoxContainer.new()
	_v.add_theme_constant_override("separation", 6)
	_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_v)


func open(i: int) -> void:
	_i = i
	_sm = {}
	_st = Pedlars.state(i, GameClock.total_hours)
	_msg = ""
	visible = true
	get_tree().paused = true
	_build()


func open_smuggler(sm: Dictionary) -> void:
	_i = -1
	_sm = sm
	_msg = ""
	visible = true
	get_tree().paused = true
	_build()


func close() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	UiKit.clear(_v)
	if not _sm.is_empty():
		_build_smuggler()
		return
	var to := GameState.town_name(str(_st.to))
	var where := "Resting in %s; sets off for %s next." % [GameState.town_name(str(_st.from)), to] if _st.resting else "On the road to %s." % to
	_v.add_child(UiKit.label("%s, a pedlar" % Pedlars.name_of(_i), UiKit.TITLE))
	_v.add_child(UiKit.label("%s   %d gold · Cargo %.1f / %d" % [where, GameState.gold(), GameState.cargo_weight(), int(GameState.capacity())], UiKit.BODY, UiKit.MUTED))
	if _msg != "":
		_v.add_child(UiKit.label(_msg, UiKit.BODY, UiKit.BAD))
	_v.add_child(UiKit.label("For sale", UiKit.BODY, UiKit.GOLD))
	var stock := Pedlars.stock(_i, int(_st.leg), str(_st.from))
	if stock.is_empty():
		_v.add_child(UiKit.label("Nothing left: you've bought the lot.", UiKit.BODY, UiKit.MUTED))
	for g in stock:
		_row(g, "%d left · %d gold each" % [int(stock[g].qty), int(stock[g].price)], "Buy", func(): return Pedlars.buy_from(_i, _st, g))
	_v.add_child(UiKit.label("Will buy (to sell on in %s)" % GameState.town_name(str(_st.to)), UiKit.BODY, UiKit.GOLD))
	var any := false
	for g in GameState.cargo():
		if not Content.get_entry("goods", g).get("tradeable", true) or Content.get_entry("goods", g).get("contraband", false):
			continue
		any = true
		_row(g, "you have %d · pays %d each" % [GameState.cargo_qty(g), Perish.price(g, Pedlars.offer(g, str(_st.to)))], "Sell", func(): return Pedlars.sell_to(_i, _st, g))
	if not any:
		_v.add_child(UiKit.label("Your pack has nothing to sell.", UiKit.BODY, UiKit.MUTED))
	_finish()


func _finish() -> void:
	var close_b := UiKit.button("Done", close, UiKit.BODY)
	close_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_v.add_child(close_b)
	var first := _v.find_child("*Button*", true, false)
	if first is Button:
		(first as Button).grab_focus.call_deferred()


func _build_smuggler() -> void:
	var t: Vector2i = _sm.tile
	var night := int(_sm.night)
	_v.add_child(UiKit.label("%s, a smuggler" % Smugglers.name_of(t, night), UiKit.TITLE))
	_v.add_child(UiKit.label("Sitting by your fire until dawn.   %d gold · Cargo %.1f / %d" % [GameState.gold(), GameState.cargo_weight(), int(GameState.capacity())], UiKit.BODY, UiKit.MUTED))
	var d := UiKit.label("No duty paid, so it's cheap. No market will touch it, but tavern keepers buy it under the counter. Toll keepers and the city watch seize it: take the back way (fords, the fields) with it.", UiKit.BODY, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(700, 0)
	_v.add_child(d)
	if _msg != "":
		_v.add_child(UiKit.label(_msg, UiKit.BODY, UiKit.BAD))
	_v.add_child(UiKit.label("For sale", UiKit.BODY, UiKit.GOLD))
	var stock := Smugglers.stock(t, night)
	if stock.is_empty():
		_v.add_child(UiKit.label("Nothing left: you've bought the lot.", UiKit.BODY, UiKit.MUTED))
	for g in stock:
		_row(g, "%d left · %d gold each (worth %d under a tavern counter)" % [int(stock[g].qty), int(stock[g].price), int(Content.get_entry("goods", g).base_price)], "Buy",
			func(): return Smugglers.buy_from(t, night, g))
	var mine: Array = GameState.cargo().keys().filter(func(g): return Content.get_entry("goods", g).get("contraband", false))
	if not mine.is_empty():
		_v.add_child(UiKit.label("Will take back", UiKit.BODY, UiKit.GOLD))
		for g in mine:
			_row(g, "you have %d · pays %d each" % [GameState.cargo_qty(g), Smugglers.offer(g)], "Sell", func(): return Smugglers.sell_to(t, night, g))
	_finish()


func _row(g: String, info: String, verb: String, act: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = Visuals.icon(g)
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(icon)
	var name_l := UiKit.label(str(Content.get_entry("goods", g).get("name", g)), UiKit.BODY)
	name_l.custom_minimum_size = Vector2(120, 0)
	h.add_child(name_l)
	var info_l := UiKit.label(info, UiKit.BODY, UiKit.MUTED)
	info_l.custom_minimum_size = Vector2(320, 0)
	h.add_child(info_l)
	var b := UiKit.button(verb, func():
		var n := 10 if Input.is_key_pressed(KEY_SHIFT) else 1
		_msg = ""
		for k in n:
			var why: String = act.call()
			if why != "":
				_msg = why
				break
		if _sm.is_empty():
			_st = Pedlars.state(_i, GameClock.total_hours)
		_build(), UiKit.BODY)
	b.name = "%sButton_%s" % [verb, g]
	h.add_child(b)
	_v.add_child(h)
