class_name PedlarWindow
extends Control
## Trading with a travelling pedlar (see Pedlars): what he carries, and what he'll give for the
## things in your pack (pedlars may be anyone, so the text avoids he/she). Pauses the game while open; Esc or E closes. Shift = 10 at a time.

var _i := -1
var _st: Dictionary = {}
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
	_st = Pedlars.state(i, GameClock.total_hours)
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
		if not Content.get_entry("goods", g).get("tradeable", true):
			continue
		any = true
		_row(g, "you have %d · pays %d each" % [GameState.cargo_qty(g), Pedlars.offer(g, str(_st.to))], "Sell", func(): return Pedlars.sell_to(_i, _st, g))
	if not any:
		_v.add_child(UiKit.label("Your pack has nothing to sell.", UiKit.BODY, UiKit.MUTED))
	var close_b := UiKit.button("Done", close, UiKit.BODY)
	close_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_v.add_child(close_b)
	var first := _v.find_child("*Button*", true, false)
	if first is Button:
		(first as Button).grab_focus.call_deferred()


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
		_st = Pedlars.state(_i, GameClock.total_hours)
		_build(), UiKit.BODY)
	b.name = "%sButton_%s" % [verb, g]
	h.add_child(b)
	_v.add_child(h)
