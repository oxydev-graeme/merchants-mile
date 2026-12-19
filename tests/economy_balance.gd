extends Node

const Country := preload("res://src/world/country.gd")
var samples := {}
var unsafe_prices := 0
var loops := 0
var worst := 0
var towns := 0

func sample(key: String, value: int) -> void:
	if not samples.has(key):
		samples[key] = []
	samples[key].append(value)

func _ready() -> void:
	for world_seed in [777,4242,12345]:
		GameState.new_game(world_seed)
		for m: Market in GameState.markets.values():
			towns += 1
			for g in m.goods():
				var s: float = m.stock[g]
				for level in [1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 10.0, 20.0]:
					if m.sell_price_at(g,level-1)>m.buy_price_at(g,level):
						unsafe_prices += 1
				if s>=1:
					var gain := m.sell_price_at(g,s-1)-m.buy_price(g)
					if gain>0:
						loops+=1
						worst = maxi(worst,gain)
			for g in ["gems","herbs","glowcap","fish","wool","tools","stone","berries","timber","iron_ore"]:
				var receipt := 0
				for i in 4:
					receipt += m.sell_price_at(g,float(m.stock[g])+i)
					if i==0 or i==3:
						sample(g+str(i+1),receipt)
			for q in GameState.quests.offers_for(m.town_id):
				sample(q.template,int(q.reward_gold))
			var nearest: Array = []
			for other: Market in GameState.markets.values():
				if other!=m:
					nearest.append([GameState.world.town_distance_tiles(m.town_id,other.town_id),other])
			nearest.sort_custom(func(a,b): return a[0]<b[0])
			var best := 0
			for pair in nearest.slice(0,3):
				var dest: Market = pair[1]
				for g in m.goods():
					var cost := 0
					var net := 0
					var weight := float(Content.get_entry("goods",g).get("weight",1))
					for i in mini(m.available(g),floori(GameState.capacity()/weight)):
						var buy := m.buy_price_at(g,m.stock[g]-i)
						var sell := dest.sell_price_at(g,dest.stock[g]+i)
						cost+=buy
						if cost>GameState.gold() or sell<=buy:
							break
						net+=sell-buy
					best=maxi(best,net)
			sample("nearby best cargo",best)
		# Sell a full garden's harvest locally for one month. Keep the route
		# sample above independent of these sales and exclude events and bonuses.
		for m: Market in GameState.markets.values():
			var income := 0
			for day in range(1,31):
				m.tick_hours(24)
				if day % Country.INTERVAL.Herbs == 0:
					for i in Country.CROP_LIMIT:
						income += m.sell_price("herbs")
						m.apply_sell("herbs",1)
			sample("30 days herbs x8",income)
	print("Unsafe stressed prices ",unsafe_prices)
	print("Towns ",towns," profitable round trips ",loops," max ",worst)
	for k in samples:
		var a: Array = samples[k]
		a.sort()
		print(k," median/p90/max ",a[a.size()/2],"/",a[int(a.size()*0.9)],"/",a.back())
	var mine: Dictionary = Content.get_entry("tiles","gem_rock").mine
	var max_gems := 4*(int(mine["yield"].gems[1])+int(mine.chance.gems[2]))
	var value := max_gems*float(Content.get_entry("goods","gems").base_price)+4*float(Content.get_entry("goods","stone").base_price)
	var upper := GameState.gold()+ceili(value*Content.cfg_f("economy.max_mult",3.0))
	print("Starter purse + four best possible outcrops before spread ",upper," / ",Country.LAND)
	var invalid := loops>0 or unsafe_prices>0 or upper>=Country.LAND
	if invalid:
		push_error("Market or land progression guard failed.")
	get_tree().quit(1 if invalid else 0)
