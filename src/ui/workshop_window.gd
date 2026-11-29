class_name WorkshopWindow
extends Control
## A workshop built at a camp (E next to it): a WorkshopPanel in a modal. Pauses the game.

signal closed

var tile := Vector2i.ZERO
var _panel: WorkshopPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(640, 300))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_panel = WorkshopPanel.new()
	v.add_child(_panel)
	v.add_child(UiKit.label("Esc or E closes. A workshop in the wild costs nothing to run.", 12, UiKit.MUTED))


func open(t: Vector2i) -> void:
	tile = t
	var s := GameState.structure_at(t)
	if not s.has("workshop"):
		return
	visible = true
	get_tree().paused = true
	_panel.show_workshop(GameState.structure_def(t), s.workshop)
	var b := _panel.first_button()
	if b:
		b.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()
