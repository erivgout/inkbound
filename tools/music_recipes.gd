extends RefCounted
## Inkbound's original score, composed in code and rendered with the Synth kit. Five seamless loops share one "paper
## kingdom" identity: music-box and glass bells (the kingdom's toys), plucked lute and pizzicato (the army's strings),
## a breathy paper-flute for melody, soft felt drums and brushed-noise snares (rustling paper), brass for danger.
##
##   menu         "Inkwell Lullaby"      G major   waltz 3/4  90 bpm  12 bars  ~24.0 s   home / armory / campaign map / results
##   battle       "March of the Pages"   D major   4/4  136 bpm  16 bars  ~28.2 s   campaign stages 1-24, Quick, Hell < wave 6
##   battle_late  "The Long Ink-Run"     A minor   4/4  144 bpm  16 bars  ~26.7 s   campaign stages 25-42, Hell wave 6+, Special
##   boss         "Gatekeeper's Toll"    D minor   4/4  112 bpm  12 bars  ~25.7 s   any boss on the field, the Blotted King duel
##   trial        "Arena of Ink"         E minor   4/4  140 bpm  16 bars  ~27.4 s   Ink Trial rounds 1-4
##
## Every voice is written into the buffer with wrap-around indexing and the master reverb folds its tail back onto the
## start, so the loop has no seam: the last sample flows into the first.

const Synth = preload("res://tools/synth.gd")
const RATE = 12000
const TRACKS = ["menu", "battle", "battle_late", "boss", "trial"]
const NOTE_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

var synth: Synth
var s: Synth
var buf: PackedFloat32Array
var spb := 0.5   # seconds per beat
var bpb := 4     # beats per bar
var bars := 16

func _init():
	synth = Synth.new(RATE, 77)
	s = synth

# ================================================================================================ notation helpers
static func midi(name: String) -> int:
	var pc: int = NOTE_PC[name[0]]
	var i := 1
	if name[i] == "#":
		pc += 1
		i += 1
	elif name[i] == "b":
		pc -= 1
		i += 1
	return 12 * (int(name.substr(i)) + 1) + pc

## chord symbol -> [root_pc, minor?, kind]; kind "" triad, "7" dominant seventh
static func chord_pcs(sym: String) -> Array:
	var pc: int = NOTE_PC[sym[0]]
	var i := 1
	if sym.length() > i and sym[i] == "#":
		pc += 1
		i += 1
	elif sym.length() > i and sym[i] == "b":
		pc -= 1
		i += 1
	var rest := sym.substr(i)
	var minor := rest.begins_with("m")
	var third := 3 if minor else 4
	var out := [pc % 12, (pc + third) % 12, (pc + 7) % 12]
	if rest.ends_with("7"):
		out.append((pc + 10) % 12)
	return out

## lowest pitch >= base with the given pitch class
static func pitch_at(pc: int, base: int) -> int:
	var m := base
	while m % 12 != pc % 12:
		m += 1
	return m

func clear(total_bars: int, beats_per_bar: int, bpm: float):
	bars = total_bars
	bpb = beats_per_bar
	spb = 60.0 / bpm
	buf = s.zeros(float(total_bars * beats_per_bar) * spb)
	# make the length an exact multiple so the loop is sample-exact
	buf.resize(int(round(float(total_bars * beats_per_bar) * spb * RATE)))

func put(note: PackedFloat32Array, beat: float, gain: float):
	buf = s.mix(buf, note, beat * spb, gain, true)

## melody text per bar: "D5:1 F#5:.5 r:1 ..." (note:beats). Returns nothing; renders with `voice` (a Callable(midi, dur_s)).
func melody(lines: Array, voice: Callable, gain: float, transpose: int = 0, from_bar: int = 0, vel_jitter: float = 0.1):
	for b in lines.size():
		var beat := float((from_bar + b) * bpb)
		for tok in str(lines[b]).split(" ", false):
			var p := tok.split(":")
			var d := float(p[1])
			if p[0] != "r":
				var v := 1.0 + s.rng.randf_range(-vel_jitter, vel_jitter)
				put(voice.call(midi(p[0]) + transpose, d * spb), beat, gain * v)
			beat += d

