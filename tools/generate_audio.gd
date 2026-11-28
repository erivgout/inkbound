extends SceneTree
## Regenerates Inkbound's entire soundscape (sound effects + music) from source. Needs only Godot:
##
##   godot --headless --path . --script tools/generate_audio.gd              # everything (a few minutes)
##   godot --headless --path . --script tools/generate_audio.gd -- sfx       # only sound effects
##   godot --headless --path . --script tools/generate_audio.gd -- music     # only the music loops
##   godot --headless --path . --script tools/generate_audio.gd -- boss_telegraph menu   # specific names
##   godot --headless --path . --import --quit                               # then (re)import the new files
##
## Output: assets/audio/sfx/<name>[_<variant>].wav (mono 16-bit, 16/22.05 kHz) and assets/audio/music/<track>.wav.
## After writing the wavs this script also writes each file's .import options (QOA for one-shots, IMA-ADPCM + forward
## loop for music and ambience loops) so a fresh --import produces correctly-compressed, looping resources.
## Everything is deterministic: same source, byte-identical wavs. No external samples are used anywhere.

const Synth = preload("res://tools/synth.gd")
const Sfx = preload("res://tools/sfx_recipes_b.gd")
const Music = preload("res://tools/music_recipes.gd")
const SFX_DIR = "res://assets/audio/sfx/"
const MUSIC_DIR = "res://assets/audio/music/"
const LOOPS = ["amb_wind", "amb_tide"]

func _initialize():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	var want_all := args.is_empty()
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(SFX_DIR)
	DirAccess.make_dir_recursive_absolute(MUSIC_DIR)
	var wrote := 0
	if want_all or "sfx" in args or _any_sfx(args):
		var seed_i := 0
		for name in Sfx.LIST:
			seed_i += 1
			if not (want_all or "sfx" in args or name in args):
				continue
			var spec: Array = Sfx.LIST[name]
			var synth = Synth.new(int(spec[0]), 1000 + seed_i)
			var recipes = Sfx.new(synth)
			for v in int(spec[2]):
				var buf: PackedFloat32Array = recipes.make(name, v)
				if not (name in LOOPS):
					buf = polish(synth, buf, int(spec[0]))
				buf = synth.normalize(buf, float(spec[1]))
				var file: String = name if int(spec[2]) == 1 else "%s_%d" % [name, v + 1]
				var path: String = SFX_DIR + file + ".wav"
				synth.write_wav(path, buf, int(spec[0]))
				write_import(path, name in LOOPS)
				wrote += 1
	if want_all or "music" in args or _any_music(args):
		for track in Music.TRACKS:
			if not (want_all or "music" in args or track in args):
				continue
			var m = Music.new()
			var res: Dictionary = m.render(track)
			var path2: String = MUSIC_DIR + track + ".wav"
			m.synth.write_wav(path2, res.buf, int(res.rate))
			write_import(path2, true)
			print("music %s: %.1fs  %d samples" % [track, float(res.buf.size()) / res.rate, res.buf.size()])
			wrote += 1
	if want_all:
		prune()
	print("generate_audio: wrote %d files in %.1fs" % [wrote, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()

## Anti-alias low-pass (the FM/noise recipes can exceed Nyquist at 11-16 kHz), then trim the inaudible tail
## (below -50 dB of the peak) and fade the cut, so no file carries seconds of silence.
func polish(synth, buf: PackedFloat32Array, rate: int) -> PackedFloat32Array:
	buf = synth.filter(buf, 1, 60.0, 0.707)          # drop inaudible sub-bass (wastes headroom on a phone)
	buf = synth.exciter(buf, 220.0, 0.9)             # virtual bass: put the thump where a phone speaker can play it
	buf = synth.filter(buf, 0, rate * 0.42, 0.707)
	var p: float = synth.peak(buf)
	var last := buf.size() - 1
	while last > 0 and absf(buf[last]) < p * 0.003:
		last -= 1
	var n := mini(buf.size(), last + int(0.04 * rate))
	buf.resize(n)
	return synth.edges(synth.remove_dc(buf), 0.0015, 0.03)

## A full regeneration removes sound files the manifest no longer lists (renamed or dropped sounds), including the
## original 9-blip + theme set that predates this generator.
func prune():
	var keep: Dictionary = {}
	for name in Sfx.LIST:
		var n: int = int(Sfx.LIST[name][2])
		for v in n:
			keep[(name if n == 1 else "%s_%d" % [name, v + 1]) + ".wav"] = true
	for t in Music.TRACKS:
		keep[t + ".wav"] = true
	for dir in [SFX_DIR, MUSIC_DIR, "res://assets/audio/"]:
		for f in DirAccess.get_files_at(dir):
			var base := f.trim_suffix(".import")
			if base.ends_with(".wav") and not keep.has(base):
				DirAccess.remove_absolute(dir + f)
				print("pruned ", dir + f)

func _any_sfx(args: PackedStringArray) -> bool:
	for a in args:
		if Sfx.LIST.has(a):
			return true
	return false

func _any_music(args: PackedStringArray) -> bool:
	for a in args:
		if Music.TRACKS.has(a):
			return true
	return false

## Import options. One-shots: QOA (compress/mode=2). Loops: IMA-ADPCM (mode=1) with a forward loop over the whole file.
## Writing the .import ourselves keeps the compression/loop choices in version control; the importer fills in uid/path.
func write_import(res_path: String, loop: bool):
	var imp := res_path + ".import"
	var existing := ""
	if FileAccess.file_exists(imp):
		existing = FileAccess.get_file_as_string(imp)
	var uid_line := ""
	var path_line := ""
	var dest_line := ""
	for line in existing.split("\n"):
		if line.begins_with("uid="):
			uid_line = line
		elif line.begins_with("path="):
			path_line = line
		elif line.begins_with("dest_files="):
			dest_line = line
	var out := "[remap]\n\nimporter=\"wav\"\ntype=\"AudioStreamWAV\"\n"
	if uid_line != "" and path_line != "":
		out += uid_line + "\n" + path_line + "\n"
	out += "\n[deps]\n\nsource_file=\"%s\"\n" % res_path
	if dest_line != "":
		out += dest_line + "\n"
	out += "\n[params]\n\nforce/8_bit=false\nforce/mono=true\nforce/max_rate=false\nforce/max_rate_hz=44100\nedit/trim=false\nedit/normalize=false\n"
	out += "edit/loop_mode=%d\nedit/loop_begin=0\nedit/loop_end=-1\ncompress/mode=%d\n" % [2 if loop else 1, 1 if loop else 2]
	var f := FileAccess.open(imp, FileAccess.WRITE)
	f.store_string(out)
	f.close()
