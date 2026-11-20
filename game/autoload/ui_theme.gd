extends Node
## Builds the global UI theme around the bundled CJK pixel font.
## Fusion Pixel 12px is a bitmap-style font: render without antialiasing and
## only at integer multiples of 12 px so glyphs stay crisp.

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"
const COLOR_TEXT := Color("e8e4d8")
const COLOR_DIM := Color("9aa4b0")
const COLOR_ACCENT := Color("e0b05a")
const COLOR_PANEL := Color(0.05, 0.07, 0.1, 0.92)
const COLOR_BORDER := Color("5a6f86")

var theme: Theme
var font: Font


func _ready() -> void:
	theme = Theme.new()
	if ResourceLoader.exists(FONT_PATH):
		var f: FontFile = load(FONT_PATH)
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		font = f
		theme.default_font = f
		# Theme inheritance stops at CanvasLayer/Node2D parents, so also make
		# the bundled CJK font the engine-wide fallback (otherwise Web builds
		# render Chinese as empty boxes).
		ThemeDB.fallback_font = f
		ThemeDB.fallback_font_size = 12
	else:
		push_warning("UiTheme: CJK font missing; Chinese text may not render on Web.")
	theme.default_font_size = 12
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "Button", COLOR_TEXT)
	theme.set_color("font_hover_color", "Button", COLOR_ACCENT)
	theme.set_color("font_focus_color", "Button", COLOR_ACCENT)
	theme.set_stylebox("normal", "Button", _box(Color(0.1, 0.13, 0.18, 0.95), COLOR_BORDER))
	theme.set_stylebox("hover", "Button", _box(Color(0.14, 0.18, 0.24, 0.95), COLOR_ACCENT))
	theme.set_stylebox("pressed", "Button", _box(Color(0.08, 0.1, 0.14, 0.95), COLOR_ACCENT))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), COLOR_ACCENT))
	theme.set_stylebox("panel", "PanelContainer", _box(COLOR_PANEL, COLOR_BORDER))
	# Formal UI art (ui/menus/pause): the default framed panel when present.
	var art_panel := ArtSprites.nine("menus/pause")
	if art_panel != null:
		theme.set_stylebox("panel", "PanelContainer", art_panel)
	theme.set_stylebox("normal", "LineEdit", _box(Color(0.03, 0.04, 0.06, 1), COLOR_BORDER))
	theme.set_stylebox("focus", "LineEdit", _box(Color(0.03, 0.04, 0.06, 1), COLOR_ACCENT))
	get_tree().root.theme = theme


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_content_margin_all(6)
	return sb
