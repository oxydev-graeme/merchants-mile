extends RefCounted
## Private GitHub releases. gh handles its own credentials and redirects.
const REPO := "oxydev-graeme/merchants-mile"
const LOGIN := "Sign in with GitHub CLI (gh auth login) using an account with repository access. Check your connection and try again."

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


static func cli() -> String:
	var windows := OS.get_name() == "Windows"
	for folder in OS.get_environment("PATH").split(";" if windows else ":",false):
		if not folder.is_absolute_path():
			continue
		var path := folder.path_join("gh.exe" if windows else "gh")
		if FileAccess.file_exists(path):
			return path
	return ""


static func check(current: String) -> Dictionary:
	var gh := cli()
	if gh.is_empty():
		return {"message":"Install GitHub CLI to check private releases, then sign in with gh auth login."}
	var out := []
	if OS.execute(gh, ["api","--hostname","github.com","repos/"+REPO+"/releases/latest"],out) != 0:
		return {"message":LOGIN}
	var data = JSON.parse_string("".join(out))
	if not data is Dictionary:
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


static func prepare(release: Dictionary, exe: String) -> Dictionary:
	var dir := exe.get_base_dir().path_join(".mile-" + Crypto.new().generate_random_bytes(10).hex_encode())
	if DirAccess.make_dir_absolute(dir) != OK:
		return {"message":"Move the game to a writable folder before updating."}
	var archive := dir.path_join(release.name)
	var target := dir.path_join(exe.get_file())
	var code := OS.execute(cli(), ["release","download",release.tag,"--repo","github.com/"+REPO,"--pattern",release.name,"--dir",dir])
	var ready := code == 0 and unpack(archive,release.hash,target)
	if FileAccess.file_exists(archive):
		DirAccess.remove_absolute(archive)
	if ready:
		return {"ready":target}
	discard(target)
	return {"message":LOGIN if code != 0 else "Package verification or extraction failed. The game was left unchanged."}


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
