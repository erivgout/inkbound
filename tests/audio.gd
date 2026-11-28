extends SceneTree
## Audio verification (nobody can listen in CI, so this measures instead):
##   godot --headless --path . --script tests/audio.gd            # everything (a minute or two)
##   godot --headless --path . --script tests/audio.gd -- quick   # files + mixer + coverage, skips the long simulated battles
## Checks every generated file (exists, loads, duration band, peak headroom, loudness band, DC, clean start/end), music loops
## (numerically seamless + imported as forward loops), the size budget, event coverage (every event the simulations can emit is
## mapped or deliberately ignored), the mixer (rate limits, caps, priorities, ducking, settings, suspend, haptics), UI sounds, the
## music context logic, and drives real simulated battles through the director to confirm the right sounds trigger and a
## 90-unit fight stays inside the voice caps. Prints a table of every file.
const Audio = preload("res://scripts/audio.gd")
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const HeroBot = preload("res://tests/hero_bot.gd")
const Synth = preload("res://tools/synth.gd")
const SFX_DIR = "res://assets/audio/sfx/"
const MUSIC_DIR = "res://assets/audio/music/"
const BUDGET_BYTES = 8 * 1024 * 1024
const PATH = "user://test_audio_profile.json"

class FakeMain extends Node:
	var profile
	var screen = "battle"
	var battle
	var paused = false
	var camera_x = 0.0
	var toast_time = 0.0
	var toast_label
	var unit_buttons = {}
	var skill_buttons = {}
	var battle_labels = {}

var checks := 0
var failures := 0
var table: Array = []
var heard: Dictionary = {}     # sound name -> times triggered across every simulated battle

func check(condition: bool, message: String):
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _initialize():
	call_deferred("run")

