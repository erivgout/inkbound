extends "res://tools/sfx_recipes.gd"
## Second half of the sound-effect recipes (waves/hazards, bosses, Ink Trial, stingers). Inherits the helpers and the
## LIST manifest from sfx_recipes.gd; tools/generate_audio.gd instantiates THIS class.

# ================================================================================================ waves and hazards
func r_wave_horn(_v: int) -> PackedFloat32Array:  # two low war-horn notes
	var a: PackedFloat32Array = brass(130.8, 0.55, 0.1, 300, 1500, 0.2)
	a = at(a, brass(196.0, 0.8, 0.1, 300, 1700, 0.35), 0.5, 1.0)
	a = at(a, thud(70.0, 50.0, 0.3, 0.1), 0.0, 0.4)
	return finish(s.reverb(a, 1.0, 0.8, 0.45, 0.3, 0.6), 0.25)

func r_round_start(_v: int) -> PackedFloat32Array:  # drum roll into a bell
	var a := s.zeros(1.0)
	for i in 8:
		a = at(a, thud(140.0, 80.0, 0.1, 0.03), i * 0.07, 0.35 + i * 0.07)
		a = at(a, nzb(0.04, 0, BP, 1500, 1000, 1.0, 0.01), i * 0.07, 0.2)
	a = at(a, thud(90.0, 45.0, 0.4, 0.14), 0.6, 1.0)
	a = at(a, bell(1174.7, 0.7, 2.76, 1.2, 0.12, 0.3), 0.6, 0.5)
	return finish(s.reverb(a, 0.7, 0.72, 0.4, 0.22, 0.4), 0.2)

func r_raid_warn(_v: int) -> PackedFloat32Array:  # sizzling fuse under a rising two-tone alarm
	var a: PackedFloat32Array = s.crackle(1.0, 900.0, 0.4)
	a = s.filter(a, HP, 2500)
	a = s.shape(a, [[0.0, 0.2], [1.0, 1.0]])
	for i in 3:
		a = at(a, s.decay(s.osc(SQR, 880.0 + i * 120, 880.0 + i * 120, 0.14, 1.0, 0.35), 0.1, 0.004), i * 0.28, 0.35)
		a = at(a, s.decay(s.osc(SQR, 660.0 + i * 90, 660.0 + i * 90, 0.14, 1.0, 0.35), 0.1, 0.004), i * 0.28 + 0.14, 0.35)
	return finish(s.echo(s.filter(a, LP, 5000), 0.11, 0.25, 0.6, 2), 0.1)

func r_raid_onset(_v: int) -> PackedFloat32Array:  # galloping drums
	var a := s.zeros(1.0)
	var t := 0.0
	for i in 8:
		a = at(a, thud(110.0, 62.0, 0.18, 0.06), t, 0.9)
		a = at(a, nzb(0.05, 0, BP, 1300, 700, 1.0, 0.015), t, 0.4)
		t += 0.12 if i % 2 == 0 else 0.1
	a = at(a, brass(196.0, 0.5, 0.04, 400, 1800, 0.2), 0.0, 0.5)
	return finish(s.reverb(a, 0.6, 0.65, 0.4, 0.15, 0.3), 0.15)

func r_rift_open(_v: int) -> PackedFloat32Array:  # tearing portal
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 90.0, 40.0, 1.2, 1.0, 0.5, 18.0, 0.1), [[0.0, 0.001], [0.2, 0.7], [1.2, 0.001]])
	a = s.filter_sweep(a, LP, 3000, 300, 1.5)
	a = at(a, whoosh(1.0, 300, 4000, 1.5, 0.35, 1), 0.0, 0.7)
	a = at(a, s.crackle(0.8, 260.0), 0.1, 0.5)
	a = at(a, bell(311.1, 1.0, 5.2, 3.0, 0.3, 0.5), 0.15, 0.35)
	return finish(s.reverb(a, 0.9, 0.78, 0.4, 0.25, 0.5), 0.25)

func r_rift_spawn(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 1500.0, 220.0, 0.18, 4.0), 0.06, 0.002)
	a = at(a, nzb(0.1, 0, BP, 2500, 1200, 1.0, 0.03), 0.0, 0.5)
	a = at(a, bell(622.3, 0.25, 4.0, 2.0, 0.06, 0.1), 0.02, 0.4)
	return finish(a, 0.06)

func r_briar_burst(_v: int) -> PackedFloat32Array:  # roots snap through the ground
	var a: PackedFloat32Array = nzb(0.5, 0, BP, 900, 400, 0.7, 0.2, 0.01, 1)
	for i in 8:
		a = at(a, nzb(0.03, 0, HP, rr(1500, 3500), 2000, 0.8, 0.006), rr(0.0, 0.35), rr(0.4, 0.9))
	a = at(a, thud(90.0, 50.0, 0.3, 0.09), 0.0, 0.8)
	return finish(s.reverb(a, 0.5, 0.65, 0.5, 0.12, 0.2), 0.12)

func r_vent_warn(_v: int) -> PackedFloat32Array:  # rising hiss and rumble
	var a: PackedFloat32Array = s.shape(nzb(1.2, 0, BP, 700, 1800, 0.9, 5.0, 0.01, 1), [[0.0, 0.05], [1.0, 1.0], [1.2, 0.001]])
	a = at(a, s.shape(thud(48.0, 60.0, 1.2, 4.0, 1.0), [[0.0, 0.05], [1.0, 0.8], [1.2, 0.001]]), 0.0, 0.9)
	a = at(a, s.crackle(1.0, 80.0), 0.0, 0.2)
	return finish(a, 0.2)

