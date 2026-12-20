extends Node
const Trim := preload("res://src/world/town_trim.gd")

func _ready() -> void:
	UiKit.install_theme()
	GameState.new_game(777)
	Controls.ensure()
	var bg := ColorRect.new()
	bg.color = Color("889675")
	bg.size = Vector2(1280,720)
	add_child(bg)
	var ids := ["inn","tavern","trading_house","stable","harbour_master","warehouse","customs_house"]
	for row in 4:
		if row == 3:
			ids = ["house","house_b","house_c","smithy","square","workshop_hall","windmill"]
		for i in ids.size():
			var id: String = ids[i]
			var s := Sprite2D.new()
			if id not in ["windmill","square"]:
				s.texture = Visuals.sprite(id)
				s.offset.y = -s.texture.get_height() * 0.5
			s.position = Vector2(90 + i*182, 158 + row*165)
			if row == 3:
				s.position.y = 680 if id != "square" else 575
			s.scale = Vector2.ONE * (2.5 if id == "windmill" else 3.0)
			add_child(s)
			var trim := Trim.new()
			trim.setup(GameState.world.towns[0], id, s.position, s.texture.get_size() if s.texture else Vector2.ZERO)
			trim.district = 0
			trim.radius = 38 if id == "square" else trim.radius
			s.add_child(trim)
			if row in [1,2]:
				trim.open_door()
				trim.door_time = 1.04 if row == 1 else 0.7
			trim.set_process(false)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/fronts.png")
	get_tree().quit()
