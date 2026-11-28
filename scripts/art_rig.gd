extends RefCounted
## ArtRig - base of the figure drawing chain (art_rig -> art_units -> art_heroes -> art_bosses).
## Holds the per-figure pose state, the team palette, and the drawing primitives that every
## kind_* / hero_* / boss_* function uses. Figures are drawn in a LOCAL space: origin at the
## feet, +x is "forward" (art mirrors it for the enemy team), -y is up, ~90 units tall.
## Nothing in here touches the simulation; art.gd fills the pose fields from unit state.

const INK = Color("272d2b")
const PAPER = Color("f3ecdb")
const CREAM = Color("faf5e8")
const SAGE = Color("4f8a7a")
const SAGE_L = Color("8fbcab")
const SAGE_D = Color("2f5f55")
const GOLD = Color("dba73f")
const RUST = Color("d76540")
const EMBER = Color("ff9a4d")
const PLUM = Color("5c3b4c")
const PLUM_D = Color("382431")
const BONE = Color("dccfb2")
const ICE = Color("9fd3e6")
const VENOM = Color("7fae4c")
const STEEL = Color("aab4b4")
const STEEL_D = Color("6d7878")

var c                       # ArtCanvas proxy (art_canvas.gd)
var lod = 0              # 0 = full detail, 1 = fewer outlines when the screen is crowded
var low_fx = false
# ---- identity -----------------------------------------------------------------------------
var kind = ""
var team = 0
var rank = 0
var hero_id = -1
var guard = 0.0           # hero shield raised 0..1 (Hero mode)
var boss_kind = ""
var boss = false
var air = false
# ---- pose inputs (art.gd sets these every frame) -------------------------------------------
var tm = 0.0             # animation seconds, offset per unit so crowds do not move in lockstep
var ph = 0.0             # locomotion phase in radians; advances with distance walked (no foot slide)
var mv = 0.0             # 0 idle .. 1 moving
var sw = 0.0             # attack swing: -1 wound back, 0 neutral, +1 fully extended (lands with damage)
var swing = 0.0          # 0..1 strike intensity (weapon trails, flashes)
var charge = 0.0         # 0..1 anticipation amount
var rec = 0.0            # 0..1 progress through the recovery after a strike (0 = not recovering)
var hitf = 0.0           # 0..1 flinch (1 at the moment of impact)
var dead = 0.0           # 0..1 death progress
var spawn_f = 1.0        # 0..1 spawn-in progress
var frozen = false
var phase = ""           # boss phase string
var phase_f = 0.0        # boss phase progress 0..1
var slam_dx = 70.0       # boss: forward distance to the slam point (local units)
var since_slam = 9.0     # boss: seconds since the slam landed
var statuses = 0         # bit 1 slow, bit 2 poison
# ---- palette --------------------------------------------------------------------------------
var ink = INK
var main = SAGE
var trim = CREAM
var skin = PAPER
var light = CREAM
var glow = SAGE_L
var accent = SAGE_L
var flash_k = 0.0
var fade_k = 1.0
# ---- skeleton (filled by skeleton()) -----------------------------------------------------------
var hip = Vector2.ZERO
var sh = Vector2.ZERO
var hd = Vector2.ZERO
var ft_f = Vector2.ZERO
var ft_b = Vector2.ZERO
var kn_f = Vector2.ZERO
var kn_b = Vector2.ZERO
var lean = 0.0
var bob = 0.0
var leg_len = 30.0
# anchors a kind function can set so the generic rank dressing lands in the right place
var a_head = Vector2(0, -80)
var a_sh = Vector2(0, -50)
var a_back = Vector2(-6, -50)
var _fn: Dictionary = {}

func is_enemy() -> bool:
	return team != 0

# ---------------------------------------------------------------------------------------------
# palette
# ---------------------------------------------------------------------------------------------
func fc(col: Color) -> Color:
	## Applies the current hit-flash / fade to a colour (for heroes and bosses with bespoke palettes).
	var r = col.lerp(Color(1.0, 0.96, 0.9), flash_k) if flash_k > 0.0 else col
	if fade_k < 1.0:
		r.a = fade_k
	return r

func set_palette(flash: float = 0.0, fade: float = 1.0):
	flash_k = flash
	fade_k = fade
	ink = INK
	if team == 0:
		main = SAGE
		light = CREAM
		trim = CREAM if rank == 0 else GOLD
		skin = Color("f7eddb")
		glow = SAGE_L
		accent = SAGE_L if rank == 0 else GOLD
	else:
		main = PLUM
		light = BONE
		trim = RUST if rank == 0 else EMBER
		skin = INK
		glow = EMBER
		accent = RUST if rank == 0 else EMBER
	tiered = hero_id < 0 and boss_kind == "" and not boss and TIERED.has(kind)
	if tiered:
		tier_colors()
	if statuses & 1:
		main = main.lerp(ICE, 0.45)
		trim = trim.lerp(ICE, 0.3)
	if statuses & 2:
		main = main.lerp(VENOM, 0.4)
	if frozen:
		main = main.lerp(Color("b9b6c8"), 0.55)
		trim = trim.lerp(Color("d8d6e4"), 0.5)
	if flash > 0.0:
		var w = Color(1.0, 0.96, 0.9)
		ink = ink.lerp(Color("7a4a3e"), flash * 0.7)
		main = main.lerp(w, flash)
		trim = trim.lerp(w, flash)
		mt = mt.lerp(w, flash)
		mt_d = mt_d.lerp(w, flash)
		hot = hot.lerp(w, flash)
		deep = deep.lerp(w, flash)
		skin = skin.lerp(w, flash)
		light = light.lerp(w, flash)
	if fade < 1.0:
		ink.a = fade
		main.a = fade
		trim.a = fade
		skin.a = fade
		light.a = fade
		glow.a = fade
		accent.a = fade
		mt.a = fade
		mt_d.a = fade
		hot.a = fade
		deep.a = fade

