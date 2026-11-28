extends RefCounted
## ArtCanvas - a drop-in replacement for the CanvasItem draw_* calls that is 10-50x cheaper per call.
## Profiling showed draw_colored_polygon / draw_polyline / draw_circle cost 55-140 us each (the engine builds
## GPU buffers per command) while draw_line / draw_rect / draw_primitive cost ~1 us. Everything here is built
## from those cheap primitives: convex polygons become fans of quads, concave ones are ear-clipped, circles
## are small convex polygons built as quad fans (no overlap, so translucent circles blend evenly), arcs and polylines are
## line segments. art.gd, ArtRig and ArtFx all draw through one of these (`c` / `cv`).
## Use draw_strip(top, bottom, col) for ribbons / x-monotone shapes (exact, no triangulation).

var item: CanvasItem
var fast = false
var _p3 = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _c3 = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
var _p4 = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _c4 = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
var _uv = PackedVector2Array()

func tri(a: Vector2, b: Vector2, c: Vector2, col: Color):
	_p3[0] = a
	_p3[1] = b
	_p3[2] = c
	_c3[0] = col
	_c3[1] = col
	_c3[2] = col
	item.draw_primitive(_p3, _c3, _uv)

func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color):
	_p4[0] = a
	_p4[1] = b
	_p4[2] = c
	_p4[3] = d
	_c4[0] = col
	_c4[1] = col
	_c4[2] = col
	_c4[3] = col
	item.draw_primitive(_p4, _c4, _uv)

func draw_line(a: Vector2, b: Vector2, col: Color, w: float = -1.0, aa: bool = false):
	item.draw_line(a, b, col, w, aa and not fast)

func draw_rect(r: Rect2, col: Color, filled: bool = true, w: float = -1.0):
	item.draw_rect(r, col, filled, w)

func draw_set_transform(pos: Vector2, rot: float = 0.0, scl: Vector2 = Vector2.ONE):
	item.draw_set_transform(pos, rot, scl)

var _unit = {}

func _unit_pts(n: int) -> PackedVector2Array:
	if not _unit.has(n):
		var a = PackedVector2Array()
		for i in n:
			a.append(Vector2.from_angle(0.3 + i * TAU / n))
		_unit[n] = a
	return _unit[n]

func draw_circle(p: Vector2, r: float, col: Color):
	## Convex polygon (6 / 8 / 12 / 20 sides by size) as a fan of quads from vertex 0: no overlap, so
	## translucent circles blend evenly.
	if r <= 1.3:
		item.draw_rect(Rect2(p.x - r, p.y - r, r * 2.0, r * 2.0), col)
		return
	var n = 6 if r < 3.6 else (8 if r < 6.5 else (12 if r < 13.5 else 20))
	var rr = r * (1.1 if n == 6 else (1.06 if n == 8 else (1.03 if n == 12 else 1.01)))
	var u = _unit_pts(n)
	var p0 = p + u[0] * rr
	var i = 1
	while i + 2 < n:
		quad(p0, p + u[i] * rr, p + u[i + 1] * rr, p + u[i + 2] * rr, col)
		i += 2

func draw_arc(center: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float = -1.0, aa: bool = false):
	var segs = clampi(n, 4, 14)
	var prev = center + Vector2.from_angle(a0) * r
	for i in range(1, segs + 1):
		var cur = center + Vector2.from_angle(lerpf(a0, a1, float(i) / segs)) * r
		item.draw_line(prev, cur, col, w, aa and not fast)
		prev = cur

func draw_polyline(pts, col: Color, w: float = -1.0, aa: bool = false):
	var n = pts.size()
	for i in range(1, n):
		item.draw_line(pts[i - 1], pts[i], col, w, aa and not fast)

func draw_strip(top, bottom, col: Color):
	## Exact fill between two matching polylines (ribbons, capes, x-monotone hills).
	for i in range(1, top.size()):
		quad(top[i - 1], top[i], bottom[i], bottom[i - 1], col)

func draw_outline(pts, col: Color, w: float):
	var n = pts.size()
	var prev = pts[n - 1]
	for i in n:
		var cur = pts[i]
		item.draw_line(prev, cur, col, w, not fast)
		prev = cur

