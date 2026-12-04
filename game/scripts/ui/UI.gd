class_name UI
extends RefCounted

const BG: Color = Color(0.035, 0.055, 0.09, 0.94)
const PANEL: Color = Color(0.07, 0.11, 0.17, 0.95)
const EDGE: Color = Color(0.16, 0.36, 0.48, 0.95)
const ACCENT: Color = Color(0.36, 0.82, 0.95)
const WARM: Color = Color(1.0, 0.7, 0.3)
const TEXT: Color = Color(0.86, 0.94, 1.0)
const MUTED: Color = Color(0.55, 0.68, 0.78)
const RED: Color = Color(1.0, 0.4, 0.42)
const GREEN: Color = Color(0.42, 0.92, 0.58)

static func style(bg: Color, border: Color = EDGE, radius: int = 10, width: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func panel(bg: Color = PANEL, border: Color = EDGE) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border))
	return p

static func label(text: String, size: int = 18, color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(text: String, min_size: Vector2 = Vector2(210, 48), accent: Color = ACCENT) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", WARM)
	b.add_theme_stylebox_override("normal", style(Color(0.08, 0.14, 0.22, 0.96), accent, 8, 2))
	b.add_theme_stylebox_override("hover", style(Color(0.13, 0.23, 0.33, 0.98), accent, 8, 3))
	b.add_theme_stylebox_override("pressed", style(Color(0.20, 0.32, 0.40, 1.0), WARM, 8, 3))
	b.add_theme_stylebox_override("disabled", style(Color(0.05, 0.07, 0.1, 0.8), Color(0.2, 0.25, 0.3), 8, 1))
	return b

static func box(vertical: bool = true, gap: int = 8) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b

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
