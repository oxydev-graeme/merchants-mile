class_name InventoryWindow
extends Control
## The Pack: everything you're carrying as a grid of slots, with a detail panel for the
## selected good (sprite, weight, description, best price you know of) and actions: hold up
## a torch, drop one, drop all. Opened with I or the HUD's Pack button; pauses the game.
## Slots are Buttons, so arrow keys / Tab move between them and Enter selects.
## Sprites: art/items/<good>.png (32x32, shown 2x), else the 16x16 icon at 4x.

signal closed

const COLS := 6
const MIN_SLOTS := 24
const SLOT_PX := 64          ## icon area inside a slot (32x32 art at 2x)
const SLOT_PAD := 4

var player: Player
var _grid: GridContainer
var _cargo_body: HBoxContainer
var _book: ScrollContainer
var _pages: VBoxContainer
var _notice: Label
var _page := "Cargo"
var _tabs := {}
var _title_weight: Label
var _gold: Label
var _bar: ProgressBar
var _transport: Label
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_stats: Label
var _detail_desc: Label
var _detail_price: Label
var _actions: HBoxContainer
var _selected := ""
var _confirm_drop_all := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(860, 520))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_theme_constant_override("separation", 10)

	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UiKit.label("Pack", UiKit.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for tab in ["Cargo", "Relics", "Calendar"]:
		var button := UiKit.button(tab, show_page.bind(tab))
		head.add_child(button)
		_tabs[tab] = button
	head.add_child(VSeparator.new())
	_gold = UiKit.label("", UiKit.TITLE, UiKit.GOLD)
	head.add_child(_gold)

	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 12)
	v.add_child(wrow)
	_title_weight = UiKit.label("")
	wrow.add_child(_title_weight)
	_bar = UiKit.bar(Color("#c9a34a"), 260)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrow.add_child(_bar)
	_transport = UiKit.label("", UiKit.BODY, UiKit.MUTED)
	wrow.add_child(_transport)

	_book = ScrollContainer.new()
	_book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_book.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_book)
	_pages = VBoxContainer.new()
	_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages.add_theme_constant_override("separation", 8)
	_book.add_child(_pages)
	_notice = UiKit.label("", 14, UiKit.GOLD)
	v.add_child(_notice)
	var body := HBoxContainer.new()
	_cargo_body = body
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(COLS * (SLOT_PX + SLOT_PAD * 2 + 6) + 8, 0)
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)

	var detail := UiKit.panel(1.0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail.add_child(dv)
	var icon_box := PanelContainer.new()
	icon_box.add_theme_stylebox_override("panel", UiKit._box(UiKit.SLOT, UiKit.BORDER, 2, 6))
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dv.add_child(icon_box)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(96, 96)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.add_child(_detail_icon)
	_detail_name = UiKit.label("", UiKit.TITLE)
	dv.add_child(_detail_name)
	_detail_stats = UiKit.label("", UiKit.BODY, UiKit.MUTED)
	dv.add_child(_detail_stats)
	_detail_desc = UiKit.label("")
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size = Vector2(260, 0)
	dv.add_child(_detail_desc)
	_detail_price = UiKit.label("", UiKit.BODY, UiKit.GOLD)
	_detail_price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_detail_price)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(spacer)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	dv.add_child(_actions)

	var foot := HBoxContainer.new()
	v.add_child(foot)
	var hint := UiKit.label("Arrows or click to pick · T holds a torch · Esc or I closes", UiKit.BODY, UiKit.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	foot.add_child(UiKit.button("Close", close))
	Events.inventory_changed.connect(func(): if visible: _refresh())


func open() -> void:
	_confirm_drop_all = false
	visible = true
	show_page("Cargo")
	get_tree().paused = true
	_refresh()
	var first := _grid.get_child(0) as Button if _grid.get_child_count() > 0 else null
	if first and first.focus_mode != Control.FOCUS_NONE:
		first.grab_focus()


func show_page(tab: String) -> void:
	_page = tab
	_cargo_body.visible = tab == "Cargo"
	_book.visible = not _cargo_body.visible
	_notice.visible = tab == "Relics"
	_notice.text = ""
	for key in _tabs:
		_tabs[key].disabled = key == tab
	UiKit.clear(_pages)
	_book.scroll_vertical = 0
	if tab == "Calendar":
		_calendar()
	elif tab == "Relics":
		_relics()


func _calendar() -> void:
	var day := GameClock.day()
	var span := GameState.Almanac.length()
	var current := GameState.Almanac.season(day)
	_pages.add_child(UiKit.label("%s   /   Day %d of %d     Year %d" % [current.name, GameState.Almanac.date(day), span, 1 + floori((day - 1.0) / (span * 4))], 19, UiKit.GOLD))
	_pages.add_child(UiKit.label("Fairs end each season. Towns use more of the listed fair goods that day.", 13, UiKit.MUTED))
	for season in Content.single("travel").seasons:
		var card := UiKit.panel()
		_pages.add_child(card)
		var lines := VBoxContainer.new()
		card.add_child(lines)
		var fair_goods := PackedStringArray()
		for good in season.goods:
			fair_goods.append(Content.get_entry("goods", good).name)
		var label := "%s     /     %s    -    %s" % [season.name, season.fair, ", ".join(fair_goods)]
		lines.add_child(UiKit.label(label, 16, UiKit.GOLD if season.name == current.name else Color(season.tint)))
		var changes := PackedStringArray()
		for key in ["supply", "demand"]:
			for good in season[key]:
				var pct := roundi((float(season[key][good]) - 1.0) * 100)
				changes.append("%s %s %+d%%" % [Content.get_entry("goods", good).name, key, pct])
		var text := UiKit.label("   /   ".join(changes), 14, UiKit.MUTED)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lines.add_child(text)


func _relics() -> void:
	var p := GameState.player
	_pages.add_child(UiKit.label("Equipment    /    +%d capacity     +%d%% speed     +%d health" % [GameState.Almanac.bonus("capacity"), GameState.Almanac.bonus("pace"), GameState.Almanac.bonus("health")], 17, UiKit.GOLD))
	_pages.add_child(UiKit.label("Wear one kit and one charm. Search ruined towers, wagon wrecks and abandoned camps for more.", 14, UiKit.MUTED))
	var clue := "Ask at a tavern for a free treasure chart." if GameState.Almanac.chart().is_empty() else "Search the ruined tower at the golden X on M for a rare or better relic."
	_pages.add_child(UiKit.label(clue, 14, UiKit.GOLD))
	var ids: Array = p.relics.keys()
	ids.reverse()
	for id in ids:
		var item: Dictionary = p.relics[id]
		var tier: Dictionary = Content.single("travel").rarities[int(item.rank)]
		var worn: bool = p.worn_relics.get(item.slot, "") == id
		var card := UiKit.panel()
		_pages.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var lines := VBoxContainer.new()
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lines)
		lines.add_child(UiKit.label("%s   /   %s" % [tier.name, item.name], 16, Color(tier.color)))
		var traits := PackedStringArray()
		for stat in item.stats:
			traits.append("+%d%s" % [item.stats[stat], "% speed" if stat == "pace" else " " + stat])
		lines.add_child(UiKit.label("%s    /    %s    /    %s" % [item.slot, "    ".join(traits), item.origin], 14, UiKit.MUTED))
		var action := UiKit.button("Remove" if worn else ("Swap" if p.worn_relics.has(item.slot) else "Equip"), _wear.bind(id))
		action.custom_minimum_size.x = 108
		row.add_child(action)


