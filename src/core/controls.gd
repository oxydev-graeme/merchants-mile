class_name Controls
extends RefCounted
## Registers input actions in code so bindings live in one readable place.
## To rebind or add an action, edit BINDINGS. Called once from main.gd.

const BINDINGS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"sprint": [KEY_SHIFT],
	"attack": [KEY_SPACE],
	"dodge": [KEY_Q],
	"click": ["mouse_left"],  # walk there / strike a creature / place in build mode
	"torch": [KEY_T],
	"interact": [KEY_E],
	"map": [KEY_M],
	"journal": [KEY_J],
	"inventory": [KEY_I],
	"build": [KEY_B],
	"dismantle": [KEY_X],
	"country": [KEY_H],
	"fish": [KEY_F],
	"scythe": [KEY_R],
	"save": [KEY_F5],
	"load": [KEY_F9],
	"mute": [KEY_F8],
	"console": [KEY_QUOTELEFT, KEY_F1],
}


static func ensure() -> void:
	for action in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for b in BINDINGS[action]:
			if b is String and b == "mouse_left":
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_LEFT
				InputMap.action_add_event(action, m)
			else:
				var k := InputEventKey.new()
				k.physical_keycode = b
				InputMap.action_add_event(action, k)
