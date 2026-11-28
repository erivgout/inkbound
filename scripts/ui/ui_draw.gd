extends "res://scripts/art_canvas.gd"
## UIDraw: the paper-object shapes of the interface, drawn on top of the art canvas proxy (cheap primitives only).
## A control makes one (`var d = UIDraw.new(); d.item = self`) and calls these from its _draw().
## Corner masks for snip(): TL = 1, TR = 2, BR = 4, BL = 8.
const TL = 1
const TR = 2
const BR = 4
const BL = 8
const SNIP_DIAG = 5   # top-left and bottom-right: the signature cut of every slip

func _corner_pts(r: Rect2, c: float, mask: int) -> PackedVector2Array:
	var x0 = r.position.x
	var y0 = r.position.y
	var x1 = r.end.x
	var y1 = r.end.y
	var p = PackedVector2Array()
	if mask & TL:
		p.append(Vector2(x0, y0 + c))
		p.append(Vector2(x0 + c, y0))
	else:
		p.append(Vector2(x0, y0))
	if mask & TR:
		p.append(Vector2(x1 - c, y0))
		p.append(Vector2(x1, y0 + c))
	else:
		p.append(Vector2(x1, y0))
	if mask & BR:
		p.append(Vector2(x1, y1 - c))
		p.append(Vector2(x1 - c, y1))
	else:
		p.append(Vector2(x1, y1))
	if mask & BL:
		p.append(Vector2(x0 + c, y1))
		p.append(Vector2(x0, y1 - c))
	else:
		p.append(Vector2(x0, y1))
	return p

## A rectangle with diagonal snips on the corners in `mask`, filled with rects and triangles only.
func snip(r: Rect2, c: float, col: Color, mask: int = SNIP_DIAG):
	c = minf(c, minf(r.size.x, r.size.y) * 0.5)
	var x0 = r.position.x
	var y0 = r.position.y
	var x1 = r.end.x
	var y1 = r.end.y
	item.draw_rect(Rect2(x0, y0 + c, r.size.x, r.size.y - 2.0 * c), col)
	var lx = x0 + (c if mask & TL else 0.0)
	var rx = x1 - (c if mask & TR else 0.0)
	item.draw_rect(Rect2(lx, y0, rx - lx, c), col)
	lx = x0 + (c if mask & BL else 0.0)
	rx = x1 - (c if mask & BR else 0.0)
	item.draw_rect(Rect2(lx, y1 - c, rx - lx, c), col)
	if mask & TL: tri(Vector2(x0, y0 + c), Vector2(x0 + c, y0), Vector2(x0 + c, y0 + c), col)
	if mask & TR: tri(Vector2(x1 - c, y0), Vector2(x1, y0 + c), Vector2(x1 - c, y0 + c), col)
	if mask & BR: tri(Vector2(x1, y1 - c), Vector2(x1 - c, y1), Vector2(x1 - c, y1 - c), col)
	if mask & BL: tri(Vector2(x0 + c, y1), Vector2(x0, y1 - c), Vector2(x0 + c, y1 - c), col)

func snip_outline(r: Rect2, c: float, col: Color, w: float = 2.0, mask: int = SNIP_DIAG):
	c = minf(c, minf(r.size.x, r.size.y) * 0.5)
	var p = _corner_pts(r, c, mask)
	var n = p.size()
	for i in n:
		item.draw_line(p[i], p[(i + 1) % n], col, w)
	# close the pixel gap at the joins
	for i in n:
		item.draw_rect(Rect2(p[i] - Vector2(w, w) * 0.5, Vector2(w, w)), col)

## Hard offset shadow: the same cut-out, laid under the object and nudged down and right.
func shadow(r: Rect2, c: float, off: float, col: Color = Color(0.05, 0.08, 0.12, 0.42), mask: int = SNIP_DIAG):
	if off <= 0.0: return
	snip(Rect2(r.position + Vector2(off, off * 1.1), r.size), c, col, mask)

## Diagonal hatching clipped to a rect (locked / disabled / cooling down).
func hatch(r: Rect2, col: Color, gap: float = 9.0, w: float = 1.5):
	var x0 = r.position.x
	var y0 = r.position.y
	var x1 = r.end.x
	var y1 = r.end.y
	var k = x0 - r.size.y
	while k < x1:
		# line from (k, y1) up to (k + h, y0), clipped to the rect on x
		var ax = k
		var ay = y1
		var bx = k + r.size.y
		var by = y0
		if ax < x0:
			ay = y1 - (x0 - ax)
			ax = x0
		if bx > x1:
			by = y0 + (bx - x1)
			bx = x1
		if ax < bx - 0.5:
			item.draw_line(Vector2(ax, ay), Vector2(bx, by), col, w)
		k += gap