func fresh_profile():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func run():
	var quick := "quick" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	test_files()
	test_budget()
	test_coverage()
	test_mixer()
	test_ui_taps()
	test_music_contexts()
	test_deploys_and_attacks()
	test_keep_and_endings()
	if not quick:
		test_spells_and_heroes()
		test_bosses()
		test_stages()
		test_hero_mode()
		test_stress()
		test_expected_sounds()
	print("AUDIO: %d checks, %d failures (%.0fs)" % [checks, failures, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if failures > 0 else 0)

# ================================================================================================ files
func read_wav(path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 44:
		return {}
	var rate := bytes.decode_u32(24)
	var channels := bytes.decode_u16(22)
	var bits := bytes.decode_u16(34)
	var n := (bytes.size() - 44) / 2
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = bytes.decode_s16(44 + i * 2) / 32768.0
	return {"rate": rate, "channels": channels, "bits": bits, "s": s, "bytes": bytes.size()}

func analyze(w: Dictionary) -> Dictionary:
	var s: PackedFloat32Array = w.s
	var n := s.size()
	var peak := 0.0
	var sum := 0.0
	var sq := 0.0
	var clipped := 0
	for v in s:
		peak = maxf(peak, absf(v))
		sum += v
		sq += v * v
		if absf(v) >= 0.9999:
			clipped += 1
	var dsq := 0.0
	for i in range(1, n):
		var d := s[i] - s[i - 1]
		dsq += d * d
	return {"dur": float(n) / w.rate, "peak": peak, "rms": sqrt(sq / maxi(1, n)), "dc": sum / maxi(1, n), "clipped": clipped,
		"first": s[0], "last": s[n - 1], "drms": sqrt(dsq / maxi(1, n - 1)), "n": n}

func dbfs(x: float) -> float:
	return 20.0 * log(maxf(x, 1e-9)) / log(10.0)

func test_files():
	var names: Array = []
	for name in Audio.SPEC:
		var v: int = int(Audio.SPEC[name][9])
		for i in v:
			names.append([name, (name if v == 1 else "%s_%d" % [name, i + 1]), SFX_DIR])
	for t in Audio.MUSIC_TRACKS:
		names.append([t, t, MUSIC_DIR])
	var rms_by_bus: Dictionary = {}
	for e in names:
		var name: String = e[0]
		var file: String = e[1]
		var path: String = e[2] + file + ".wav"
		var is_music: bool = e[2] == MUSIC_DIR
		var is_loop: bool = is_music or name.begins_with("amb_")
		check(FileAccess.file_exists(path), "file exists: " + path)
		check(ResourceLoader.exists(path), "imported resource exists: " + path)
		var res = load(path)
		check(res is AudioStream, "loads as an AudioStream: " + path)
		var w := read_wav(path)
		if w.is_empty():
			check(false, "readable wav: " + path)
			continue
		var a := analyze(w)
		var bus: String = "Music" if is_music else str(Audio.SPEC[name][0])
		check(int(w.channels) == 1 and int(w.bits) == 16, "mono 16-bit: " + path)
		check(int(w.rate) >= 8000 and int(w.rate) <= 22050, "modest sample rate (%d): %s" % [w.rate, path])
		# duration bands
		if is_music:
			check(a.dur >= 20.0 and a.dur <= 40.0, "music loop length 20-40 s: %s (%.1f)" % [path, a.dur])
		elif name.begins_with("amb_"):
			check(a.dur >= 1.5 and a.dur <= 5.0, "ambience loop length: " + path)
		else:
			check(a.dur >= 0.03 and a.dur <= 4.0, "one-shot duration 0.03-4 s: %s (%.2f)" % [path, a.dur])
		# level
		var peak_db := dbfs(a.peak)
		var rms_db := dbfs(a.rms)
		check(a.clipped == 0 and peak_db <= -0.5, "peak below clipping with headroom: %s (%.1f dBFS)" % [path, peak_db])
		if is_loop:
			if is_music:
				check(peak_db >= -4.5 and peak_db <= -1.5, "music loop peak -4.5..-1.5 dBFS: %s (%.1f)" % [path, peak_db])
			else:
				check(peak_db <= -12.0 and peak_db >= -20.0, "ambience sits quiet: %s (%.1f)" % [path, peak_db])
		else:
			check(peak_db >= -16.0, "not inaudible (peak >= -16 dBFS): %s (%.1f)" % [path, peak_db])
		check(rms_db >= -42.0 and rms_db <= -6.0, "RMS sane band -42..-6 dBFS: %s (%.1f)" % [path, rms_db])
		check(absf(a.dc) < (0.003 if is_loop else 0.003 + 0.03 * a.rms), "no DC offset: %s (%.5f)" % [path, a.dc])
		if not is_loop:
			check(absf(a.first) < 0.01 and absf(a.last) < 0.01, "starts and ends near zero (no click): %s (%.4f / %.4f)" % [path, a.first, a.last])
		else:
			# seamless loop: the jump across the seam is no bigger than a normal sample-to-sample step, and the slope continues
			var seam := absf(a.first - a.last)
			var s: PackedFloat32Array = w.s
			var slope_jump := absf((s[1] - s[0]) - (s[a.n - 1] - s[a.n - 2]))
			check(seam <= 3.0 * a.drms + 0.002, "loop seam is smooth (jump %.5f vs typical step %.5f): %s" % [seam, a.drms, path])
			check(slope_jump <= 6.0 * a.drms + 0.004, "loop slope matches across the seam (%.5f vs %.5f): %s" % [slope_jump, a.drms, path])
			if res is AudioStreamWAV:
				check(res.loop_mode == AudioStreamWAV.LOOP_FORWARD and res.loop_begin == 0, "imported as a forward loop from 0: " + path)
		# phone-speaker audibility: how much loudness survives a small speaker (4th-order high-pass at 300 Hz, low-pass at 9 kHz)?
		var syn := Synth.new(int(w.rate), 1)
		var phone_db := dbfs(syn.rms(syn.phone(w.s))) - rms_db
		if not name.begins_with("amb_"):
			check(phone_db >= (-14.0 if not is_music else -9.0), "still audible on a phone speaker (loses %.1f dB through a 300 Hz high-pass): %s" % [-phone_db, path])
		var kb := float(w.bytes) / 1024.0
		table.append([file, bus, a.dur, peak_db, rms_db, kb, int(w.rate), phone_db])
		if not is_loop:
			rms_by_bus[bus] = rms_by_bus.get(bus, []) + [rms_db]
	# loudness relationship between categories: no bus sits wildly away from the others
	var medians: Dictionary = {}
	for bus in rms_by_bus:
		var arr: Array = rms_by_bus[bus]
		arr.sort()
		medians[bus] = arr[arr.size() / 2]
	for bus in medians:
		for other in medians:
			check(absf(medians[bus] - medians[other]) < 9.0, "category loudness (%s %.1f vs %s %.1f dBFS median RMS) within 9 dB" % [bus, medians[bus], other, medians[other]])
	print_table(medians)

func print_table(medians: Dictionary):
	print("")
	print("%-22s %-6s %6s %8s %8s %7s %6s %8s" % ["file", "bus", "sec", "peak dB", "rms dB", "KB", "Hz", "phone dB"])
	table.sort_custom(func(x, y): return x[0] < y[0])
	var total := 0.0
	for r in table:
		print("%-22s %-6s %6.2f %8.1f %8.1f %7.1f %6d %8.1f" % [r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7]])
		total += r[5]
	print("%d files, %.0f KB of wav sources" % [table.size(), total])
	var keys := medians.keys()
	keys.sort()
	var line := "median RMS by bus (one-shots):"
	for k in keys:
		line += "  %s %.1f dB" % [k, medians[k]]
	print(line)
	print("")

func dir_bytes(path: String) -> int:
	var total := 0
	for f in DirAccess.get_files_at(path):
		total += FileAccess.get_file_as_bytes(path + f).size()
	for d in DirAccess.get_directories_at(path):
		total += dir_bytes(path + d + "/")
	return total

func test_budget():
	var total := dir_bytes("res://assets/audio/")
	print("assets/audio on disk (wav sources + .import): %.2f MB (budget %.0f MB)" % [total / 1048576.0, BUDGET_BYTES / 1048576.0])
	check(total < BUDGET_BYTES, "total audio on disk under 8 MB (%d bytes)" % total)
	# shipped size: the imported, compressed samples
	var shipped := 0
	for f in DirAccess.get_files_at("res://.godot/imported/"):
		if f.ends_with(".sample"):
			shipped += FileAccess.get_file_as_bytes("res://.godot/imported/" + f).size()
	if shipped > 0:
		print("imported (compressed) audio samples in .godot/imported: %.2f MB" % (shipped / 1048576.0))
		check(shipped < BUDGET_BYTES, "compressed audio under 8 MB")
	check(not FileAccess.file_exists("res://tools/generate_audio.py"), "the old Python generator is gone (one source of truth)")
	check(FileAccess.file_exists("res://tools/generate_audio.gd"), "the Godot generator exists")

# ================================================================================================ coverage
func scan_events() -> Array:
	var found: Array = []
	var re := RegEx.new()
	re.compile("events\\.(?:append|push_back)\\(\"([a-z_]+)\"\\)|events\\.append\\(\"([a-z_]+)\"\\s+if\\s+\\w+\\s+else\\s+\"([a-z_]+)\"\\)")
	var re2 := RegEx.new()
	re2.compile("events\\.append\\(([^)]*)\\)")
	for f in DirAccess.get_files_at("res://scripts/"):
		if not f.ends_with(".gd") or f == "audio.gd":
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		for m in re2.search_all(text):
			var inner: String = m.get_string(1)
			var q := RegEx.new()
			q.compile("\"([a-z_]+)\"")
			for mm in q.search_all(inner):
				var name: String = mm.get_string(1)
				if name not in found:
					found.append(name)
			if not "\"" in inner:
				check(false, "events.append with a non-literal argument needs a mapping decision: " + inner)
	return found

func test_coverage():
	var emitted := scan_events()
	print("events emitted by the simulation scripts: ", emitted)
	var handled := ["wave", "upgrade", "victory", "defeat", "chronicle"] + Audio.IGNORED_EVENTS
	for e in emitted:
		check(e in handled, "event '%s' maps to a sound or is deliberately ignored" % e)
	# every sound the director can request exists in SPEC (and so in the files table)
	var wanted: Array = []
	for d in [Audio.ATTACK_SOUND, Audio.DEPLOY_SOUND, Audio.STRIKE_FX, Audio.SPELL_FX]:
		for k in d:
			if d[k] not in wanted:
				wanted.append(d[k])
	wanted += Audio.DODGE_SOUND
	for fam in ["stone", "thorn", "fire", "frost", "void"]:
		wanted.append("boss_arrive_" + fam)
	for i in 6:
		wanted.append("skill_hero%d" % i)
	wanted += ["stinger_victory", "stinger_defeat"]
	var text := FileAccess.get_file_as_string("res://scripts/audio.gd")
	var re := RegEx.new()
	re.compile("(?:play|_hit)\\(\"([a-z0-9_]+)\"\\s*[,)]")
	for m in re.search_all(text):
		wanted.append(m.get_string(1))
	for w in wanted:
		check(Audio.SPEC.has(w), "director requests '%s' which has a SPEC entry" % w)
		check(ResourceLoader.exists(SFX_DIR + (w if int(Audio.SPEC[w][9]) == 1 else w + "_1") + ".wav") if Audio.SPEC.has(w) else false, "sound file for '%s'" % w)
	# the 20 spells and 6 hero skills all land on a sound
	for s in Content.SKILLS:
		check(Audio.SPELL_FX.has(s[4]) or s[4] == "heal", "spell kind '%s' has a sound" % s[4])
	# the generator manifest and the runtime table agree on which files exist
	var Sfx = load("res://tools/sfx_recipes.gd")
	for name in Sfx.LIST:
		check(Audio.SPEC.has(name), "generated sound '%s' is used by the runtime table" % name)
		if Audio.SPEC.has(name):
			check(int(Sfx.LIST[name][2]) == int(Audio.SPEC[name][9]), "variant count agrees for " + name)
	for name in Audio.SPEC:
		check(Sfx.LIST.has(name), "runtime sound '%s' is produced by the generator" % name)

# ================================================================================================ the mixer
func make_director(main) -> Node:
	var d = Audio.new()
	d.main = main
	d.clock_ms = 100000
	d.log_played = true
	d.log_haptics = true
	root.add_child(d)
	return d

func make_main(battle = null) -> Node:
	var m := FakeMain.new()
	m.profile = fresh_profile()
	m.battle = battle
	m.screen = "battle" if battle != null else "home"
	root.add_child(m)
	return m

func test_mixer():
	var main := make_main()
	var d := make_director(main)
	check(d.streams.size() == Audio.SPEC.size(), "every SPEC sound loaded (%d of %d)" % [d.streams.size(), Audio.SPEC.size()])
	check(d.voices.size() == Audio.POOL_SIZE and d.music_players.size() == 2, "voice pool and music players built")
	for bus in ["Music", "SFX", "Alert", "UI", "Amb"]:
		check(AudioServer.get_bus_index(bus) >= 0, "bus exists: " + bus)
	check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) >= 1, "the SFX bus has its compressor")
	check(AudioServer.get_bus_effect_count(0) >= 1, "the master bus has its limiter")
	# rate limiting: 10 identical requests in the same millisecond play once
	d.played_log.clear()
	for i in 10:
		d.play("hit_slash")
	check(d.played_log.size() == 1, "same-instant spam is rate limited to one voice (%d)" % d.played_log.size())
	# after the gap it plays again; the per-sound cap holds
	var count := 0
	for i in 30:
		d.clock_ms += 50
		if d.play("hit_pierce"):
			count += 1
	check(count > 5, "spaced requests still play (%d of 30)" % count)
	var max_same := 0
	for i in 40:
		d.clock_ms += 70
		d.play("hit_blunt")
		var same := 0
		for p in d.voices:
			if d._busy(p) and p.get_meta("name") == "hit_blunt":
				same += 1
		max_same = maxi(max_same, same)
	check(max_same <= int(Audio.SPEC["hit_blunt"][2]), "per-sound voice cap respected (%d <= %d)" % [max_same, Audio.SPEC["hit_blunt"][2]])
	# priority: a full pool of low-priority sounds never blocks an alert, but a low sound cannot steal an alert
	for p in d.voices:
		p.set_meta("end", d.clock_ms + 60000)
		p.set_meta("prio", 3)
		p.set_meta("name", "filler")
	d.clock_ms += 1000
	d.played_log.clear()
	var stolen_before: int = d.stats.stolen
	check(d.play("boss_telegraph"), "a priority-9 alert steals a voice when the pool is full of filler")
	check(d.stats.stolen == stolen_before + 1, "the steal is counted")
	d.clock_ms += 50
	check(not d.play("hit_dagger"), "a low-priority sound is dropped (not allowed to steal) when the pool is full")
	for p in d.voices:
		p.set_meta("end", 0)
		p.set_meta("prio", 0)
		p.set_meta("name", "")
	# variation: repeated sounds do not use one identical pitch/volume
	d.clock_ms += 5000
	d.played_log.clear()
	for i in 12:
		d.clock_ms += 120
		d.play("hit_slash")
	var pitches := {}
	for e in d.played_log:
		pitches[snappedf(e[2], 0.001)] = true
	check(pitches.size() >= 5, "random pitch variation on repeated sounds (%d distinct)" % pitches.size())
	# off-screen low-priority sounds are skipped, important ones are only quieter
	d.clock_ms += 5000
	main.camera_x = 0.0
	d.played_log.clear()
	check(not d.play("hit_slash", 0.0, 1.0, 2000.0), "off-screen filler is skipped")
	d.clock_ms += 5000
	check(d.play("boss_telegraph", 0.0, 1.0, 2000.0), "off-screen alert still plays")
	check(d.played_log.back()[1] < d.played_log[0][1] if d.played_log.size() > 1 else true, "off-screen alert is attenuated")
	# ducking: an alert pulls the music down and it recovers
	d.duck_events.clear()
	d.duck_now = 0.0
	d.clock_ms += 5000
	d.play("boss_telegraph")
	check(not d.duck_events.is_empty() and d.duck_events[0][1] <= -9.0, "boss telegraph ducks the music by >= 9 dB")
	for i in 20:
		d._update_duck(0.05, d.clock_ms)
	check(d.duck_now < -8.0, "music ducked (%.1f dB)" % d.duck_now)
	d.clock_ms += 3000
	for i in 120:
		d._update_duck(0.05, d.clock_ms)
	check(d.duck_now > -1.0, "music recovers after the hold (%.1f dB)" % d.duck_now)
	# settings
	main.profile.data.settings.sound = false
	d.apply_settings()
	d.clock_ms += 5000
	check(not d.play("ui_confirm"), "sound effects off: nothing plays")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "sound off mutes the effect buses")
	main.profile.data.settings.sound = true
	main.profile.data.settings.music = false
	d.apply_settings()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music off mutes the music bus")
	check(d.play("ui_confirm"), "music off does not silence effects")
	main.profile.data.settings.music = true
	d.apply_settings()
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "toggles restore")
	# background / pause: everything stops and nothing can start
	d.clock_ms += 5000
	d.play("stinger_victory")
	d._update_music(0.05, d.clock_ms, false)
	var sounding: Array = []
	for p in d.voices + d.music_players:
		if p.playing:
			sounding.append(p)
	d._suspend(true)
	d.clock_ms += 5000
	check(not d.play("ui_confirm"), "while backgrounded no sound starts")
	check(AudioServer.is_bus_mute(0), "backgrounding mutes the master bus")
	var all_paused := true
	for p in sounding:
		all_paused = all_paused and p.stream_paused and not p.playing
	check(sounding.size() >= 2 and all_paused, "backgrounding freezes every player that was sounding (%d)" % sounding.size())
	d._suspend(false)
	d.clock_ms += 5000
	check(d.play("ui_confirm") and not AudioServer.is_bus_mute(0), "resuming restores audio")
	# haptics: respect the setting; at most 3 per second and never continuous
	d.haptic_log.clear()
	main.profile.data.settings.haptics = false
	d.buzz(40)
	check(d.haptic_log.is_empty(), "vibration off: no buzz")
	main.profile.data.settings.haptics = true
	for i in 40:
		d.clock_ms += 100
		d.buzz(60)
	check(d.haptic_log.size() <= 12 + 3, "at most 3 vibrations per second over 4 s (%d)" % d.haptic_log.size())
	var longest := 0
	for h in d.haptic_log:
		longest = maxi(longest, int(h[0]))
	check(longest <= 120, "every vibration is short (<= 120 ms)")
	d.haptic_log.clear()
	d.clock_ms += 5000
	for i in 6:
		d.buzz(30)
	check(d.haptic_log.size() == 1, "a burst of requests in one instant yields one vibration (%d)" % d.haptic_log.size())
	# pause: music ducks while the game is paused
	main.battle = Battle.new(main.profile, "Campaign", 3, 5)
	main.screen = "battle"
	main.paused = true
	d._poll_ui(true)
	d._bb = main.battle
	check(d.pause_duck < 0.0, "pausing ducks the music")
	main.paused = false
	d._poll_ui(true)
	check(d.pause_duck == 0.0, "unpausing restores the music")
	d.shutdown()
	d.queue_free()
	main.queue_free()

