class_name JournalWindow
extends Control
## Active quests and a few run stats. Pauses the game while open.

signal closed

var _list: VBoxContainer
var _player_pos := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(720, 460))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("Journal", 22))
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(s)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	s.add_child(_list)
	v.add_child(UiKit.label("Esc or J closes", 12, UiKit.MUTED))


func open(player_pos: Vector2 = Vector2.ZERO) -> void:
	_player_pos = player_pos
	UiKit.clear(_list)
	var qs := GameState.quests
	if qs.active.is_empty():
		_list.add_child(UiKit.label("No active quests. Check the notice board in any town (E, then Notices).", 14, UiKit.MUTED))
	for q in qs.active:
		_list.add_child(UiKit.label("%s  ·  %d gold  ·  %d hours left" % [q.title, int(q.reward_gold), int(qs.hours_left(q))], 15))
		var d := UiKit.label(qs.describe(q), 13, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(d)
	var news: Array = GameState.market_events.heard_events()
	if not news.is_empty():
		_list.add_child(UiKit.label("\nNews you've heard", 16, UiKit.GOLD))
		var here := Vector2(GameState.world.tile_of(_player_pos))
		for e in news:
			_list.add_child(TradeWindow.news_label(e, here))
	var st := GameState.stats
	_list.add_child(UiKit.label("\nTrades %d · Net trading %+d gold · Quests done %d · Creatures slain %d · Times knocked out %d" % [
		int(st.get("trades", 0)), int(st.get("profit", 0)), int(st.get("quests_done", 0)), int(st.get("kills", 0)), int(st.get("deaths", 0))], 13, UiKit.MUTED))
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal")):
		close()
		get_viewport().set_input_as_handled()
