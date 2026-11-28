extends RefCounted
## Offline synthesis kit for Inkbound's soundscape (pure GDScript, no assets, deterministic under the seed).
## Every buffer is a mono PackedFloat32Array at `sr` Hz. Functions return new buffers; mix() returns the destination so
## callers always write `dst = s.mix(dst, ...)` (packed arrays may or may not be shared by reference).
## Used only by tools/generate_audio.gd; nothing in the game loads this file.

const SIN = 0
const TRI = 1
const SAW = 2
const SQR = 3
const LP = 0
const HP = 1
const BP = 2
const NOTCH = 3

var sr: int = 22050
var rng := RandomNumberGenerator.new()

func _init(rate: int = 22050, seed_value: int = 1):
	sr = rate
	rng.seed = seed_value

static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)

static func db(x: float) -> float:
	return pow(10.0, x / 20.0)

# ------------------------------------------------------------------------------------------------ buffers / mixing
func zeros(sec: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(maxi(1, int(ceil(sec * sr))))
	return a

func mix(dst: PackedFloat32Array, src: PackedFloat32Array, at: float = 0.0, gain: float = 1.0, wrap: bool = false) -> PackedFloat32Array:
	var off := int(round(at * sr))
	var n := src.size()
	var dn := dst.size()
	if wrap:
		for i in n:
			dst[(off + i) % dn] += src[i] * gain
	else:
		if off + n > dn:
			dst.resize(off + n)
		for i in n:
			dst[off + i] += src[i] * gain
	return dst

func scaled(a: PackedFloat32Array, g: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(a.size())
	for i in a.size():
		o[i] = a[i] * g
	return o

func mul(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := mini(a.size(), b.size())
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		o[i] = a[i] * b[i]
	return o

func peak(a: PackedFloat32Array) -> float:
	var p := 0.0
	for v in a:
		p = maxf(p, absf(v))
	return p

func rms(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += v * v
	return sqrt(s / a.size())

func normalize(a: PackedFloat32Array, peak_db: float) -> PackedFloat32Array:
	var p := peak(a)
	if p < 1e-9:
		return a
	return scaled(a, db(peak_db) / p)

func remove_dc(a: PackedFloat32Array) -> PackedFloat32Array:
	var m := 0.0
	for v in a:
		m += v
	m /= maxi(1, a.size())
	var o := PackedFloat32Array()
	o.resize(a.size())
	for i in a.size():
		o[i] = a[i] - m
	return o

## Linear fade in / fade out (seconds) so every one-shot starts and ends at exactly zero.
func edges(a: PackedFloat32Array, fade_in: float = 0.002, fade_out: float = 0.01) -> PackedFloat32Array:
	var n := a.size()
	var fi := maxi(1, int(fade_in * sr))
	var fo := maxi(1, int(fade_out * sr))
	for i in mini(fi, n):
		a[i] *= float(i) / fi
	for i in mini(fo, n):
		a[n - 1 - i] *= float(i) / fo
	a[n - 1] = 0.0
	return a

## Piecewise gain curve: pts = [[seconds, gain], ...]; interpolates exponentially between positive gains, linearly otherwise.
func shape(a: PackedFloat32Array, pts: Array) -> PackedFloat32Array:
	var n := a.size()
	var o := PackedFloat32Array()
	o.resize(n)
	var seg := 0
	for i in n:
		var t := float(i) / sr
		while seg < pts.size() - 2 and t >= pts[seg + 1][0]:
			seg += 1
		var p0: Array = pts[seg]
		var p1: Array = pts[mini(seg + 1, pts.size() - 1)]
		var g: float
		if t <= p0[0]:
			g = p0[1]
		elif t >= p1[0]:
			g = p1[1]
		else:
			var k: float = (t - p0[0]) / maxf(1e-9, p1[0] - p0[0])
			if p0[1] > 1e-5 and p1[1] > 1e-5:
				g = p0[1] * pow(p1[1] / p0[1], k)
			else:
				g = lerpf(p0[1], p1[1], k)
		o[i] = a[i] * g
	return o

## Attack / exponential decay (time constant tau) / optional release fade over the last `rel` seconds.
func decay(a: PackedFloat32Array, tau: float, attack: float = 0.003, rel: float = 0.0) -> PackedFloat32Array:
	var n := a.size()
	var at := maxi(1, int(attack * sr))
	var rl := int(rel * sr)
	for i in n:
		var g := exp(-float(i) / (tau * sr))
		if i < at:
			g *= float(i) / at
		if rl > 0 and i > n - rl:
			g *= float(n - i) / rl
		a[i] *= g
	return a

func adsr(a: PackedFloat32Array, atk: float, dec: float, sus: float, rel: float) -> PackedFloat32Array:
	var n := a.size()
	var ai := maxi(1, int(atk * sr))
	var di := maxi(1, int(dec * sr))
	var ri := maxi(1, int(rel * sr))
	for i in n:
		var g: float
		if i < ai:
			g = float(i) / ai
		elif i < ai + di:
			g = lerpf(1.0, sus, float(i - ai) / di)
		else:
			g = sus
		if i > n - ri:
			g *= float(n - i) / ri
		a[i] *= g
	return a

# ------------------------------------------------------------------------------------------------ oscillators
static func _blep(t: float, dt: float) -> float:
	if t < dt:
		var x := t / dt
		return x + x - x * x - 1.0
	elif t > 1.0 - dt:
		var x2 := (t - 1.0) / dt
		return x2 * x2 + x2 + x2 + 1.0
	return 0.0

## Band-limited oscillator with an exponential pitch glide f0 -> f1 (curve > 1 moves early, < 1 late), optional vibrato.
func osc(shape_id: int, f0: float, f1: float, dur: float, curve: float = 1.0, pw: float = 0.5, vib_hz: float = 0.0, vib_depth: float = 0.0) -> PackedFloat32Array:
	var n := int(dur * sr)
	var o := PackedFloat32Array()
	o.resize(n)
	var ph := 0.0
	var lr := log(maxf(f1, 1.0) / maxf(f0, 1.0))
	var vph := rng.randf()
	for i in n:
		var t := float(i) / maxf(1.0, n - 1.0)
		var f := f0 * exp(lr * pow(t, 1.0 / curve))
		if vib_depth > 0.0:
			f *= 1.0 + vib_depth * sin(TAU * (vph + vib_hz * float(i) / sr))
		var dt := f / sr
		ph += dt
		ph -= floorf(ph)
		var v: float
		if shape_id == SIN:
			v = sin(TAU * ph)
		elif shape_id == TRI:
			v = 4.0 * absf(ph - 0.5) - 1.0
		elif shape_id == SAW:
			v = 2.0 * ph - 1.0 - _blep(ph, dt)
		else:
			v = (1.0 if ph < pw else -1.0) + _blep(ph, dt) - _blep(fposmod(ph + 1.0 - pw, 1.0), dt)
		o[i] = v
	return o

func sine(f: float, dur: float) -> PackedFloat32Array:
	return osc(SIN, f, f, dur)

## Two-operator FM voice: bells, mallets, music-box. idx_tau shapes brightness, amp_tau the loudness.
func fm(f: float, ratio: float, index: float, dur: float, idx_tau: float, amp_tau: float, feedback: float = 0.0) -> PackedFloat32Array:
	var n := int(dur * sr)
	var o := PackedFloat32Array()
	o.resize(n)
	var pc := 0.0
	var pm := 0.0
	var last := 0.0
	for i in n:
		var t := float(i) / sr
		pm += f * ratio / sr
		var m := sin(TAU * pm + feedback * last)
		last = m
		pc += f / sr
		o[i] = sin(TAU * pc + index * exp(-t / idx_tau) * m) * exp(-t / amp_tau)
	return o

## Karplus-Strong string with fractional-delay tuning. damp 0..1 = loop lowpass (lower = duller), decay ~0.99..0.9999.
func pluck(f: float, dur: float, decay_k: float = 0.996, damp: float = 0.5, pos: float = 0.0) -> PackedFloat32Array:
	var n := int(dur * sr)
	var o := PackedFloat32Array()
	o.resize(n)
	var d := float(sr) / f - 0.5
	var len := maxi(2, int(floor(d)))
	var frac := d - len
	var apc := (1.0 - frac) / (1.0 + frac)
	var line := PackedFloat32Array()
	line.resize(len)
	var prev := 0.0
	for i in len:
		var w := rng.randf_range(-1.0, 1.0)
		prev = lerpf(w, prev, 0.5 * (1.0 - damp) + 0.2)  # excitation lowpass: dull plucks for low damp
		line[i] = prev
	if pos > 0.0:  # pick position comb: softens the tone
		var k := maxi(1, int(pos * len))
		var l2 := line.duplicate()
		for i in len:
			line[i] = l2[i] - l2[(i + k) % len]
	var idx := 0
	var ap_x := 0.0
	var ap_y := 0.0
	for i in n:
		var cur := line[idx]
		var nxt := line[(idx + 1) % len]
		var lp := (cur * (1.0 + damp) + nxt * (1.0 - damp)) * 0.5 * decay_k
		# fractional delay all-pass
		var y := apc * lp + ap_x - apc * ap_y
		ap_x = lp
		ap_y = y
		line[idx] = y
		o[i] = cur
		idx = (idx + 1) % len
	return o

# ------------------------------------------------------------------------------------------------ noise
## kind: 0 white, 1 pink-ish, 2 brown
func noise(dur: float, kind: int = 0) -> PackedFloat32Array:
	var n := int(dur * sr)
	var o := PackedFloat32Array()
	o.resize(n)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var br := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		if kind == 0:
			o[i] = w
		elif kind == 1:
			b0 = 0.99765 * b0 + w * 0.0990460
			b1 = 0.96300 * b1 + w * 0.2965164
			b2 = 0.57000 * b2 + w * 1.0526913
			o[i] = (b0 + b1 + b2 + w * 0.1848) * 0.3
		else:
			br = (br + 0.02 * w) / 1.02
			o[i] = br * 3.5
	return o

## Random crackle: sparse impulses (paper rustle, embers). density = impulses per second.
func crackle(dur: float, density: float, amp_var: float = 1.0) -> PackedFloat32Array:
	var n := int(dur * sr)
	var o := PackedFloat32Array()
	o.resize(n)
	var p := density / sr
	for i in n:
		if rng.randf() < p:
			o[i] = rng.randf_range(-1.0, 1.0) * lerpf(1.0, rng.randf(), amp_var)
	return o

# ------------------------------------------------------------------------------------------------ filters
func _coefs(kind: int, f: float, q: float) -> Array:
	var fc := clampf(f, 20.0, sr * 0.45)
	var w := TAU * fc / sr
	var cw := cos(w)
	var al := sin(w) / (2.0 * maxf(0.05, q))
	var b0: float
	var b1: float
	var b2: float
	if kind == LP:
		b0 = (1.0 - cw) * 0.5
		b1 = 1.0 - cw
		b2 = b0
	elif kind == HP:
		b0 = (1.0 + cw) * 0.5
		b1 = -(1.0 + cw)
		b2 = b0
	elif kind == BP:
		b0 = al
		b1 = 0.0
		b2 = -al
	else:
		b0 = 1.0
		b1 = -2.0 * cw
		b2 = 1.0
	var a0 := 1.0 + al
	return [b0 / a0, b1 / a0, b2 / a0, -2.0 * cw / a0, (1.0 - al) / a0]

func filter(a: PackedFloat32Array, kind: int, f: float, q: float = 0.707) -> PackedFloat32Array:
	return filter_sweep(a, kind, f, f, q)

## Biquad whose cutoff glides exponentially f0 -> f1 across the buffer (filter sweeps = whooshes, wind, risers).
func filter_sweep(a: PackedFloat32Array, kind: int, f0: float, f1: float, q: float = 0.707) -> PackedFloat32Array:
	var n := a.size()
	var o := PackedFloat32Array()
	o.resize(n)
	var c := _coefs(kind, f0, q)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var lr := log(maxf(f1, 1.0) / maxf(f0, 1.0))
	for i in n:
		if f0 != f1 and (i & 7) == 0:
			c = _coefs(kind, f0 * exp(lr * float(i) / maxf(1.0, n - 1.0)), q)
		var x := a[i]
		var y: float = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		o[i] = y
	return o

# ------------------------------------------------------------------------------------------------ effects
func drive(a: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(a.size())
	var nrm := tanh(k)
	for i in a.size():
		o[i] = tanh(a[i] * k) / nrm
	return o

func crush(a: PackedFloat32Array, bits: int, hold: int = 1) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(a.size())
	var lv := float(1 << bits)
	var h := 0.0
	for i in a.size():
		if i % hold == 0:
			h = roundf(a[i] * lv) / lv
		o[i] = h
	return o

func echo(a: PackedFloat32Array, delay: float, fb: float, wet: float, taps: int = 4, tone_hz: float = 0.0) -> PackedFloat32Array:
	var d := maxi(1, int(delay * sr))
	var n := a.size() + d * taps
	var o := PackedFloat32Array()
	o.resize(n)
	for i in a.size():
		o[i] = a[i]
	var lp := 0.0
	var kf := 1.0 if tone_hz <= 0.0 else 1.0 - exp(-TAU * tone_hz / sr)
	for i in range(d, n):
		lp += (o[i - d] * fb - lp) * kf
		o[i] += lp * wet
	return o

## Schroeder/Freeverb-style reverb. room scales the delay lengths, damp lowpasses the feedback. With wrap=true the buffer is
## treated as a circular loop (music): the tail folds back onto the start so loops are seamless.
func reverb(a: PackedFloat32Array, room: float = 1.0, fb: float = 0.82, damp: float = 0.35, wet: float = 0.25, tail: float = 0.0, wrap: bool = false) -> PackedFloat32Array:
	var n0 := a.size()
	var n := n0 + (0 if wrap else int(tail * sr))
	var cd := [1116, 1188, 1277, 1356, 1422, 1491]
	var ad := [225, 556, 441]
	var scale := float(sr) / 44100.0 * room
	var nc := cd.size()
	var na := ad.size()
	var clen := PackedInt32Array()
	var coff := PackedInt32Array()
	var cpos := PackedInt32Array()
	var tot := 0
	for d in cd:
		var l := maxi(8, int(d * scale))
		clen.append(l)
		coff.append(tot)
		cpos.append(0)
		tot += l
	var cb := PackedFloat32Array()
	cb.resize(tot)
	var clp := PackedFloat32Array()
	clp.resize(nc)
	var alen := PackedInt32Array()
	var aoff := PackedInt32Array()
	var apos := PackedInt32Array()
	var atot := 0
	for d in ad:
		var l2 := maxi(8, int(d * scale))
		alen.append(l2)
		aoff.append(atot)
		apos.append(0)
		atot += l2
	var ab := PackedFloat32Array()
	ab.resize(atot)
	var o := PackedFloat32Array()
	o.resize(n)
	var passes := 2 if wrap else 1
	var total := n * passes
	var out_from := n * (passes - 1)
	for i in total:
		var x := 0.0
		if wrap:
			x = a[i % n0]
		elif i < n0:
			x = a[i]
		var acc := 0.0
		for c in nc:
			var p := cpos[c]
			var y := cb[coff[c] + p]
			clp[c] = y * (1.0 - damp) + clp[c] * damp
			cb[coff[c] + p] = x * 0.3 + clp[c] * fb
			cpos[c] = (p + 1) % clen[c]
			acc += y
		acc /= nc * 0.5
		for k in na:
			var q := apos[k]
			var z := ab[aoff[k] + q]
			ab[aoff[k] + q] = acc + z * 0.5
			acc = z - acc * 0.5
			apos[k] = (q + 1) % alen[k]
		if i >= out_from:
			var j := i - out_from
			o[j] = (a[j] if j < n0 else 0.0) + acc * wet
	return o

## "Virtual bass": phone speakers cannot reproduce anything much below ~250 Hz, so thumps and bass lines would vanish. Take the
## low band, saturate it (which creates 3rd/5th harmonics an octave or two up, where the speaker can sing) and mix those back in.
## split_hz = top of the band to enhance; amount ~ 0.5-1.2 (harmonic level relative to the low band's level).
func exciter(a: PackedFloat32Array, split_hz: float = 220.0, amount: float = 0.8) -> PackedFloat32Array:
	var low: PackedFloat32Array = filter(a, LP, split_hz, 0.707)
	var lr := rms(low)
	if lr < 1e-6:
		return a
	var h: PackedFloat32Array = drive(scaled(low, 1.0 / maxf(lr * 2.0, 1e-4)), 2.5)
	h = filter(h, HP, split_hz * 1.2, 0.707)
	h = filter(h, LP, split_hz * 7.0, 0.707)
	var hr := rms(h)
	if hr < 1e-9:
		return a
	var o := PackedFloat32Array()
	o.resize(a.size())
	var g := amount * lr / hr
	for i in a.size():
		o[i] = a[i] + h[i] * g
	return o

## Phone-speaker model used by the verification: 4th-order high-pass near 300 Hz and a gentle low-pass near 9 kHz.
func phone(a: PackedFloat32Array) -> PackedFloat32Array:
	var o: PackedFloat32Array = filter(filter(a, HP, 300.0, 0.707), HP, 300.0, 0.707)
	return filter(o, LP, minf(9000.0, sr * 0.45), 0.707)

# ------------------------------------------------------------------------------------------------ file output
func write_wav(path: String, a: PackedFloat32Array, rate: int = 0) -> int:
	var r := rate if rate > 0 else sr
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_CREATE
	var n := a.size()
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + n * 2)
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(r)
	f.store_32(r * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(n * 2)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, clampi(int(round(a[i] * 32767.0)), -32767, 32767))
	f.store_buffer(bytes)
	f.close()
	return OK