func begin(pos: Vector2, dir: float, s: float, rot: float = 0.0, sx: float = 1.0, sy: float = 1.0):
	c.draw_set_transform(pos, rot, Vector2(s * dir * sx, s * sy))

func finish():
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------------------------------------
# primitives
# ---------------------------------------------------------------------------------------------
func ln(a: Vector2, b: Vector2, col: Color, w: float = 3.0):
	c.draw_line(a, b, col, w, true)

func pl(pts, fill: Color, w: float = 2.0):
	## Filled polygon with an ink outline.
	c.draw_colored_polygon(pts, fill)
	if w > 0.0 and lod == 0:
		c.draw_outline(pts, ink, w)

func pf(pts, fill: Color):
	c.draw_colored_polygon(pts, fill)

func dot(p: Vector2, r: float, fill: Color):
	if lod == 0:
		c.draw_circle(p, r + 1.6, ink)
	c.draw_circle(p, r, fill)

func hand(p: Vector2, col: Color = skin):
	if lod == 0:
		c.draw_circle(p, 4.4, ink)
		c.draw_circle(p, 3.0, col if col != ink else PAPER)
	else:
		c.draw_rect(Rect2(p.x - 2.6, p.y - 2.6, 5.2, 5.2), col if col != ink else PAPER)

func limb3(a: Vector2, b: Vector2, d: Vector2, w: float, col: Color):
	## Two-segment limb. The segments overlap slightly at the joint instead of drawing a round cap (cheaper).
	var a2 = b + (b - a) * 0.12
	var b2 = b - (d - b) * 0.12
	if lod == 0:
		c.draw_line(a, a2, ink, w + 3.0, true)
		c.draw_line(b2, d, ink, w + 3.0, true)
	c.draw_line(a, a2, col, w, true)
	c.draw_line(b2, d, col, w, true)

func limb(a: Vector2, b: Vector2, w: float, col: Color):
	if lod == 0:
		c.draw_line(a, b, ink, w + 3.0, true)
	c.draw_line(a, b, col, w, true)

