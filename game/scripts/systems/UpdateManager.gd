extends Node

signal update_checked(available, version, apk_url, notes)
signal download_progress(percent)
signal download_complete(path)
signal install_started
signal error(message)

const API_URL: String = "https://api.github.com/repos/Fred-Systems/crescent-command/releases/latest"
const PROVIDER: String = "com.seleneworkshop.crescentcommand.fileprovider"
const DOWNLOAD_DIR: String = "user://updates/"

var latest_tag: String = ""
var latest_url: String = ""
var latest_notes: String = ""
var latest_size: int = 0
var download_path: String = ""
var checking: bool = false
var downloading: bool = false
var http: HTTPRequest = null

func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 20
	add_child(http)
	http.request_completed.connect(_on_request_completed)
	var dir: DirAccess = DirAccess.open("user://")
	if dir != null and not dir.dir_exists("updates"):
		dir.make_dir("updates")

func is_android() -> bool:
	return OS.has_feature("android")

func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

func normalize_version(v: String) -> Array:
	var s: String = v.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	var parts: Array = s.split(".")
	var out: Array = []
	for p in parts:
		var digits: String = ""
		for c in p:
			if c.is_digit():
				digits += c
			else:
				break
		out.append(int(digits) if not digits.is_empty() else 0)
	while out.size() < 3:
		out.append(0)
	return out.slice(0, 3)

func version_newer(remote: String, local: String) -> bool:
	var a: Array = normalize_version(remote)
	var b: Array = normalize_version(local)
	for i in range(3):
		if int(a[i]) > int(b[i]):
			return true
		if int(a[i]) < int(b[i]):
			return false
	return false

func check() -> void:
	if checking:
		return
	checking = true
	var err: int = http.request(API_URL, ["Accept: application/vnd.github+json", "User-Agent: CrescentCommand/1.0"])
	if err != OK:
		checking = false
		error.emit("Could not start update check")

func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if checking:
		checking = false
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
			error.emit("Update check failed (HTTP %d)" % response_code)
			return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not parsed is Dictionary:
			error.emit("Invalid response from GitHub")
			return
		var data: Dictionary = parsed
		latest_tag = str(data.get("tag_name", ""))
		latest_notes = str(data.get("body", ""))
		var apk_url: String = ""
		for asset in data.get("assets", []):
			if str(asset.get("name", "")).ends_with(".apk"):
				apk_url = str(asset.get("browser_download_url", ""))
				latest_size = int(asset.get("size", 0))
				break
		if apk_url.is_empty():
			error.emit("Latest release has no APK asset")
			return
		latest_url = apk_url
		var available: bool = version_newer(latest_tag, current_version())
		update_checked.emit(available, latest_tag, latest_url, latest_notes)
		return
	if downloading:
		downloading = false
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
			error.emit("Download failed (HTTP %d)" % response_code)
			return
		var f: FileAccess = FileAccess.open(download_path, FileAccess.READ)
		var size: int = 0
		if f != null:
			size = f.get_length()
			f.close()
		if size < 1000000:
			error.emit("Downloaded file is too small to be an APK")
			return
		download_complete.emit(download_path)
		install(download_path)

func download_and_install() -> void:
	if latest_url.is_empty():
		error.emit("Check for updates first")
		return
	if not is_android():
		error.emit("In-app install is available on Android only")
		return
	downloading = true
	var tag: String = latest_tag if not latest_tag.is_empty() else "update"
	download_path = DOWNLOAD_DIR + "CrescentCommand-" + tag + ".apk"
	http.download_file_path = download_path
	var err: int = http.request(latest_url, ["User-Agent: CrescentCommand/1.0"])
	if err != OK:
		downloading = false
		error.emit("Could not start download")

func _process(_delta: float) -> void:
	if downloading and http != null:
		var done: int = http.get_downloaded_bytes()
		if latest_size > 0:
			download_progress.emit(clampi(int(float(done) / float(latest_size) * 100.0), 0, 100))

func install(path: String) -> void:
	if not is_android():
		error.emit("In-app install is available on Android only")
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		OS.shell_open("content://" + PROVIDER + "/filesRoot/updates/" + path.get_file())
		error.emit("Opened the downloaded APK; confirm the install prompt")
		return
	var activity = runtime.getActivity()
	if activity == null:
		error.emit("Could not access Android activity")
		return
	var rel: String = "updates/" + path.get_file()
	var uri_text: String = "content://" + PROVIDER + "/filesRoot/" + rel
	var start_install := func():
		var Intent = JavaClassWrapper.wrap("android.content.Intent")
		var Uri = JavaClassWrapper.wrap("android.net.Uri")
		var intent = Intent.Intent()
		var uri = Uri.parse(uri_text)
		intent.setAction(Intent.ACTION_VIEW)
		intent.setDataAndType(uri, "application/vnd.android.package-archive")
		intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK)
		activity.startActivity(intent)
		install_started.emit()
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(start_install))

func open_releases() -> void:
	OS.shell_open("https://github.com/Fred-Systems/crescent-command/releases")