func draw_colored_polygon(pts, col: Color):
	var n = pts.size()
	if n < 3:
		return
	if n == 3:
		tri(pts[0], pts[1], pts[2], col)
		return
	if n == 4:
		quad(pts[0], pts[1], pts[2], pts[3], col)
		return
	var sgn = 0.0
	var convex = true
	var a = pts[n - 2]
	var b = pts[n - 1]
	for i in n:
		var c2 = pts[i]
		var cr = (b.x - a.x) * (c2.y - b.y) - (b.y - a.y) * (c2.x - b.x)
		if cr > 0.001:
			if sgn < 0.0:
				convex = false
				break
			sgn = 1.0
		elif cr < -0.001:
			if sgn > 0.0:
				convex = false
				break
			sgn = -1.0
		a = b
		b = c2
	if convex:
		var p0 = pts[0]
		var i2 = 1
		while i2 + 2 < n:
			quad(p0, pts[i2], pts[i2 + 1], pts[i2 + 2], col)
			i2 += 2
		if i2 + 1 < n:
			tri(p0, pts[i2], pts[i2 + 1], col)
		return
	# concave: if the vertices wind monotonically around their average (stars, flames, fans) a centre fan is exact
	var cen = Vector2.ZERO
	for p in pts:
		cen += p
	cen /= n
	var star_ok = true
	var prev = pts[n - 1] - cen
	var sg = 0.0
	for i in n:
		var cur = pts[i] - cen
		var cr2 = prev.x * cur.y - prev.y * cur.x
		if cr2 > 0.0001:
			if sg < 0.0:
				star_ok = false
				break
			sg = 1.0
		elif cr2 < -0.0001:
			if sg > 0.0:
				star_ok = false
				break
			sg = -1.0
		prev = cur
	if star_ok:
		# fan around the centre; adjacent triangles are paired into quads (same pixels, half the commands)
		var i3 = 0
		var pp = pts[n - 1]
		while i3 + 1 < n:
			quad(cen, pp, pts[i3], pts[i3 + 1], col)
			pp = pts[i3 + 1]
			i3 += 2
		if i3 < n:
			tri(cen, pp, pts[i3], col)
		return
	_ear_clip(pts, col)

var ear_calls = 0   # diagnostic: concave polygons that needed ear clipping (the slow path)

func _ear_clip(pts, col: Color):
	ear_calls += 1
	var n = pts.size()
	var area = 0.0
	for i in n:
		var a = pts[i]
		var b = pts[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var orient = 1.0 if area > 0.0 else -1.0
	var idx: Array = []
	for i in n:
		idx.append(i)
	var guard = 0
	while idx.size() > 3 and guard < 40:
		guard += 1
		var m = idx.size()
		var clipped = false
		for k in m:
			var ia = idx[(k + m - 1) % m]
			var ib = idx[k]
			var ic = idx[(k + 1) % m]
			var a = pts[ia]
			var b = pts[ib]
			var c2 = pts[ic]
			var cr = (b.x - a.x) * (c2.y - b.y) - (b.y - a.y) * (c2.x - b.x)
			if cr * orient <= 0.0:
				continue
			var inside = false
			for j in m:
				var ij = idx[j]
				if ij == ia or ij == ib or ij == ic:
					continue
				var p = pts[ij]
				var d1 = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
				var d2 = (c2.x - b.x) * (p.y - b.y) - (c2.y - b.y) * (p.x - b.x)
				var d3 = (a.x - c2.x) * (p.y - c2.y) - (a.y - c2.y) * (p.x - c2.x)
				if d1 * orient >= 0.0 and d2 * orient >= 0.0 and d3 * orient >= 0.0:
					inside = true
					break
			if inside:
				continue
			tri(a, b, c2, col)
			idx.remove_at(k)
			clipped = true
			break
		if not clipped:
			break
	if idx.size() >= 3:
		var p0 = pts[idx[0]]
		for k in range(1, idx.size() - 1):
			tri(p0, pts[idx[k]], pts[idx[k + 1]], col)
