extends "res://scripts/art_heroes.gd"
## Boss figures. A unit is drawn by `boss_<boss_kind>()` when it has a boss_kind (art.gd sets
## boss_kind = "gatekeeper" for units with gatekeeper=true, otherwise unit.boss_kind or "generic" for any
## other `boss` unit). Local space is the same as other figures; art.gd scales bosses up (see BOSS_SCALE).
## Phase fields the boss reads: phase ("shield"/"windup"/"exposed"), phase_f (0..1 progress through the
## phase), since_slam (seconds since the slam landed), slam_dx (forward distance to the slam point).

func _door(center: Vector2, w: float, h: float, wood: Color, band: Color, knock: Color, cracked: bool, squash: float = 1.0):
	var hw = w * 0.5 * squash
	var top = center.y - h * 0.5
	var bot = center.y + h * 0.5
	pl([Vector2(center.x - hw, bot), Vector2(center.x - hw, top + 12), Vector2(center.x - hw * 0.6, top + 2), Vector2(center.x, top - 3), Vector2(center.x + hw * 0.6, top + 2), Vector2(center.x + hw, top + 12), Vector2(center.x + hw, bot)], wood, 3.0)
	for yy in [0.22, 0.52, 0.82]:
		var y = lerpf(top, bot, yy)
		ln(Vector2(center.x - hw, y), Vector2(center.x + hw, y), band, 5.0)
		c.draw_circle(Vector2(center.x - hw * 0.7, y), 1.8, ink)
		c.draw_circle(Vector2(center.x + hw * 0.7, y), 1.8, ink)
	ln(Vector2(center.x, top), Vector2(center.x, bot), ink, 1.6)
	c.draw_arc(Vector2(center.x + hw * 0.35, center.y - 2), 5.5 * squash, 0, TAU, 12, ink, 3.6, true)
	c.draw_arc(Vector2(center.x + hw * 0.35, center.y - 2), 5.5 * squash, 0, TAU, 12, knock, 1.8, true)
	if cracked:
		ln(Vector2(center.x - hw * 0.5, top + 8), Vector2(center.x, center.y - 8), RUST, 2.4)
		ln(Vector2(center.x, center.y - 8), Vector2(center.x - hw * 0.4, center.y + 10), RUST, 2.4)