func ik(a: Vector2, b: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d = b - a
	var full = maxf(d.length(), 0.001)
	var dist = clampf(full, 0.001, l1 + l2 - 0.01)
	var x = (dist * dist + l1 * l1 - l2 * l2) / (2.0 * dist)
	var h = sqrt(maxf(0.0, l1 * l1 - x * x))
	var n = d / full
	return a + n * x + Vector2(n.y, -n.x) * h * bend

func arm(from: Vector2, to: Vector2, col: Color, w: float = 4.6, bend: float = -1.0, l1: float = 13.0, l2: float = 13.0) -> Vector2:
	## Two-bone arm; returns the real hand position (clamped to arm reach).
	var d = to - from
	var dist = d.length()
	var reach = l1 + l2 - 0.5
	var h = to
	if dist > reach:
		h = from + d / dist * reach
	limb3(from, ik(from, h, l1, l2, bend), h, w, col)
	return h

func lerp3(rest: float, wind: float, strike: float) -> float:
	## Maps the swing parameter: sw=-1 -> wind, 0 -> rest, +1 -> strike.
	return lerpf(rest, wind, -sw) if sw < 0.0 else lerpf(rest, strike, sw)

func polar(a: Vector2, ang: float, length: float) -> Vector2:
	return a + Vector2.from_angle(ang) * length

func star_pts(center: Vector2, r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
	var p = PackedVector2Array()
	for i in n * 2:
		var r = r_out if i % 2 == 0 else r_in
		p.append(center + Vector2.from_angle(rot + i * PI / n) * r)
	return p

func flame(base: Vector2, h: float, w: float, col: Color, seed_v: float = 0.0):
	## A flickering paper flame, used by torches, dragons, mage staffs.
	var t = tm * 9.0 + seed_v
	var tip = base + Vector2(sin(t) * w * 0.35, -h * (0.9 + 0.15 * sin(t * 1.7)))
	pf([base + Vector2(-w * 0.5, 0), base + Vector2(-w * 0.35, -h * 0.5), tip, base + Vector2(w * 0.4, -h * 0.45), base + Vector2(w * 0.5, 0)], col)

func ribbon(a: Vector2, length: float, segs: int, amp: float, w: float, col: Color, seed_v: float = 0.0, hang: float = 0.0):
	## Streaming cloth: hangs when idle, streams backwards when moving (scarves, tails, capes).
	var d = Vector2(-0.35, 1.0).lerp(Vector2(-1.0, 0.18 + hang), mv).normalized()
	var perp = Vector2(-d.y, d.x)
	var pts = PackedVector2Array()
	for i in segs + 1:
		var k = float(i) / segs
		pts.append(a + d * length * k + perp * sin(tm * 5.0 + i * 0.9 + seed_v) * amp * k)
	if lod == 0:
		c.draw_polyline(pts, ink, w + 3.0, true)
	c.draw_polyline(pts, col, w, true)

func cape(attach: Vector2, length: float, spread: float, col: Color, edge: Color, seed_v: float = 0.0):
	## Tapered cape polygon with a wavy hem. Attach is the nape; it flows behind the figure.
	var d = Vector2(-0.45, 1.0).lerp(Vector2(-1.0, 0.28), clampf(mv + swing * 0.3, 0.0, 1.0)).normalized()
	var perp = Vector2(-d.y, d.x)
	var up = PackedVector2Array()
	var low = PackedVector2Array()
	var n = 5
	for i in n + 1:
		var k = float(i) / n
		var wave = sin(tm * 4.6 + i * 1.1 + seed_v) * (2.0 + 5.0 * k) * (0.5 + mv)
		var a = attach + Vector2(-1, 0) + d * length * k + perp * wave
		up.append(a)
		low.append(a - perp * spread * (0.5 + 0.45 * k))
	c.draw_strip(up, low, col)
	if lod == 0:
		c.draw_polyline(up, ink, 2.0, true)
		c.draw_polyline(low, ink, 2.0, true)
	c.draw_line(up[n], low[n], edge, 3.0, true)

func slash_trail(center: Vector2, radius: float, ang_end: float, span: float, col: Color, w: float = 5.0):
	if swing <= 0.05 or low_fx:
		return
	var a = col
	a.a = 0.55 * swing
	c.draw_arc(center, radius, ang_end - span, ang_end, 10, a, w, true)
	a.a = 0.35 * swing
	c.draw_arc(center, radius - 5.0, ang_end - span * 0.7, ang_end, 8, a, w * 0.6, true)

# ---------------------------------------------------------------------------------------------
# skeleton & standard body parts
# ---------------------------------------------------------------------------------------------
func skeleton(leg: float = 30.0, torso: float = 24.0, head_r: float = 11.0, stride: float = 11.0, crouch: float = 0.0, lean_extra: float = 0.0, hover: float = 0.0):
	leg_len = leg
	bob = absf(cos(ph)) * 2.6 * mv
	lean = mv * 1.5 + sw * 6.0 - hitf * 5.0 + lean_extra
	var sf = lerpf(5.0 + maxf(0.0, sw) * 6.0, sin(ph) * stride, mv)
	var sb = lerpf(-6.0 - maxf(0.0, sw) * 2.0, -sin(ph) * stride, mv)
	var lf = maxf(0.0, cos(ph)) * 6.5 * mv
	var lb = maxf(0.0, -cos(ph)) * 6.5 * mv
	ft_f = Vector2(sf, -lf - hover)
	ft_b = Vector2(sb, -lb - hover)
	var idle = sin(tm * 2.4) * 0.7 * (1.0 - mv)
	hip = Vector2(lean * 0.12 - hitf * 1.5, -leg * 0.93 + crouch - bob - idle - hover)
	sh = hip + Vector2(lean, -torso)
	hd = sh + Vector2(lean * 0.25 + 1.0 - hitf * 3.0 + sin(tm * 0.7) * 0.9 * (1.0 - mv), -(head_r + 1.5) + sin(tm * 2.4 + 0.8) * 0.4)
	var l = leg * 0.5
	kn_f = ik(hip, ft_f, l, l, 1.0)
	kn_b = ik(hip, ft_b, l, l, 1.0)
	a_head = hd + Vector2(0, -head_r)
	a_sh = sh
	a_back = sh + Vector2(-3, 3)

func legs(w: float = 5.6, col: Color = INK):
	var cc = col if col != INK else ink
	for k in 2:
		var back = k == 0
		var ft = ft_b if back else ft_f
		var kn = kn_b if back else kn_f
		c.draw_line(hip, kn + (kn - hip) * 0.1, cc, w, true)
		c.draw_line(kn - (ft - kn) * 0.1, ft, cc, w, true)
		c.draw_line(ft + Vector2(-1.5, 0), ft + Vector2(6.5, 0), cc, w * 0.95, true)

func torso(tw: float, bw: float, col: Color, below: float = 2.0):
	var n = (sh - hip).normalized()
	var p = Vector2(-n.y, n.x)
	var dn = -n * below
	pl([hip - p * bw + dn, hip + p * bw + dn, sh + p * tw, sh - p * tw], col)

func face(r: float = 11.0):
	## Friendly: round paper face with a single ink eye. Enemy: ink hood with glowing eye slits.
	if team == 0:
		dot(hd, r, skin)
		c.draw_circle(hd + Vector2(r * 0.38, -r * 0.1), 1.9, ink)
		c.draw_circle(hd + Vector2(r * 0.3, r * 0.38), 1.3, Color(RUST.r, RUST.g, RUST.b, 0.35 * ink.a))
	else:
		dot(hd, r, ink)
		var e = EMBER if ink.a >= 1.0 else Color(EMBER.r, EMBER.g, EMBER.b, ink.a)
		ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.78, -r * 0.08), e, 2.6)
		ln(hd + Vector2(r * 0.15, r * 0.18), hd + Vector2(r * 0.45, r * 0.2), Color(e.r, e.g, e.b, e.a * 0.6), 1.6)

func horns(center: Vector2, r: float, length: float = 9.0):
	for side in [-1.0, 1.0]:
		var base = center + Vector2(side * r * 0.45 - 1.0, -r * 0.7)
		pl([base + Vector2(-3, 1), base + Vector2(side * length * 0.9 - 2.0, -length * 0.95), base + Vector2(3.5, -1.5)], BONE, 1.6)

