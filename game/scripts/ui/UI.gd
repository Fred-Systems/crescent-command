class_name UI
extends RefCounted

const SURFACE: Color = Color("#10131A")
const SURFACE_CONTAINER: Color = Color("#1B202B")
const SURFACE_CONTAINER_HIGH: Color = Color("#252C39")
const PRIMARY: Color = Color("#79D7FF")
const ON_PRIMARY: Color = Color("#0B1720")
const PRIMARY_CONTAINER: Color = Color("#2B6E8F")
const SECONDARY: Color = Color("#B7C9D6")
const TERTIARY: Color = Color("#FFC46B")
const ERROR: Color = Color("#FF8A80")
const SUCCESS: Color = Color("#A5D6A7")
const ON_SURFACE: Color = Color("#E8EEF5")
const ON_SURFACE_VARIANT: Color = Color("#A8B6C6")
const OUTLINE: Color = Color("#3A485A")

const BG: Color = SURFACE
const PANEL: Color = SURFACE_CONTAINER
const EDGE: Color = OUTLINE
const ACCENT: Color = PRIMARY
const WARM: Color = TERTIARY
const TEXT: Color = ON_SURFACE
const MUTED: Color = ON_SURFACE_VARIANT
const RED: Color = ERROR
const GREEN: Color = SUCCESS

const FONT_DISPLAY: int = 32
const FONT_HEADLINE: int = 24
const FONT_TITLE: int = 20
const FONT_BODY: int = 16
const FONT_LABEL: int = 13

static func viewport_size() -> Vector2:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			var size: Vector2i = tree.root.size
			return Vector2(float(size.x), float(size.y))
	return Vector2(1280, 720)

static func scale_factor() -> float:
	var s: Vector2 = viewport_size()
	return clampf(minf(s.x / 1280.0, s.y / 720.0), 0.62, 1.15)

static func compact() -> bool:
	var s: Vector2 = viewport_size()
	return s.x < 900.0 or s.y < 520.0

static func font_size(base: int) -> int:
	return maxi(13, int(round(float(base) * scale_factor())))

static func gap() -> int:
	return maxi(4, int(round(8.0 * scale_factor())))

static func pad() -> float:
	return float(gap() * 2)

static func touch_height() -> int:
	return maxi(48, int(round(48.0 * scale_factor())))

static func content_width() -> float:
	return maxf(240.0, viewport_size().x - 2.0 * pad())

static func action_width() -> float:
	return clampf(420.0 * scale_factor(), 200.0, content_width())

static func adaptive_row(spacing: int = -1) -> BoxContainer:
	return box(not compact(), gap() if spacing < 0 else spacing)

static func style(bg: Color, border: Color = EDGE, radius: int = 10, width: int = 2, shadow: bool = true) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0.0, 3.0)
	return s

static func card(bg: Color = SURFACE_CONTAINER, border: Color = OUTLINE) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border, 28, 1))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p

static func panel(bg: Color = PANEL, border: Color = EDGE) -> PanelContainer:
	return card(bg, border)

static func label(text: String, size: int = FONT_BODY, color: Color = ON_SURFACE, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size(size))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.y = float(font_size(size) + 2)
	return l

static func section_title(text: String) -> Label:
	var l: Label = label(text, FONT_TITLE, PRIMARY)
	l.custom_minimum_size.y = float(font_size(FONT_TITLE) + gap())
	return l

static func spacer(height: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0.0, float(maxi(0, height)))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func _foreground(bg: Color) -> Color:
	return ON_PRIMARY if bg.get_luminance() > 0.55 else ON_SURFACE

static func _apply_button_style(b: Button, normal: Color, hover: Color, pressed: Color, fg: Color, border: Color, width: int) -> void:
	var base: StyleBoxFlat = style(normal, border, 20, width, false)
	base.content_margin_left = 16
	base.content_margin_right = 16
	base.content_margin_top = 8
	base.content_margin_bottom = 8
	var over: StyleBoxFlat = style(hover, border, 20, width, false)
	over.content_margin_left = 16
	over.content_margin_right = 16
	var down: StyleBoxFlat = style(pressed, border, 20, width, false)
	down.content_margin_left = 16
	down.content_margin_right = 16
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", over)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", style(SURFACE_CONTAINER, OUTLINE, 20, 0, false))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), PRIMARY, 20, 2, false))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_color_override("font_disabled_color", OUTLINE.lightened(0.2))
	b.add_theme_font_size_override("font_size", font_size(FONT_BODY))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER

static func _button(text: String, min_size: Vector2, kind: String, tint: Color) -> Button:
	var b: Button = Button.new()
	b.text = text
	var w: float = action_width() if min_size.x <= 0.0 else minf(min_size.x, content_width())
	var h: float = float(maxi(touch_height(), int(maxf(min_size.y, 0.0))))
	b.custom_minimum_size = Vector2(w, h)
	match kind:
		"filled":
			_apply_button_style(b, tint, tint.lightened(0.09), tint.darkened(0.1), _foreground(tint), tint, 0)
		"tonal":
			_apply_button_style(b, tint, tint.lightened(0.07), tint.darkened(0.08), _foreground(tint), OUTLINE, 1)
		"outlined":
			_apply_button_style(b, SURFACE_CONTAINER_HIGH, tint.lerp(SURFACE_CONTAINER_HIGH, 0.28), tint.lerp(SURFACE_CONTAINER_HIGH, 0.45), ON_SURFACE, tint, 2)
		_:
			_apply_button_style(b, Color(0, 0, 0, 0), SURFACE_CONTAINER_HIGH, SURFACE_CONTAINER, tint, tint, 0)
	return b

