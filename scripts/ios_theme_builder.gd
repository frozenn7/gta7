class_name iOSThemeBuilder
extends RefCounted

const GLASS_BG := Color(0.97, 0.98, 1.0, 0.84)
const GLASS_BORDER := Color(1.0, 1.0, 1.0, 0.95)
const SHADOW_COLOR := Color(0.05, 0.08, 0.14, 0.22)

const BTN_IDLE := Color(1.0, 1.0, 1.0, 0.88)
const BTN_HOVER := Color(1.0, 1.0, 1.0, 1.0)
const BTN_PRESSED := Color(0.92, 0.94, 0.98, 0.95)

const IOS_BLUE := Color(0.0, 0.48, 1.0, 1.0)
const IOS_BLUE_HOVER := Color(0.12, 0.55, 1.0, 1.0)
const IOS_BLUE_PRESSED := Color(0.0, 0.38, 0.86, 1.0)

const CIV_GOLD := Color(0.84, 0.65, 0.22, 1.0)
const IOS_GREEN := Color(0.10, 0.66, 0.28, 1.0)
const IOS_RED := Color(0.88, 0.18, 0.20, 1.0)

const TEXT_PRIMARY := Color(0.08, 0.10, 0.14, 1.0)
const TEXT_SECONDARY := Color(0.32, 0.37, 0.45, 1.0)

static func create_ios_theme() -> Theme:
	var theme := Theme.new()
	
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"SF Pro Display",
		"SF Pro Text",
		"-apple-system",
		"Helvetica Neue",
		"Segoe UI Variable Display",
		"Segoe UI",
		"Arial"
	])
	sys_font.font_weight = 500
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sys_font.hinting = TextServer.HINTING_NONE
	sys_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	
	theme.default_font = sys_font
	theme.default_font_size = 18
	
	var btn_norm := _make_box(BTN_IDLE, 14, 1, Color(0.82, 0.86, 0.92, 0.9), 24, 14, 6)
	var btn_hov := _make_box(BTN_HOVER, 14, 2, IOS_BLUE, 24, 14, 10)
	var btn_press := _make_box(BTN_PRESSED, 14, 2, IOS_BLUE_PRESSED, 24, 14, 2)
	var btn_focus := StyleBoxEmpty.new()
	
	theme.set_stylebox("normal", "Button", btn_norm)
	theme.set_stylebox("hover", "Button", btn_hov)
	theme.set_stylebox("pressed", "Button", btn_press)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_color("font_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "Button", IOS_BLUE)
	theme.set_color("font_pressed_color", "Button", IOS_BLUE_PRESSED)
	
	var input_norm := _make_box(Color(1.0, 1.0, 1.0, 0.94), 12, 1, Color(0.76, 0.82, 0.90, 0.95), 16, 12, 2)
	var input_focus := _make_box(Color(1.0, 1.0, 1.0, 1.0), 12, 2, IOS_BLUE, 16, 12, 4)
	theme.set_stylebox("normal", "LineEdit", input_norm)
	theme.set_stylebox("focus", "LineEdit", input_focus)
	theme.set_color("font_color", "LineEdit", TEXT_PRIMARY)
	theme.set_color("font_placeholder_color", "LineEdit", TEXT_SECONDARY)
	
	var panel_box := _make_box(GLASS_BG, 24, 2, GLASS_BORDER, 32, 28, 22)
	theme.set_stylebox("panel", "PanelContainer", panel_box)
	
	theme.set_color("font_color", "Label", TEXT_PRIMARY)
	theme.set_color("font_color", "CheckButton", TEXT_PRIMARY)
	
	return theme

static func apply_primary_blue_style(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(IOS_BLUE, 14, 0, Color.TRANSPARENT, 24, 14, 8))
	btn.add_theme_stylebox_override("hover", _make_box(IOS_BLUE_HOVER, 14, 0, Color.TRANSPARENT, 24, 14, 12))
	btn.add_theme_stylebox_override("pressed", _make_box(IOS_BLUE_PRESSED, 14, 0, Color.TRANSPARENT, 24, 14, 3))
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.92, 0.96, 1.0, 1.0))

static func _make_box(bg: Color, radius: int, border_w: int, border_col: Color, pad_h: int, pad_v: int, shadow_sz: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border_col
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if shadow_sz > 0:
		sb.shadow_color = SHADOW_COLOR
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, shadow_sz * 0.35)
	return sb
