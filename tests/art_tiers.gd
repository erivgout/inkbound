extends SceneTree
## Every class x tier x faction x animation state draws without a script error: in full detail, both crowd levels of detail and with
## Reduced effects, plus every phase of the Evolve morph. Headless:
##   godot --headless --path . --script tests/art_tiers.gd
## Script errors raised while drawing are collected with a Logger (a failed draw prints an error but does not stop the game).
const Content = preload("res://scripts/content.gd")
const Art = preload("res://scripts/art.gd")

class Catcher extends Logger:
	var errors: Array = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _backtraces: Array) -> void:
		errors.append("%s:%d %s %s" % [file.get_file(), line, function, rationale])

const POSES = {
	"idle": {}, "walk A": {"mv": 1.0, "ph": 0.7}, "walk B": {"mv": 1.0, "ph": 2.3},
	"anticipate": {"sw": -1.0, "charge": 1.0}, "strike": {"sw": 0.85, "swing": 1.0},
	"recover": {"sw": 0.35, "rec": 0.45}, "recover late": {"sw": 0.05, "rec": 0.95},
	"hit": {"hitf": 1.0, "flash": 0.7},
	"death": {"hitf": 1.0, "rot": -1.2, "sy": 0.75, "sx": 1.2, "fade": 0.6},
	"spawn": {"sy": 0.55, "sx": 1.3, "fade": 0.5},
	"frozen": {"frozen": true, "mv": 0.0}, "slowed poisoned": {"statuses": 3, "mv": 1.0, "ph": 1.4},
}
var failures = 0
var draws = 0

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)

func _initialize():
	call_deferred("run")

func run():
	root.size = Vector2i(1280, 720)
	var catcher = Catcher.new()
	OS.add_logger(catcher)
	var art = Art.new()
	art.screen = "portraits"
	root.add_child(art)
	await process_frame
	var base_errors = catcher.errors.size()
	for lod in 3:
		for low in [false, true]:
			if lod > 0 and low: continue
			for pose_name in POSES:
				var entries: Array = []
				for role in 16:
					for rank in 5:
						for team in 2:
							var p = {"tm": 1.3, "sw": 0.0, "mv": 0.0, "ph": 0.0, "charge": 0.0, "swing": 0.0, "rec": 0.0, "hitf": 0.0, "lod": lod}
							p.merge(POSES[pose_name], true)
							entries.append({"pos": Vector2(40 + (role * 10 + rank * 2 + team) % 24 * 52, 120 + (role * 10 + rank * 2 + team) / 24 * 70), "kind": Content.ROLES[role][1], "scale": 1.0 + rank * 0.06, "team": team, "rank": rank, "pose": p})
				art.low_fx = low
				art.portraits = entries
				art.queue_redraw()
				await process_frame
				await process_frame
				draws += entries.size()
				check(catcher.errors.size() == base_errors, "Drawing all classes, tiers and factions without error (pose %s, lod %d, reduced %s): %s" % [pose_name, lod, low, catcher.errors.slice(base_errors, base_errors + 2)])
				base_errors = catcher.errors.size()
	# the Evolve morph, every phase, every class, both factions
	art.low_fx = false
	for k in [0.05, 0.4, 0.79, 0.81, 1.0, 1.3, 1.69, 2.5]:
		var entries2: Array = []
		for role in 16:
			for team in 2:
				entries2.append({"pos": Vector2(60 + role * 74, 200 + team * 160), "kind": Content.ROLES[role][1], "scale": 1.0, "team": team, "rank": 0, "morph": {"from": role % 4, "to": role % 4 + 1, "t0": -999.0}})
		art.portraits = entries2
		art.queue_redraw()
		await process_frame
		for e in entries2: e.morph["t0"] = art.clock - k
		art.queue_redraw()
		await process_frame
		draws += entries2.size()
		check(catcher.errors.size() == base_errors, "Evolve morph draws at %.2f s: %s" % [k, catcher.errors.slice(base_errors, base_errors + 2)])
		base_errors = catcher.errors.size()
	OS.remove_logger(catcher)
	print("ART TIERS: %d figure draws (16 classes x 5 tiers x 2 factions x %d poses, 3 detail levels, reduced effects, evolve morph); %d failures" % [draws, POSES.size(), failures])
	quit(1 if failures else 0)