static func filled_button(text: String, min_size: Vector2 = Vector2(0, 0), color: Color = PRIMARY) -> Button:
	return _button(text, min_size, "filled", color)

static func tonal_button(text: String, min_size: Vector2 = Vector2(0, 0), color: Color = PRIMARY_CONTAINER) -> Button:
	return _button(text, min_size, "tonal", color)

static func outlined_button(text: String, min_size: Vector2 = Vector2(0, 0), color: Color = PRIMARY) -> Button:
	return _button(text, min_size, "outlined", color)

static func text_button(text: String, min_size: Vector2 = Vector2(0, 0), color: Color = PRIMARY) -> Button:
	return _button(text, min_size, "text", color)

static func button(text: String, min_size: Vector2 = Vector2(210, 48), accent: Color = ACCENT) -> Button:
	return outlined_button(text, min_size, accent)

static func chip(text: String, color: Color = SECONDARY) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color.lerp(SURFACE_CONTAINER, 0.82), color, 999, 1, false))
	var l: Label = label(text, FONT_LABEL, color)
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p

static func switch_row(title: String, value: bool, callback: Callable) -> HBoxContainer:
	var row: HBoxContainer = box(false, gap())
	var l: Label = label(title, FONT_BODY, ON_SURFACE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var c: CheckButton = CheckButton.new()
	c.button_pressed = value
	c.custom_minimum_size = Vector2(float(touch_height() * 2), float(touch_height()))
	c.toggled.connect(callback)
	row.add_child(c)
	return row

static func slider_row(title: String, value: float, callback: Callable, max_value: float = 1.0, step: float = 0.05) -> VBoxContainer:
	var wrap: VBoxContainer = box(true, maxi(2, gap() / 2))
	wrap.add_child(label(title, FONT_BODY, ON_SURFACE_VARIANT))
	var s: HSlider = HSlider.new()
	s.min_value = 0.0
	s.max_value = max_value
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(minf(content_width() * 0.62, 360.0), float(touch_height()))
	s.value_changed.connect(callback)
	wrap.add_child(s)
	return wrap

static func progress_bar(value: float = 0.0) -> ProgressBar:
	var p: ProgressBar = ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 100.0
	p.step = 1.0
	p.value = clampf(value, 0.0, 100.0)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0.0, float(maxi(10, int(14.0 * scale_factor()))))
	var track: StyleBoxFlat = style(SURFACE_CONTAINER_HIGH, OUTLINE, 999, 1, false)
	var fill: StyleBoxFlat = style(PRIMARY, PRIMARY, 999, 0, false)
	for sb in [track, fill]:
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("background", track)
	p.add_theme_stylebox_override("fill", fill)
	return p

static func box(vertical: bool = true, gap_size: int = 8) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", gap_size)
	return b

static func scroll_view() -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	s.follow_focus = true
	return s

static func scroll_content(scroll: ScrollContainer, margin: float = -1.0) -> VBoxContainer:
	var m: MarginContainer = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mg: int = int(pad() if margin < 0.0 else margin)
	m.add_theme_constant_override("margin_left", mg)
	m.add_theme_constant_override("margin_right", mg)
	m.add_theme_constant_override("margin_top", mg)
	m.add_theme_constant_override("margin_bottom", mg)
	scroll.add_child(m)
	var v: VBoxContainer = box(true, gap() * 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(v)
	return v

static func header_bar(host: Control, title: String, back: Callable, back_text: String = "< BACK") -> float:
	var bar: PanelContainer = card(SURFACE_CONTAINER, OUTLINE)
	bar.add_theme_stylebox_override("panel", style(SURFACE_CONTAINER, OUTLINE, 20, 1))
	var h: HBoxContainer = box(false, gap())
	bar.add_child(h)
	var b: Button = text_button(back_text, Vector2(96.0, float(touch_height())), PRIMARY)
	b.pressed.connect(back)
	h.add_child(b)
	var l: Label = label(title, FONT_TITLE, ON_SURFACE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var hh: float = float(touch_height() + 20)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = pad()
	bar.offset_right = -pad()
	bar.offset_top = pad()
	bar.offset_bottom = pad() + hh
	host.add_child(bar)
	return pad() + hh + float(gap())

static func fill(node: Control, margin: float = 0.0) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = margin
	node.offset_top = margin
	node.offset_right = -margin
	node.offset_bottom = -margin

static func background() -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load("res://assets/art/space_bg.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fill(t)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func shade(color: Color = Color(0.02, 0.03, 0.07, 0.72)) -> ColorRect:
	var c: ColorRect = ColorRect.new()
	c.color = color
	fill(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