# ---------------------------------------------------------------------------------------------
# EVOLUTION KIT. The sixteen player classes (and the Cinder Host's copies of them) each have a hand-designed
# look for every tier (rank 0..4: Recruit, Veteran, Elite, Royal, Mythic). The kind_<name>() functions branch on
# `rank` for outfit, headgear, weapon, mount/machine and silhouette; the helpers below are only shared building
# blocks. League ladder: undyed cloth -> bronze -> steel -> gold and crimson -> starlit indigo and radiant gold.
# Cinder ladder: scrap iron and rust -> glowing seams -> ember plate -> molten crown -> white-hot obsidian.
# Palette vars set by set_palette() for tiered units: main/trim/accent/light, plus
#   mt / mt_d = armour metal and its shade, hot = glow / jewel / ember colour, deep = darkest cloth.
# ---------------------------------------------------------------------------------------------
const TIERED = {"blade": 1, "dagger": 1, "spear": 1, "bow": 1, "shield": 1, "staff": 1, "medic": 1, "bomb": 1, "wings": 1, "robot": 1, "horse": 1, "dragon": 1, "siege": 1, "angel": 1, "golem": 1, "star": 1}
const L_MAIN = [Color("6a9d8c"), Color("4f8a7a"), Color("3b7f8e"), Color("2d5f78"), Color("2b3d6a")]
const L_TRIM = [Color("faf5e8"), Color("c8905a"), Color("dfe6e8"), Color("dba73f"), Color("f5d57a")]
const L_ACC = [Color("8fbcab"), Color("d9a35f"), Color("a6dcec"), Color("c4493f"), Color("ffcf66")]
const L_MT = [Color("c9bfa5"), Color("b5834f"), Color("b8c4c8"), Color("e2b650"), Color("ecc766")]
const L_HOT = [Color("8fbcab"), Color("e0a55a"), Color("7fd0ee"), Color("e0554a"), Color("ffdf7a")]
const L_DEEP = [Color("4a7468"), Color("2f5f55"), Color("2a5666"), Color("1f4358"), Color("1b2745")]
const E_MAIN = [Color("5c3b4c"), Color("6a3a38"), Color("43283a"), Color("311c2a"), Color("1f1119")]
const E_TRIM = [Color("d76540"), Color("f08a3c"), Color("ff9a4d"), Color("ffb347"), Color("ffcf70")]
const E_ACC = [Color("d76540"), Color("e8793c"), Color("ff9a4d"), Color("ffb84f"), Color("ffc65a")]
const E_MT = [Color("756a70"), Color("9b6f55"), Color("6a5a66"), Color("55424f"), Color("382a36")]
const E_HOT = [Color("d76540"), Color("ee7a35"), Color("ff9a4d"), Color("ffb84a"), Color("ffd060")]
const E_DEEP = [Color("382431"), Color("2f1d28"), Color("26151f"), Color("1c0f17"), Color("120a10")]
var tiered = false
var mt = STEEL
var mt_d = STEEL_D
var hot = EMBER
var deep = PLUM_D

func tier_colors():
	## Fills the tier palette (called by set_palette for the sixteen classes only).
	var k = clampi(rank, 0, 4)
	if team == 0:
		main = L_MAIN[k]
		trim = L_TRIM[k]
		accent = L_ACC[k]
		mt = L_MT[k]
		hot = L_HOT[k]
		deep = L_DEEP[k]
		glow = hot if k > 0 else SAGE_L
		light = CREAM if k < 4 else Color("fffaf0")
	else:
		main = E_MAIN[k]
		trim = E_TRIM[k]
		accent = E_ACC[k]
		mt = E_MT[k]
		hot = E_HOT[k]
		deep = E_DEEP[k]
		glow = hot
	mt_d = mt.darkened(0.32)

func pulse(speed: float = 3.0, off: float = 0.0) -> float:
	return 0.5 + 0.5 * sin(tm * speed + off)

func glow_disc(p: Vector2, r: float, col: Color, a: float = 0.25):
	## Magical halo behind jewels, crowns and weapons: a crisp ring with an ink rim, not a translucent fill (a fill turns to grey haze on
	## the light battlefield). `a` only scales the ring. Decorative: skipped under reduced effects and crowd LOD.
	if low_fx or lod > 0:
		return
	var rr = r * 0.85 + sin(tm * 4.0 + p.x) * 0.6
	c.draw_arc(p, rr, 0.0, TAU, 10, Color(ink.r, ink.g, ink.b, 0.45 * ink.a), 3.4, true)
	c.draw_arc(p, rr, 0.0, TAU, 10, Color(col.r, col.g, col.b, clampf(a * 3.2, 0.4, 0.85) * ink.a), 1.8, true)

func gem(p: Vector2, r: float, col: Color):
	dot(p, r, col)
	if lod == 0:
		c.draw_circle(p + Vector2(-r * 0.3, -r * 0.3), maxf(1.0, r * 0.34), Color(1, 1, 1, 0.75 * ink.a))

func star4(p: Vector2, r: float, col: Color, rot: float = 0.0):
	c.draw_colored_polygon(star_pts(p, r, r * 0.38, 4, rot), col)

func motes(center: Vector2, rx: float, ry: float, n: int, col: Color, speed: float = 0.7, size: float = 1.8):
	## Sparkles (League) or embers (Cinder) drifting upward around a point; fade as they rise. Decorative.
	if low_fx or lod > 0:
		return
	for i in n:
		var t = fposmod(tm * speed + float(i) / n, 1.0)
		var q = center + Vector2(sin(i * 2.399 + tm * 0.9) * rx, -t * ry + ry * 0.5)
		var cc = Color(col.r, col.g, col.b, (1.0 - t) * 0.9 * ink.a)
		var sz = size * (1.0 - t * 0.5)
		c.draw_rect(Rect2(q.x - sz, q.y - sz, sz * 2.0, sz * 2.0), cc)

func plume(base: Vector2, length: float, col: Color, w: float = 4.5, seed_v: float = 0.0, curl: float = 1.0):
	## A feather / horsehair plume that arcs up and back; streams when moving, flutters when idle.
	var pts = PackedVector2Array()
	var back = 0.55 + mv * 0.9 + swing * 0.3
	for i in 5:
		var k = float(i) / 4.0
		pts.append(base + Vector2(-length * back * k * k * curl + sin(tm * 5.0 + seed_v + k * 3.0) * 1.5 * k, -length * (1.0 - k * k * 0.35) * k))
	if lod == 0:
		c.draw_polyline(pts, ink, w + 2.6, true)
	c.draw_polyline(pts, col, w, true)

func pauldron(p: Vector2, r: float, col: Color, rim: Color, spikes: int = 0, spike_col: Color = BONE):
	## Shoulder plate with a rim; `spikes` adds jagged Cinder thorns fanned over the top.
	for i in spikes:
		var a = -PI * 0.5 + (i - (spikes - 1) * 0.5) * 0.7
		var d = Vector2.from_angle(a)
		var n = Vector2(-d.y, d.x)
		pf([p + d * r * 0.7 + n * r * 0.32, p + d * (r + 5.0 + r * 0.5), p + d * r * 0.7 - n * r * 0.32], spike_col)
	dot(p, r, col)
	if lod == 0:
		c.draw_arc(p, r * 0.7, -PI * 0.9, -PI * 0.1, 6, rim, 1.8, true)

