extends Control

signal back

var updater = null
var version_label: Label = null
var latest_label: Label = null
var status_label: Label = null
var download_button: Button = null
var progress: ProgressBar = null
var android_note: Label = null

func _ready() -> void:
	UI.fill(self)
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.88)))
	var top: float = UI.header_bar(self, "SETTINGS", func(): _apply_and_back())
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))

	content.add_child(UI.section_title("AUDIO"))
	var audio: PanelContainer = UI.card()
	var audio_v: VBoxContainer = UI.box(true, UI.gap())
	audio_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio.add_child(audio_v)
	content.add_child(audio)
	audio_v.add_child(UI.slider_row("MUSIC VOLUME", SettingsManager.music_volume, func(value): SettingsManager.music_volume = value; AudioManager.apply_settings()))
	audio_v.add_child(UI.slider_row("EFFECTS VOLUME", SettingsManager.sfx_volume, func(value): SettingsManager.sfx_volume = value; AudioManager.apply_settings()))
	audio_v.add_child(UI.slider_row("INTERFACE VOLUME", SettingsManager.ui_volume, func(value): SettingsManager.ui_volume = value; AudioManager.apply_settings()))

	content.add_child(UI.section_title("GAMEPLAY"))
	var game: PanelContainer = UI.card()
	var game_v: VBoxContainer = UI.box(true, UI.gap())
	game_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.add_child(game_v)
	content.add_child(game)
	game_v.add_child(UI.slider_row("ZOOM SENSITIVITY", SettingsManager.zoom_sensitivity, func(value): SettingsManager.zoom_sensitivity = maxf(0.3, value), 2.0))
	game_v.add_child(UI.switch_row("SHOW GRID", SettingsManager.show_grid, func(value): SettingsManager.show_grid = value))
	game_v.add_child(UI.switch_row("FOG OF WAR", SettingsManager.show_fog, func(value): SettingsManager.show_fog = value))
	game_v.add_child(UI.switch_row("HAPTIC FEEDBACK", SettingsManager.vibration, func(value): SettingsManager.vibration = value))

	content.add_child(UI.section_title("UPDATES"))
	var updates: PanelContainer = UI.card()
	var uv: VBoxContainer = UI.box(true, UI.gap())
	uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	updates.add_child(uv)
	content.add_child(updates)

	version_label = UI.label("Current: v1.0.0", UI.FONT_BODY, UI.ON_SURFACE_VARIANT)
	uv.add_child(version_label)
	latest_label = UI.label("Latest: not checked", UI.FONT_BODY, UI.ON_SURFACE_VARIANT)
	uv.add_child(latest_label)
	var check_b: Button = UI.filled_button("CHECK FOR UPDATES", Vector2(UI.action_width(), float(UI.touch_height())))
	check_b.pressed.connect(_check_updates)
	uv.add_child(check_b)

	download_button = UI.filled_button("DOWNLOAD & INSTALL", Vector2(UI.action_width(), float(UI.touch_height())), UI.SUCCESS)
	download_button.hide()
	download_button.pressed.connect(_download_update)
	uv.add_child(download_button)

	var releases_b: Button = UI.text_button("Open releases page", Vector2(UI.action_width(), float(UI.touch_height())))
	releases_b.pressed.connect(func():
		if updater != null:
			updater.call("open_releases"))
	uv.add_child(releases_b)

	progress = UI.progress_bar()
	progress.hide()
	uv.add_child(progress)
	status_label = UI.label("", UI.FONT_LABEL, UI.ON_SURFACE_VARIANT)
	uv.add_child(status_label)
	android_note = UI.label("On Android you may need to allow \"Install unknown apps\" once to complete the update.", UI.FONT_LABEL, UI.TERTIARY)
	android_note.hide()
	uv.add_child(android_note)

	var apply_b: Button = UI.filled_button("APPLY & BACK", Vector2(UI.action_width(), float(UI.touch_height())), UI.PRIMARY)
	apply_b.pressed.connect(_apply_and_back)
	content.add_child(apply_b)
	content.add_child(UI.spacer(UI.gap()))
	_connect_updates()

func _apply_and_back() -> void:
	SettingsManager.save_settings()
	AudioManager.apply_settings()
	back.emit()

func _clean_version(v: String) -> String:
	var s: String = v.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	return s

func _connect_updates() -> void:
	updater = get_node_or_null("/root/UpdateManager")
	if updater == null:
		status_label.text = "Update service is unavailable."
		return
	if updater.has_signal("update_checked"):
		updater.connect("update_checked", Callable(self, "_on_update_checked"))
	if updater.has_signal("download_progress"):
		updater.connect("download_progress", Callable(self, "_on_download_progress"))
	if updater.has_signal("download_complete"):
		updater.connect("download_complete", Callable(self, "_on_download_complete"))
	if updater.has_signal("install_started"):
		updater.connect("install_started", Callable(self, "_on_install_started"))
	if updater.has_signal("error"):
		updater.connect("error", Callable(self, "_on_error"))
	if updater.has_method("current_version"):
		version_label.text = "Current: v%s" % _clean_version(str(updater.call("current_version")))
	if updater.has_method("is_android") and bool(updater.call("is_android")):
		android_note.show()

func _check_updates() -> void:
	if updater == null:
		status_label.text = "Update service is unavailable."
		return
	status_label.text = "Checking for updates..."
	updater.call("check")

func _download_update() -> void:
	if updater == null:
		status_label.text = "Update service is unavailable."
		return
	status_label.text = "Downloading update..."
	progress.value = 0.0
	progress.show()
	updater.call("download_and_install")

func _on_update_checked(available, version, apk_url, notes) -> void:
	var clean: String = _clean_version(str(version))
	latest_label.text = "Latest: v%s" % clean
	if bool(available):
		download_button.text = "DOWNLOAD & INSTALL v%s" % clean
		download_button.show()
		var note: String = str(notes).strip_edges()
		if note.length() > 120:
			note = note.substr(0, 117) + "..."
		status_label.text = "New version available." + ("\n" + note if not note.is_empty() else "")
	else:
		download_button.hide()
		status_label.text = "You are up to date."

func _on_download_progress(percent) -> void:
	progress.show()
	progress.value = float(percent)
	status_label.text = "Downloading update... %d%%" % int(percent)

func _on_download_complete(_path) -> void:
	status_label.text = "Download complete. Preparing install..."
	if android_note.visible:
		status_label.text += "\nAllow \"Install unknown apps\" once when prompted."

func _on_install_started() -> void:
	status_label.text = "Install prompt opened."
	if android_note.visible:
		status_label.text += "\nAllow \"Install unknown apps\" once when prompted."

func _on_error(message) -> void:
	status_label.text = "Error: " + str(message)