## drum grid: one pattern string per bar (16th steps), or a single string used for every bar.
func grid(patterns, fn: Callable, gain: float, steps_per_beat: int = 4, from_bar: int = 0, to_bar: int = -1):
	var last := bars if to_bar < 0 else to_bar
	for b in range(from_bar, last):
		var pat: String = patterns if patterns is String else str(patterns[(b - from_bar) % patterns.size()])
		for i in pat.length():
			var c := pat[i]
			if c == ".":
				continue
			var g := gain * (1.25 if c == "X" else (0.45 if c == "o" else 1.0)) * (1.0 + s.rng.randf_range(-0.08, 0.08))
			put(fn.call(), float(b * bpb) + float(i) / steps_per_beat, g)

# ================================================================================================ voices
func v_lute(m: int, dur_s: float, bright: float = 0.55) -> PackedFloat32Array:
	var len := clampf(dur_s * 1.5 + 0.25, 0.4, 1.2)
	return s.decay(s.pluck(Synth.hz(m), len, 0.9965, bright), len * 0.4, 0.003, 0.08)

func v_pizz(m: int, dur_s: float) -> PackedFloat32Array:
	var len := clampf(dur_s + 0.15, 0.3, 0.7)
	return s.decay(s.pluck(Synth.hz(m), len, 0.985, 0.35), len * 0.35, 0.002, 0.05)

func v_box(m: int, dur_s: float) -> PackedFloat32Array:
	var f := Synth.hz(m)
	var len := clampf(dur_s + 0.5, 0.6, 1.6)
	var a: PackedFloat32Array = s.fm(f, 4.0, 1.0, len, 0.05, 0.5)
	a = s.mix(a, s.decay(s.sine(f, len), 0.6, 0.002), 0.0, 0.3)
	return s.decay(a, len * 0.8, 0.002, 0.1)

func v_flute(m: int, dur_s: float) -> PackedFloat32Array:
	var f := Synth.hz(m)
	var n := dur_s + 0.16
	var a: PackedFloat32Array = s.osc(Synth.SIN, f, f, n, 1.0, 0.5, 5.0, 0.007)
	a = s.mix(a, s.osc(Synth.TRI, f, f, n, 1.0, 0.5, 5.0, 0.007), 0.0, 0.25)
	a = s.mix(a, s.osc(Synth.SIN, f * 2.0, f * 2.0, n), 0.0, 0.08)
	var breath: PackedFloat32Array = s.filter(s.noise(n, 1), Synth.BP, f * 2.0, 1.2)
	breath = s.shape(breath, [[0.0, 0.0], [0.04, 0.5], [0.12, 0.12], [n, 0.06]])
	a = s.mix(a, breath, 0.0, 0.12)
	return s.adsr(a, 0.05, 0.08, 0.85, 0.12)

func v_pad(m: int, dur_s: float) -> PackedFloat32Array:
	var f := Synth.hz(m)
	var n := dur_s + 0.7
	var a: PackedFloat32Array = s.osc(Synth.SAW, f * 0.997, f * 0.997, n)
	a = s.mix(a, s.osc(Synth.SAW, f * 1.004, f * 1.004, n), 0.0, 1.0)
	a = s.filter(a, Synth.LP, 1000.0, 0.7)
	return s.adsr(a, 0.45, 0.3, 0.8, 0.6)