func crown_pts(p: Vector2, w: float, h: float, n: int, col: Color, w_in: float = 0.0):
	## Zigzag crown / crest; point count and height are what set tiers apart.
	var pts = [p + Vector2(-w, 0)]
	for i in n:
		var k = (float(i) + 0.5) / n
		pts.append(p + Vector2(lerpf(-w, w, k), -h * (1.0 - absf(k - 0.5) * 0.7)))
		if i < n - 1:
			pts.append(p + Vector2(lerpf(-w, w, float(i + 1) / n), -h * 0.38))
	pts.append(p + Vector2(w, 0))
	# fan from a point just above the base (the zigzag is star-shaped from there): far cheaper than ear clipping
	var ctr = p + Vector2(0, -h * 0.08)
	for i in pts.size() - 1:
		c.tri(ctr, pts[i], pts[i + 1], col)
	c.tri(ctr, pts[pts.size() - 1], pts[0], col)
	if lod == 0:
		c.draw_outline(pts, ink, 1.6)

func banner(foot: Vector2, h: float, w: float, col: Color, edge: Color, tail: bool = true):
	## Pole + swallow-tail flag that ripples.
	ln(foot, foot + Vector2(0, -h), ink, 2.6)
	var t = foot + Vector2(0, -h)
	var fl = sin(tm * 6.0 + h) * 2.0 * (0.5 + mv)
	var pts = [t, t + Vector2(w, 1.0 + fl), t + Vector2(w * 0.7, 5.0 + fl), t + Vector2(w, 10.0 + fl * 1.2), t + Vector2(0, 10.0)] if tail else [t, t + Vector2(w, 1.0 + fl), t + Vector2(w, 10.0 + fl * 1.2), t + Vector2(0, 10.0)]
	pl(pts, col, 1.4)
	ln(t + Vector2(1, 1), t + Vector2(1, 9), edge, 2.0)

func ember_seam(a: Vector2, b: Vector2, w: float = 2.4, col: Color = EMBER):
	## A glowing crack that breathes. Cinder armour is lit from inside.
	var q = col.lerp(Color(1.0, 0.95, 0.75), pulse(3.0, a.x * 0.2) * 0.45)
	ln(a, b, Color(q.r, q.g, q.b, q.a * ink.a), w)

func dress_back():
	## Rank >= 2: a cape. Call before drawing the torso.
	if rank >= 2 and hero_id < 0 and not tiered:
		cape(a_back + Vector2(0, -2), 26.0 + rank * 3.0, 15.0, trim if rank >= 3 else main.lerp(trim, 0.35), main if rank >= 3 else trim, float(kind.length()))

func dress_front():
	## Rank >= 3: gold shoulder disc; rank 4: floating crown-star. (Rank 1 = gold trim; 4 = aura in art.gd)
	if tiered:
		return  # the sixteen classes dress themselves per tier (see the evolution kit)
	if rank >= 3 and hero_id < 0:
		c.draw_circle(a_sh + Vector2(1, 1), 6.6, ink)
		c.draw_circle(a_sh + Vector2(1, 1), 5.0, GOLD if team == 0 else EMBER)
		c.draw_circle(a_sh + Vector2(2, 0), 1.8, Color(1, 1, 0.9, ink.a))
	if rank >= 4:
		var p = a_head + Vector2(0, -9 + sin(tm * 3.0) * 2.0)
		c.draw_colored_polygon(star_pts(p, 7.0, 3.0, 5, tm * 1.2), GOLD if team == 0 else EMBER)
	elif rank >= 2:
		var p = a_head + Vector2(0, -2)
		ln(p + Vector2(-1, 0), p + Vector2(-5 - sin(tm * 5.0) * 1.5, -9), trim, 2.6)
		ln(p + Vector2(0, -1), p + Vector2(1.5, -11), trim, 2.6)

func sword(h: Vector2, ang: float, length: float, wd: float, col: Color, serrated: bool = false, guard: Color = GOLD):
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	var base = h + d * 4.0
	var tip = h + d * length
	var pts = [base + n * wd, base + d * (length * 0.45) + n * wd, tip, base + d * (length * 0.45) - n * wd, base - n * wd]
	if serrated:
		pts = [base + n * wd]
		for i in 4:
			var k = (i + 1) * 0.2
			pts.append(base + d * (length * k) + n * (wd + (2.4 if i % 2 == 0 else 0.0)))
		pts.append(tip)
		for i in 4:
			var k = (4 - i) * 0.2
			pts.append(base + d * (length * k) - n * (wd + (2.4 if i % 2 == 1 else 0.0)))
		pts.append(base - n * wd)
	pl(pts, col, 1.6)
	ln(h - n * 4.5, h + n * 4.5, guard if team == 0 else RUST, 3.0)

func fn_for(prefix: String, name: String) -> Callable:
	var key = prefix + name
	if not _fn.has(key):
		_fn[key] = Callable(self, key) if has_method(key) else Callable()
	return _fn[key]

func draw_figure():
	## Dispatch. To add a unit kind: add `func kind_<name>()` in art_units.gd.
	## Heroes: `hero_<id>()` in art_heroes.gd.  Bosses: `boss_<boss_kind>()` in art_bosses.gd.
	if lod >= 2 and boss_kind == "" and hero_id < 0:
		crowd()
		return
	var f: Callable = Callable()
	if boss_kind != "":
		f = fn_for("boss_", boss_kind)
	if f.is_null() and hero_id >= 0:
		f = fn_for("hero_", str(hero_id))
	if f.is_null():
		f = fn_for("kind_", kind)
	if f.is_null():
		f = fn_for("kind_", "blade")
	f.call()

