extends Node
const Update := preload("res://src/core/release_update.gd")

func _ready() -> void:
	assert(Update.newer("v1.10.0","1.9.9"))
	for tag in ["v1.2.0","v1.1.9","v1.2.1-beta","v2.0","v2.00.0","v2.1.2/../"]:
		assert(not Update.newer(tag,"1.2.0"))
	var asset := {"name":"MerchantsMile-v1.3.0-windows.zip","size":1337,"state":"uploaded","digest":"sha256:"+"a".repeat(64)}
	var data := {"tag_name":"v1.3.0","assets":[asset],"draft":false,"prerelease":false}
	assert(Update.select_release(data,"1.2.0",true).tag == "v1.3.0")
	assert(not Update.select_release(data,"1.2.0",false).has("tag"))
	data.prerelease = true
	assert(not Update.select_release(data,"1.2.0",true).has("tag"))
	data.prerelease = false
	asset.digest = "sha256:123"
	assert(not Update.select_release(data,"1.2.0",true).has("tag"))
	var dir := ProjectSettings.globalize_path("user://update-test-"+str(Time.get_ticks_usec()))
	assert(DirAccess.make_dir_absolute(dir)==OK)
	var exe := dir.path_join("MerchantsMile.exe" if OS.get_name()=="Windows" else "MerchantsMile.x86_64")
	_write(exe,"old")
	for success in [false,true]:
		assert(DirAccess.make_dir_absolute(dir.path_join("stage")) == OK)
		var staged := dir.path_join("stage/MerchantsMile.exe")
		_write(staged,"new")
		assert(not Update.unpack(exe,"0".repeat(64),staged))
		var error := Update.install(exe,staged,func(_path): return 12 if success else -1)
		assert(error.is_empty() == success)
		assert(FileAccess.get_file_as_string(exe) == ("new" if success else "old"))
	assert(FileAccess.get_file_as_string(exe+".previous")=="old")
	DirAccess.remove_absolute(exe+".previous")
	DirAccess.remove_absolute(exe)
	if "--live-check" in OS.get_cmdline_user_args():
		var info := await Update.check(self,"1.1.0")
		print(info)
		assert(info.has("tag"))
		var result := await Update.prepare(self,info,exe)
		print(result)
		assert(result.has("ready"))
		Update.discard(result.ready)
	DirAccess.remove_absolute(dir)
	print("Release update checks passed")
	get_tree().quit()

func _write(path: String, data: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(data)
	file.close()