func boss_gatekeeper():
	var iron = fc(Color("4d3b49"))
	var iron_l = fc(Color("6e5869"))
	var plate = fc(Color("85748a"))
	var wood = fc(Color("8a6a4b"))
	var core_a = 0.5 + 0.5 * sin(tm * 6.0)
	var hot = fc(Color("ff7a3d")).lerp(fc(Color("ffe08a")), core_a * 0.6)
	var shielded = phase == "shield"
	var winding = phase == "windup"
	var exposed = phase == "exposed"
	var slam_p = clampf(since_slam / 0.14, 0.0, 1.0) if exposed else 0.0
	var wp = phase_f if winding else (1.0 if exposed else 0.0)
	var stun = 0.0
	if exposed:
		stun = clampf(since_slam * 4.0, 0.0, 1.0) * (1.0 - clampf((phase_f - 0.86) / 0.14, 0.0, 1.0))
	# body kinematics: heave back during windup, slump after the slam
	skeleton(40.0, 36.0, 14.0, 10.0, stun * 9.0, -wp * 7.0 * (1.0 - slam_p) + slam_p * 9.0 + stun * 3.0)
	var lean_hit = hitf
	# door-shield (behind the body once it is swung aside)
	var sq = lerpf(1.0, 0.32, clampf(wp * 1.4, 0.0, 1.0))
	var sp = Vector2(lerpf(34.0, -26.0, clampf(wp * 1.3, 0.0, 1.0)), lerpf(-56.0, -30.0, clampf(wp * 1.3, 0.0, 1.0)))
	if not shielded:
		_door(sp, 40.0, 78.0 if not exposed else 60.0, wood.darkened(0.15), iron, plate, exposed)
	# legs: greaves
	legs(15.0, iron)
	for k in [kn_b, kn_f]:
		c.draw_circle(k, 8.0, ink)
		c.draw_circle(k, 6.4, plate)
	# torso + shoulders
	torso(26.0, 22.0, iron, 4.0)
	var mid = (hip + sh) * 0.5 + Vector2(2, 0)
	# chest gate: closed double doors; open to reveal the glowing weak point when exposed
	var open = clampf(since_slam * 6.0, 0.0, 1.0) * (1.0 - clampf((phase_f - 0.88) / 0.12, 0.0, 1.0)) if exposed else 0.0
	pl([mid + Vector2(-16, -22), mid + Vector2(16, -22), mid + Vector2(16, 20), mid + Vector2(-16, 20)], ink, 0)
	var coreh = hot if exposed else fc(Color("a0452a"))
	c.draw_circle(mid + Vector2(0, -2), 11.0, ink)
	c.draw_circle(mid + Vector2(0, -2), 9.4, coreh)
	c.draw_circle(mid + Vector2(0, -2), 4.4, fc(Color("fff0b8")) if exposed else fc(Color("d27042")))
	if exposed and not low_fx:
		for i in 8:
			var a = i * TAU / 8.0 + tm * 1.5
			ln(mid + Vector2(0, -2) + Vector2.from_angle(a) * 12.0, mid + Vector2(0, -2) + Vector2.from_angle(a) * (17.0 + open * 6.0), hot, 2.6)
	var dw = 16.0 * (1.0 - open * 0.8)
	for side in [-1.0, 1.0]:
		var x0 = mid.x + side * 16.0
		var x1 = x0 - side * dw
		pl([Vector2(x0, mid.y - 22), Vector2(x1, mid.y - 22), Vector2(x1, mid.y + 20), Vector2(x0, mid.y + 20)], plate, 2.2)
		ln(Vector2(x0 - side * dw * 0.5, mid.y - 20), Vector2(x0 - side * dw * 0.5, mid.y + 18), iron, 2.0)
		c.draw_circle(Vector2((x0 + x1) * 0.5, mid.y), 1.9, ink)
	# pauldrons with spikes
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * 24.0, 2.0)
		c.draw_circle(pc, 14.0, ink)
		c.draw_circle(pc, 12.0, iron_l)
		pf([pc + Vector2(-5, -10), pc + Vector2(0, -24), pc + Vector2(5, -10)], plate)
		ln(pc + Vector2(-5, -10), pc + Vector2(0, -24), ink, 1.6)
		ln(pc + Vector2(0, -24), pc + Vector2(5, -10), ink, 1.6)
	# head: great helm with a crown of spikes and a glowing eye slit
	var hr = 15.0
	var hp = hd + Vector2(2.0 + stun * 3.0, 2.0 + stun * 5.0)
	pl([hp + Vector2(-hr, hr * 0.9), hp + Vector2(-hr, -hr * 0.4), hp + Vector2(-hr * 0.6, -hr * 1.1), hp + Vector2(hr * 0.6, -hr * 1.1), hp + Vector2(hr, -hr * 0.4), hp + Vector2(hr, hr * 0.9)], iron_l, 3.0)
	for i in 5:
		var sx = -hr * 0.8 + i * hr * 0.4
		pl([hp + Vector2(sx - 3, -hr * 1.05), hp + Vector2(sx, -hr * 1.05 - (12 if i % 2 == 0 else 8)), hp + Vector2(sx + 3, -hr * 1.05)], plate, 1.6)
	var eye_w = 1.0 + (0.4 if winding else 0.0) + (-0.5 if exposed and open > 0.5 else 0.0)
	ln(hp + Vector2(-hr * 0.1, -hr * 0.1), hp + Vector2(hr * 0.95, -hr * 0.1), ink, 7.0)
	ln(hp + Vector2(hr * 0.1, -hr * 0.1), hp + Vector2(hr * 0.9, -hr * 0.1), hot, 3.6 * eye_w)
	ln(hp + Vector2(hr * 0.55, hr * 0.1), hp + Vector2(hr * 0.55, hr * 0.8), ink, 2.2)
	if exposed:
		smoke(hp + Vector2(-hr + 2, -hr), 3, 1.1, Color(0.9, 0.9, 0.9))
		smoke(hp + Vector2(hr - 2, -hr), 3, 0.9, Color(0.9, 0.9, 0.9))
	# key-hammer
	var g = sh + Vector2(14.0, -6.0 + stun * 4.0)
	var a_slam = atan2(-6.0 - g.y, slam_dx - g.x)
	var ang = lerpf(-2.35, -1.95, wp)
	if winding:
		ang = lerpf(-2.35, -1.9, clampf(wp * 1.6, 0.0, 1.0)) + sin(tm * 40.0) * 0.02 * clampf((wp - 0.6) * 3.0, 0.0, 1.0)
	if exposed:
		ang = lerpf(-1.9, a_slam, 1.0 - pow(1.0 - slam_p, 3.0))
	var hv = Vector2.from_angle(ang)
	var hn = Vector2(-hv.y, hv.x)
	var base = g - hv * 18.0
	var head_p = g + hv * 82.0
	arm(sh + Vector2(-4, -2), g - hv * 6.0, iron_l, 11.0, -1.0, 17.0, 17.0)
	ln(base, head_p, ink, 9.0)
	ln(base, head_p, wood, 5.6)
	c.draw_arc(base, 7.0, 0, TAU, 12, ink, 5.0, true)
	c.draw_arc(base, 7.0, 0, TAU, 12, plate, 2.6, true)
	pl([head_p + hn * 15.0 - hv * 11.0, head_p + hn * 15.0 + hv * 11.0, head_p - hn * 15.0 + hv * 11.0, head_p - hn * 15.0 - hv * 11.0], plate, 3.0)
	ln(head_p + hn * 15.0 - hv * 11.0, head_p + hn * 15.0 + hv * 11.0, hot if winding or exposed else iron, 3.4)
	ln(head_p - hn * 15.0 - hv * 11.0, head_p - hn * 15.0 + hv * 11.0, hot if winding or exposed else iron, 3.4)
	if winding and not low_fx:
		c.draw_circle(head_p, 18.0 + wp * 14.0, Color(1.0, 0.45, 0.2, 0.15 + wp * 0.25))
	var h1 = arm(sh + Vector2(6, -2), g + hv * 6.0, iron_l, 11.0, -1.0, 17.0, 17.0)
	hand(h1, plate)
	# slam dust
	if exposed and since_slam < 0.5 and not low_fx:
		var f = since_slam / 0.5
		for i in 6:
			c.draw_circle(Vector2(slam_dx + (i - 2.5) * 11.0 * (0.5 + f), -4.0 - f * (6 + i * 3)), 6.0 + f * 9.0, Color(0.82, 0.76, 0.66, (1.0 - f) * 0.6))
	# shield phase: door held in front, covers the torso and hammer arm
	if shielded:
		var bash = sin(ph * 2.0) * 1.2 * mv
		_door(Vector2(36.0 + bash, -54.0), 46.0, 90.0, wood, iron, plate, false)
		arm(sh + Vector2(6, 0), Vector2(36.0, -52.0), iron_l, 11.0, -1.0, 17.0, 17.0)
		c.draw_circle(Vector2(36.0, -52.0), 6.0, plate)
	a_head = hp + Vector2(0, -hr * 2.0)
	a_sh = sh
	a_back = sh + Vector2(-20, 0)

# Any other boss: a crowned Stonekin colossus with a rune aura. (Add boss_<name>() for bespoke ones.)
func boss_generic():
	if not low_fx:
		for i in 6:
			var a = tm * 0.8 + i * TAU / 6.0
			var p = Vector2(cos(a) * 46.0, -52.0 + sin(a) * 18.0)
			c.draw_colored_polygon(star_pts(p, 5.0, 2.0, 4, a), fc(EMBER) if team != 0 else fc(GOLD))
	kind_golem()