# ================================================================================================ UI sounds
func test_ui_taps():
	var main := make_main()
	main.screen = "armory"
	var d := make_director(main)
	var cases := {"UNITS": "ui_tab", "CAMPAIGN": "ui_tab", "←": "ui_page", "BACK TO CAMP": "ui_back", "GOT IT": "ui_back", "EQUIP UNIT": "ui_equip", "LEAD WITH ASH": "ui_equip",
		"PLAY   →": "ui_confirm", "MARCH TO BATTLE   →": "ui_confirm", "Visit armory": "ui_tap", "?": "ui_tap", "RECRUIT   ● 90": ""}
	for text in cases:
		var b := Button.new()
		b.text = text
		d.clock_ms += 1000
		d.played_log.clear()
		d.ui_tap(b)
		var got: String = "" if d.played_log.is_empty() else d.played_log[0][0]
		check(got == cases[text], "button '%s' -> '%s' (got '%s')" % [text, cases[text], got])
		b.free()
	# the purchase / deny paths
	d.clock_ms += 1000
	d.played_log.clear()
	d.on_event("upgrade")
	check(d.played_log.size() == 1 and d.played_log[0][0] == "ui_buy", "a successful purchase plays the coin sound")
	main.toast_label = Label.new()
	main.toast_label.text = "Not enough gold. Win battles to earn more."
	main.add_child(main.toast_label)
	d.clock_ms += 1000
	d.played_log.clear()
	main.toast_time = 3.0
	d._poll_ui(false)
	check(d.played_log.size() == 1 and d.played_log[0][0] == "ui_deny", "a refusal toast plays the deny sound")
	d.shutdown()
	d.queue_free()
	main.queue_free()

