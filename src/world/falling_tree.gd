class_name FallingTree
extends Node2D
## A felled tree toppling over: the tree's own sprite pivots on its foot, slow at first and
## faster as it goes (like a real fall), lands with a little bounce, lies there a moment and
## fades. Purely visual; the logs it drops are GameState.ground items that appear as it lands
## (pickup.fall_seconds). ChunkManager makes one on Events.tree_felled.

var _sprite: Sprite2D


## `tex` is the standing tree, `foot` its base in world px, `dir` -1 (fall left) or 1 (right).
func setup(tex: Texture2D, foot: Vector2, dir: float, flip: bool = false) -> void:
	position = foot
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.flip_h = flip
	_sprite.offset = Vector2(0, -tex.get_height() / 2.0)
	add_child(_sprite)
	var fall := Content.cfg_f("pickup.fall_seconds", 0.75)
	var lie := 90.0 * dir
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees", lie * 0.06, fall * 0.25).set_trans(Tween.TRANS_SINE)  # the creak
	tw.tween_property(self, "rotation_degrees", lie, fall * 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("thud", -2.0))
	tw.tween_property(self, "rotation_degrees", lie - 7.0 * dir, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation_degrees", lie, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.6)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