func v_brass(m: int, dur_s: float) -> PackedFloat32Array:
	var f := Synth.hz(m)
	var n := dur_s + 0.12
	var a: PackedFloat32Array = s.osc(Synth.SAW, f, f, n, 1.0, 0.5, 5.0, 0.004)
	a = s.mix(a, s.osc(Synth.SAW, f * 1.006, f * 1.006, n), 0.0, 0.8)
	a = s.filter_sweep(a, Synth.LP, 450.0, 2200.0, 0.9)
	return s.adsr(a, 0.05, n * 0.3, 0.75, 0.1)

func v_bass(m: int, dur_s: float) -> PackedFloat32Array:
	var f := Synth.hz(m)
	var n := clampf(dur_s + 0.12, 0.25, 1.4)
	var a: PackedFloat32Array = s.osc(Synth.SIN, f, f, n)
	a = s.mix(a, s.osc(Synth.TRI, f * 2.0, f * 2.0, n), 0.0, 0.28)
	a = s.mix(a, s.pluck(f * 2.0, n, 0.98, 0.3), 0.0, 0.18)
	return s.decay(a, clampf(dur_s * 0.9, 0.18, 0.7), 0.004, 0.05)

func k_kick() -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(Synth.SIN, 125.0, 45.0, 0.28, 4.0), 0.09, 0.002)
	return s.mix(a, s.decay(s.filter(s.noise(0.02, 0), Synth.LP, 1800), 0.005, 0.001), 0.0, 0.3)

func k_snare() -> PackedFloat32Array:  # rustling-paper snare: bandpassed noise with a soft body
	var a: PackedFloat32Array = s.decay(s.filter(s.noise(0.2, 0), Synth.BP, 2300, 0.8), 0.05, 0.002)
	return s.mix(a, s.decay(s.osc(Synth.TRI, 210.0, 150.0, 0.12, 1.5), 0.04, 0.002), 0.0, 0.5)

func k_brush() -> PackedFloat32Array:
	return s.decay(s.filter(s.noise(0.25, 1), Synth.BP, 3200, 0.5), 0.09, 0.012)

func k_hat() -> PackedFloat32Array:
	return s.decay(s.filter(s.noise(0.06, 0), Synth.HP, 6000), 0.012, 0.001)

func k_shaker() -> PackedFloat32Array:
	return s.decay(s.filter(s.noise(0.09, 0), Synth.BP, 5200, 0.7), 0.025, 0.006)

func k_wood() -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(Synth.SIN, 1050.0, 860.0, 0.06, 1.0), 0.012, 0.001)
	return s.mix(a, s.decay(s.filter(s.noise(0.01, 0), Synth.HP, 2500), 0.003, 0.0005), 0.0, 0.4)

func k_tom(f: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(Synth.SIN, f * 1.4, f, 0.35, 3.0), 0.14, 0.002)
	return s.mix(a, s.decay(s.filter(s.noise(0.05, 0), Synth.LP, 1500), 0.012, 0.001), 0.0, 0.3)

func k_taiko() -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(Synth.SIN, 120.0, 52.0, 0.7, 3.0), 0.24, 0.002)
	a = s.mix(a, s.decay(s.filter(s.noise(0.08, 0), Synth.LP, 1100), 0.02, 0.001), 0.0, 0.5)
	return s.drive(a, 1.4)

func k_crash() -> PackedFloat32Array:
	return s.decay(s.filter(s.noise(1.6, 0), Synth.HP, 4200), 0.55, 0.003)

func k_bell(m: int) -> PackedFloat32Array:
	return s.fm(Synth.hz(m), 2.76, 1.3, 1.6, 0.18, 0.6)

# ================================================================================================ chord-driven parts
## chords: one symbol per bar. Bass pattern: per-bar list of [beat, which(0 root,1 fifth,2 octave), dur].
func bass_line(chords: Array, pattern: Array, voice: Callable, gain: float, base: int = 36):
	for b in chords.size():
		var pcs := chord_pcs(chords[b])
		var root := pitch_at(pcs[0], base)
		for e in pattern:
			var m := root + (0 if e[1] == 0 else (7 if e[1] == 1 else 12))
			put(voice.call(m, float(e[2]) * spb), float(b * bpb) + float(e[0]), gain)