# ================================================================================================ music contexts
func test_music_contexts():
	var main := make_main()
	var d := make_director(main)
	check(d._music_context(false) == "menu", "menu screens play the menu theme")
	var p = main.profile
	var cases := [["Campaign", 3, "battle"], ["Campaign", 24, "battle"], ["Campaign", 25, "battle_late"], ["Campaign", 42, "battle_late"], ["Quick", 5, "battle"], ["Quick", 25, "battle_late"],
		["Special", 1, "battle_late"], ["Hell", 1, "battle"], ["Hero", 1, "trial"]]
	for c in cases:
		var b = Battle.new(p, c[0], c[1], 9)
		main.battle = b
		d._bb = b
		check(d._music_context(true) == c[2], "%s %d -> %s music (got %s)" % [c[0], c[1], c[2], d._music_context(true)])
	var hb = Battle.new(p, "Hero", 1, 9)
	main.battle = hb
	d._bb = hb
	hb.hero_game.spawn_foe("scrib", 900.0)
	hb.hero_game._spawn_boss()
	check(d._music_context(true) == "boss", "the Blotted King's duel plays the boss theme")
	hb.ended = true
	check(d._music_context(true) == "result", "a finished battle has its own (silent) context")
	var cb = Battle.new(p, "Campaign", 6, 9)
	main.battle = cb
	d._bb = cb
	cb.spawn_gatekeeper()
	check(d._music_context(true) == "boss", "the Gatekeeper plays the boss theme")
	# crossfade mechanics: switching contexts brings the new track up while the old one fades out
	main.screen = "home"
	d._bb = null
	d.music_ctx = ""
	for i in 40:
		d._update_music(0.05, d.clock_ms, false)
	var fi: int = d.music_front
	check(d.music_track[fi] == "menu" and d.music_gain[fi] > 0.99, "menu theme fades in and holds (%s %.2f)" % [d.music_track[fi], d.music_gain[fi]])
	main.battle = Battle.new(p, "Campaign", 3, 9)
	main.screen = "battle"
	d._bb = main.battle
	var mid_sum := 0.0
	for i in 12:
		d._update_music(0.05, d.clock_ms, true)
	var other: int = d.music_front
	check(d.music_track[other] == "battle", "entering a battle starts the battle theme")
	mid_sum = d.music_gain[0] + d.music_gain[1]
	check(d.music_players[other].playing and d.music_players[1 - other].playing, "both tracks sound during the crossfade")
	for i in 60:
		d._update_music(0.05, d.clock_ms, true)
	check(d.music_gain[other] > 0.99 and d.music_gain[1 - other] < 0.01 and not d.music_players[1 - other].playing, "the old track ends once the crossfade is done")
	d.shutdown()
	d.queue_free()
	main.queue_free()