# ---------------------------------------------------------------------------------------------
# crowd level of detail (lod 2): one compact silhouette per class, ~12-20 draw ops, no outlines.
# Used by draw_figure() only when many units are visible; heroes and bosses always use full detail.
# A new unit kind falls back to the generic soldier here, so crowd() needs no update for a new kind
# (add a `match` arm only if the new kind needs a distinct crowd silhouette).
# ---------------------------------------------------------------------------------------------
var _cr_top = Vector2(0, -80)
var _cr_r = 10.0

func _cr_head(p: Vector2, r: float):
	_cr_top = p
	_cr_r = r
	if team == 0:
		c.draw_circle(p, r, skin)
		c.draw_rect(Rect2(p.x + r * 0.3, p.y - 1.6, 2.4, 2.4), ink)
	else:
		c.draw_circle(p, r, ink)
		c.draw_rect(Rect2(p.x + r * 0.2, p.y - 2.0, r * 0.8, 2.6), EMBER)

func _cr_torso(hy: float, h: float, w: float, lean_x: float, col: Color):
	c.quad(Vector2(-w, hy), Vector2(w, hy), Vector2(lean_x + w * 0.8, hy - h), Vector2(lean_x - w * 0.8, hy - h), col)

func _cr_hat(p: Vector2, r: float, tall: float, col: Color):
	c.tri(p + Vector2(-r * 1.1, -r * 0.4), p + Vector2(r * 1.1, -r * 0.4), p + Vector2(-2, -r - tall), col)

func _cr_tier():
	## Crowd LOD: a few flat shapes that still say which tier this is (collar, crest, cape, glow); colours come from the tier palette.
	if rank <= 0 or not tiered:
		return
	var hook = fn_for("crowd_", kind)
	if not hook.is_null():
		hook.call()  # optional per-class crowd hint: func crowd_<kind>() using _cr_top and _cr_r (call _cr_generic() for the shared parts)
		return
	_cr_generic()

func _cr_generic():
	## The shared crowd hint: shoulder pads (Veteran), a cape and a taller crest (Elite), a long cape (Royal), a glow (Mythic).
	var t = _cr_top
	var r = _cr_r
	if rank >= 2:
		var cl = 22.0 if rank == 2 else 34.0
		c.quad(t + Vector2(-r * 0.5, r), t + Vector2(r * 0.3, r), t + Vector2(-r * 0.1, r + cl), t + Vector2(-r * 2.1, r + cl - 4.0), deep)
		c.draw_line(t + Vector2(-r * 0.1, r + cl), t + Vector2(-r * 2.1, r + cl - 4.0), trim, 2.0)
	c.draw_rect(Rect2(t.x - r * 0.8, t.y + r * 0.85, r * 1.6, 2.8), trim)
	c.draw_rect(Rect2(t.x - r * 1.25, t.y + r * 0.7, r * 0.9, 5.0), mt)
	c.draw_rect(Rect2(t.x + r * 0.3, t.y + r * 0.7, r * 0.9, 5.0), mt)
	if rank >= 2:
		c.tri(t + Vector2(-r * 0.7, -r * 0.6), t + Vector2(r * 0.7, -r * 0.6), t + Vector2(-1.0, -r - 4.0 - 3.2 * rank), accent)
	if rank >= 4:
		c.draw_circle(t + Vector2(0, -r - 16.0), 4.0, hot)

