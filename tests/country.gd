extends Node
const C := preload("res://src/world/country.gd")
var ui := preload("res://src/ui/country_window.gd").new()
var failed := false

func check(ok: bool,what: String) -> void:
	if not ok:
		failed = true
		push_error(what)

func shot(id: String) -> void:
	for i in 6:
		await get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screenshots/country-"+id+".png")

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Controls.ensure()
	UiKit.install_theme()
	GameState.new_game(777)
	GameClock.set_time(10)
	var tid := str(GameState.player.last_town)
	GameState.current_town_id = tid
	GameState.player_px = GameState.world.town_position(tid)
	GameState.player.gold = 8000
	add_child(preload("res://src/world/backcountry.gd").new())
	add_child(ui)
	await get_tree().process_frame
	ui.open()
	var purse := GameState.gold()
	GameState.player.gold = C.LAND-1
	ui._buy()
	check(ui.b.town=="","land requires funds")
	GameState.player.gold = purse
	ui._buy()
	check(ui.local and GameState.gold()==purse-C.LAND,"buy land")
	for title in C.ROOMS:
		ui._build(title)
	check(ui.b.rooms.size()==6,"wings")
	var i := 0
	for item in C.YARD:
		ui._brush(item)
		ui.scene.hover = Vector2i(1+i%5,6+i/5*2)
		ui.scene._plant()
		i+=1
	check(ui.b.yard.size()==10,"garden")
	ui._brush("Chicken")
	for x in [8,9,10]:
		ui.scene.hover = Vector2i(x,6)
		ui.scene._plant()
	check(ui.b.yard.size()==12,"livestock limit")
	var f := C.friend(tid,0)
	GameState.add_cargo(f.gift,1)
	C.social(f,"Gift")
	GameState.add_cargo("fish",1)
	C.social(f,"Dinner")
	C.social(f,"Teach")
	GameClock.advance(24)
	check(ui.b.mail.size()>0,"letter")
	ui._show("Garden")
	await shot("garden")
	var farm_before := GameState.gold()
	var herbs_before := GameState.cargo_qty("herbs")
	ui._harvest()
	ui._harvest()
	check(GameState.gold()==farm_before+17,"animal income once per day")
	check(GameState.cargo_qty("herbs")==herbs_before,"herbs still growing")
	for title in C.ROOMS:
		ui._show(title)
		ui._brush("table")
		ui._place(Vector2i(5,5))
		ui._brush("rotate")
		ui._place(Vector2i(5,5))
		ui._brush("dye")
		ui._place(Vector2i(5,5))
		check(ui.scene.room.finish.size()==1,"paint")
		await shot(title)
	ui._show("Pond")
	ui.scene.reel()
	ui.scene.reel()
	check(ui.b.fish.is_empty(),"early strike")
	ui.scene.reel()
	ui.scene.cast = ui.scene.bite
	await shot("fish")
	ui.scene.reel()
	check(ui.b.fish.size()==1,"caught")
	C.folklore("Stones")
	C.folklore("Manor")
	ui._show("Book")
	await shot("book")
	ui._display("Heron pin")
	ui._show("Kitchen")
	ui._use()
	check(GameState.cargo_qty("smoked_fish")>0,"smoke catch")
	await get_tree().process_frame
	ui.close()
	GameClock.advance(72)
	ui._harvest()
	check(GameState.cargo_qty("herbs")==herbs_before+1,"herb harvest")
	GameState.add_cargo("fish",1)
	var before := GameState.gold()
	C.social(f,"Sell")
	check(GameState.gold()==before+18,"graduate trade")
	C.social(f,"Sell")
	check(GameState.gold()==before+18,"daily limit")
	for day in 3:
		GameState.add_cargo("berries",1)
		C.folklore("Fox")
		GameClock.advance(24)
	check(int(ui.b.trust)==3,"fox")
	GameClock.set_time(7*24+22)
	C.folklore("Glass apple")
	check("Glass apple" in ui.b.relics,"moon shop")
	var town := TownNode.new()
	town.setup(GameState.world.town_by_id[tid],GameState.world)
	add_child(town)
	var camera := Camera2D.new()
	camera.position = GameState.world.town_position(tid)
	camera.zoom = Vector2(2,2)
	add_child(camera)
	GameClock.set_time(10)
	await shot("town")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	check(C.book().rooms.size()==6 and C.book().fish.size()==1 and C.book().relics.size()==2,"round trip")
	print("COUNTRY ", "FAIL" if failed else "PASS")
	get_tree().quit(1 if failed else 0)
