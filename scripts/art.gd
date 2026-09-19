extends Node2D
## Resolution-independent original artwork. No downloaded game assets.
const INK = Color("292f2d")
const PAPER = Color("f1ebdc")
const RUST = Color("d76540")
const SAGE = Color("548879")
var screen = "home"
var battle
var camera_x = 0.0
var clock = 0.0
var low_fx = false
var aim_x = 700.0
var portraits: Array = []

func _process(delta):
	clock += delta
	queue_redraw()

func line(a: Vector2, b: Vector2, color: Color = INK, width: float = 3.0):
	draw_line(a, b, color, width, true)

func polygon(points: Array, color: Color):
	draw_colored_polygon(PackedVector2Array(points), color)

func _draw():
	if screen == "portraits":
		for p in portraits:
			fighter(p.pos, p.kind, p.get("scale", 1.0), 0, clock * 1.7, false, p.get("hero", false))
		return
	draw_rect(Rect2(0, 0, 1280, 720), PAPER)
	# Quiet graph-paper texture is shared throughout the interface.
	for x in range(0, 1280, 32):
		line(Vector2(x, 0), Vector2(x, 720), Color(0.35, 0.31, 0.22, 0.035), 1)
	for y in range(0, 720, 32):
		line(Vector2(0, y), Vector2(1280, y), Color(0.35, 0.31, 0.22, 0.035), 1)
	if screen == "home":
		landscape(0, true)
		draw_circle(Vector2(940, 235), 112, Color("e8b879"))
		for n in 3:
			cloud(Vector2(765 + n * 170 + sin(clock * 0.12 + n) * 14, 175 + n * 32), 0.75)
		mountains(0, 480)
		castle(Vector2(1055, 520), false, 0.9)
		flag(Vector2(770, 450), 1.0, SAGE)
		fighter(Vector2(810, 538), "blade", 2.5, 0, clock * 2, false, true)
		fighter(Vector2(924, 557), "bow", 1.65, 0, clock * 2 + 1, false, false)
		fighter(Vector2(712, 558), "spear", 1.6, 0, clock * 2 + 2, false, false)
		for n in 11:
			grass(Vector2(656 + n * 54, 578 + sin(n * 2.0) * 9))
	elif screen == "battle" and battle != null:
		landscape(camera_x, false)
		castle(Vector2(120 - camera_x, 492), true, 0.87)
		castle(Vector2(2220 - camera_x, 492), false, 0.87)
		if battle.mode != "Hero":
			var aim = Vector2(aim_x - camera_x, 466)
			draw_arc(aim, 20, 0, TAU, 24, Color("d76540"), 1.5, true)
			line(aim + Vector2(-28, 0), aim + Vector2(28, 0), Color("d76540"), 1.5)
			line(aim + Vector2(0, -28), aim + Vector2(0, 15), Color("d76540"), 1.5)
		for u in battle.units:
			var x = u.x - camera_x
			if x < -100 or x > 1380: continue
			var s = 1.0 + u.rank * 0.06
			if u.hero: s = 1.35
			if u.get("boss", false): s = 1.9
			fighter(Vector2(x, u.y), u.kind, s, u.team, u.anim, u.attacking, u.hero, u.hit > 0)
			if u.hp < u.hp_max or u.hero:
				var yy = u.y - 87 * s
				draw_rect(Rect2(x - 22, yy, 44, 5), Color("c5bdab"))
				draw_rect(Rect2(x - 22, yy, 44 * maxf(0, u.hp / u.hp_max), 5), SAGE if u.team == 0 else RUST)
		for shot in battle.shots:
			var t = 1 - shot.life / 0.25
			var pos = shot.from.lerp(shot.to, t) - Vector2(camera_x, 0)
			var direction = (shot.to - shot.from).normalized()
			line(pos - direction * 20, pos, INK if shot.team == 0 else RUST, 3)
			draw_circle(pos, 3, RUST)
		if not low_fx:
			for e in battle.effects:
				var pos = Vector2(e.x - camera_x, e.y)
				var t = 1 - e.life / e.max
				var col = e.color
				col.a = 1 - t
				var radius = (150 if e.kind == "nova" else 30) * t + 8
				draw_arc(pos, radius, 0, TAU, 28, col, 3, true)
				for i in 6:
					var v = Vector2.from_angle(i * TAU / 6 + t)
					line(pos + v * radius, pos + v * (radius + 10), col, 3)
	elif screen == "campaign":
		for i in 5:
			var x = 110 + i * 242
			polygon([Vector2(x - 60, 600), Vector2(x + 100, 225), Vector2(x + 210, 600)], Color("e5ddc8"))
			for n in 6:
				var p = Vector2(x + (n % 2) * 90, 260 + n * 57)
				if n < 5:
					var q = Vector2(x + ((n + 1) % 2) * 90, 260 + (n + 1) * 57)
					for d in 7:
						var a = p.lerp(q, float(d) / 7)
						var b = p.lerp(q, (float(d) + 0.5) / 7)
						line(a, b, Color("b9ac91"), 3)
	for p in portraits:
		fighter(p.pos, p.kind, p.get("scale", 1.0), 0, clock * 1.7, false, p.get("hero", false))

