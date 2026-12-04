extends Control

signal back

func _ready() -> void:
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.86)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var p: PanelContainer = UI.panel()
	p.custom_minimum_size = Vector2(520, 0)
	center.add_child(p)
	var v: VBoxContainer = UI.box(true, 12)
	p.add_child(v)
	v.add_child(UI.label("SETTINGS", 28, UI.ACCENT))
	v.add_child(_slider("MUSIC VOLUME", SettingsManager.music_volume, func(value): SettingsManager.music_volume = value; AudioManager.apply_settings()))
	v.add_child(_slider("EFFECTS VOLUME", SettingsManager.sfx_volume, func(value): SettingsManager.sfx_volume = value; AudioManager.apply_settings()))
	v.add_child(_slider("INTERFACE VOLUME", SettingsManager.ui_volume, func(value): SettingsManager.ui_volume = value; AudioManager.apply_settings()))
	v.add_child(_slider("ZOOM SENSITIVITY", SettingsManager.zoom_sensitivity, func(value): SettingsManager.zoom_sensitivity = maxf(0.3, value)))
	v.add_child(_toggle("SHOW GRID", SettingsManager.show_grid, func(value): SettingsManager.show_grid = value))
	v.add_child(_toggle("FOG OF WAR", SettingsManager.show_fog, func(value): SettingsManager.show_fog = value))
	v.add_child(_toggle("HAPTIC FEEDBACK", SettingsManager.vibration, func(value): SettingsManager.vibration = value))
	var row: HBoxContainer = UI.box(false, 10)
	var apply_b: Button = UI.button("APPLY & BACK", Vector2(230, 48), UI.GREEN)
	apply_b.pressed.connect(func():
		SettingsManager.save_settings()
		AudioManager.apply_settings()
		back.emit())
	row.add_child(apply_b)
	v.add_child(row)

func _slider(title: String, value: float, callback: Callable) -> HBoxContainer:
	var row: HBoxContainer = UI.box(false, 10)
	var l: Label = UI.label(title, 16, UI.MUTED)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0 if title != "ZOOM SENSITIVITY" else 2.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(220, 40)
	s.value_changed.connect(callback)
	row.add_child(s)
	return row

func _toggle(title: String, value: bool, callback: Callable) -> HBoxContainer:
	var row: HBoxContainer = UI.box(false, 10)
	var l: Label = UI.label(title, 16, UI.MUTED)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var c: CheckButton = CheckButton.new()
	c.button_pressed = value
	c.toggled.connect(callback)
	row.add_child(c)
	return row