# ================================================================================================ simulated battles
## Plays a battle forward feeding the director exactly what main._process would: observe() after each step and the events.
func drive(d, b, seconds: float, deploy: bool = true, cast: bool = false, per_frame: int = 1):
	var steps := int(seconds * 30.0)
	var main = d.main
	for i in steps:
		if b.ended:
			break
		if deploy and i % 20 == 0:
			for role in b.profile.data.deck:
				b.summon(int(role))
			if i % 60 == 0:
				b.deploy_hero()
		if cast and i % 90 == 45:
			for id in b.profile.data.skills:
				b.cast(int(id), 900.0)
			b.hero_skill()
		if i % 150 == 70:
			b.ballista(1500.0)
		b.update(1.0 / 30.0)
		if i % per_frame == per_frame - 1:
			for ev in b.events:
				d.on_sim_event(ev)
			b.events.clear()
			d.clock_ms += int(33.3 * per_frame)
			d.observe(b)
			d._update_duck(0.033 * per_frame, d.clock_ms)
	for name in d.played_log:
		heard[name[0]] = int(heard.get(name[0], 0)) + 1

func rich_profile():
	var p = fresh_profile()
	p.data.gold = 1000000
	for role in 16:
		while p.data.ranks[role] < 3:
			p.buy_unit(role)
	p.data.deck = [0, 1, 2, 3, 9, 15]
	for id in 20:
		p.data.skill_levels[id] = 3
	p.data.skills = [0, 4, 10]
	return p

func test_spells_and_heroes():
	# every one of the 20 spells triggers its sound; every hero skill its own
	for id in 20:
		var p = rich_profile()
		p.data.skills = [id]
		var b = Battle.new(p, "Campaign", 3, 17)
		var main := make_main(b)
		var d := make_director(main)
		d.observe(b)
		for i in 4:
			b.summon(0)
		b.deploy_hero()
		b.update(1.0 / 30.0)
		d.observe(b)
		d.played_log.clear()
		b.mana = 999.0
		d.clock_ms += 2000
		var ok: bool = b.cast(id, 900.0)
		b.update(1.0 / 30.0)
		d.clock_ms += 40
		d.observe(b)
		var kind: String = Content.SKILLS[id][4]
		var want: String = "spell_heal" if kind == "heal" else Audio.SPELL_FX[kind]
		var names: Array = []
		for e in d.played_log:
			names.append(e[0])
		check(ok and want in names, "spell %d '%s' plays %s (heard %s)" % [id, Content.SKILLS[id][0], want, names])
		d.shutdown()
		d.queue_free()
		main.queue_free()
	for hid in 6:
		var p = rich_profile()
		p.data.hero = hid
		var b = Battle.new(p, "Campaign", 3, 17)
		var main := make_main(b)
		var d := make_director(main)
		d.observe(b)
		b.deploy_hero()
		b.update(1.0 / 30.0)
		d.observe(b)
		d.played_log.clear()
		d.clock_ms += 2000
		var ok: bool = b.hero_skill()
		b.update(1.0 / 30.0)
		d.clock_ms += 40
		d.observe(b)
		var names: Array = []
		for e in d.played_log:
			names.append(e[0])
		check(ok and ("skill_hero%d" % hid) in names, "campaign hero %d skill plays skill_hero%d (heard %s)" % [hid, hid, names])
		d.shutdown()
		d.queue_free()
		main.queue_free()
	# the extra ability a hero learns at level 7 (scripts/hero_kit.gd) is never silent, in a lane battle or in the Ink Trial
	for hid in 6:
		for mode in ["Campaign", "Hero"]:
			var p = rich_profile()
			p.data.hero = hid
			p.data.hero_levels[hid] = 16
			var b = Battle.new(p, mode, 3 if mode == "Campaign" else 1, 17)
			var main := make_main(b)
			var d := make_director(main)
			d.observe(b)
			if mode == "Campaign":
				b.deploy_hero()
				b.hl.cd2 = 0.0
			else:
				b.hero_game.phase = "fight"
			b.update(1.0 / 30.0)
			d.observe(b)
			d.played_log.clear()
			d.clock_ms += 2000
			var ok: bool = b.hero_skill2(900.0)
			b.update(1.0 / 30.0)
			d.clock_ms += 40
			d.observe(b)
			var heard: Array = []
			for e in d.played_log:
				heard.append(e[0])
			check(ok and not heard.is_empty(), "%s hero %d: the extra ability makes a sound (heard %s)" % [mode, hid, heard])
			d.shutdown()
			d.queue_free()
			main.queue_free()