func pad_chords(chords: Array, gain: float, base: int = 52):
	for b in chords.size():
		var pcs := chord_pcs(chords[b])
		var prev := ""
		if b > 0 and chords[b - 1] == chords[b]:
			continue
		var len_bars := 1
		while b + len_bars < chords.size() and chords[b + len_bars] == chords[b]:
			len_bars += 1
		for pc in pcs.slice(0, 3):
			put(v_pad(pitch_at(pc, base), float(len_bars * bpb) * spb), float(b * bpb), gain)

## chord strums / arpeggios on a 16th grid: pattern string of digits (chord tone index) and '.'; digits 0-5 index
## [root, third, fifth, octave, third+12, fifth+12] above `base`.
func arp(chords: Array, pattern: String, voice: Callable, gain: float, base: int = 55, per_beat: int = 4, from_bar: int = 0):
	for b in chords.size():
		var pcs := chord_pcs(chords[b])
		var tones := [pitch_at(pcs[0], base), pitch_at(pcs[1], base), pitch_at(pcs[2], base)]
		tones.append(tones[0] + 12)
		tones.append(tones[1] + 12)
		tones.append(tones[2] + 12)
		for i in pattern.length():
			if pattern[i] == ".":
				continue
			var t: int = tones[int(pattern[i])]
			put(voice.call(t, spb / per_beat * 2.0), float((from_bar + b) * bpb) + float(i) / per_beat, gain * (1.0 + s.rng.randf_range(-0.08, 0.08)))