func _wear(id: String) -> void:
	var why := GameState.Almanac.equip(id)
	var offset := _book.scroll_vertical
	show_page("Relics")
	_book.set_deferred("scroll_vertical", offset)
	_notice.text = why if why != "" else "Equipment updated."


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


## Goods in the pack, in goods.json order (stable, so slots don't jump around).
func _goods() -> Array:
	var out := []
	for g in Content.ids("goods"):
		if GameState.cargo_qty(g) > 0:
			out.append(g)
	return out


func _refresh() -> void:
	var cap := GameState.capacity()
	var w := GameState.cargo_weight()
	_gold.text = "%d gold" % GameState.gold()
	_title_weight.text = "Carrying %s / %d" % [_fmt(w), int(cap)]
	_bar.max_value = cap
	_bar.value = w
	var t := GameState.transport()
	_transport.text = "with your %s (+%d)" % [str(t.name).to_lower(), int(t.capacity)] if not t.is_empty() else "on foot"
	var goods := _goods()
	if _selected == "" or not goods.has(_selected):
		_selected = goods[0] if not goods.is_empty() else ""
	var had_focus := get_viewport().gui_get_focus_owner()
	var focus_index := had_focus.get_index() if had_focus and had_focus.get_parent() == _grid else -1
	UiKit.clear(_grid)
	var n := maxi(MIN_SLOTS, ceili(goods.size() / float(COLS)) * COLS)
	for i in n:
		_grid.add_child(_slot(goods[i] if i < goods.size() else ""))
	if focus_index >= 0 and not goods.is_empty():
		(_grid.get_child(mini(focus_index, goods.size() - 1)) as Button).grab_focus()
	_show_detail()