func r_vent_burn(_v: int) -> PackedFloat32Array:  # fire roar
	var a: PackedFloat32Array = s.shape(nzb(1.3, 0, LP, 2600, 900, 0.7, 5.0, 0.01, 1), [[0.0, 0.001], [0.08, 1.0], [0.8, 0.6], [1.3, 0.001]])
	a = s.drive(a, 2.0)
	a = at(a, thud(60.0, 45.0, 0.9, 0.4), 0.0, 0.7)
	a = at(a, s.crackle(1.2, 200.0), 0.0, 0.4)
	return finish(a, 0.25)

func r_blizzard_warn(_v: int) -> PackedFloat32Array:  # wind building
	var a: PackedFloat32Array = s.shape(whoosh(2.0, 400, 1600, 0.8, 0.9, 1), [[0.0, 0.05], [1.9, 1.0], [2.0, 0.001]])
	a = at(a, s.shape(s.osc(SIN, 300.0, 520.0, 2.0, 1.0, 0.5, 0.7, 0.05), [[0.0, 0.01], [1.8, 0.2], [2.0, 0.001]]), 0.0, 0.5)
	return finish(a, 0.1)

func r_blizzard_on(_v: int) -> PackedFloat32Array:  # gust hits
	var a: PackedFloat32Array = whoosh(1.6, 600, 2400, 0.7, 0.25, 1)
	a = at(a, whoosh(1.6, 1800, 500, 0.9, 0.5, 1), 0.2, 0.7)
	a = at(a, s.crackle(1.0, 300.0, 0.3), 0.0, 0.15)
	return finish(a, 0.3)

