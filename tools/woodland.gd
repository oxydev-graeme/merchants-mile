extends SceneTree
## Native pixel artwork, built offline. Run godot --headless --script tools/woodland.gd
const OUT := "res://art/hd/woodland/"
const OAK := ["182e35","243f39","32543b","456e40","608843","81a34d","a9c360","d6db80"]
const ASH := ["192f35","24413f","305447","407455","598e58","7cac5e","9fcf77","cddb83"]
const PINE := ["142a34","18383a","1e4840","2d6050","3a7854","579553","87b765","bdd883"]
const FIR := ["152936","1c373b","264a42","376448","4c7d48","6d9b50","96bb5b","c6d979"]
const BARK := ["302330","50322e","744431","98603c","c88b50"]
var rng := RandomNumberGenerator.new()
var im: Image
var leaves: Array

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name in ["pine", "tree_large", "tree", "grass", "forest_floor", "hills", "tall_grass", "shadow", "scythe", "rabbit", "dog", "understory", "bank", "grove", "frame"]:
		sheet(name)
	quit()


func sheet(kind: String) -> void:
	var count := 4
	var size := Vector2i(24, 24)
	match kind:
		"pine", "tree_large":
			count = 9
			size = Vector2i(36 if kind == "pine" else 48, 60)
		"shadow":
			count = 3
			size = Vector2i(72, 30)
		"scythe":
			count = 1
			size = Vector2i(18, 18)
		"rabbit":
			count = 3
			size = Vector2i(20, 18)
		"dog":
			size = Vector2i(32, 22)
		"understory":
			size = Vector2i(18, 12)
		"bank", "frame", "grove":
			size = Vector2i(1040, 490)
			count = 1
	var strip := Image.create_empty(size.x * count, size.y, false, Image.FORMAT_RGBA8)
	for i in count:
		im = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		rng.seed = hash([28317, kind, i])
		match kind:
			"pine": pine(18, 58, [56, 51, 47, 54, 56, 49, 53, 45, 55][i], [16, 13, 15, 12, 14, 16, 15, 12, 16][i], i)
			"tree_large": oak(24, 58, [55, 49, 52, 46, 55, 51, 54, 46, 51][i], [21, 19, 17, 21, 18, 21, 20, 17, 21][i], i)
			"tree":
				oval(12, 21, 10, 2, "151e3059")
				if i == 2: pine(12, 22, 21, 8, i)
				else: oak(12, 22, 19 + i % 2, 9, i)
			"grass", "forest_floor", "hills": soil(kind)
			"tall_grass": tuft(12, 21, 9, 13 + i, 15)
			"shadow": shadow(i)
			"understory": understory(i)
			"scythe": scythe()
			"rabbit": rabbit(i)
			"dog": dog(i)
			"bank", "frame", "grove": panorama(kind)
		strip.blit_rect(im, Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
	assert(strip.save_png(OUT + kind + ".png") == OK)


func r(a: int, b: int) -> int:
	return rng.randi_range(a, b)


func dot(x: int, y: int, col: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(col))


func stroke(x: int, y: int, u: int, v: int, col: String, thickness := 1) -> void:
	var n := maxi(1, maxi(absi(u - x), absi(v - y)))
	for j in n + 1:
		var t := float(j) / n
		for k in thickness:
			dot(roundi(lerpf(x, u, t)) + k, roundi(lerpf(y, v, t)), col)


func oval(x: int, y: int, w: int, h: int, col: String) -> void:
	for j in range(-h, h + 1):
		var width := roundi(w * sqrt(1.0 - pow(j / float(h + 0.3), 2)))
		for k in range(-width, width + 1):
			dot(x + k, y + j, col)


func trunk(x: int, y: int, h: int, width: int) -> void:
	var w := maxi(1, width)
	for i in range(-w, w + 1):
		var shade := 0 if absi(i) == w else (3 if i < 0 else 1)
		stroke(x + i, y, x + i, y - h, BARK[shade])
		if shade > 0:
			for j in 3:
				var by := y - r(1, h)
				stroke(x + i, by, x + i, by + r(1, 3), BARK[clampi(shade + r(-1, 1), 1, 4)])
	for side: int in [-1, 1]:
		var end := x + side * (2 * w + r(0, w))
		for j in w + 1:
			stroke(x + side * (w - j), y - w - 1 + j, end - side * j, y, BARK[0 if j == 0 else (3 if side < 0 else 1)])
		stroke(x, y, end, y, BARK[0])
		if w >= 3:
			stroke(x - w + 1, y - h / 2, x - w, y - 3, BARK[4])
			stroke(x + 1, y - 6, x + 4, y, BARK[1])
			stroke(x - 2, y - 5, x - 4, y + 1, BARK[2])
			stroke(x - 1, y - 4, x - 2, y + 1, BARK[3])
			for k in 4:
				var tx := x + side * r(w, 2 * w)
				stroke(tx, y, tx + side, y - r(1, 3), "576737")


# Layer irregular sprays, shading the undersides and the lee of each bough.
func pine(x: int, y: int, h: int, w: int, i: int) -> void:
	leaves = FIR if i % 3 == 0 else PINE
	trunk(x, y, h - maxi(4, w / 2), maxi(1, w / 6))
	var tiers := clampi(h / 9 + i % 2, 4, 11)
	var top := y - h
	for level in range(tiers, 0, -1):
		var t := level / float(tiers)
		var length := roundi(w * pow(t, 0.79))
		var base := top + roundi(t * h * 0.81)
		var lift := maxi(3, h / tiers + length / 4)
		var peak := maxi(top, base - lift)
		for side: int in [-1, 1]:
			var reach := maxi(2, length - r(0, maxi(1, length / 5)))
			var line := peak
			for j in reach + 1:
				var u := float(j) / reach
				var a := x + j * side
				line = maxi(line - 1, peak + roundi(lift * u) + (r(-1, 1) if j % 3 == 0 else 0))
				var end := base + roundi(u * 2) + r(0, maxi(1, lift / 3)) - (2 if j == reach else 0)
				var sun := (1 if side < 0 else 0) + (1 if level < 3 else 0)
				for b in range(line, end + 1):
					var depth := float(b - line) / maxf(1, end - line)
					var shade := clampi(roundi(3.9 - 3.6 * depth) + sun, 1, 6)
					if b == end or (b == line and j == reach): shade = 0
					dot(a, b, leaves[shade])
				if j > 0 and j < reach and r(0, 3) == 0:
					dot(a, line + 1, leaves[4 + sun])
					if j % 3 == 1:
						stroke(a, line + 2, a + side, line + 3, leaves[5 + sun])
		var tips := maxi(1, length / 3)
		for k in tips:
			var a := x + r(-length / 2, length / 2)
			var b := base - r(1, lift / 2)
			var dir := -1 if a < x else 1
			stroke(a, b, a + dir, b + 2, leaves[3 if dir > 0 else 5])
			stroke(a, b + 3, a + dir, b + 4, leaves[1])
	stroke(x, top, x, top + 4, leaves[4])
	dot(x, top, leaves[6])


func oak(x: int, y: int, h: int, w: int, i: int) -> void:
	leaves = ASH if i % 3 == 1 else OAK
	var base := y - roundi(h * 0.27)
	var top := y - h
	var mid := (base + top) / 2
	trunk(x, y, y - mid, maxi(1, w / 5))
	for side: int in [-1, 1]:
		stroke(x - 1, base + h / 8, x + side * w / 2, base - h / 8, BARK[0], maxi(2, w / 5))
		stroke(x, base + h / 8, x + side * w / 2, base - h / 8, BARK[2])
	oval(x, mid, roundi(w * 0.78), (base - top) / 2 - 1, leaves[1])
	var rad := maxi(3, w * 2 / 5)
	for row in range(3, -1, -1):
		var count := [1 + i % 2, 3, 4, 3][row] as int
		var span := w - rad - (w / 4 if row == 0 else 1)
		for j in range(count - 1, -1, -1):
			var a := x - span + roundi(j * 2.0 * span / (count - 1)) if count > 1 else x - w / 6
			var b := top + rad + roundi((base - top - rad * 2) * row / 3.0)
			var shade := 4 - row + (1 if j == 0 else 0)
			if w > 12:
				var offset := sin(float(i * 17 + row * 5 + j * 7))
				a += roundi(offset * rad * 0.28)
				b += roundi(cos(float(i * 11 + j * 4 + row)) * rad * 0.34)
				if row == 0: b += 2
				if row == 3 and j == 1: b += r(-3, 2)
				if j == count - 1: shade -= (i % 2)
			if row == 0: b += r(-1, 2)
			else: b += r(-rad / 3, rad / 3)
			a = clampi(a, x - w + rad, x + w - rad)
			b = maxi(b, top + rad)
			crown(a, b, rad, shade)
	if w > 12:
		crown(x - r(0, 4), mid + 1, rad, 4)
		crown(x + w / 2, mid + rad / 2, rad * 2 / 3, 3)
		for j in 22:
			var px := x + r(-w + 3, w - 3)
			var py := mid + r(-rad, rad)
			var l := r(2, 5) if px < x else r(1, 3)
			stroke(px - 1, py, px + 1, py - 1, leaves[l])
			dot(px + 1, py, leaves[l + 1])
			if j % 3 == 0: dot(px, py - 2, leaves[l + 1])


func crown(x: int, y: int, radius: int, light: int) -> void:
	var clusters := []
	for i in 9:
		var a := TAU * i / 9.0
		var u := roundi(cos(a) * radius * 0.63)
		var v := roundi(sin(a) * radius * 0.61)
		var s := maxi(1, roundi(radius * rng.randf_range(0.31, 0.53)))
		clusters.append(Vector3i(u, v, s))
		oval(x + u, y + v, s + 1, s, leaves[maxi(0, light - 2)])
	oval(x, y, radius - 1, radius - 1, leaves[maxi(1, light - 1)])
	for c in clusters:
		var a: int = x + c.x
		var b: int = y + c.y
		var l := clampi(light - roundi((c.x * 0.6 + c.y) / radius * 1.6), 1, 6)
		oval(a, b, c.z, maxi(1, c.z - 1), leaves[l])
		for k in c.z + 1:
			var px := a + r(-c.z, c.z - 1)
			var py := b - r(0, c.z)
			stroke(px, py, px + 1, py - k % 2, leaves[mini(7, l + 1)])
			if k % 3 == 0: dot(px, py + 2, leaves[maxi(1, l - 1)])
			if k % 3 == 1: stroke(px - 1, py + 1, px, py + 2, leaves[l])

func soil(kind: String) -> void:
	var grass := kind == "grass"
	var woods := kind == "forest_floor"
	var base := Color("759554" if grass else ("415e44" if woods else "988d65"))
	im.fill(base)
	for i in 21:
		var x := r(0,23)
		var y := r(0,23)
		var col := base.lerp(Color("e1c96a") if r(0,1) == 0 else Color("1a3740"), rng.randf_range(0.025,0.09))
		var wide := r(1, 5)
		for j in r(1, 3):
			for dx in wide:
				im.set_pixel((x + dx + j / 2) % 24, (y + j) % 24, col)
	for i in r(1, 3):
		var x := r(2, 20)
		var y := r(3, 22)
		stroke(x - 1, y, x + 2, y, base.darkened(0.12).to_html())
		if woods or grass:
			stroke(x, y, x - 1, y - 2, base.darkened(0.18).to_html())
			dot(x + 1, y - 1, base.lightened(0.11).to_html())
			dot(x + 2, y - 2, base.lightened(0.09).to_html())
		else:
			stroke(x, y - 1, x + 1, y - 1, "afa375")


func tuft(x: int, y: int, w: int, h: int, n: int) -> void:
	oval(x, y, w, maxi(1, h / 7), "12243b55")
	for i in n:
		var dx := r(-w + 1, w - 1)
		var tx := x + dx
		var by := y + r(-2, 0)
		var a := x + dx / 2
		var ty := by - r(h / 2, h) + absi(dx) / 2
		stroke(a, by, tx, ty, "243e32", 2)
		stroke(a, by - 1, tx, ty, "486b37")
		stroke((tx + a) / 2, (ty + by) / 2, tx, ty, "73943f" if i % 2 else "64843e")
		dot(tx, ty, "aec458")


func shadow(i: int) -> void:
	var w := [21, 16, 20][i] as int
	oval(34, 14, w + 3, 8, "1720381c")
	for k in 12:
		oval(33 + r(-w + 4, w - 5), r(11, 17), r(5, 8), 4, "141f3438")
	oval(28, 16, w - 3, 5, "10182a4a")
	oval(25, 16, w / 2, 3, "10162977")


func understory(i: int) -> void:
	if i == 0:
		tuft(8, 9, 7, 7, 9)
	elif i == 1:
		for pair in [Vector2i(5, 4), Vector2i(11, 7)]:
			var x: int = pair.x
			var y: int = pair.y
			stroke(x, y, x, 10, "603e32", 3)
			stroke(x + 1, y, x + 1, 9, "f0dca3")
			oval(x, y, 4, 2, "572e37")
			oval(x, y - 1, 3, 2, "c7522b")
			dot(x - 1, y - 2, "ffe297")
			dot(x + 2, y - 1, "ffe297")
	else:
		for j in (3 if i == 2 else 2):
			var x := 8 if i == 2 else 5 + j * 7
			var y := 9 - j * 3 if i == 2 else 9 - j
			oval(x, y, 5 - j, 2, "303342")
			oval(x - 1, y - 1, 4 - j, 1, "787a72")
			stroke(x - 3 + j, y - 2, x, y - 2, "babb95")


func scythe() -> void:
	oval(9, 16, 7, 1, "1f203756")
	stroke(6, 16, 14, 2, "442d2e", 3)
	stroke(7, 15, 15, 2, "cc904a")
	stroke(8, 8, 12, 10, "74402b")
	for x in range(1, 16):
		var y := 2 + roundi(pow((x - 12.0) / 4, 2))
		stroke(x, y - 1, x, y + 2, "22283b")
		dot(x, y, "89a4ab")
		dot(x, y + 1, "fff7ce")
	oval(15, 3, 1, 1, "ecb147")


func rabbit(i: int) -> void:
	var y := 10 if i == 1 else 8
	oval(7, 11, 5, 5, "493436")
	oval(7, 11, 4, 4, "ab754e")
	oval(6, 9, 3, 2, "d29f71")
	oval(2, 11, 2, 2, "fae2b3")
	for side in [0, 3]:
		var x: int = 11 + side
		var tx: int = x - (5 if i == 2 else 2)
		stroke(x, y, tx, y - 7, "583e3a", 3)
		stroke(x + 1, y, tx + 1, y - 6, "eaad83")
	oval(13, y + 1, 4, 4, "523734")
	oval(13, y + 1, 3, 3, "d09a65")
	oval(15, y + 3, 3, 1, "fae2b3")
	dot(18, y + 2, "51303a")
	stroke(15, y, 15, y + 1, "251e2d")
	dot(14, y, "fff7d4")
	for x: int in [5, 12]:
		stroke(x, 14, x + (4 if i == 2 else 2), 16, "93603f", 2)
		stroke(x + 1, 16, x + 3, 16, "ebc89a")


func dog(i: int) -> void:
	var y := 8 + i % 2
	stroke(9, 13, 2, 8 + i, "643338", 3)
	stroke(8, 12, 3, 8 + i, "d28138", 2)
	stroke(3, 8 + i, 1, 6 + i, "ffdda0", 2)
	for j in 4:
		var x := 9 + j % 2 * 9
		var u := x + ([-2, 0, 2, 0][(i + j * 2) % 4] as int) * (1 if j < 2 else -1)
		stroke(x, 15, u, 20, "663b31" if j < 2 else "c07032", 3)
		stroke(u, 20, u + 3, 20, "f9dda1")
	oval(14, 13, 9, 5, "633536")
	oval(14, 13, 8, 4, "c66b2d")
	oval(13, 11, 6, 2, "e89540")
	oval(16, 15, 5, 2, "ffe1ab")
	stroke(18, y, 21, y + 7, "205566", 3)
	stroke(19, y, 22, y + 7, "4cb7aa")
	oval(23, y, 6, 6, "522e31")
	oval(23, y, 5, 5, "de8434")
	oval(26, y + 2, 4, 2, "ffe5ae")
	oval(30, y + 1, 1, 1, "2d2234")
	oval(19, y, 2, 4, "653734")
	stroke(26, y - 2, 26, y - 1, "281d2c")
	dot(25, y - 2, "ffecb6")
	dot(23, y + 6, "efc65e")

func stone(x: int, y: int, w: int, h: int) -> void:
	oval(x, y, w + 4, 3, "19233666")
	for j in h:
		var t := float(j) / h
		var width := int(w * (1.0 - 0.19 * t - 0.52 * pow(t, 4)))
		var cx := x + roundi(sin(t * 4.0) * w / 4)
		for k in range(-width, width + 1):
			var face := "555d65" if k < width * 0.22 else "363f50"
			if t > 0.68 + k * 0.014: face = "89918a"
			if t > 0.85 and k < 0: face = "b9b59e"
			if t > 0.61 and t < 0.74 and k < -2 and r(1, 3) != 1: face = "73834d"
			if k == j / 3 - w / 2 and t < 0.52: face = "384150"
			if j <= 1 or absi(k) == width: face = "242939"
			dot(cx + k, y - j, face)
	tuft(x - w / 2, y + 1, w / 2, 7, 9)


func panorama(kind: String) -> void:
	if kind == "grove":
		# Native coordinates on the valley panorama. The stone piers flank the river.
		pine(493, 256, 55, 16, 0)
		pine(510, 257, 40, 12, 1)
		for p in [Vector2i(274, 350), Vector2i(561, 317), Vector2i(931, 306)]:
			stone(p.x, p.y, 17, 26)
			stone(p.x - 12, p.y + 1, 9, 14)
			tuft(p.x + 10, p.y, 8, 8, 14)
		for x in [921, 938]:
			tuft(x, 315, 10, 14, 28)
		return
	if kind == "frame":
		for p in [Vector2i(30,400), Vector2i(95,440), Vector2i(145,463), Vector2i(985,416), Vector2i(1022,435), Vector2i(920,453)]:
			pine(p.x, p.y, r(91,130), r(30,39), r(0,3))
		for p in [Vector2i(54,472), Vector2i(144,489), Vector2i(165,487), Vector2i(880,490), Vector2i(979,477), Vector2i(1030,466)]:
			oak(p.x, p.y, r(87,131), r(45,58), r(0,4))
		return
	for p in [Vector2i(241,439),Vector2i(768,418),Vector2i(881,395)]:
		stone(p.x, p.y, r(14,21), r(26,34))
	# A timber landing on the river bend.
	for j in 7:
		var y := 386 + j * 3
		var x := 446 + r(-1, 1)
		stroke(x, y + 2, 504, y + 2, "462e2d")
		stroke(x, y + 1, 504, y + 1, "805035")
		stroke(x, y, 504, y, "b37a48")
		for k in 5:
			var u := r(x + 1, 497)
			stroke(u, y, u + r(1, 5), y, "936341")
	for post in [Vector2i(449,387), Vector2i(449,406), Vector2i(483,387), Vector2i(483,406)]:
		var x: int = post.x
		var y: int = post.y
		stroke(x - 2, y - 8, x - 2, y + 4, "392831", 5)
		stroke(x - 1, y - 8, x - 1, y + 3, "855738", 2)
		oval(x,y - 8,2,1,"d1995c")
	for j in 4:
		tuft(500 + j * 3, 406 + j, 7, 10, 9)
	for k in 170:
		var x := r(20,1020)
		var y := r(390,489) + maxi(0, (330 - x) / 4) - maxi(0, (x - 610) / 14)
		if (x > 389 and x < 504) or (x > 504 and x < 573 and y < 423): continue
		tuft(x, y, r(5,15), r(6,19), r(9,20))
		if r(0,2) == 0:
			var hue: String = ["f1bb5e","dcc8ef","e77a56","f7e8b5"][r(0,3)]
			for j in r(2,5):
				var a := x + r(-8,8)
				var b := y - r(9,22)
				stroke(x, y, a, b, "426344")
				oval(a,b,2,1,hue)
				stroke(a, b - 2, a, b + 1, hue)
				dot(a,b,"ffe49c")
	# Anchor the illuminated panes in the title's separate night layer.
	oval(754, 407, 9, 2, "1d203368")
	stroke(750, 390, 750, 406, "332938", 4)
	stroke(751, 391, 751, 405, "93623e")
	oval(752, 405, 4, 2, "45303a")
	oval(752, 390, 5, 2, "503637")
	stroke(746, 382, 747, 389, "372834", 12)
	stroke(747, 382, 748, 388, "ffce76", 9)
	stroke(752, 382, 752, 389, "8a5235")
	oval(752, 381, 7, 1, "392735")
	oval(752, 379, 4, 2, "53343a")
	stroke(749, 378, 752, 377, "bf8350")
	stroke(752, 375, 752, 377, "392735")