func _slot(g: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(SLOT_PX + SLOT_PAD * 2, SLOT_PX + SLOT_PAD * 2)
	var sel := g != "" and g == _selected
	var border := UiKit.ACCENT if sel else UiKit.BORDER
	b.add_theme_stylebox_override("normal", UiKit._box(UiKit.SLOT, border, 2, SLOT_PAD))
	b.add_theme_stylebox_override("hover", UiKit._box(Color("#343b4a"), Color("#7d8aa3") if not sel else UiKit.ACCENT, 2, SLOT_PAD))
	b.add_theme_stylebox_override("pressed", UiKit._box(Color("#343b4a"), UiKit.ACCENT, 2, SLOT_PAD))
	b.add_theme_stylebox_override("focus", UiKit._box(Color(0, 0, 0, 0), Color.WHITE, 2, SLOT_PAD))
	b.add_theme_stylebox_override("disabled", UiKit._box(Color("#20252f"), Color("#323946"), 2, SLOT_PAD))
	if g == "":
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		return b
	b.set_meta("good", g)
	b.icon = _sprite(g)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = str(Content.get_entry("goods", g).get("name", g))
	b.pressed.connect(_select.bind(g))
	b.focus_entered.connect(_select.bind(g))
	var q := UiKit.label(str(GameState.cargo_qty(g)))
	q.add_theme_color_override("font_outline_color", Color.BLACK)
	q.add_theme_constant_override("outline_size", 4)
	q.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q.offset_left = -40
	q.offset_top = -18
	q.offset_right = -5
	q.offset_bottom = -3
	b.add_child(q)
	if g == Player.TORCH_GOOD and player and player.torch_held():
		var lit := UiKit.label("lit", UiKit.BODY, UiKit.ACCENT)
		lit.add_theme_color_override("font_outline_color", Color.BLACK)
		lit.add_theme_constant_override("outline_size", 4)
		lit.position = Vector2(5, 2)
		b.add_child(lit)
	return b


func _sprite(g: String) -> Texture2D:
	var t := Visuals.item(g)
	return t if t else Visuals.icon(g)


func _select(g: String) -> void:
	if g == _selected:
		return
	_selected = g
	_confirm_drop_all = false
	for b in _grid.get_children():
		var is_sel: bool = str(b.get_meta("good", "")) == g
		var sb: StyleBoxFlat = b.get_theme_stylebox("normal")
		sb.border_color = UiKit.ACCENT if is_sel else UiKit.BORDER
	_show_detail()


func _show_detail() -> void:
	UiKit.clear(_actions)
	if _selected == "":
		_detail_icon.texture = null
		_detail_name.text = "Empty"
		_detail_stats.text = ""
		_detail_desc.text = "Your pack is empty. Buy goods in a town market (E) and sell them where they're wanted."
		_detail_price.text = ""
		return
	var def := Content.get_entry("goods", _selected)
	var qty := GameState.cargo_qty(_selected)
	var wt := float(def.get("weight", 1.0))
	_detail_icon.texture = _sprite(_selected)
	_detail_name.text = str(def.get("name", _selected))
	_detail_stats.text = "%d carried · weight %s each · %s total" % [qty, _fmt(wt), _fmt(wt * qty)]
	_detail_desc.text = str(def.get("desc", ""))
	if Perish.is_perishable(_selected):
		_detail_desc.text += "\n\n" + Perish.status(_selected)
	if def.get("quest_item", false):
		_detail_price.text = "Deliver it for your courier job (see the journal, J)."
	elif def.get("contraband", false):
		_detail_price.text = "Contraband: sell it under the counter in a tavern. Toll keepers seize it."
	else:
		var best := GameState.best_known_sell(_selected)
		_detail_price.text = "Best price you know: %d gold each in %s (day %d)." % [int(best.price), GameState.town_name(str(best.town_id)), int(best.day)] if not best.is_empty() \
			else "You haven't seen it sold anywhere yet."
	if _selected == Player.TORCH_GOOD and player:
		_actions.add_child(UiKit.button("Put the torch away" if player.torch_held() else "Hold up a torch", func():
			player.toggle_torch()
			_refresh()))
	if not def.get("quest_item", false):
		_actions.add_child(UiKit.button("Drop 1", _drop.bind(1)))
		if qty > 1:
			_actions.add_child(UiKit.button("Really drop %d?" % qty if _confirm_drop_all else "Drop all", _drop_all))


func _drop(n: int) -> void:
	var g := _selected
	var got := GameState.remove_cargo(g, n)
	if got > 0:
		Events.message.emit("You leave %d %s by the wayside." % [got, str(Content.get_entry("goods", g).name).to_lower()])
	_refresh()


func _drop_all() -> void:
	if not _confirm_drop_all:
		_confirm_drop_all = true
		_show_detail()
		return
	_confirm_drop_all = false
	_drop(GameState.cargo_qty(_selected))


func _fmt(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		close()
	elif event.is_action_pressed("torch") and player:
		player.toggle_torch()
		_refresh()
	else:
		return
	get_viewport().set_input_as_handled()