## Mastering chain. Everything that has memory (reverb, high-pass, bass exciter, anti-alias low-pass) runs over TWO LAPS of the
## loop and keeps the second, so the filter state at the end of the loop is exactly the state at its start: the seam is invisible.
func master(drive_k: float, wet: float, room: float, peak_db: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.drive(buf, drive_k)
	a = s.reverb(a, room, 0.8, 0.45, wet, 0.0, true)
	var n := a.size()
	var two := PackedFloat32Array()
	two.append_array(a)
	two.append_array(a)
	two = s.filter(two, Synth.HP, 45.0, 0.707)
	two = s.exciter(two, 200.0, 0.7)                       # bass and kick stay audible on a phone speaker
	two = s.filter(two, Synth.LP, RATE * 0.43, 0.707)      # anti-alias: saw/FM partials above Nyquist
	a = two.slice(n, 2 * n)
	a = s.remove_dc(a)
	return s.normalize(a, peak_db)

func render(track: String) -> Dictionary:
	call("track_" + track)
	return {"buf": buf, "rate": RATE}

# ================================================================================================ 1. menu
func track_menu():
	clear(12, 3, 90.0)
	var chords := ["G", "Em", "C", "D", "G", "Em", "Am", "D", "G", "C", "Am", "D"]
	var tune := [
		"B4:1 D5:1 G5:1", "E5:1.5 D5:.5 B4:1", "C5:1 E5:1 G5:1", "F#5:1.5 E5:.5 D5:1",
		"B4:1 D5:1 G5:1", "A5:1.5 G5:.5 E5:1", "C5:1 E5:1 A5:1", "F#5:1.5 A5:.5 F#5:1",
		"D6:2 B5:1", "C6:1.5 B5:.5 G5:1", "A5:1 E5:1 C5:1", "F#5:1 D5:1 A4:1"]
	pad_chords(chords, 0.14, 50)
	bass_line(chords, [[0.0, 0, 1.5], [1.5, 1, 0.5]], Callable(self, "v_bass"), 0.7, 38)
	arp(chords, "0.1.2.3.2.1.", Callable(self, "v_lute"), 0.4, 57, 4)   # gentle waltz arpeggio over the bass
	melody(tune.slice(0, 4), Callable(self, "v_box"), 0.5, 0, 0)
	melody(tune.slice(4, 8), Callable(self, "v_flute"), 0.5, 0, 4)
	melody(tune.slice(4, 8), Callable(self, "v_box"), 0.22, 12, 4)
	melody(tune.slice(8, 12), Callable(self, "v_flute"), 0.55, 0, 8)
	melody(tune.slice(8, 12), Callable(self, "v_box"), 0.35, 12, 8)
	grid("....o...o...", Callable(self, "k_brush"), 0.28, 4)
	buf = master(1.15, 0.30, 1.3, -3.0)

# ================================================================================================ 2. battle
func track_battle():
	clear(16, 4, 136.0)
	var chords := ["D", "A", "Bm", "G", "D", "A", "G", "A", "Bm", "G", "D", "A", "G", "A", "D", "A"]
	var tune := [
		"A4:.5 D5:.5 F#5:1 A5:1.5 F#5:.5", "E5:1 A5:1 C#6:2", "D6:1 B5:1 F#5:1 B5:1", "G5:1.5 B5:.5 D6:2",
		"A5:.5 F#5:.5 D5:1 F#5:1 A5:1", "E5:.5 A5:.5 C#6:1 E6:2", "D6:1 B5:1 G5:1 B5:1", "A5:1.5 E5:.5 A5:2",
		"B5:1 D6:1 F#6:2", "B5:1 D6:1 G6:2", "F#6:1 E6:.5 D6:.5 A5:2", "C#6:1 E6:1 A5:2",
		"G5:1 B5:1 D6:2", "C#6:1 A5:1 E5:2", "D6:1.5 A5:.5 F#5:2", "E5:1 F#5:1 A5:2"]
	pad_chords(chords, 0.10, 50)
	bass_line(chords, [[0.0, 0, 0.5], [1.0, 0, 0.5], [1.5, 1, 0.5], [2.0, 0, 0.5], [3.0, 0, 0.5], [3.5, 2, 0.5]], Callable(self, "v_bass"), 0.62, 38)
	arp(chords, "..1...2...1...2.", Callable(self, "v_lute"), 0.30, 59, 4)  # off-beat strums
	melody(tune.slice(0, 8), Callable(self, "v_flute"), 0.55, 0, 0)
	melody(tune.slice(0, 8), Callable(self, "v_box"), 0.18, 12, 0)
	melody(tune.slice(8, 16), Callable(self, "v_flute"), 0.55, 0, 8)
	melody(tune.slice(8, 16), Callable(self, "v_box"), 0.3, 12, 8)
	melody(tune.slice(8, 16), Callable(self, "v_brass"), 0.14, -12, 8)
	grid("X...o...X..o....", Callable(self, "k_kick"), 0.7, 4)
	grid("....X.......X...", Callable(self, "k_snare"), 0.38, 4)
	grid("x.xxx.xxx.xxx.xx", Callable(self, "k_shaker"), 0.12, 4)
	# fills and a crash at the top of each 4-bar phrase
	for b in range(3, bars, 4):
		grid(["............xxxx"], Callable(self, "k_snare"), 0.3, 4, b, b + 1)
	for b in range(0, bars, 4):
		put(k_crash(), float(b * bpb), 0.12)
	buf = master(1.3, 0.2, 0.9, -3.0)

# ================================================================================================ 3. battle_late
func track_battle_late():
	clear(16, 4, 144.0)
	var chords := ["Am", "F", "C", "G", "Am", "F", "G", "E", "Dm", "Am", "F", "E", "Am", "F", "G", "E"]
	var tune := [
		"E5:1.5 A5:.5 G5:1 E5:1", "F5:1 A5:1 C6:2", "G5:1 E5:1 C5:1 E5:1", "D5:1 G5:1 B5:2",
		"A5:1.5 C6:.5 B5:1 A5:1", "A5:1 F5:1 C6:2", "B5:1 D6:1 G5:2", "G#5:1 B5:1 E6:2",
		"D6:1 A5:1 F5:2", "E6:1 C6:1 A5:2", "C6:1 A5:1 F5:1 A5:1", "G#5:1 B5:1 E6:2",
		"A5:1 C6:1 E6:2", "F6:1.5 E6:.5 C6:2", "B5:1 D6:1 G6:2", "G#5:.5 B5:.5 E6:1 B5:2"]
	pad_chords(chords, 0.12, 48)
	bass_line(chords, [[0.0, 0, 0.5], [0.5, 0, 0.5], [1.0, 2, 0.5], [1.5, 0, 0.5], [2.0, 0, 0.5], [2.5, 0, 0.5], [3.0, 2, 0.5], [3.5, 1, 0.5]], Callable(self, "v_bass"), 0.58, 33)
	arp(chords, "0120012301200123", Callable(self, "v_pizz"), 0.3, 57, 4)   # relentless 16th pizzicato ostinato
	melody(tune.slice(0, 4), Callable(self, "v_flute"), 0.5, 0, 0)
	melody(tune.slice(4, 8), Callable(self, "v_brass"), 0.3, -12, 4)
	melody(tune.slice(4, 8), Callable(self, "v_flute"), 0.4, 0, 4)
	melody(tune.slice(8, 12), Callable(self, "v_brass"), 0.3, -12, 8)
	melody(tune.slice(8, 12), Callable(self, "v_flute"), 0.4, 0, 8)
	melody(tune.slice(12, 16), Callable(self, "v_brass"), 0.38, -12, 12)
	melody(tune.slice(12, 16), Callable(self, "v_box"), 0.3, 12, 12)
	grid("X..oX...X..oX...", Callable(self, "k_kick"), 0.75, 4)
	grid("....X.......X...", Callable(self, "k_snare"), 0.45, 4)
	grid("x.x.x.x.x.x.x.x.", Callable(self, "k_hat"), 0.16, 4)
	grid("..o...o...o...o.", Callable(self, "k_wood"), 0.2, 4)
	for b in range(3, bars, 4):
		grid(["..........xxxxxx"], Callable(self, "k_snare"), 0.32, 4, b, b + 1)
	for b in range(0, bars, 8):
		put(k_crash(), float(b * bpb), 0.14)
	buf = master(1.4, 0.18, 0.8, -3.0)

# ================================================================================================ 4. boss
func track_boss():
	clear(12, 4, 112.0)
	var chords := ["Dm", "Dm", "Bb", "A", "Dm", "Gm", "Bb", "A", "Dm", "Bb", "A", "A"]
	var motif := [
		"D4:1 D4:.5 F4:.5 A4:1 G4:1", "D4:1 D4:.5 F4:.5 A4:1 C5:1", "D5:1.5 C5:.5 Bb4:1 A4:1", "C#5:1 E5:1 A4:2",
		"D4:1 D4:.5 F4:.5 A4:1 G4:1", "G4:1 Bb4:1 D5:2", "D5:1 C5:.5 Bb4:.5 G4:1 Bb4:1", "A4:.5 C#5:.5 E5:1 A4:2",
		"F5:1.5 E5:.5 D5:1 A4:1", "D5:1 Bb4:1 G4:2", "E5:1 C#5:1 A4:1 E4:1", "A4:1 C#5:1 E5:2"]
	pad_chords(chords, 0.16, 46)
	put(v_brass(38, 12 * 4 * spb - 0.5), 0.0, 0.20)    # a held D2 drone under the whole loop
	bass_line(chords, [[0.0, 0, 0.5], [0.75, 0, 0.25], [1.5, 0, 0.5], [2.0, 1, 0.5], [2.75, 0, 0.25], [3.0, 0, 0.5], [3.5, 2, 0.5]], Callable(self, "v_bass"), 0.65, 38)
	arp(chords, "0.00.00.", Callable(self, "v_pizz"), 0.26, 45, 2)
	melody(motif, Callable(self, "v_brass"), 0.45, 0, 0)
	melody(motif, Callable(self, "v_flute"), 0.22, 12, 0)
	for b in range(0, 12, 2):
		put(k_bell(74 if b % 4 == 0 else 69), float(b * bpb), 0.18)
	grid("X.....X...X.....", Callable(self, "k_taiko"), 0.7, 4)
	grid("........X.......", Callable(self, "k_snare"), 0.45, 4)
	grid("..x...x...x...x.", Callable(self, "k_wood"), 0.15, 4)
	grid("x.x.x.x.x.x.x.x.", Callable(self, "k_hat"), 0.08, 4)
	for b in range(3, bars, 4):
		grid(["..........XXXXXX"], Callable(self, "k_tom").bind(95.0), 0.4, 4, b, b + 1)
	for b in range(0, bars, 4):
		put(k_crash(), float(b * bpb), 0.14)
	buf = master(1.5, 0.24, 1.0, -3.0)

# ================================================================================================ 5. trial
func track_trial():
	clear(16, 4, 140.0)
	var chords := ["Em", "Em", "G", "D", "Em", "C", "G", "D", "Am", "Em", "C", "D", "Em", "C", "D", "B"]
	var tune := [
		"E5:.5 G5:.5 B5:1 A5:.5 G5:.5 E5:1", "F#5:1 G5:1 B5:2", "B5:.5 D6:.5 G6:1 D6:1 B5:1", "A5:1 F#5:1 D5:1 F#5:1",
		"E5:.5 G5:.5 B5:1 E6:2", "G5:1 E5:1 C5:1 E5:1", "D5:1 G5:1 B5:1 D6:1", "A5:1.5 F#5:.5 D5:2",
		"C6:1 B5:.5 A5:.5 E5:2", "G5:1 B5:1 E6:2", "E6:1 D6:.5 C6:.5 G5:2", "F#5:1 A5:1 D6:2",
		"B5:1.5 A5:.5 G5:1 E5:1", "E5:1 G5:1 C6:2", "D6:1 C6:.5 B5:.5 A5:2", "B5:.5 D#6:.5 F#6:1 B5:2"]
	pad_chords(chords, 0.09, 52)
	bass_line(chords, [[0.0, 0, 0.5], [0.75, 0, 0.25], [1.5, 1, 0.5], [2.0, 0, 0.5], [2.75, 0, 0.25], [3.5, 2, 0.5]], Callable(self, "v_bass"), 0.62, 40)
	arp(chords, "..1...2...1.2...", Callable(self, "v_lute"), 0.32, 56, 4)   # syncopated lute stabs
	melody(tune.slice(0, 8), Callable(self, "v_flute"), 0.5, 0, 0)
	melody(tune.slice(0, 8), Callable(self, "v_box"), 0.2, 12, 0)
	melody(tune.slice(8, 16), Callable(self, "v_flute"), 0.5, 0, 8)
	melody(tune.slice(8, 16), Callable(self, "v_brass"), 0.18, -12, 8)
	melody(tune.slice(8, 16), Callable(self, "v_box"), 0.28, 12, 8)
	grid("X..oo.X.X..o..o.", Callable(self, "k_kick"), 0.72, 4)
	grid("....X.......X..o", Callable(self, "k_snare"), 0.4, 4)
	grid("..x...x...x...x.", Callable(self, "k_wood"), 0.28, 4)
	grid("xoxoxoxoxoxoxoxo", Callable(self, "k_shaker"), 0.13, 4)
	for b in range(3, bars, 4):
		grid(["........XoXoXXXX"], Callable(self, "k_tom").bind(150.0), 0.34, 4, b, b + 1)
	for b in range(0, bars, 8):
		put(k_crash(), float(b * bpb), 0.14)
	buf = master(1.35, 0.2, 0.85, -3.0)