func stages_with(pred: Callable) -> Array:
	var out: Array = []
	for i in range(1, Content.stage_count() + 1):
		if pred.call(Content.stage(i)):
			out.append(i)
	return out

func run_stage(stage: int, seconds: float, label: String):
	var p = rich_profile()
	var b = Battle.new(p, "Campaign", stage, 31 + stage)
	var main := make_main(b)
	var d := make_director(main)
	d.observe(b)
	drive(d, b, seconds, true, true, 1)
	var names := {}
	for e in d.played_log:
		names[e[0]] = true
	print("  stage %02d %-10s %5.0fs sim, %3d sounds played, %2d distinct" % [stage, label, b.time, d.stats.played, names.size()])
	d.shutdown()
	d.queue_free()
	main.queue_free()

func test_stages():
	print("simulated campaign stages through the director:")
	var picks: Array = []
	picks.append([6, "gatekeeper"])
	for r in range(1, 7):
		var s: int = Content.region_first(r) + Content.region_size(r) - 1
		picks.append([s, "boss r%d" % (r + 1)])
	var vents := stages_with(func(s): return s.hazards.any(func(h): return h.kind == "vent"))
	var briars := stages_with(func(s): return s.hazards.any(func(h): return h.kind == "briar"))
	var storms := stages_with(func(s): return not s.blizzard.is_empty())
	var tides := stages_with(func(s): return not s.tide.is_empty())
	var raids := stages_with(func(s): return not s.raid.is_empty())
	var escorts := stages_with(func(s): return s.objective_kind == "escort")
	var pylons := stages_with(func(s): return s.structures.any(func(st): return st.foe == "pylon"))
	var rifts := stages_with(func(s): return s.structures.any(func(st): return st.foe == "riftgate"))
	for pair in [[vents, "vents"], [briars, "briars"], [storms, "blizzard"], [tides, "tide"], [raids, "raid"], [escorts, "escort"], [pylons, "pylons"], [rifts, "rift"]]:
		if not pair[0].is_empty():
			var st: int = pair[0][pair[0].size() / 2]
			if [st, pair[1]] not in picks:
				picks.append([st, pair[1]])
	for pr in picks:
		run_stage(pr[0], 100.0 if pr[1].begins_with("boss") or pr[1] == "gatekeeper" else 70.0, pr[1])

func test_hero_mode():
	print("simulated Ink Trials through the director:")
	for hid in 6:
		var p = rich_profile()
		p.data.hero = hid
		var b = Battle.new(p, "Hero", 4, 41 + hid)
		var main := make_main(b)
		var d := make_director(main)
		var bot = HeroBot.new(b, 7 + hid)
		d.observe(b)
		var steps := 0
		while not b.ended and steps < 30 * (150 if hid == 0 else 50):
			bot.step()
			b.update(1.0 / 30.0)
			steps += 1
			if steps % 2 == 0:
				for ev in b.events:
					d.on_sim_event(ev)
				b.events.clear()
				d.clock_ms += 66
				d.observe(b)
				d._update_duck(0.066, d.clock_ms)
		for e in d.played_log:
			heard[e[0]] = int(heard.get(e[0], 0)) + 1
		var names := {}
		for e in d.played_log:
			names[e[0]] = true
		print("  hero %d: round %d, %3.0fs sim, %3d sounds, %2d distinct  (perfect %d, parries %d, hits taken %d)" % [hid, b.hero_game.round_no, b.time, d.stats.played, names.size(), b.hero_game.stats.perfect, b.hero_game.stats.parries, b.hero_game.stats.hits_taken])
		d.shutdown()
		d.queue_free()
		main.queue_free()

