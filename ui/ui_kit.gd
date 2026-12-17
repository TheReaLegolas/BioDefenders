class_name UiKit
## Small helpers so every screen uses the same look.

const FONT_SMALL := 11
const FONT_NORMAL := 13
const FONT_BIG := 28
const PANEL_COLOR := Color(0.08, 0.05, 0.1, 0.82)
const ACCENT := Color(0.95, 0.45, 0.55)


static func label(text: String = "", size: int = FONT_NORMAL, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


static func panel(padding: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_corner_radius_all(4)
	style.set_content_margin_all(padding)
	style.border_color = Color(1, 1, 1, 0.12)
	style.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", FONT_NORMAL)
	b.pressed.connect(on_pressed)
	b.focus_mode = Control.FOCUS_NONE
	return b


## A full-screen dimmed overlay with a centered panel; returns the VBox inside the panel.
static func centered_dialog(parent: Node, min_width: float = 360.0) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var p := panel(16)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	return box