func crowd():
	var bobv = absf(cos(ph)) * 2.0 * mv
	var st = sin(ph) * 9.0 * mv
	var lean_x = sw * 5.0 + mv * 1.5 - hitf * 4.0
	var hy = -26.0 - bobv
	var e = team != 0
	var wpn = INK if not e else STEEL
	match kind:
		"horse":
			var gp = ph * 0.75
			var b = sin(gp * 2.0) * 2.0 * mv
			var coat = light if not e else PLUM_D
			c.draw_line(Vector2(-18, -24 + b), Vector2(-18 + sin(gp) * 13.0 * mv, 0), ink, 4.0)
			c.draw_line(Vector2(20, -24 + b), Vector2(20 - sin(gp) * 13.0 * mv, 0), ink, 4.0)
			c.quad(Vector2(-27, -44 + b), Vector2(28, -46 + b), Vector2(28, -24 + b), Vector2(-27, -26 + b), coat)
			c.quad(Vector2(18, -46 + b), Vector2(30, -48 + b), Vector2(46, -68 + b), Vector2(36, -70 + b), coat)
			c.quad(Vector2(36, -70 + b), Vector2(54, -64 + b), Vector2(53, -58 + b), Vector2(40, -60 + b), coat)
			c.draw_line(Vector2(-27, -40 + b), Vector2(-40, -26 + b), accent, 4.0)
			_cr_torso(-46 + b, 20.0, 5.5, lean_x, main)
			_cr_head(Vector2(lean_x + 1.5, -78 + b), 8.5)
			c.draw_line(Vector2(10, -56 + b), Vector2(70 + sw * 8.0, -58 + b), wpn, 2.6)
		"wings":
			var fl = sin(tm * 3.2) * 3.0
			c.quad(Vector2(0, -98 + fl), Vector2(24, -70 + fl), Vector2(0, -50 + fl), Vector2(-26, -72 + fl), main)
			c.quad(Vector2(0, -98 + fl), Vector2(24, -70 + fl), Vector2(0, -72 + fl), Vector2(-26, -72 + fl), light)
			c.draw_line(Vector2(0, -50 + fl), Vector2(0, -34 + fl), light, 1.4)
			_cr_torso(-18 + fl, 15.0, 5.0, 0.0, main)
			c.draw_line(Vector2(0, -18 + fl), Vector2(2, -2 + fl), ink, 4.0)
			_cr_head(Vector2(1.5, -44 + fl), 8.5)
			c.draw_line(Vector2(4, -30 + fl), Vector2(26 + sw * 8.0, -36 + fl), wpn, 2.4)
			c.draw_line(Vector2(0, -50 + fl), Vector2(-40, -34 + fl), accent, 2.4)
		"dragon":
			var hv = sin(tm * 2.6) * 3.0
			var wa = sin(tm * 6.5) * 22.0
			var dc = main if not tiered else (main if not e else main.lightened(0.12))
			c.draw_line(Vector2(-58, -14 + hv), Vector2(-24, -38 + hv), dc, 6.0)
			c.draw_line(Vector2(-24, -38 + hv), Vector2(6, -58 + hv), dc, 14.0)
			c.draw_line(Vector2(6, -58 + hv), Vector2(21, -86 + hv), dc, 9.0)
			c.quad(Vector2(2, -60 + hv), Vector2(40, -66 + hv - wa), Vector2(30, -40 + hv - wa * 0.5), Vector2(-14, -52 + hv), dc.darkened(0.2))
			c.draw_rect(Rect2(20, -90 + hv, 14, 7), dc)
			_cr_top = Vector2(27, -87 + hv)
			_cr_r = 7.0
			c.draw_rect(Rect2(26, -89 + hv, 3, 3), EMBER if e else CREAM)
			if rec > 0.0 and rec < 0.8:
				c.tri(Vector2(34, -85 + hv), Vector2(80, -92 + hv), Vector2(80, -76 + hv), RUST)
		"siege":
			var wood = Color("a8805a") if not e else PLUM_D
			c.quad(Vector2(-34, -31), Vector2(34, -31), Vector2(30, -13), Vector2(-34, -15), wood)
			c.draw_circle(Vector2(-21, -13), 12.0, ink)
			c.draw_circle(Vector2(23, -13), 12.0, ink)
			c.draw_circle(Vector2(-21, -13), 4.0, accent)
			c.draw_circle(Vector2(23, -13), 4.0, accent)
			var ang = lerp3(2.55, 2.95, 5.18)
			if rec > 0.0:
				ang = lerpf(5.18, 2.55 + TAU, clampf(rec, 0.0, 1.0))
			c.draw_line(Vector2(0, -50) - Vector2.from_angle(ang) * 14.0, Vector2(0, -50) + Vector2.from_angle(ang) * 48.0, wood.darkened(0.3), 5.0)
			c.draw_circle(Vector2(-44, -28), 6.5, skin if not e else ink)
			_cr_top = Vector2(0, -56)
			_cr_r = 7.0
		"golem":
			var rk = Color("b7b09c") if not e else Color("463540")
			var sway = sin(ph) * 2.0 * mv
			c.draw_line(Vector2(-12, -26), Vector2(-12 + st * 0.4, 0), rk.darkened(0.2), 14.0)
			c.draw_line(Vector2(12, -26), Vector2(12 - st * 0.4, 0), rk, 14.0)
			c.quad(Vector2(-25 + sway, -26), Vector2(25 + sway, -26), Vector2(22 + sway, -70), Vector2(-22 + sway, -70), rk)
			var fy = lerp3(-26.0, -104.0, -8.0)
			c.draw_circle(Vector2(lerp3(26.0, 8.0, 38.0), fy), 10.0, rk)
			c.draw_circle(Vector2(-26, -30), 10.0, rk.darkened(0.2))
			c.quad(Vector2(-9 + sway, -70), Vector2(11 + sway, -70), Vector2(9 + sway, -86), Vector2(-7 + sway, -86), rk)
			c.draw_rect(Rect2(sway + 2.0, -80.0, 9.0, 3.0), accent if not e else EMBER)
			_cr_top = Vector2(sway + 4.0, -82.0)
			_cr_r = 9.0
		"angel":
			var hv2 = sin(tm * 2.8) * 3.5 - 16.0
			var fa = sin(tm * 3.4) * 14.0
			var wc = light if not e else Color("43303f")
			c.tri(Vector2(-2, -58 + hv2), Vector2(-48, -86 + hv2 + fa), Vector2(-40, -40 + hv2), wc)
			c.tri(Vector2(-8, -50 + hv2), Vector2(8, -50 + hv2), Vector2(0, -6 + hv2 * 0.5), main if not e else PLUM_D)
			c.draw_circle(Vector2(0, -72 + hv2), 8.5, skin if not e else ink)
			c.draw_circle(Vector2(0, -87 + hv2), 3.4, GOLD if not e else RUST)
			_cr_top = Vector2(0, -72 + hv2)
			_cr_r = 8.5
			c.draw_line(Vector2(15, -34 + hv2), Vector2(24 + sw * 8.0, -96 + hv2), GOLD if not e else RUST, 2.6)
		"robot":
			var bd = STEEL if not e else PLUM_D
			c.draw_line(Vector2(-8, -24), Vector2(-8 + st * 0.5, 0), STEEL_D, 8.0)
			c.draw_line(Vector2(8, -24), Vector2(8 - st * 0.5, 0), STEEL_D, 8.0)
			c.quad(Vector2(-17, -24), Vector2(17, -24), Vector2(17, -58), Vector2(-17, -58), bd)
			c.draw_rect(Rect2(-8, -48, 16, 12), main if not e else RUST)
			c.draw_rect(Rect2(-10, -72, 20, 14), bd)
			c.draw_rect(Rect2(1, -66, 9, 4), CREAM if not e else EMBER)
			_cr_top = Vector2(0, -65)
			_cr_r = 9.0
			var rc = 7.0 * (1.0 - rec) if rec > 0.0 else 0.0
			c.draw_line(Vector2(8, -48), Vector2(38 - rc, -60), STEEL_D, 8.0)
		"star":
			var hv3 = -5.0 + sin(tm * 2.2) * 2.5
			var rb = SAGE_D if not e else PLUM_D
			c.quad(Vector2(-9, -50 + hv3), Vector2(9, -50 + hv3), Vector2(20, 0), Vector2(-20, 0), rb)
			_cr_head(Vector2(1.5, -62 + hv3), 10.0)
			c.draw_line(Vector2(16, -22), Vector2(20, -92), Color("a8805a"), 3.0)
			c.draw_circle(Vector2(20, -95), 6.0, GOLD if not e else RUST)
			c.draw_circle(Vector2(0, -78 + hv3), 3.0, EMBER if e else GOLD)
		_:
			_cr_humanoid(hy, st, lean_x, wpn)
	_cr_tier()