func stitch(r: Rect2, col: Color, w: float = 2.0, dash: float = 7.0, gap: float = 5.0):
	var x0 = r.position.x
	var y0 = r.position.y
	var x1 = r.end.x
	var y1 = r.end.y
	for e in [[Vector2(x0, y0), Vector2(x1, y0)], [Vector2(x1, y0), Vector2(x1, y1)], [Vector2(x1, y1), Vector2(x0, y1)], [Vector2(x0, y1), Vector2(x0, y0)]]:
		item.draw_dashed_line(e[0], e[1], col, w, dash)

## A few paper fibres and specks so a big surface is not a flat fill. Deterministic from `seed_value`.
func grain(r: Rect2, seed_value: int, col: Color, count: int = 14):
	var s = seed_value * 7919 + 13
	for i in count:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var fx = float(s % 1000) / 1000.0
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var fy = float(s % 1000) / 1000.0
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var len_value = 4.0 + float(s % 9)
		var p = r.position + Vector2(fx * r.size.x, fy * r.size.y)
		item.draw_line(p, p + Vector2(len_value, len_value * 0.3 * (1.0 if s % 2 == 0 else -1.0)), col, 1.0)

## Tag: a hang-tag with a cut left end and a punched hole.
func tag(r: Rect2, col: Color, edge: Color, hole_col: Color):
	var c = minf(r.size.y * 0.5, 16.0)
	snip(r, c, col, TL | BL)
	snip_outline(r, c, edge, 2.0, TL | BL)
	circle_ring(Vector2(r.position.x + c + 2.0, r.position.y + r.size.y * 0.5), 3.5, hole_col, edge)

func circle_ring(p: Vector2, rad: float, fill: Color, edge: Color, w: float = 2.0):
	draw_circle(p, rad, fill)
	item.draw_arc(p, rad, 0.0, TAU, 20, edge, w)

## Swallow-tail ribbon (section banners, bookmarks).
func ribbon(r: Rect2, col: Color, edge: Color, notch: float = 12.0):
	var x0 = r.position.x
	var y0 = r.position.y
	var x1 = r.end.x
	var y1 = r.end.y
	var ym = (y0 + y1) * 0.5
	item.draw_rect(Rect2(x0, y0, r.size.x - notch, r.size.y), col)
	quad(Vector2(x1 - notch, y0), Vector2(x1, y0), Vector2(x1 - notch, ym), Vector2(x1 - notch, ym), col)
	quad(Vector2(x1 - notch, ym), Vector2(x1 - notch, ym), Vector2(x1, y1), Vector2(x1 - notch, y1), col)
	item.draw_line(Vector2(x0, y0), Vector2(x1, y0), edge, 2.0)
	item.draw_line(Vector2(x0, y1), Vector2(x1, y1), edge, 2.0)
	item.draw_line(Vector2(x0, y0), Vector2(x0, y1), edge, 2.0)
	item.draw_line(Vector2(x1, y0), Vector2(x1 - notch, ym), edge, 2.0)
	item.draw_line(Vector2(x1 - notch, ym), Vector2(x1, y1), edge, 2.0)

## Wax seal: a round blob with a scalloped rim, a pressed ring and a highlight.
func seal(center: Vector2, rad: float, col: Color, edge: Color, press: float = 0.0):
	var lobes = 11
	for i in lobes:
		var a = TAU * float(i) / lobes + 0.2
		draw_circle(center + Vector2.from_angle(a) * rad * 0.86, rad * 0.24, col)
	draw_circle(center, rad * 0.9, col)
	item.draw_arc(center, rad * 0.68, 0.0, TAU, 20, edge, 2.0)
	item.draw_arc(center + Vector2(-rad * 0.05, -rad * 0.05), rad * 0.95, 3.4, 4.7, 8, col.lightened(0.35), 2.0)

func text(font: Font, s: String, pos: Vector2, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0):
	## Baseline-positioned text. `pos` is the TOP-left of the line box, as with a Label.
	var asc = font.get_ascent(size)
	item.draw_string(font, Vector2(pos.x, pos.y + asc), s, align, width, size, col)

func text_outlined(font: Font, s: String, pos: Vector2, size: int, col: Color, outline: Color, ow: int = 4, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0):
	var asc = font.get_ascent(size)
	item.draw_string_outline(font, Vector2(pos.x, pos.y + asc), s, align, width, size, ow, outline)
	item.draw_string(font, Vector2(pos.x, pos.y + asc), s, align, width, size, col)