func landscape(offset: float, home: bool):
	var ground = 580 if home else 500
	if not home:
		draw_circle(Vector2(970 - offset * 0.03, 194), 59, Color("e5c693"))
		for n in 6: cloud(Vector2(n * 270 - fmod(offset * 0.14, 270), 160 + (n % 3) * 35), 0.8)
		mountains(offset, ground)
	draw_rect(Rect2(0 if not home else 635, ground, 1280, 720 - ground), Color("ded7bf"))
	line(Vector2(0 if not home else 635, ground), Vector2(1280, ground), INK, 2)
	for i in 35:
		var x = i * 61 - fmod(offset * 0.8, 61)
		if home and x < 640: continue
		var y = ground + 15 + (i * 17) % 49
		line(Vector2(x, y), Vector2(x + 11, y - 2), Color("bcb397"), 1.5)
		if i % 3 == 0: grass(Vector2(x, ground - 2))

func mountains(offset: float, ground: float):
	for layer in 2:
		var color = Color("e4ddc9") if layer == 0 else Color("d3d0b9")
		var points: Array = [Vector2(-200, ground)]
		for i in 17:
			points.append(Vector2(i * 140 - fmod(offset * (0.08 + layer * 0.1), 140), ground - 70 - sin(i * 1.8 + layer) * 70 - layer * 10))
		points.append(Vector2(2400, ground))
		polygon(points, color)

func cloud(pos: Vector2, s: float):
	var color = Color("faf6ec")
	draw_circle(pos, 22 * s, color)
	draw_circle(pos + Vector2(23, -12) * s, 30 * s, color)
	draw_circle(pos + Vector2(48, 0) * s, 20 * s, color)
	draw_rect(Rect2(pos + Vector2(-2, -1) * s, Vector2(54, 20) * s), color)

func grass(pos: Vector2):
	for i in 3:
		line(pos + Vector2(i * 3, 0), pos + Vector2(i * 7 - 4, -8 - i * 2), Color("8d927c"), 1.5)

func flag(pos: Vector2, s: float, color: Color):
	line(pos, pos + Vector2(0, -110) * s, INK, 3)
	polygon([pos + Vector2(0, -110) * s, pos + Vector2(53, -102 + sin(clock * 3) * 4) * s, pos + Vector2(43, -73) * s, pos + Vector2(0, -80) * s], color)

func castle(pos: Vector2, friendly: bool, s: float):
	draw_set_transform(pos, 0, Vector2(s, s))
	var col = SAGE if friendly else RUST
	var fill = Color("e6dec9") if friendly else Color("d9c5ac")
	var points = [Vector2(-65, 0), Vector2(-65, -150), Vector2(-78, -150), Vector2(-78, -180), Vector2(-52, -180), Vector2(-52, -163), Vector2(-30, -163), Vector2(-30, -180), Vector2(-5, -180), Vector2(-5, -163), Vector2(17, -163), Vector2(17, -180), Vector2(42, -180), Vector2(42, -150), Vector2(30, -150), Vector2(30, 0)]
	polygon(points, INK)
	draw_rect(Rect2(-57, -148, 79, 148), fill)
	draw_rect(Rect2(-25, -82, 24, 82), INK)
	draw_circle(Vector2(-13, -81), 12, INK)
	for yy in [-133, -100, -67, -34]:
		line(Vector2(-54, yy), Vector2(19, yy), Color("b4aa92"), 2)
		line(Vector2(-38 if yy % 2 else 8, yy), Vector2(-38 if yy % 2 else 8, yy + 22), Color("b4aa92"), 2)
	line(Vector2(-13, -180), Vector2(-13, -265), INK, 4)
	polygon([Vector2(-13, -266), Vector2(53, -258 + sin(clock * 2) * 3), Vector2(40, -235), Vector2(-13, -239)], col)
	if friendly:
		line(Vector2(-43, -197), Vector2(35, -216), INK, 7)
		draw_arc(Vector2(-7, -207), 38, -0.9, 1.7, 14, INK, 4, true)
	else:
		polygon([Vector2(-74, -185), Vector2(-94, -217), Vector2(-53, -181)], INK)
		polygon([Vector2(15, -180), Vector2(53, -217), Vector2(44, -179)], INK)
	draw_set_transform(Vector2.ZERO)