func _cr_humanoid(hy: float, st: float, lean_x: float, wpn: Color):
	var wide = 9.0 if kind != "shield" and kind != "bomb" else 12.0
	var h = 22.0
	if kind == "spear" or kind == "bow": hy -= 3.0
	if kind == "blade": hy += 3.0
	var hd2 = Vector2(lean_x * 0.4 + 1.5, hy - h - 11.0)
	if kind == "staff":
		c.tri(Vector2(-16, 0), Vector2(16, 0), Vector2(lean_x, hy - h), main)
	else:
		c.draw_line(Vector2(0, hy), Vector2(-st - 3.0, 0), ink, 5.0)
		c.draw_line(Vector2(0, hy), Vector2(st + 3.0, 0), ink, 5.0)
	_cr_torso(hy, h, wide * 0.8, lean_x, light if kind == "medic" and team == 0 else main)
	_cr_head(hd2, 10.5 if kind != "blade" else 11.0)
	var hand_p = Vector2(lean_x + 6.0, hy - h + 4.0)
	match kind:
		"blade":
			c.draw_line(hand_p, hand_p + Vector2.from_angle(lerp3(-1.1, -2.45, 0.7)) * 34.0, wpn, 3.0)
			if team == 0: _cr_hat(hd2, 11.0, 6.0, light)
		"dagger":
			c.draw_line(hand_p, hand_p + Vector2.from_angle(lerp3(-0.3, -2.2, 0.2)) * 18.0, wpn, 2.6)
			c.draw_line(hd2 + Vector2(-8, 4), hd2 + Vector2(-30, 8.0 + sin(tm * 5.0) * 3.0), accent, 3.0)
		"spear":
			var d = Vector2.from_angle(lerp3(-0.3, -0.14, -0.03))
			var g = Vector2(lean_x + 9.0, hy - h + 6.0) + d * lerp3(0.0, -11.0, 15.0)
			c.draw_line(g - d * 32.0, g + d * 50.0, Color("a8805a"), 2.8)
			c.tri(g + d * 40.0 + Vector2(-d.y, d.x) * 3.5, g + d * 62.0, g + d * 40.0 - Vector2(-d.y, d.x) * 3.5, STEEL)
			_cr_hat(hd2, 10.5, 2.0, main if team == 0 else PLUM_D)
		"bow":
			var dr = clampf(-sw, 0.0, 1.0)
			var bx = lean_x + 20.0
			var wood = Color("9a7650") if team == 0 else BONE
			c.draw_line(Vector2(bx - 8, hy - h - 14.0), Vector2(bx, hy - h + 4.0), wood, 2.8)
			c.draw_line(Vector2(bx, hy - h + 4.0), Vector2(bx - 8, hy - h + 22.0), wood, 2.8)
			c.draw_line(Vector2(bx - 8, hy - h - 14.0), Vector2(bx - 8 - dr * 10.0, hy - h + 4.0), CREAM, 1.0)
			c.draw_line(Vector2(bx - 8 - dr * 10.0, hy - h + 4.0), Vector2(bx - 8, hy - h + 22.0), CREAM, 1.0)
		"shield":
			var sx = lean_x + 14.0 + maxf(sw, 0.0) * 8.0
			c.quad(Vector2(sx - 12, hy - h - 12.0), Vector2(sx + 12, hy - h - 12.0), Vector2(sx + 12, hy - h + 22.0), Vector2(sx - 12, hy - h + 22.0), main if team == 0 else PLUM_D)
			c.draw_line(Vector2(sx, hy - h - 10.0), Vector2(sx, hy - h + 20.0), trim, 3.0)
		"staff":
			var d3 = Vector2.from_angle(lerp3(-1.5, -2.0, -0.55))
			var h3 = Vector2(lean_x + 15.0, hy - h + 6.0)
			c.draw_line(h3 - d3 * 26.0, h3 + d3 * 46.0, Color("a8805a"), 3.0)
			c.draw_circle(h3 + d3 * 48.0, 6.0 + charge * 3.0, glow if team == 0 else EMBER)
			_cr_hat(hd2, 11.0, 20.0, main if team == 0 else PLUM_D)
		"medic":
			c.draw_rect(Rect2(lean_x + 2.0, hy - h + 6.0, 3.0, 11.0), RUST if team == 0 else VENOM)
			c.draw_rect(Rect2(lean_x - 2.0, hy - h + 10.0, 11.0, 3.0), RUST if team == 0 else VENOM)
			if team != 0:
				c.tri(hd2 + Vector2(4, -3), hd2 + Vector2(22, 4), hd2 + Vector2(6, 5), BONE)
		"bomb":
			if not (rec > 0.0 and rec < 0.55):
				var bp = Vector2(lean_x + 20.0 + maxf(sw, 0.0) * 6.0, hy - h + minf(sw, 0.0) * -12.0 - 8.0)
				c.draw_circle(bp, 10.0, ink if team == 0 else PLUM_D)
				c.draw_rect(Rect2(bp.x + 1.0 + sin(tm * 20.0), bp.y - 16.0, 4, 4), EMBER)
	if team != 0 and kind != "medic":
		c.tri(hd2 + Vector2(-7, -8), hd2 + Vector2(-12, -16), hd2 + Vector2(-2, -10), BONE)
		c.tri(hd2 + Vector2(3, -9), hd2 + Vector2(8, -17), hd2 + Vector2(9, -7), BONE)
