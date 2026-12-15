class_name UI
extends RefCounted
## Tactical styled UI helpers for menus, panels, and buttons.

const BG_DARK := Color(0.05, 0.06, 0.09, 1.0)
const PANEL_BG := Color(0.09, 0.11, 0.16, 0.92)
const PANEL_BORDER := Color(0.24, 0.29, 0.38, 0.85)
const ACCENT := Color(1.0, 0.44, 0.18, 1.0)
const ACCENT_HOVER := Color(1.0, 0.55, 0.28, 1.0)
const TEXT_MAIN := Color(0.95, 0.96, 0.98, 1.0)
const TEXT_MUTED := Color(0.62, 0.67, 0.75, 1.0)
const GOLD := Color(1.0, 0.84, 0.28, 1.0)

static func make_button(text: String, min_size: Vector2 = Vector2(360, 76), font_size: int = 28,
        accent: bool = false) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.add_theme_font_size_override("font_size", font_size)
    b.add_theme_color_override("font_color", TEXT_MAIN)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color.WHITE)
    b.add_theme_color_override("font_disabled_color", TEXT_MUTED)

    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.85, 0.34, 0.10, 0.92) if accent else Color(0.12, 0.15, 0.22, 0.92)
    normal.border_color = ACCENT if accent else PANEL_BORDER
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(10)
    normal.content_margin_left = 18
    normal.content_margin_right = 18
    normal.content_margin_top = 10
    normal.content_margin_bottom = 10

    var hover := StyleBoxFlat.new()
    hover.bg_color = ACCENT if accent else Color(0.18, 0.22, 0.32, 0.96)
    hover.border_color = ACCENT_HOVER if accent else ACCENT
    hover.set_border_width_all(2)
    hover.set_corner_radius_all(10)
    hover.content_margin_left = 18
    hover.content_margin_right = 18
    hover.content_margin_top = 10
    hover.content_margin_bottom = 10

    var pressed := StyleBoxFlat.new()
    pressed.bg_color = Color(0.68, 0.25, 0.07, 1.0) if accent else Color(0.09, 0.11, 0.17, 1.0)
    pressed.border_color = ACCENT
    pressed.set_border_width_all(2)
    pressed.set_corner_radius_all(10)
    pressed.content_margin_left = 18
    pressed.content_margin_right = 18
    pressed.content_margin_top = 10
    pressed.content_margin_bottom = 10

    var disabled := StyleBoxFlat.new()
    disabled.bg_color = Color(0.08, 0.10, 0.14, 0.65)
    disabled.border_color = Color(0.18, 0.21, 0.27, 0.5)
    disabled.set_border_width_all(1)
    disabled.set_corner_radius_all(10)
    disabled.content_margin_left = 18
    disabled.content_margin_right = 18
    disabled.content_margin_top = 10
    disabled.content_margin_bottom = 10

    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("disabled", disabled)
    return b

static func add_icon_button(button: Button, icon_kind: String, label_text: String = "", icon_size: float = 30.0) -> void:
	button.text = ""
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_right = -8.0
	row.offset_top = 2.0
	row.offset_bottom = -2.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var icon := MenuIcon.new()
	icon.icon_kind = icon_kind
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	if not label_text.is_empty():
		var label := Label.new()
		label.name = "ButtonCaption"
		label.text = label_text
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", TEXT_MAIN)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)

static func set_icon_button_text(button: Button, label_text: String) -> void:
	var caption := button.find_child("ButtonCaption", true, false) as Label
	if caption != null:
		caption.text = label_text
	else:
		button.text = label_text

static func make_panel(min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
    var p := PanelContainer.new()
    if min_size != Vector2.ZERO:
        p.custom_minimum_size = min_size
    var style := StyleBoxFlat.new()
    style.bg_color = PANEL_BG
    style.border_color = PANEL_BORDER
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.content_margin_left = 24
    style.content_margin_right = 24
    style.content_margin_top = 20
    style.content_margin_bottom = 20
    p.add_theme_stylebox_override("panel", style)
    return p

static func make_label(text: String, font_size: int = 32, color: Color = TEXT_MAIN) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
    l.add_theme_constant_override("outline_size", 4)
    return l

static func make_background(parent: Control) -> void:
    var bg := ColorRect.new()
    bg.color = BG_DARK
    parent.add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

    # Subtle tactical grid / accent stripes
    var top_bar := ColorRect.new()
    top_bar.color = Color(1.0, 0.44, 0.18, 0.14)
    parent.add_child(top_bar)
    top_bar.anchor_left = 0.0
    top_bar.anchor_right = 1.0
    top_bar.anchor_top = 0.0
    top_bar.anchor_bottom = 0.0
    top_bar.offset_bottom = 6.0
    top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var glow := ColorRect.new()
    glow.color = Color(0.14, 0.24, 0.42, 0.14)
    parent.add_child(glow)
    glow.anchor_left = 0.05
    glow.anchor_right = 0.95
    glow.anchor_top = 0.12
    glow.anchor_bottom = 0.88
    glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
