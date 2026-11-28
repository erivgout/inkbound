extends RefCounted
## Design tokens of the Inkbound interface (see docs/UI_DESIGN.md). No dependencies, so every control may preload it.
## Surfaces: CLOTH is the bookcloth desk, VELLUM the paper on it, KRAFT card and tabs. Accents: SEAL (wax red, primary action and danger),
## VERDI (verdigris, your side / progress / owned), BRASS (currency, charge and stars). Text: INK on paper, MIST on cloth.
const CLOTH = Color("1b2531")
const CLOTH_HI = Color("2a3748")
const CLOTH_LO = Color("121a23")
const VELLUM = Color("ece4cc")
const VELLUM_HI = Color("f6f0dc")
const VELLUM_LO = Color("d6ccaa")
const KRAFT = Color("b0804f")
const KRAFT_LO = Color("7d5632")
const SEAL = Color("b8332b")
const SEAL_LO = Color("8c2420")
const VERDI = Color("2f7566")
const VERDI_LO = Color("215549")
const BRASS = Color("d8a63c")
const BRASS_LO = Color("a3761a")
const INK = Color("232a30")
const INK_SOFT = Color("565a52")
const MIST = Color("c3cad0")
const MIST_LO = Color("7f8b96")
const INDIGO = Color("4a74b8")   # ink, the battle resource: used for nothing else

## Type scale (logical px). Nothing the player must read in play goes below PLAY; nothing anywhere below MICRO.
const T_DISPLAY = 48
const T_TITLE = 36
const T_HEAD = 26
const T_LEAD = 20
const T_BODY = 17
const T_PLAY = 16
const T_SMALL = 15
const T_MICRO = 13

const FONT_DISPLAY = preload("res://assets/fonts/IMFeENrm28P.ttf")
const FONT_ITALIC = preload("res://assets/fonts/IMFeENit28P.ttf")
const FONT_BODY = preload("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf")

## Layout: side margins keep touch targets clear of notches and rounded corners.
const MARGIN = 36
const RAIL_W = 118
const CONTENT = Rect2(150, 88, 1094, 616)

static func font(role: String) -> Font:
	match role:
		"display": return FONT_DISPLAY
		"italic": return FONT_ITALIC
		"bold": return FONT_BOLD
	return FONT_BODY

## The largest size at or below `size` (not below `min_size`) at which `text` fits `width`.
static func fit_size(f: Font, text: String, size: int, width: float, min_size: int = 13) -> int:
	var s = size
	while s > min_size and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 1
	return s

static func alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)