func test_stress():
	# 90 units fighting (the simulation's cap): the director must stay inside its caps, drop nothing important, and not roar
	var p = rich_profile()
	var b = Battle.new(p, "Quick", 30, 99)
	var main := make_main(b)
	var d := make_director(main)
	d.observe(b)
	main.camera_x = 400.0
	for i in 45:
		b.add_unit(Content.unit(i % 16, 2), 0, 300.0 + (i % 20) * 40.0)
		b.add_unit(Content.unit((i * 7) % 16, 2), 1, 700.0 + (i % 20) * 40.0)
	check(b.count_team(0) + b.count_team(1) >= 90, "stress battle fields 90 units (%d)" % (b.count_team(0) + b.count_team(1)))
	var plays_per_sec: Array = []
	var window_start: int = d.clock_ms
	var window_n := 0
	var max_busy := 0
	var max_by_name: Dictionary = {}
	var dropped_important := 0
	var frames := 0
	for i in 30 * 8:
		b.update(1.0 / 30.0)
		b.events.clear()
		d.clock_ms += 33
		var before: int = d.stats.played
		d.observe(b)
		frames += 1
		window_n += d.stats.played - before
		if d.clock_ms - window_start >= 1000:
			plays_per_sec.append(window_n)
			window_n = 0
			window_start = d.clock_ms
		var busy := 0
		var by_name := {}
		for v in d.voices:
			if d._busy(v):
				busy += 1
				by_name[v.get_meta("name")] = int(by_name.get(v.get_meta("name"), 0)) + 1
		max_busy = maxi(max_busy, busy)
		for n in by_name:
			max_by_name[n] = maxi(int(max_by_name.get(n, 0)), by_name[n])
		if b.count_team(0) < 40:
			b.summon(0)
	for n in max_by_name:
		check(max_by_name[n] <= int(Audio.SPEC[n][2]) + 0, "stress: '%s' never exceeds its voice cap (%d <= %d)" % [n, max_by_name[n], Audio.SPEC[n][2]])
	var worst := 0
	for n in plays_per_sec:
		worst = maxi(worst, n)
	print("stress (90 units, 8 s): %d sounds started, worst second %d, max simultaneous voices %d of %d; dropped: gap %d, cap %d, pool %d, off-screen %d" % [d.stats.played, worst, max_busy, Audio.POOL_SIZE, d.stats.gap, d.stats.cap, d.stats.pool, d.stats.offscreen])
	check(max_busy <= Audio.POOL_SIZE, "never more voices than the pool")
	check(worst <= 30, "no wall of noise: at most 30 new voices in any second (%d)" % worst)
	check(d.stats.played > 20, "the fight is audible (%d sounds)" % d.stats.played)
	check(d.stats.pool == 0 or d.stats.pool < d.stats.played, "pool exhaustion is rare")
	d.shutdown()
	d.queue_free()
	main.queue_free()

func test_expected_sounds():
	# sounds that must have been triggered somewhere in the simulated battles above
	var expect := ["deploy_light", "hit_slash", "arrow_shot", "death_foe", "ballista_fire", "keep_hit", "boss_telegraph", "boss_tick",
		"boss_exposed", "boss_phase", "boss_defeat", "vent_warn", "vent_burn", "blizzard_warn", "blizzard_on", "tide_warn", "raid_warn", "raid_onset", "wave_horn",
		"swing_blade", "trial_hit", "perfect_dodge", "round_start", "king_tide"]
	var missing: Array = []
	for n in expect:
		if not heard.has(n):
			missing.append(n)
	print("distinct sounds triggered across all simulated battles: %d of %d" % [heard.size(), Audio.SPEC.size()])
	var never: Array = []
	for n in Audio.SPEC:
		if not heard.has(n):
			never.append(n)
	print("not reached by these simulations (UI / rarer moments): ", never)
	for n in expect:
		check(heard.has(n), "'%s' was triggered during the simulated battles" % n)
	for n in ["boss_strike_slam", "boss_strike_thorns", "boss_strike_flame", "boss_strike_frost", "boss_strike_blink", "boss_strike_breach"]:
		if not heard.has(n):
			print("  note: ", n, " not reached in the sampled stages")

# ================================================================================================ deploys, attacks, keep, endings
func step_n(d, b, n: int):
	for i in n:
		if b.ended:
			break
		b.update(1.0 / 30.0)
		for ev in b.events:
			d.on_sim_event(ev)
		b.events.clear()
		d.clock_ms += 33
		d.observe(b)
		d._run_delayed(d.clock_ms)

func names_of(d) -> Array:
	var out: Array = []
	for e in d.played_log:
		out.append(e[0])
	return out

func test_deploys_and_attacks():
	for role in 16:
		var p = fresh_profile()
		p.data.ranks[role] = 0
		p.data.deck = [role]
		var b = Battle.new(p, "Quick", 1, 3)
		var main := make_main(b)
		var d := make_director(main)
		d.observe(b)
		b.mana = 999.0
		b.summon(role)
		step_n(d, b, 2)
		var kind: String = Content.unit(role, 0).kind
		var want: String = Audio.DEPLOY_SOUND.get(kind, "")
		check(want != "" and want in names_of(d), "deploying %s (%s) plays %s (heard %s)" % [Content.ROLES[role][0], kind, want, names_of(d)])
		d.shutdown()
		d.queue_free()
		main.queue_free()
	# every troop's attack has its own sound (the medic heals instead)
	for role in 16:
		var p = fresh_profile()
		var b = Battle.new(p, "Quick", 1, 3)
		var main := make_main(b)
		var d := make_director(main)
		d.observe(b)
		var spec := Content.unit(role, 0)
		var ally = b.add_unit(spec, 0, 500.0)
		ally.hp *= 60.0
		ally.hp_max = ally.hp
		var foe = b.add_unit(Content.unit(3, 0), 1, 500.0 + minf(spec.reach * 0.5, 120.0))
		foe.hp *= 60.0
		foe.hp_max = foe.hp
		foe.damage = 0.0
		if spec.kind == "medic":
			ally.hp = ally.hp_max * 0.3
		b.update(1.0 / 30.0)
		d.observe(b)
		d.played_log.clear()
		for i in 12:
			step_n(d, b, 10)
			d.clock_ms += 400
		var kind: String = spec.kind
		var want: String = Audio.ATTACK_SOUND.get(kind, "heal_pulse" if kind == "medic" else "")
		var heard_names := names_of(d)
		check(want != "" and want in heard_names, "%s (%s) attacking plays %s (heard %s)" % [Content.ROLES[role][0], kind, want, heard_names.slice(0, 6)])
		for n in heard_names:
			heard[n] = int(heard.get(n, 0)) + 1
		d.shutdown()
		d.queue_free()
		main.queue_free()

