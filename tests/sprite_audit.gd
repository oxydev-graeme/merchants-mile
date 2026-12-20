extends Node
## Audit source pixels before export. The title's application icon is deliberately enlarged.
const ROOT := "res://art/"
var failures := 0
var checked := 0

func _require(ok: bool, path: String, reason: String) -> void:
	if not ok:
		printerr(path, " ", reason)
		failures += 1

func _png(path: String) -> Image:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		_require(false,path,"unreadable PNG")
		return Image.create(1,1,false,Image.FORMAT_RGBA8)
	return image

func _ready() -> void:
	for category in ["visuals","props","goods"]:
		var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+category+".json"))[category]
		for row in rows:
			var name: String = row.id + ".png"
			var dirs := ["hd/sprites"]
			if category == "goods":
				dirs = ["hd/woodland"] if row.id == "scythe" else ["hd/pickups","items","icons"]
			for dir in dirs:
				_require(FileAccess.file_exists(ROOT+dir+"/"+name), name, "missing from "+dir)
	for dir in ["sprites","tiles"]:
		for file in DirAccess.get_files_at(ROOT+dir):
			if not file.ends_with(".png"):
				continue
			var base := _png(ROOT+dir+"/"+file)
			var path: String = ROOT+"hd/"+dir+"/"+file
			var hd := _png(path)
			_require(hd != null and hd.get_width() >= base.get_width()*Visuals.density() and hd.get_height() >= base.get_height()*Visuals.density(),path,"missing HD counterpart or too small")
	for dir in ["hd/sprites","hd/tiles","hd/pickups","hd/woodland","items","icons","interiors","title"]:
		for file in DirAccess.get_files_at(ROOT+dir):
			if file.ends_with(".png"):
				_check(dir,file)
	print("Sprite audit checked %d PNGs, %d failures" % [checked,failures])
	get_tree().quit(1 if failures else 0)

func _check(dir: String, file: String) -> void:
	var path: String = ROOT+dir+"/"+file
	var img := _png(path)
	checked += 1
	var w := img.get_width()
	var h := img.get_height()
	var minimum := int({"hd/tiles":24,"hd/pickups":18,"items":32,"icons":16}.get(dir,1))
	_require(mini(w,h) >= minimum,path,"undersized")
	if file.ends_with("_walk.png"):
		_require(w%3 == 0 and h%4 == 0,path,"misaligned walk frames")
	if file.ends_with("_night.png"):
		var day := _png(path.replace("_night.png",".png"))
		_require(day != null and day.get_size() == img.get_size(),path,"misaligned window mask")
	# An unlit smokehouse has a transparent window mask.
	if path in ["res://art/hd/sprites/smokehouse_night.png","res://art/title/merchant.png"]:
		return
	_require(img.get_used_rect().has_area(),path,"empty")
	if w%2 == 0 and h%2 == 0:
		var pixels := img.get_data()
		img.resize(w/2,h/2,Image.INTERPOLATE_NEAREST)
		img.resize(w,h,Image.INTERPOLATE_NEAREST)
		_require(pixels != img.get_data(),path,"exact 2x pixel duplication")