func r_blizzard_end(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(whoosh(1.4, 1500, 400, 0.8, 0.1, 1), [[0.0, 1.0], [1.4, 0.001]])
	a = at(a, bell(1568.0, 1.0, 3.5, 1.2, 0.2, 0.5), 0.9, 0.25)
	return finish(a, 0.2)

func r_tide_warn(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(nzb(1.2, 0, LP, 500, 1100, 0.8, 5.0, 0.01, 2), [[0.0, 0.05], [1.0, 1.0], [1.2, 0.001]])
	a = s.mul(a, s.osc(SIN, 5.0, 8.0, 1.2))
	a = s.scaled(a, 2.5)
	return finish(a, 0.15)

func r_tide_ebb(_v: int) -> PackedFloat32Array:  # water drawing back
	var a: PackedFloat32Array = s.shape(whoosh(1.5, 1400, 350, 0.8, 0.3, 2), [[0.0, 0.001], [0.3, 1.0], [1.5, 0.001]])
	for i in 6:
		a = at(a, s.decay(s.osc(SIN, rr(400, 900), rr(700, 1300), 0.06, 0.5), 0.02), rr(0.2, 1.3), rr(0.15, 0.35))
	return finish(a, 0.2)

func r_tide_flood(_v: int) -> PackedFloat32Array:  # surge
	var a: PackedFloat32Array = s.shape(whoosh(1.5, 300, 1500, 0.8, 0.7, 2), [[0.0, 0.001], [1.0, 1.0], [1.5, 0.001]])
	a = at(a, thud(70.0, 48.0, 0.8, 0.3), 0.9, 0.8)
	a = at(a, nzb(0.6, 0, HP, 2500, 1200, 0.8, 0.25), 0.9, 0.3)
	return finish(a, 0.25)

func r_pylon_rise(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(70.0, 55.0, 0.8, 0.3)
	a = at(a, s.shape(s.osc(SIN, 220.0, 440.0, 0.9, 1.0, 0.5, 6.0, 0.02), [[0.0, 0.01], [0.7, 0.7], [0.9, 0.001]]), 0.0, 0.5)
	a = at(a, bell(1174.7, 1.0, 4.1, 2.0, 0.25, 0.5), 0.45, 0.5)
	a = at(a, nzb(0.4, 0, LP, 1200, 300, 0.8, 0.15), 0.0, 0.5)
	return finish(s.reverb(a, 0.8, 0.75, 0.4, 0.22, 0.5), 0.2)

## Seamless ambience loops: the noise is filtered over two laps and the second lap kept, so the seam is continuous.
func _circ_noise(dur: float, f0: float, f1: float, q: float, kind: int) -> PackedFloat32Array:
	var n: PackedFloat32Array = s.noise(dur, kind)
	var m := n.size()
	var ramp := n[m - 1] - n[0]
	for i in m:
		n[i] -= ramp * float(i) / (m - 1)   # detrend so the raw noise is periodic (brown noise wanders)
	var two := PackedFloat32Array()
	two.append_array(n)
	two.append_array(n)
	two = s.filter_sweep(two, BP, f0, f1, q)
	var o := PackedFloat32Array()
	o.resize(m)
	for i in m:
		o[i] = two[m + i]
	return o

func r_amb_wind(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _circ_noise(2.0, 900.0, 900.0, 0.5, 1)
	var m := a.size()
	for i in m:
		a[i] *= 0.65 + 0.35 * sin(TAU * float(i) / m) + 0.15 * sin(TAU * 3.0 * float(i) / m + 1.0)
	return s.remove_dc(a)

func r_amb_tide(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _circ_noise(2.0, 500.0, 500.0, 0.4, 2)
	var m := a.size()
	for i in m:
		a[i] *= 0.6 + 0.4 * sin(TAU * 2.0 * float(i) / m)
	return s.remove_dc(a)

# ================================================================================================ bosses
func _arrive(root: float, kind: int) -> PackedFloat32Array:
	# shared skeleton: a low drone swell, a slam, and a signature texture per boss family
	var a: PackedFloat32Array = s.shape(s.filter(s.osc(SAW, root, root, 2.6, 1.0, 0.5, 4.0, 0.01), LP, 700), [[0.0, 0.001], [1.0, 0.9], [2.0, 0.7], [2.6, 0.001]])
	a = at(a, s.shape(s.osc(SAW, root * 1.5, root * 1.5, 2.6, 1.0, 0.5, 5.0, 0.012), [[0.0, 0.001], [1.0, 0.4], [2.6, 0.001]]), 0.0, 0.25)
	a = at(a, thud(root * 0.6, root * 0.3, 1.2, 0.4), 0.9, 1.1)
	a = at(a, nzb(0.8, 0, LP, 2400, 200, 0.8, 0.25), 0.9, 0.8)
	match kind:
		0:  # stone: grinding gate
			a = at(a, nzb(1.2, 0, BP, 300, 140, 3.0, 0.8, 0.1, 2), 0.0, 0.7)
		1:  # thorn: creaking wood, rustle
			a = at(a, s.crackle(1.4, 90.0), 0.0, 0.6)
			a = at(a, s.shape(s.osc(TRI, 300.0, 200.0, 1.4, 1.0, 0.5, 7.0, 0.05), [[0.0, 0.001], [0.7, 0.4], [1.4, 0.001]]), 0.0, 0.3)
		2:  # fire: roaring flame
			a = at(a, s.shape(nzb(1.8, 0, LP, 2600, 700, 0.7, 4.0, 0.05, 1), [[0.0, 0.001], [0.9, 1.0], [1.8, 0.001]]), 0.3, 0.7)
			a = at(a, s.crackle(1.6, 160.0), 0.3, 0.4)
		3:  # frost: icy shimmer
			for i in 6:
				a = at(a, bell(rr(1800, 3600), 1.0, 3.5, 1.5, 0.15, 0.4), 0.9 + i * 0.1, 0.25)
			a = at(a, s.shape(whoosh(1.8, 5000, 1500, 1.0, 0.4, 0), [[0.0, 0.001], [1.0, 0.5], [1.8, 0.001]]), 0.5, 0.3)
		4:  # void/water: dissonant tritone swell and bubbling
			a = at(a, s.shape(s.osc(SIN, root * 1.414, root * 1.414, 2.6, 1.0, 0.5, 3.0, 0.02), [[0.0, 0.001], [1.2, 0.6], [2.6, 0.001]]), 0.0, 0.4)
			for i in 8:
				var f := rr(150, 400)
				a = at(a, s.decay(s.osc(SIN, f, f * 2.0, 0.08, 0.5), 0.03), rr(0.8, 2.2), 0.3)
	return finish(s.reverb(a, 1.2, 0.84, 0.5, 0.3, 0.8), 0.5)

func r_boss_arrive_stone(_v: int) -> PackedFloat32Array:
	return _arrive(65.4, 0)

func r_boss_arrive_thorn(_v: int) -> PackedFloat32Array:
	return _arrive(73.4, 1)

func r_boss_arrive_fire(_v: int) -> PackedFloat32Array:
	return _arrive(58.3, 2)

func r_boss_arrive_frost(_v: int) -> PackedFloat32Array:
	return _arrive(77.8, 3)

func r_boss_arrive_void(_v: int) -> PackedFloat32Array:
	return _arrive(69.3, 4)

## THE gameplay cue: a sharp two-tone alarm with a pinging top, centred 1.5-3.5 kHz where phone speakers are strongest.
func r_boss_telegraph(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.95)
	for i in 3:
		var t := i * 0.3
		var hi: PackedFloat32Array = s.osc(SQR, 1760.0, 1760.0, 0.2, 1.0, 0.3)
		var lo: PackedFloat32Array = s.osc(SQR, 1318.5, 1318.5, 0.2, 1.0, 0.3)
		hi = s.filter(hi, LP, 5200)
		lo = s.filter(lo, LP, 5200)
		a = at(a, s.decay(hi, 0.16, 0.003, 0.03), t, 1.0)
		a = at(a, s.decay(lo, 0.16, 0.003, 0.03), t + 0.1, 0.9)
		a = at(a, bell(3520.0, 0.25, 2.01, 1.0, 0.05, 0.12), t, 0.25)
	a = at(a, thud(110.0, 70.0, 0.25, 0.08), 0.0, 0.5)
	return finish(a, 0.08)

func r_boss_tick(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SQR, 2200.0, 2200.0, 0.1, 1.0, 0.3), 0.025, 0.002)
	a = s.filter(a, LP, 5000)
	a = at(a, nzb(0.02, 0, HP, 4000, 4000, 0.7, 0.005), 0.0, 0.4)
	return finish(a, 0.02)

func _strike(f: float, grit: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(1.0, f, f * 0.35, 0.3, grit, 1.0, 0.25)
	a = at(a, nzb(0.05, 0, HP, 2200, 2200, 0.7, 0.012), 0.0, 0.9)
	return a

func r_boss_strike_slam(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _strike(95.0, 0.6)
	a = at(a, thud(190.0, 60.0, 0.3, 0.08), 0.0, 0.8)
	return finish(a, 0.25)

func r_boss_strike_thorns(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _strike(110.0, 0.4)
	for i in 10:
		a = at(a, nzb(0.04, 0, HP, rr(1200, 3200), 2000, 0.8, 0.008), rr(0.0, 0.4), rr(0.4, 0.9))
	a = at(a, nzb(0.6, 0, BP, 1000, 400, 0.7, 0.25, 0.01, 1), 0.0, 0.5)
	return finish(a, 0.25)

func r_boss_strike_flame(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(nzb(1.2, 0, LP, 3500, 700, 0.7, 5.0, 0.01, 1), [[0.0, 0.001], [0.06, 1.0], [0.7, 0.7], [1.2, 0.001]])
	a = s.drive(a, 2.2)
	a = at(a, _strike(90.0, 0.3), 0.0, 0.7)
	a = at(a, s.crackle(1.0, 220.0), 0.1, 0.4)
	return finish(a, 0.3)

func r_boss_strike_frost(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _strike(130.0, 0.2)
	a = at(a, s.decay(s.filter(s.crackle(0.8, 700.0, 0.4), HP, 3500), 0.25), 0.0, 0.9)
	for i in 7:
		a = at(a, bell(rr(2000, 4500), 0.5, 3.5, 1.5, 0.08, 0.2), rr(0.0, 0.3), rr(0.3, 0.6))
	return finish(a, 0.25)

func r_boss_strike_blink(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SAW, 3200.0, 180.0, 0.25, 4.0), 0.1, 0.002)
	a = s.filter_sweep(a, LP, 6000, 600, 1.0)
	a = at(a, _strike(100.0, 0.3), 0.2, 1.0)
	a = at(a, bell(466.2, 0.9, 5.1, 2.5, 0.2, 0.4), 0.2, 0.3)
	return finish(a, 0.25)

func r_boss_strike_breach(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(whoosh(1.0, 300, 2200, 0.7, 0.3, 2), [[0.0, 0.001], [0.2, 1.0], [1.0, 0.001]])
	a = at(a, _strike(80.0, 0.3), 0.0, 0.9)
	a = at(a, nzb(0.9, 0, HP, 3500, 1200, 0.8, 0.3), 0.05, 0.4)
	return finish(a, 0.3)

func r_boss_horn(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = brass(116.5, 1.2, 0.12, 300, 1800, 0.35)
	a = at(a, brass(174.6, 1.2, 0.12, 300, 2000, 0.35), 0.0, 0.8)
	a = at(a, brass(233.1, 1.0, 0.12, 300, 2200, 0.35), 0.2, 0.7)
	return finish(s.reverb(a, 1.0, 0.8, 0.4, 0.28, 0.6), 0.3)

func r_boss_exposed(_v: int) -> PackedFloat32Array:  # armour cracks: bright ring that says "hit it now"
	var a: PackedFloat32Array = nzb(0.05, 0, HP, 3000, 3000, 0.7, 0.012)
	a = at(a, bell(1568.0, 0.8, 2.41, 1.6, 0.12, 0.35), 0.0, 0.8)
	a = at(a, bell(2349.3, 0.7, 2.41, 1.4, 0.1, 0.3), 0.08, 0.7)
	a = at(a, bell(3136.0, 0.7, 2.41, 1.2, 0.1, 0.25), 0.16, 0.6)
	a = at(a, s.crackle(0.3, 600.0), 0.0, 0.4)
	return finish(s.echo(a, 0.1, 0.3, 0.6, 2), 0.1)

func r_boss_phase(_v: int) -> PackedFloat32Array:  # roar: dissonant swell then a stab
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 55.0, 80.0, 1.8, 1.0, 0.5, 9.0, 0.05), [[0.0, 0.001], [0.8, 1.0], [1.6, 0.7], [1.8, 0.001]])
	a = s.filter_sweep(a, LP, 400, 2200, 1.2)
	a = at(a, s.shape(s.osc(SAW, 77.8, 110.0, 1.8, 1.0, 0.5, 9.0, 0.05), [[0.0, 0.001], [0.8, 0.8], [1.8, 0.001]]), 0.0, 0.6)
	a = at(a, whoosh(1.0, 300, 2500, 0.8, 0.8, 1), 0.0, 0.5)
	a = at(a, _boom(0.9, 100.0, 38.0, 0.25, 0.4, 1.0, 0.2), 0.8, 0.9)
	return finish(a, 0.3)

func r_boss_defeat(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(1.5, 85.0, 30.0, 0.45, 0.8, 1.3, 0.3)
	for i in 10:
		a = at(a, thud(rr(120, 300), rr(50, 120), 0.1, 0.03), 0.2 + i * rr(0.08, 0.14), rr(0.3, 0.7))
	a = at(a, s.shape(whoosh(1.5, 400, 3500, 0.8, 0.9, 1), [[0.0, 0.001], [1.4, 0.4], [1.5, 0.001]]), 0.4, 0.5)
	for i in 3:
		a = at(a, box([392.0, 523.3, 659.3][i] * 2.0, 1.3, 0.6), 1.3 + i * 0.14, 0.5)
	return finish(s.reverb(a, 1.2, 0.82, 0.45, 0.3, 0.8), 0.5)

func r_wagon_roll(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(90.0, 60.0, 0.1, 0.04)
	a = at(a, nzb(0.35, 0, BP, 600 + v * 150, 420, 2.0, 0.15, 0.01), 0.0, 0.5)
	a = at(a, thud(80.0, 55.0, 0.1, 0.04), 0.25, 0.7)
	a = at(a, s.decay(s.osc(TRI, 380.0 + v * 50, 330.0, 0.2, 1.0, 0.5, 8.0, 0.04), 0.1, 0.02), 0.05, 0.25)
	return finish(a, 0.1)

func r_wagon_hit(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.06, 0, BP, 1600, 700, 1.2, 0.015)
	a = at(a, thud(200.0, 90.0, 0.15, 0.04), 0.0, 0.8)
	a = at(a, thud(300.0, 140.0, 0.1, 0.03, 3.0, TRI), 0.07, 0.5)
	return finish(a, 0.06)

func r_wagon_arrive(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = brass(392.0, 0.5, 0.05, 700, 2600)
	a = at(a, brass(523.3, 0.9, 0.05, 700, 3000), 0.25, 1.0)
	for i in 3:
		a = at(a, box([1046.5, 1318.5, 1568.0][i], 0.9, 0.5), 0.25 + i * 0.07, 0.5)
	a = at(a, nzb(0.2, 0, HP, 5500, 5500, 0.7, 0.07), 0.25, 0.1)
	return finish(s.reverb(a, 0.8, 0.78, 0.4, 0.25, 0.5), 0.2)

func r_wagon_wreck(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.8, 120.0, 50.0, 0.2, 0.9, 0.7, 0.14)
	for i in 6:
		a = at(a, thud(rr(220, 520), rr(100, 220), 0.06, 0.015, 2.0, TRI), 0.1 + i * rr(0.06, 0.12), rr(0.3, 0.7))
	a = at(a, s.decay(s.osc(TRI, 400.0, 130.0, 0.6, 1.0, 0.5, 5.0, 0.03), 0.3, 0.01), 0.3, 0.3)
	return finish(a, 0.2)

# ================================================================================================ Ink Trial
func r_swing_blade(v: int) -> PackedFloat32Array:
	var f: float = [3200.0, 2700.0, 3600.0][v % 3]
	var a: PackedFloat32Array = whoosh(0.11, f, f * 0.4, 0.9, 0.35)
	a = at(a, bell(1700.0 + v * 150, 0.1, 3.0, 0.6, 0.02, 0.04), 0.02, 0.12)
	return finish(a, 0.03)

func r_swing_blade_heavy(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.28, 1800, 500, 0.8, 0.3)
	a = at(a, thud(140.0, 60.0, 0.2, 0.06), 0.1, 0.8)
	a = at(a, nzb(0.05, 0, HP, 2200, 2200, 0.8, 0.012), 0.1, 0.5)
	return finish(a, 0.08)

func r_trial_arrow(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.pluck(150.0 + v * 15.0, 0.2, 0.99, 0.35), 0.05, 0.001)
	a = at(a, whoosh(0.18, 2800 - v * 300, 5200, 1.5, 0.4), 0.01, 0.55)
	return finish(a, 0.05)

func r_trial_arrow_full(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.pluck(110.0, 0.4, 0.997, 0.4), 0.14, 0.001)
	a = s.drive(a, 1.8)
	a = at(a, whoosh(0.4, 1500, 6000, 1.2, 0.3), 0.0, 0.7)
	a = at(a, bell(2093.0, 0.5, 2.76, 1.0, 0.08, 0.25), 0.02, 0.3)
	a = at(a, thud(100.0, 50.0, 0.2, 0.06), 0.0, 0.6)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.12, 0.2), 0.08)

func r_trial_fire(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(nzb(0.3, 0, BP, 700 + v * 120, 2200, 0.8, 5.0, 0.01, 1), [[0.0, 0.001], [0.06, 1.0], [0.3, 0.001]])
	a = s.drive(a, 2.0)
	a = at(a, s.decay(s.osc(SIN, 300.0, 900.0, 0.2, 0.7), 0.1), 0.0, 0.5)
	a = at(a, s.crackle(0.25, 160.0), 0.0, 0.4)
	return finish(a, 0.08)

func r_trial_hammer(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.25, 900, 300, 0.8, 0.5)
	a = at(a, _boom(0.55, 120.0, 45.0, 0.14, 0.3, 0.5, 0.1), 0.2, 1.0)
	a = at(a, bell(300.0, 0.4, 2.2, 1.6, 0.06, 0.12), 0.2, 0.3)
	return finish(a, 0.12)

func r_trial_dagger(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.06, 4600 - v * 400, 2200, 1.0, 0.4)
	a = at(a, nzb(0.02, 0, HP, 4800, 4800, 0.8, 0.004), 0.03, 0.6)
	return finish(a, 0.015)

func r_trial_thrust(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SAW, 900.0 + v * 150, 2400.0, 0.2, 0.5), 0.07, 0.004)
	a = s.filter(a, LP, 4500)
	a = at(a, box(2093.0, 0.3, 0.1), 0.04, 0.35)
	a = at(a, whoosh(0.18, 3500, 6000, 1.0, 0.5), 0.0, 0.3)
	return finish(a, 0.05)

func r_trial_hit(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.035, 0, BP, 2200 + v * 400, 1200, 1.0, 0.008)
	a = at(a, thud(210.0 - v * 25.0, 100.0, 0.07, 0.02), 0.0, 0.8)
	return finish(a, 0.02)

func r_trial_hit_heavy(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(130.0 + v * 15.0, 48.0, 0.28, 0.08)
	a = at(a, nzb(0.1, 0, BP, 1800, 500, 0.8, 0.03), 0.0, 0.9)
	a = at(a, nzb(0.025, 0, HP, 2800, 2800, 0.7, 0.007), 0.0, 0.6)
	a = at(a, bell(440.0 + v * 70, 0.25, 2.4, 1.4, 0.05, 0.09), 0.0, 0.25)
	return finish(a, 0.06)

func r_trial_hit_stab(v: int) -> PackedFloat32Array:  # backstab: sharp and bright
	var a: PackedFloat32Array = nzb(0.03, 0, HP, 4500, 4500, 0.8, 0.006)
	a = at(a, bell(2637.0 + v * 200, 0.3, 3.0, 1.2, 0.05, 0.12), 0.0, 0.5)
	a = at(a, thud(240.0, 110.0, 0.08, 0.025), 0.0, 0.7)
	return finish(a, 0.05)

func r_trial_guard_break(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = bell(500.0, 0.5, 2.41, 2.0, 0.06, 0.16)
	a = at(a, s.crackle(0.3, 800.0), 0.0, 0.7)
	a = at(a, thud(110.0, 50.0, 0.3, 0.09), 0.0, 0.9)
	for i in 4:
		a = at(a, bell(rr(1200, 3000), 0.3, 3.3, 1.2, 0.05, 0.1), rr(0.02, 0.2), 0.3)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.15, 0.25), 0.1)

func r_trial_blocked(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(170.0, 100.0, 0.08, 0.02, 2.0, TRI)
	a = at(a, bell(620.0, 0.18, 2.41, 1.0, 0.03, 0.05), 0.0, 0.4)
	return finish(a, 0.04)

func r_dodge_roll(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.28, 1500, 700, 0.7, 0.35, 1)
	a = at(a, nzb(0.1, 0, BP, 600, 400, 1.2, 0.04), 0.18, 0.4)
	return finish(a, 0.08)

func r_dodge_flip(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.3, 700, 3000, 0.8, 0.4, 1)
	a = at(a, s.decay(s.osc(SIN, 400.0, 900.0, 0.2, 0.7), 0.08), 0.0, 0.2)
	return finish(a, 0.08)

func r_dodge_blink(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SAW, 2800.0, 500.0, 0.1, 4.0), 0.04, 0.002)
	a = s.filter(a, LP, 5000)
	a = at(a, nzb(0.15, 0, BP, 3000, 1000, 1.0, 0.05), 0.0, 0.5)
	a = at(a, box(1318.5, 0.2, 0.07), 0.05, 0.3)
	return finish(a, 0.06)

func r_dodge_guard(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(150.0, 100.0, 0.08, 0.025, 2.0, TRI)
	a = at(a, bell(880.0, 0.3, 2.41, 1.2, 0.06, 0.1), 0.0, 0.5)
	return finish(a, 0.06)

func r_dodge_shadow(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.2, 4000, 1200, 1.0, 0.3)
	a = at(a, s.decay(s.osc(SAW, 300.0, 90.0, 0.2, 2.0), 0.08), 0.0, 0.35)
	return finish(a, 0.06)

func r_dodge_rise(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.3, 800, 3500, 0.9, 0.5)
	a = at(a, box(1046.5, 0.3, 0.12), 0.0, 0.3)
	a = at(a, box(1568.0, 0.3, 0.12), 0.08, 0.3)
	return finish(a, 0.08)

func r_dive_land(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.6, 130.0, 45.0, 0.14, 0.3, 0.6, 0.12)
	a = at(a, bell(1046.5, 0.5, 2.76, 1.4, 0.1, 0.25), 0.0, 0.3)
	return finish(a, 0.15)

## PERFECT DODGE: a rising reverse-swell whoosh that lands on a bright crystalline chord. Reads instantly on a phone speaker.
func r_perfect_dodge(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(whoosh(0.3, 1500, 6500, 1.2, 0.95, 0), [[0.0, 0.001], [0.28, 0.7], [0.3, 0.001]])
	a = at(a, bell(2637.0, 0.7, 2.76, 1.0, 0.08, 0.3), 0.26, 1.0)
	a = at(a, bell(3951.0, 0.7, 2.76, 0.9, 0.08, 0.25), 0.3, 0.7)
	a = at(a, bell(5274.0, 0.5, 2.76, 0.6, 0.05, 0.15), 0.34, 0.35)
	a = at(a, nzb(0.04, 0, HP, 5000, 5000, 0.7, 0.01), 0.26, 0.5)
	return finish(s.reverb(a, 0.6, 0.72, 0.3, 0.25, 0.4), 0.15)

## PARRY: a heavier ring (a steel clang) with a brass-bell body.
func r_parry(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.04, 0, HP, 2500, 2500, 0.7, 0.01)
	a = at(a, bell(1175.0, 0.9, 2.41, 2.2, 0.1, 0.4), 0.0, 1.0)
	a = at(a, bell(2093.0, 0.8, 3.07, 1.5, 0.08, 0.3), 0.0, 0.6)
	a = at(a, bell(3136.0, 0.6, 2.41, 1.2, 0.06, 0.2), 0.0, 0.4)
	a = at(a, thud(180.0, 80.0, 0.12, 0.04), 0.0, 0.6)
	return finish(s.reverb(a, 0.6, 0.72, 0.3, 0.2, 0.4), 0.15)

func r_guard_block(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(120.0, 60.0, 0.15, 0.05)
	a = at(a, bell(700.0, 0.3, 2.41, 1.4, 0.06, 0.1), 0.0, 0.6)
	a = at(a, nzb(0.04, 0, BP, 1500, 800, 1.0, 0.01), 0.0, 0.6)
	return finish(a, 0.08)

func r_hero_hurt(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(200.0 - v * 30.0, 70.0, 0.2, 0.06)
	a = at(a, nzb(0.1, 0, BP, 1400, 500, 0.9, 0.03), 0.0, 0.9)
	a = at(a, s.decay(s.osc(TRI, 420.0 - v * 40.0, 220.0, 0.18, 1.5, 0.5, 9.0, 0.05), 0.08, 0.004), 0.0, 0.4)
	return finish(a, 0.06)

func r_hero_hurt_heavy(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.45, 140.0, 48.0, 0.1, 0.3, 0.5, 0.1)
	a = at(a, s.decay(s.osc(TRI, 380.0, 130.0, 0.3, 1.5, 0.5, 8.0, 0.05), 0.12, 0.004), 0.0, 0.5)
	return finish(a, 0.1)

func r_hero_down(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(TRI, 440.0, 90.0, 1.0, 0.6, 0.5, 5.0, 0.03), 0.45, 0.01)
	a = at(a, _boom(0.8, 100.0, 36.0, 0.25, 0.4, 0.8, 0.18), 0.0, 0.8)
	a = at(a, box(311.1, 1.0, 0.5), 0.1, 0.3)
	return finish(s.reverb(a, 0.9, 0.78, 0.5, 0.25, 0.5), 0.3)

func r_ink_full(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.9)
	for i in 4:
		a = at(a, box([784.0, 987.8, 1174.7, 1568.0][i], 0.6, 0.3), i * 0.065, 0.7)
	a = at(a, s.shape(s.osc(SIN, 300.0, 900.0, 0.3, 0.6), [[0.0, 0.001], [0.25, 0.4], [0.3, 0.001]]), 0.0, 0.5)
	return finish(s.reverb(a, 0.6, 0.72, 0.4, 0.22, 0.4), 0.12)

func r_pickup_ink(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 300.0, 750.0, 0.14, 0.5), 0.06, 0.004)
	a = at(a, box(1318.5, 0.3, 0.12), 0.06, 0.5)
	return finish(a, 0.05)

func r_pickup_heart(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(659.3, 0.4, 0.2)
	a = at(a, box(830.6, 0.4, 0.2), 0.08, 0.9)
	a = at(a, box(987.8, 0.5, 0.25), 0.16, 0.9)
	return finish(s.reverb(a, 0.5, 0.7, 0.4, 0.15, 0.25), 0.1)

func r_round_clear(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = brass(392.0, 0.35, 0.03, 700, 2600)
	a = at(a, brass(494.0, 0.35, 0.03, 700, 2600), 0.18, 1.0)
	a = at(a, brass(587.3, 1.0, 0.04, 700, 3000, 0.4), 0.36, 1.0)
	for i in 3:
		a = at(a, box([1174.7, 1568.0, 1975.5][i], 1.0, 0.5), 0.36 + i * 0.07, 0.4)
	a = at(a, thud(90.0, 50.0, 0.3, 0.1), 0.36, 0.6)
	return finish(s.reverb(a, 0.9, 0.8, 0.4, 0.28, 0.6), 0.25)

func r_boon_pick(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.9)
	for i in 5:
		a = at(a, box(587.3 * pow(1.1892, i * 1.4), 0.7, 0.35), i * 0.06, 0.6)
	a = at(a, nzb(0.4, 0, HP, 6500, 6500, 0.7, 0.14), 0.1, 0.08)
	return finish(s.reverb(a, 0.8, 0.78, 0.4, 0.28, 0.5), 0.2)

func r_draft_open(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.8)
	for i in 3:
		a = at(a, whoosh(0.16, 3000, 1500, 1.0, 0.3, 1), i * 0.11, 0.7)
		a = at(a, thud(300.0, 180.0, 0.05, 0.015, 2.0, TRI), i * 0.11 + 0.09, 0.4)
	a = at(a, box(1318.5, 0.5, 0.25), 0.3, 0.45)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.15, 0.25), 0.1)

func r_foe_swipe(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.1, 2200 - v * 400, 800, 0.9, 0.4, 1)
	a = at(a, nzb(0.03, 0, BP, 1200, 700, 1.0, 0.008), 0.05, 0.6)
	return finish(a, 0.03)

func r_foe_slam(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.55, 100.0, 40.0, 0.13, 0.3, 0.6, 0.12)
	a = at(a, whoosh(0.2, 700, 250, 0.8, 0.3, 1), 0.0, 0.5)
	return finish(a, 0.15)

func r_foe_strike(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(180.0, 80.0, 0.14, 0.04)
	a = at(a, bell(560.0, 0.25, 2.41, 1.4, 0.05, 0.09), 0.0, 0.4)
	a = at(a, nzb(0.05, 0, BP, 1700, 800, 1.0, 0.012), 0.0, 0.6)
	return finish(a, 0.06)

func r_foe_quill(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 1800.0, 600.0, 0.22, 0.7), 0.1, 0.002)
	a = at(a, whoosh(0.22, 3500, 1200, 1.2, 0.3), 0.0, 0.5)
	a = at(a, s.decay(s.pluck(190.0, 0.15, 0.98, 0.4), 0.05, 0.001), 0.0, 0.5)
	return finish(a, 0.05)

func r_foe_tele(_v: int) -> PackedFloat32Array:  # short rising tick: "a red zone just appeared"
	var a: PackedFloat32Array = s.decay(s.osc(TRI, 700.0, 1100.0, 0.16, 0.7), 0.08, 0.004)
	a = at(a, nzb(0.02, 0, HP, 3500, 3500, 0.8, 0.005), 0.0, 0.3)
	return finish(a, 0.04)

func r_fuse_hiss(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.7, 1200.0, 0.3)
	a = s.filter(a, HP, 2800)
	a = s.shape(a, [[0.0, 0.3], [0.6, 1.0], [0.7, 0.001]])
	a = at(a, s.decay(s.osc(SQR, 1100.0, 2000.0, 0.7, 1.0, 0.3), 0.5, 0.05), 0.0, 0.1)
	return finish(s.filter(a, LP, 7000), 0.05)

func r_king_spear(_v: int) -> PackedFloat32Array:  # quill spikes erupt
	var a: PackedFloat32Array = nzb(0.05, 0, HP, 3000, 3000, 0.7, 0.012)
	a = at(a, thud(180.0, 70.0, 0.25, 0.07), 0.0, 1.0)
	a = at(a, s.decay(s.osc(SAW, 2400.0, 700.0, 0.2, 3.0), 0.06), 0.0, 0.4)
	a = at(a, bell(466.2, 0.5, 5.1, 2.0, 0.1, 0.2), 0.0, 0.3)
	return finish(a, 0.1)

func r_king_tide(_v: int) -> PackedFloat32Array:  # ink wave surges across the floor
	var a: PackedFloat32Array = s.shape(whoosh(1.2, 300, 1800, 0.7, 0.4, 2), [[0.0, 0.001], [0.35, 1.0], [1.2, 0.001]])
	a = at(a, thud(65.0, 45.0, 1.0, 0.4), 0.0, 0.9)
	a = at(a, nzb(0.8, 0, HP, 3000, 1200, 0.8, 0.3), 0.05, 0.25)
	return finish(a, 0.25)

func r_king_rain(v: int) -> PackedFloat32Array:  # ink drop lands
	var a: PackedFloat32Array = thud(150.0 + v * 20.0, 55.0, 0.3, 0.08)
	a = at(a, nzb(0.1, 0, BP, 1000, 400, 0.9, 0.03), 0.0, 0.8)
	a = at(a, s.decay(s.osc(SIN, 800.0, 200.0, 0.1, 3.0), 0.03), 0.0, 0.5)
	return finish(a, 0.1)

func r_king_stomp(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(1.0, 85.0, 32.0, 0.28, 0.5, 1.0, 0.22)
	a = at(a, thud(190.0, 60.0, 0.2, 0.06), 0.0, 0.7)
	a = at(a, nzb(0.05, 0, HP, 2000, 2000, 0.7, 0.012), 0.0, 0.8)
	return finish(a, 0.25)

func r_king_summon(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 80.0, 160.0, 0.8, 1.0, 0.5, 8.0, 0.04), [[0.0, 0.001], [0.5, 0.8], [0.8, 0.001]])
	a = s.filter(a, LP, 900)
	for i in 3:
		a = at(a, s.decay(s.osc(SIN, 900.0, 160.0, 0.2, 4.0), 0.07), 0.45 + i * 0.12, 0.7)
		a = at(a, nzb(0.1, 0, BP, 2000, 900, 1.0, 0.03), 0.45 + i * 0.12, 0.4)
	return finish(s.reverb(a, 0.6, 0.7, 0.4, 0.18, 0.3), 0.15)

# ================================================================================================ stingers
func r_stinger_victory(_v: int) -> PackedFloat32Array:  # D major fanfare: brass + music box + timpani
	var a := s.zeros(4.0)
	var seq := [[293.7, 0.0, 0.3], [369.99, 0.3, 0.3], [440.0, 0.6, 0.3], [587.3, 0.9, 1.6]]
	for e in seq:
		a = at(a, brass(e[0], e[2] + 0.2, 0.03, 700, 2800, 0.25), e[1], 0.9)
		a = at(a, brass(e[0] * 0.5, e[2] + 0.2, 0.03, 400, 1500, 0.25), e[1], 0.5)
	for e2 in [[587.3, 0.9], [740.0, 1.0], [880.0, 1.1], [1174.7, 1.2]]:
		a = at(a, box(e2[0] * 2.0, 2.0, 1.0), e2[1], 0.35)
	a = at(a, thud(80.0, 50.0, 0.6, 0.2), 0.0, 0.8)
	a = at(a, thud(80.0, 50.0, 0.8, 0.3), 0.9, 1.0)
	a = at(a, nzb(0.8, 0, HP, 5500, 5500, 0.7, 0.3, 0.02), 0.9, 0.1)
	return finish(s.reverb(a, 1.0, 0.8, 0.4, 0.28, 0.6), 0.4)

func r_stinger_defeat(_v: int) -> PackedFloat32Array:  # slow descending minor
	var a := s.zeros(3.4)
	var seq := [[293.7, 0.0, 0.5], [261.6, 0.5, 0.5], [233.1, 1.0, 0.5], [220.0, 1.5, 1.3]]
	for e in seq:
		a = at(a, s.adsr(s.filter(s.osc(SAW, e[0], e[0], e[2] + 0.3, 1.0, 0.5, 4.5, 0.008), LP, 1200), 0.08, 0.2, 0.7, 0.3), e[1], 0.7)
		a = at(a, box(e[0] * 2.0, 1.2, 0.6), e[1], 0.25)
	a = at(a, thud(70.0, 40.0, 1.0, 0.4), 1.5, 0.8)
	return finish(s.reverb(a, 1.0, 0.8, 0.5, 0.3, 0.6), 0.5)
