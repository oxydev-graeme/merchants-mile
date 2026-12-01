class_name SaveSlotsPanel
extends VBoxContainer
## The list of save slots, used by the title screen and the pause menu. It only picks a slot:
## whoever shows it listens to `picked` and does the saving, loading or new world.
##   "load": the saved games, newest first; each can be deleted (asks twice).
##   "save": every slot; writing over another game asks twice.
##   "new":  every slot, for a new world; writing over a saved game asks twice.

signal picked(slot: int)
signal back

var mode := "load"
var current := 0  ## the slot the running game saves to (0 on the title screen)

var _list: VBoxContainer
var _confirm := ""  ## "<action>:<slot>" waiting for a second press


func _init(p_mode: String = "load", p_current: int = 0) -> void:
	mode = p_mode
	current = p_current


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	add_child(_list)
	var b := UiKit.button("Back", func(): back.emit())
	b.custom_minimum_size = Vector2(0, 32)
	add_child(b)
	_refresh()


func _refresh() -> void:
	_confirm = ""
	UiKit.clear(_list)
	var infos: Array[Dictionary] = []
	for n in range(1, SaveSystem.MAX_SLOTS + 1):
		var info := SaveSystem.slot_info(n)
		if mode != "load" or bool(info.used):
			infos.append(info)
	if mode == "load":
		infos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.modified) > int(b.modified))
		if infos.is_empty():
			_list.add_child(UiKit.label("No saved games yet.", UiKit.BODY, UiKit.MUTED))
	for info in infos:
		_list.add_child(_row(info))
	var first := _list.get_child(0) as HBoxContainer if _list.get_child_count() > 0 else null
	if first:
		(first.get_child(0) as Button).grab_focus.call_deferred()
	else:
		(get_child(get_child_count() - 1) as Button).grab_focus.call_deferred()


func _row(info: Dictionary) -> HBoxContainer:
	var n := int(info.slot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var main := UiKit.button(describe(info), _press.bind(n, bool(info.used)))
	main.custom_minimum_size = Vector2(0, 32)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not bool(info.used):
		main.add_theme_color_override("font_color", UiKit.MUTED)
	row.add_child(main)
	if mode == "load" and n != current:
		var del := UiKit.button("Delete", _delete.bind(n))
		del.custom_minimum_size = Vector2(70, 32)
		row.add_child(del)
	return row


## One line per slot: "Slot 2  ·  Ashford, day 14, 520 gold  ·  saved 3 h ago".
static func describe(info: Dictionary) -> String:
	var head := "Slot %d" % int(info.slot)
	if not bool(info.used):
		return head + "  ·  empty"
	if bool(info.get("damaged", false)):
		return head + "  ·  damaged save"
	var where := str(info.get("town", ""))
	var what := "%sday %d, %d gold" % [where + ", " if where != "" else "", int(info.day), int(info.gold)]
	return "%s  ·  %s  ·  %s" % [head, what, ago(int(info.modified))]


static func ago(unix: int) -> String:
	var mins := int((Time.get_unix_time_from_system() - unix) / 60)
	if mins < 1:
		return "saved just now"
	if mins < 120:
		return "saved %d min ago" % mins
	if mins < 48 * 60:
		return "saved %d h ago" % (mins / 60)
	return "saved %d days ago" % (mins / 1440)


func _press(n: int, used: bool) -> void:
	var asks := used and mode != "load" and n != current
	if asks and _confirm != "use:%d" % n:
		_ask("use:%d" % n, "Really replace the game in slot %d?" % n)
		return
	picked.emit(n)


func _delete(n: int) -> void:
	if _confirm != "delete:%d" % n:
		_ask("delete:%d" % n, "Really delete?")
		return
	SaveSystem.delete_slot(n)
	_refresh()


## Relabel the focused button in red; the same button pressed again goes ahead.
func _ask(id: String, text: String) -> void:
	_confirm = id
	var b := get_viewport().gui_get_focus_owner() as Button
	if b:
		b.text = text
		b.add_theme_color_override("font_color", UiKit.BAD)
		b.add_theme_color_override("font_focus_color", UiKit.BAD)
		b.add_theme_color_override("font_hover_color", UiKit.BAD)
