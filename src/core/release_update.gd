extends RefCounted
## Public releases. Build URLs from the fixed repository and validated version.
const REPO := "oxydev-graeme/merchants-mile"


static func newer(tag: String, current: String) -> bool:
	var pattern := RegEx.create_from_string("^v(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})$")
	if not pattern.search(tag) or not pattern.search("v"+current):
		return false
	var a := tag.substr(1).split(".")
	var b := current.split(".")
	for i in 3:
		if int(a[i]) != int(b[i]):
			return int(a[i]) > int(b[i])
	return false


static func select_release(data: Dictionary, current: String, windows: bool) -> Dictionary:
	var tag := str(data.get("tag_name",""))
	if data.get("draft",true) or data.get("prerelease",true) or not newer(tag,current):
		return {"message":"You have the latest stable version."}
	var name := "MerchantsMile-" + tag + ("-windows.zip" if windows else "-linux.tar.gz")
	for asset in data.get("assets",[]):
		if asset.name == name and asset.state == "uploaded":
			var digest := str(asset.get("digest",""))
			if RegEx.create_from_string("^sha256:[0-9a-f]{64}$").search(digest):
				return {"tag":tag, "name":name, "hash":digest.substr(7), "message":"%s is available (%d MB). Install and restart? Your saves stay in place." % [tag,ceili(float(asset.size)/1000000)]}
	return {"message":"The release has no verified package for this platform yet."}


static func _fetch_release(parent: Node, url: String, path := "") -> Dictionary:
	var request := HTTPRequest.new()
	parent.add_child(request)
	request.timeout = 15 if path.is_empty() else 600
	request.body_size_limit = 2097152 if path.is_empty() else 536870912
	request.accept_gzip = false
	request.download_file = path
	var error := request.request(url, ["User-Agent: MerchantsMile", "Accept: application/vnd.github+json" if path.is_empty() else "Accept: application/octet-stream"])
	if error != OK:
		request.queue_free()
		return {"message":"Unable to connect to GitHub. Try again later."}
	var response: Array = await request.request_completed
	request.queue_free()
	if response[1] in [403,429]:
		return {"message":"GitHub is limiting requests. Try again later."}
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return {"message":"Could not retrieve the release from GitHub. Check your connection and retry."}
	return {"body":response[3]}


static func check(parent: Node, current: String) -> Dictionary:
	var response := await _fetch_release(parent,"https://api.github.com/repos/"+REPO+"/releases/latest")
	if response.has("message"):
		return response
	var data = JSON.parse_string(response.body.get_string_from_utf8())
	if not data is Dictionary or not data.has("tag_name") or not data.get("assets") is Array:
		return {"message":"Could not read the release information."}
	return select_release(data,current,OS.get_name()=="Windows")


static func unpack(archive: String, digest: String, target: String) -> bool:
	if digest.is_empty() or FileAccess.get_sha256(archive) != digest:
		return false
	if OS.get_name() == "Windows":
		var zip := ZIPReader.new()
		if zip.open(archive) != OK:
			return false
		var bytes := zip.read_file("MerchantsMile.exe")
		zip.close()
		if bytes.size() < 2 or bytes[0] != 77 or bytes[1] != 90:
			return false
		var file := FileAccess.open(target, FileAccess.WRITE)
		if not file:
			return false
		var ok := file.store_buffer(bytes)
		file.close()
		return ok and FileAccess.get_size(target) == bytes.size()
	var dir := target.get_base_dir()
	if OS.execute("/usr/bin/tar", ["-xzf",archive,"-C",dir,"--no-same-owner","./MerchantsMile.x86_64"]) != 0:
		return false
	var folder := DirAccess.open(dir)
	return not folder.is_link(target.get_file()) and FileAccess.set_unix_permissions(target,493) == OK


static func prepare(parent: Node, release: Dictionary, exe: String) -> Dictionary:
	var dir := exe.get_base_dir().path_join(".mile-" + Crypto.new().generate_random_bytes(10).hex_encode())
	if DirAccess.make_dir_absolute(dir) != OK:
		return {"message":"Move the game to a writable folder before updating."}
	var archive := dir.path_join(release.name)
	var target := dir.path_join(exe.get_file())
	var url: String = "https://github.com/"+REPO+"/releases/download/"+release.tag+"/"+release.name
	var response := await _fetch_release(parent,url,archive)
	if response.has("message"):
		if FileAccess.file_exists(archive):
			DirAccess.remove_absolute(archive)
		discard(target)
		return response
	var result := []
	var task := WorkerThreadPool.add_task(func(): result.append(unpack(archive,release.hash,target)))
	while not WorkerThreadPool.is_task_completed(task):
		await parent.get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	var ready := not result.is_empty() and bool(result[0])
	if FileAccess.file_exists(archive):
		DirAccess.remove_absolute(archive)
	if ready:
		return {"ready":target}
	discard(target)
	return {"message":"Package verification or extraction failed. The game was left unchanged."}


static func discard(target: String) -> void:
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	DirAccess.remove_absolute(target.get_base_dir())


static func install(exe: String, staged: String, restart: Callable) -> String:
	var backup := exe + ".previous"
	if DirAccess.rename_absolute(exe,backup) != OK:
		discard(staged)
		return "The game file is locked. Close other copies and retry."
	if DirAccess.rename_absolute(staged,exe) == OK and restart.call(exe) > 0:
		DirAccess.remove_absolute(staged.get_base_dir())
		return ""
	if DirAccess.rename_absolute(backup,exe) != OK:
		return "Restore the previous executable from " + backup
	discard(staged)
	return "Restart failed. Your previous version has been restored."