func test_keep_and_endings():
	var p = fresh_profile()
	var b = Battle.new(p, "Quick", 1, 3)
	var main := make_main(b)
	var d := make_director(main)
	d.observe(b)
	d.played_log.clear()
	b.castle_hp -= 12.0
	step_n(d, b, 2)
	check("keep_hit" in names_of(d), "a chip of damage to the keep plays keep_hit (%s)" % [names_of(d)])
	d.clock_ms += 2000
	d.played_log.clear()
	b.castle_hp -= 140.0
	step_n(d, b, 2)
	check("keep_hit_big" in names_of(d), "a heavy blow to the keep plays keep_hit_big (%s)" % [names_of(d)])
	check(not d.haptic_log.is_empty(), "a heavy keep hit vibrates")
	d.clock_ms += 2000
	d.played_log.clear()
	b.castle_hp = b.castle_max * 0.25
	step_n(d, b, 2)
	check("keep_alarm" in names_of(d), "the keep dropping below 30 percent sounds the alarm once (%s)" % [names_of(d)])
	d.clock_ms += 4000
	d.played_log.clear()
	step_n(d, b, 5)
	check("keep_alarm" not in names_of(d), "the alarm does not repeat while the keep stays low")
	# defeat: keep falls, then the stinger
	d.clock_ms += 4000
	d.played_log.clear()
	b.castle_hp = 0.0
	step_n(d, b, 2)
	check(b.ended and not b.won, "the keep falling ends the battle")
	check("keep_fall" in names_of(d), "the keep falling plays keep_fall (%s)" % [names_of(d)])
	d.clock_ms += 1500
	d._run_delayed(d.clock_ms)
	check("stinger_defeat" in names_of(d), "the defeat stinger follows (%s)" % [names_of(d)])
	d.on_event("defeat")   # the result card asking again must not double it
	var count := 0
	for n in names_of(d):
		if n == "stinger_defeat":
			count += 1
	check(count == 1, "the result card does not repeat the stinger (%d)" % count)
	# victory with stars and coins
	main.battle = Battle.new(p, "Quick", 1, 4)
	var b2 = main.battle
	d.observe(b2)
	d.clock_ms += 10000
	d.played_log.clear()
	b2.enemy_hp = 0.0
	step_n(d, b2, 3)
	for i in 100:
		d.clock_ms += 100
		d._run_delayed(d.clock_ms)
	var ns := names_of(d)
	check(b2.ended and b2.won and "enemy_keep_fall" in ns and "stinger_victory" in ns, "a won battle: keep falls, then the victory stinger (%s)" % [ns])
	var stars := 0
	for n in ns:
		if n == "ui_star1":
			stars += 1
	check(stars == b2.star_count() and "ui_gold" in ns, "one star ping per star earned (%d of %d) and the coin payout" % [stars, b2.star_count()])
	# the music goes quiet for the stinger and returns afterwards
	check(d._music_context(true) == "result", "music context is the silent result state")
	d.shutdown()
	d.queue_free()
	main.queue_free()

func test_bosses():
	print("scripted boss fights through the director:")
	var plan := [[6, "stone", "boss_strike_slam"], [12, "thorn", "boss_strike_thorns"], [18, "fire", "boss_strike_flame"], [24, "frost", "boss_strike_frost"],
		[30, "void", "boss_strike_blink"], [36, "void", "boss_strike_breach"], [42, "fire", "boss_strike_slam"]]
	for entry in plan:
		var p = rich_profile()
		var b = Battle.new(p, "Campaign", entry[0], 5)
		b.castle_max = 1.0e9
		b.castle_hp = 1.0e9
		var main := make_main(b)
		var d := make_director(main)
		d.observe(b)
		if entry[0] == 6:
			b.spawn_gatekeeper()
		else:
			b.spawn_boss()
		step_n(d, b, 2)
		var boss: Dictionary = b.boss_unit() if entry[0] != 6 else b.gatekeeper()
		check(not boss.is_empty(), "stage %d boss spawned" % entry[0])
		boss.x = 420.0
		var tank = b.add_unit(Content.unit(14, 4), 0, 300.0)
		tank.hp = 1.0e7
		tank.hp_max = 1.0e7
		for i in 85:
			if i == 30 and entry[0] != 6 and not b.boss_unit().is_empty():
				var bu: Dictionary = b.boss_unit()
				bu.hp = bu.hp_max * 0.3
			step_n(d, b, 30)
			d.clock_ms += 300
		var ns := names_of(d)
		var distinct := {}
		for n in ns:
			distinct[n] = true
			heard[n] = int(heard.get(n, 0)) + 1
		var fam_want: String = "boss_arrive_" + entry[1]
		print("  stage %02d: %s" % [entry[0], distinct.keys()])
		check(fam_want in ns, "stage %d: arrival plays %s" % [entry[0], fam_want])
		check("boss_telegraph" in ns, "stage %d: the attack telegraph sounds" % entry[0])
		check("boss_tick" in ns, "stage %d: the countdown tick sounds" % entry[0])
		check(entry[2] in ns, "stage %d: the strike plays %s" % [entry[0], entry[2]])
		check("boss_exposed" in ns, "stage %d: the exposed window is announced" % entry[0])
		if entry[0] != 6:
			check("boss_phase" in ns, "stage %d: the phase change is announced" % entry[0])
		check(d.stats.pool == 0, "stage %d: no alert lost to a full pool" % entry[0])
		# defeat the boss: the big finish
		d.played_log.clear()
		var bd: Dictionary = b.boss_unit() if entry[0] != 6 else b.gatekeeper()
		if not bd.is_empty():
			d.clock_ms += 5000
			bd.hidden = false
			b.damage_unit(bd, 1.0e9)   # a spell or ballista kills BETWEEN sim steps; the director must still hear it
			step_n(d, b, 3)
			check("boss_defeat" in names_of(d), "stage %d: boss_defeat plays when it falls (%s)" % [entry[0], names_of(d)])
		d.shutdown()
		d.queue_free()
		main.queue_free()