func fighter(pos: Vector2, kind: String, s: float, team: int, phase: float, attacking: bool, hero: bool, hit: bool = false):
	var dir = 1 if team == 0 else -1
	var tint = SAGE if team == 0 else RUST
	var ink = Color("a37057") if hit else INK
	var airborne = kind in ["wings", "dragon", "angel"]
	var bob = sin(phase * 0.8) * (4 if airborne else 1.5)
	draw_set_transform(pos + Vector2(0, bob), 0, Vector2(s * dir, s))
	if hero:
		polygon([Vector2(-4, -49), Vector2(-32 - sin(phase) * 4, -7), Vector2(-10, -15), Vector2(8, -46)], RUST)
	if airborne:
		for side in [-1, 1]:
			polygon([Vector2(side * 4, -48), Vector2(side * 46, -70 - sin(phase) * 12), Vector2(side * 31, -28), Vector2(side * 13, -37)], tint)
	if kind in ["golem", "robot"]:
		draw_rect(Rect2(-19, -55, 38, 40), ink)
		draw_rect(Rect2(-12, -50, 24, 16), tint)
		line(Vector2(-18, -40), Vector2(-28, -20), ink, 11)
		line(Vector2(18, -40), Vector2(32, -20), ink, 11)
	elif kind == "siege":
		draw_rect(Rect2(-32, -25, 63, 12), ink)
		line(Vector2(0, -20), Vector2(-7, -75), ink, 7)
		line(Vector2(-26, -67), Vector2(22, -58), ink, 7)
		for x in [-21, 21]:
			draw_circle(Vector2(x, -9), 11, ink)
			draw_circle(Vector2(x, -9), 5, tint)
		draw_set_transform(Vector2.ZERO)
		return
	else:
		line(Vector2(0, -47), Vector2(0, -22), ink, 6)
	var stride = sin(phase) * (2 if attacking else 10)
	if kind == "horse":
		draw_rect(Rect2(-25, -22, 54, 16), ink)
		line(Vector2(24, -14), Vector2(34, -40), ink, 10)
		line(Vector2(33, -40), Vector2(44, -36), ink, 9)
		for x in [-20, 18]: line(Vector2(x, -9), Vector2(x + stride * 0.5, 8), ink, 5)
	else:
		line(Vector2(-1, -23), Vector2(-13 + stride, -2), ink, 5)
		line(Vector2(1, -23), Vector2(13 - stride, -2), ink, 5)
	line(Vector2(0, -44), Vector2(-14, -28 + stride * 0.35), ink, 5)
	line(Vector2(0, -44), Vector2(19, -34 if not attacking else -44), ink, 5)
	draw_circle(Vector2(0, -61), 12, ink)
	draw_circle(Vector2(1, -62), 8, PAPER)
	line(Vector2(3, -62), Vector2(8, -62), ink, 2)
	if hero or kind in ["shield", "robot", "golem"]:
		draw_arc(Vector2(0, -63), 13, PI, TAU, 12, tint, 6, true)
		if hero: polygon([Vector2(-3, -77), Vector2(-13, -87), Vector2(10, -80), Vector2(4, -74)], tint)
	line(Vector2(-5, -46), Vector2(9, -46), tint, 5)
	var swing = sin(phase * 3) * 12 if attacking else 0.0
	match kind:
		"blade", "dagger", "horse":
			line(Vector2(19, -32), Vector2(32 + swing, -68 if kind != "dagger" else -51), ink, 4)
			line(Vector2(13, -40), Vector2(28, -34), tint, 4)
		"spear":
			line(Vector2(7, -17), Vector2(40 + swing, -85), ink, 3)
			polygon([Vector2(37 + swing, -79), Vector2(42 + swing, -96), Vector2(47 + swing, -76)], tint)
		"bow":
			draw_arc(Vector2(15, -39), 25, -1.25, 1.25, 16, ink, 3, true)
			line(Vector2(23, -63), Vector2(23, -15), tint, 1.5)
			line(Vector2(15, -40), Vector2(48, -40), ink, 2)
		"shield":
			polygon([Vector2(10, -53), Vector2(36, -48), Vector2(32, -18), Vector2(22, -9), Vector2(9, -19)], ink)
			line(Vector2(23, -44), Vector2(23, -21), tint, 5)
		"staff", "star", "angel":
			line(Vector2(23, -6), Vector2(23, -81), ink, 3)
			draw_circle(Vector2(23, -82), 7, tint)
			if kind == "star":
				for i in 5: line(Vector2(23, -82), Vector2(23, -82) + Vector2.from_angle(i * TAU / 5) * 14, tint, 3)
		"medic":
			draw_rect(Rect2(12, -39, 23, 22), PAPER)
			line(Vector2(23, -36), Vector2(23, -20), tint, 5)
			line(Vector2(16, -28), Vector2(30, -28), tint, 5)
		"bomb":
			draw_circle(Vector2(24, -30), 12, ink)
			line(Vector2(24, -41), Vector2(27, -49), RUST, 3)
		"robot": line(Vector2(18, -39), Vector2(47, -39), ink, 10)
		"dragon": polygon([Vector2(14, -53), Vector2(42, -42), Vector2(22, -29)], tint)
	draw_set_transform(Vector2.ZERO)
