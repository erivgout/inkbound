extends RefCounted
## Every sound effect in Inkbound, synthesized from oscillators, noise, envelopes, filters and short echo/reverb tails.
## LIST maps a sound name to [sample_rate, peak_dBFS, variants]. make(name, variant) returns the rendered buffer.
## Each recipe is a method r_<name>(v) where v is the variant index (0..variants-1) used to vary pitch/noise.
## All randomness comes from the Synth's seeded RNG, so regeneration is byte-identical.
##
## Voice character: a "paper kingdom" - papery rustles and taps, wooden thuds, plucked strings, music-box and glass
## bells for magic, felt-soft low end, and brass/horn for the big alerts. Alerts (boss telegraph, perfect dodge,
## parry) live around 1.5-4 kHz where phone speakers are loudest and the mix is emptiest.

const SIN = 0
const TRI = 1
const SAW = 2
const SQR = 3
const LP = 0
const HP = 1
const BP = 2

const LIST = {
	# ---- UI ----
	"ui_tap": [16000, -9.0, 2], "ui_tab": [16000, -9.0, 1], "ui_page": [16000, -12.0, 1], "ui_back": [16000, -10.0, 1],
	"ui_confirm": [16000, -6.0, 1], "ui_deny": [16000, -8.0, 1], "ui_buy": [16000, -6.0, 1], "ui_equip": [16000, -8.0, 1],
	"ui_star1": [16000, -5.0, 1], "ui_gold": [16000, -7.0, 1],
	"ui_pause": [16000, -9.0, 1], "ui_resume": [16000, -9.0, 1], "mana_boost": [16000, -7.0, 1], "chronicle_found": [16000, -7.0, 1],
	# ---- deploying troops ----
	"deploy_light": [16000, -8.0, 2], "deploy_heavy": [11025, -5.0, 1], "deploy_ranged": [16000, -8.0, 1],
	"deploy_air": [16000, -8.0, 1], "deploy_siege": [11025, -6.0, 1], "deploy_hero": [11025, -4.0, 1],
	# ---- attacks and impacts ----
	"hit_slash": [16000, -10.0, 3], "hit_pierce": [16000, -10.0, 2], "hit_blunt": [16000, -8.0, 2], "hit_shield": [16000, -9.0, 2],
	"hit_dagger": [16000, -12.0, 2], "arrow_shot": [16000, -10.0, 2], "magic_zap": [16000, -9.0, 2], "magic_burst": [16000, -8.0, 1],
	"fire_breath": [11025, -9.0, 1], "holy_bolt": [16000, -9.0, 1], "cannon": [11025, -4.0, 1], "thorn_lob": [16000, -10.0, 1],
	"heal_pulse": [16000, -11.0, 1], "frost_bind": [16000, -8.0, 1], "ballista_fire": [11025, -4.0, 1],
	"explode_pop": [11025, -6.0, 1], "explode_small": [11025, -5.0, 1], "explode_big": [11025, -3.0, 1],
	# ---- deaths and structures ----
	"death_foe": [16000, -10.0, 3], "death_ally": [16000, -9.0, 2], "death_heavy": [11025, -6.0, 1], "death_air": [16000, -9.0, 1],
	"structure_break": [11025, -5.0, 1], "pylon_break": [16000, -5.0, 1],
	# ---- keeps ----
	"keep_hit": [11025, -5.0, 2], "keep_hit_big": [11025, -3.0, 1], "keep_alarm": [16000, -6.0, 1], "keep_fall": [11025, -2.0, 1],
	"enemy_keep_hit": [11025, -9.0, 2], "enemy_keep_fall": [11025, -3.0, 1],
	# ---- spells ----
	"spell_meteor": [11025, -3.0, 1], "spell_comet": [11025, -3.0, 1], "spell_heal": [11025, -8.0, 1], "spell_repair": [11025, -8.0, 1],
	"spell_revive": [16000, -6.0, 1], "spell_frost": [16000, -7.0, 1], "spell_stasis": [11025, -6.0, 1], "spell_buff": [16000, -7.0, 1],
	"spell_guard": [16000, -8.0, 1], "spell_overcharge": [16000, -7.0, 1], "spell_lightning": [16000, -4.0, 1], "spell_gale": [11025, -8.0, 1],
	"spell_summon": [16000, -7.0, 1], "spell_sunbeam": [11025, -7.0, 1], "spell_quake": [11025, -3.0, 1], "spell_drain": [11025, -8.0, 1],
	"spell_venom": [16000, -8.0, 1], "spell_mana": [16000, -8.0, 1],
	"skill_hero0": [16000, -4.0, 1], "skill_hero1": [16000, -4.0, 1], "skill_hero2": [11025, -4.0, 1], "skill_hero3": [11025, -4.0, 1],
	"skill_hero4": [16000, -4.0, 1], "skill_hero5": [16000, -4.0, 1],
	# ---- waves and hazards ----
	"wave_horn": [11025, -5.0, 1], "round_start": [11025, -6.0, 1], "raid_warn": [16000, -5.0, 1], "raid_onset": [11025, -5.0, 1],
	"rift_open": [11025, -5.0, 1], "rift_spawn": [16000, -8.0, 1], "briar_burst": [16000, -6.0, 1], "vent_warn": [11025, -8.0, 1],
	"vent_burn": [11025, -7.0, 1], "blizzard_warn": [11025, -7.0, 1], "blizzard_on": [11025, -6.0, 1], "blizzard_end": [11025, -9.0, 1],
	"tide_warn": [11025, -9.0, 1], "tide_ebb": [11025, -9.0, 1], "tide_flood": [11025, -7.0, 1], "pylon_rise": [16000, -7.0, 1],
	"amb_wind": [11025, -16.0, 1], "amb_tide": [11025, -16.0, 1],
	# ---- bosses ----
	"boss_arrive_stone": [11025, -2.0, 1], "boss_arrive_thorn": [11025, -2.0, 1], "boss_arrive_fire": [11025, -2.0, 1],
	"boss_arrive_frost": [11025, -2.0, 1], "boss_arrive_void": [11025, -2.0, 1],
	"boss_telegraph": [16000, -1.0, 1], "boss_tick": [16000, -3.0, 1],
	"boss_strike_slam": [11025, -1.0, 1], "boss_strike_thorns": [11025, -2.0, 1], "boss_strike_flame": [11025, -2.0, 1],
	"boss_strike_frost": [11025, -2.0, 1], "boss_strike_blink": [11025, -2.0, 1], "boss_strike_breach": [11025, -2.0, 1],
	"boss_horn": [11025, -3.0, 1], "boss_exposed": [16000, -4.0, 1], "boss_phase": [11025, -2.0, 1], "boss_defeat": [11025, -1.0, 1],
	"wagon_roll": [11025, -14.0, 2], "wagon_hit": [16000, -8.0, 1], "wagon_arrive": [16000, -4.0, 1], "wagon_wreck": [11025, -4.0, 1],
	# ---- Ink Trial ----
	"swing_blade": [16000, -10.0, 3], "swing_blade_heavy": [16000, -7.0, 1], "trial_arrow": [16000, -10.0, 2], "trial_arrow_full": [16000, -7.0, 1],
	"trial_fire": [16000, -9.0, 2], "trial_hammer": [11025, -5.0, 1], "trial_dagger": [16000, -12.0, 3], "trial_thrust": [16000, -9.0, 2],
	"trial_hit": [16000, -10.0, 3], "trial_hit_heavy": [16000, -6.0, 2], "trial_hit_stab": [16000, -8.0, 2],
	"trial_guard_break": [16000, -5.0, 1], "trial_blocked": [16000, -10.0, 1],
	"dodge_roll": [16000, -10.0, 1], "dodge_flip": [16000, -10.0, 1], "dodge_blink": [16000, -9.0, 1], "dodge_guard": [16000, -9.0, 1],
	"dodge_shadow": [16000, -10.0, 1], "dodge_rise": [16000, -9.0, 1], "dive_land": [11025, -5.0, 1],
	"perfect_dodge": [16000, -2.0, 1], "parry": [16000, -2.0, 1], "guard_block": [16000, -6.0, 1],
	"hero_hurt": [16000, -5.0, 2], "hero_hurt_heavy": [16000, -3.0, 1], "hero_down": [11025, -3.0, 1],
	"ink_full": [16000, -5.0, 1], "pickup_ink": [16000, -8.0, 1], "pickup_heart": [16000, -7.0, 1], "round_clear": [16000, -4.0, 1],
	"boon_pick": [11025, -5.0, 1], "draft_open": [16000, -8.0, 1],
	"foe_swipe": [16000, -10.0, 2], "foe_slam": [11025, -5.0, 1], "foe_strike": [16000, -8.0, 1], "foe_quill": [16000, -9.0, 1],
	"foe_tele": [16000, -9.0, 1], "fuse_hiss": [16000, -9.0, 1],
	"king_spear": [16000, -4.0, 1], "king_tide": [11025, -3.0, 1], "king_rain": [11025, -6.0, 3], "king_stomp": [11025, -2.0, 1],
	"king_summon": [16000, -6.0, 1],
	# ---- stingers ----
	"stinger_victory": [16000, -3.0, 1], "stinger_defeat": [16000, -3.0, 1],
}

const Synth = preload("res://tools/synth.gd")
var s: Synth

func _init(synth):
	s = synth

func make(name: String, v: int = 0) -> PackedFloat32Array:
	var buf: PackedFloat32Array = call("r_" + name, v)
	return buf

# ================================================================================================ helpers
## decaying sine sweep (kick / thump / impact body)
func thud(f0: float, f1: float, dur: float, tau: float, curve: float = 3.0, shape_id: int = SIN) -> PackedFloat32Array:
	return s.decay(s.osc(shape_id, f0, f1, dur, curve), tau, 0.002)

## filtered noise burst with an exponential decay
func nzb(dur: float, kind: int, ftype: int, f0: float, f1: float, q: float, tau: float, atk: float = 0.002, color: int = 0) -> PackedFloat32Array:
	return s.decay(s.filter_sweep(s.noise(dur, color), ftype, f0, f1, q), tau, atk)

## noise swoosh: bandpass sweep with a rise-and-fall amplitude (wind, blades, wings)
func whoosh(dur: float, f0: float, f1: float, q: float = 1.2, peak_at: float = 0.4, color: int = 0) -> PackedFloat32Array:
	var n := s.filter_sweep(s.noise(dur, color), BP, f0, f1, q)
	return s.shape(n, [[0.0, 0.001], [dur * peak_at, 1.0], [dur, 0.001]])

## inharmonic FM bell / glass / coin ping
func bell(f: float, dur: float, ratio: float = 2.76, idx: float = 1.4, itau: float = 0.12, atau: float = 0.3) -> PackedFloat32Array:
	return s.fm(f, ratio, idx, dur, itau, atau)

## soft music-box note: bell with a gentle sine fundamental under it
func box(f: float, dur: float, atau: float = 0.35) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.fm(f, 4.0, 1.1, dur, 0.06, atau)
	a = s.mix(a, s.decay(s.sine(f, dur), atau * 1.3), 0.0, 0.35)
	return a

## brass-ish swell: detuned saws through a moving lowpass
func brass(f: float, dur: float, atk: float = 0.08, cut0: float = 500.0, cut1: float = 2400.0, rel: float = 0.15) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.osc(SAW, f, f, dur, 1.0, 0.5, 5.5, 0.004)
	a = s.mix(a, s.osc(SAW, f * 1.006, f * 1.006, dur), 0.0, 0.8)
	a = s.filter_sweep(a, LP, cut0, cut1, 0.9)
	return s.adsr(a, atk, dur * 0.3, 0.75, rel)

func at(dst: PackedFloat32Array, src: PackedFloat32Array, t: float, g: float = 1.0) -> PackedFloat32Array:
	return s.mix(dst, src, t, g)

func finish(a: PackedFloat32Array, fade_out: float = 0.01) -> PackedFloat32Array:
	return s.edges(s.remove_dc(a), 0.0015, fade_out)

func rr(lo: float, hi: float) -> float:
	return s.rng.randf_range(lo, hi)

# ================================================================================================ UI
func r_ui_tap(v: int) -> PackedFloat32Array:
	var f := 1000.0 if v == 0 else 880.0
	var a: PackedFloat32Array = nzb(0.03, 0, BP, 3200, 2200, 1.4, 0.006)
	a = at(a, thud(f, f * 0.62, 0.06, 0.016, 2.0, TRI), 0.0, 0.9)
	return finish(a, 0.01)

func r_ui_tab(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(520.0, 340.0, 0.09, 0.03, 2.5, TRI)
	a = at(a, nzb(0.02, 0, HP, 2500, 2500, 0.7, 0.005), 0.0, 0.6)
	a = at(a, box(1568.0, 0.2, 0.08), 0.0, 0.25)
	return finish(a)

func r_ui_page(_v: int) -> PackedFloat32Array:
	return finish(whoosh(0.22, 2800, 1100, 0.8, 0.35, 1))

func r_ui_back(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(TRI, 620.0, 400.0, 0.1, 1.5), 0.05, 0.004)
	a = at(a, box(784.0, 0.18, 0.06), 0.0, 0.3)
	return finish(a)

func r_ui_confirm(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(784.0, 0.5, 0.25)
	a = at(a, box(1174.7, 0.6, 0.3), 0.07, 0.9)
	a = at(a, thud(180.0, 120.0, 0.08, 0.03), 0.0, 0.4)
	return finish(s.reverb(a, 0.5, 0.7, 0.4, 0.18, 0.25), 0.04)

func r_ui_deny(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.3)
	for k in 2:
		var p: PackedFloat32Array = s.osc(SQR, 160.0, 118.0, 0.11, 1.0, 0.4)
		p = s.filter(p, LP, 650.0, 0.8)
		a = at(a, s.decay(p, 0.06, 0.004), 0.12 * k, 0.9)
	return finish(a, 0.03)

func r_ui_buy(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = bell(1975.5, 0.5, 2.76, 1.0, 0.08, 0.16)
	a = at(a, bell(2637.0, 0.7, 2.76, 1.0, 0.1, 0.24), 0.07, 0.9)
	a = at(a, nzb(0.05, 0, HP, 5000, 5000, 0.7, 0.012), 0.0, 0.35)
	return finish(s.echo(a, 0.09, 0.3, 0.8, 2), 0.05)

func r_ui_equip(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(170.0, 85.0, 0.14, 0.05)
	a = at(a, nzb(0.03, 0, BP, 1800, 1200, 1.0, 0.007), 0.0, 0.8)
	a = at(a, bell(1318.5, 0.25, 3.0, 0.8, 0.05, 0.1), 0.05, 0.4)
	return finish(a, 0.03)

func _star(f: float, big: bool) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(f, 0.9, 0.55)
	a = at(a, box(f * 2.0, 0.7, 0.3), 0.0, 0.35)
	a = at(a, nzb(0.5, 0, HP, 7000, 7000, 0.7, 0.1), 0.0, 0.08)
	if big:
		a = at(a, box(f * 1.5, 0.9, 0.5), 0.09, 0.6)
	return finish(s.reverb(a, 0.7, 0.75, 0.4, 0.22, 0.5), 0.1)

func r_ui_star1(_v: int) -> PackedFloat32Array:
	return _star(1046.5, false)

func r_ui_gold(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.9)
	var t := 0.0
	for i in 9:
		var f := rr(1800.0, 3200.0)
		a = at(a, bell(f, 0.3, 2.76, 0.9, 0.05, 0.1), t, rr(0.4, 0.9))
		t += rr(0.04, 0.075)
	return finish(s.reverb(a, 0.4, 0.6, 0.5, 0.15, 0.2), 0.08)

func r_ui_pause(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(659.3, 0.2, 0.08)
	a = at(a, box(440.0, 0.25, 0.1), 0.09, 0.9)
	return finish(a, 0.05)

func r_ui_resume(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(440.0, 0.2, 0.08)
	a = at(a, box(659.3, 0.25, 0.1), 0.09, 0.9)
	return finish(a, 0.05)

func r_chronicle_found(_v: int) -> PackedFloat32Array:  # a page turns and the music box notes a new entry
	var a: PackedFloat32Array = whoosh(0.2, 2800, 1200, 0.8, 0.4, 1)
	a = at(a, box(880.0, 0.5, 0.25), 0.16, 0.7)
	a = at(a, box(1174.7, 0.5, 0.25), 0.26, 0.7)
	a = at(a, box(1480.0, 0.7, 0.35), 0.36, 0.8)
	return finish(s.reverb(a, 0.6, 0.72, 0.4, 0.2, 0.4), 0.1)

func r_mana_boost(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 280.0, 900.0, 0.45, 0.7, 0.5, 11.0, 0.03), 0.3, 0.02)
	for i in 5:
		a = at(a, s.decay(s.osc(SIN, rr(500, 700), rr(900, 1300), 0.07, 0.5), 0.03), 0.04 + i * 0.07, 0.35)
	a = at(a, box(1318.5, 0.4, 0.2), 0.3, 0.5)
	return finish(a, 0.05)

# ================================================================================================ deploying troops
func r_deploy_light(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.16, 2600, 1300, 1.0, 0.3, 1)
	a = at(a, thud(260.0 + v * 30.0, 150.0, 0.1, 0.035), 0.1, 0.8)
	a = at(a, box(659.3 * (1.0 if v == 0 else 1.26), 0.3, 0.12), 0.1, 0.4)
	return finish(a, 0.04)

func r_deploy_heavy(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(150.0, 55.0, 0.4, 0.12)
	a = at(a, nzb(0.25, 0, LP, 1400, 300, 0.8, 0.07), 0.0, 0.7)
	a = at(a, thud(75.0, 45.0, 0.3, 0.09), 0.09, 0.8)
	a = at(a, bell(220.0, 0.4, 1.5, 0.6, 0.08, 0.15), 0.1, 0.3)
	return finish(s.reverb(a, 0.5, 0.6, 0.6, 0.12, 0.2), 0.06)

func r_deploy_ranged(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.pluck(330.0, 0.3, 0.995, 0.6), 0.14, 0.001)
	a = at(a, s.decay(s.pluck(495.0, 0.25, 0.994, 0.7), 0.1, 0.001), 0.06, 0.7)
	a = at(a, whoosh(0.18, 3400, 1800, 1.0, 0.3, 1), 0.0, 0.35)
	return finish(a, 0.05)

func r_deploy_air(_v: int) -> PackedFloat32Array:
	var flap := s.zeros(0.42)
	for i in 4:
		flap = at(flap, nzb(0.09, 0, BP, 900, 500, 1.2, 0.03, 0.01), i * 0.095, 1.0 - i * 0.12)
	var a: PackedFloat32Array = flap
	a = at(a, s.decay(s.osc(SIN, 520.0, 1250.0, 0.4, 0.6, 0.5, 9.0, 0.02), 0.2, 0.05), 0.0, 0.3)
	return finish(a, 0.06)

func r_deploy_siege(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.4, 0, BP, 260, 140, 3.0, 0.2, 0.01, 2)
	a = at(a, s.decay(s.filter(s.osc(SAW, 95.0, 70.0, 0.32, 1.0), LP, 420.0), 0.14, 0.02), 0.0, 0.5)
	a = at(a, thud(110.0, 50.0, 0.3, 0.09), 0.2, 1.0)
	a = at(a, nzb(0.04, 0, BP, 1400, 1000, 2.0, 0.01), 0.2, 0.5)
	return finish(a, 0.06)

func r_deploy_hero(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = brass(293.7, 0.7, 0.05, 700, 2600)
	a = at(a, brass(440.0, 0.7, 0.05, 700, 2600), 0.0, 0.8)
	a = at(a, brass(587.3, 0.8, 0.05, 700, 3000), 0.12, 0.8)
	a = at(a, box(1174.7, 0.7, 0.4), 0.12, 0.45)
	a = at(a, nzb(0.25, 0, HP, 6000, 6000, 0.7, 0.08), 0.12, 0.12)
	return finish(s.reverb(a, 0.8, 0.78, 0.4, 0.25, 0.6), 0.12)

# ================================================================================================ attacks and impacts
func r_hit_slash(v: int) -> PackedFloat32Array:
	var f: float = [3400.0, 3000.0, 3800.0][v % 3]
	var a: PackedFloat32Array = whoosh(0.07, f, f * 0.45, 0.9, 0.35)
	a = at(a, nzb(0.04, 0, BP, 1700 + v * 200, 900, 0.9, 0.01), 0.04, 0.85)
	a = at(a, thud(220.0 - v * 20.0, 110.0, 0.06, 0.018), 0.045, 0.5)
	return finish(a, 0.02)

func r_hit_pierce(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.03, 0, HP, 3000, 3000, 0.8, 0.007)
	a = at(a, thud(300.0 - v * 40.0, 120.0, 0.09, 0.025), 0.01, 0.8)
	a = at(a, bell(2100.0 + v * 250.0, 0.12, 3.0, 0.6, 0.02, 0.04), 0.01, 0.25)
	return finish(a, 0.02)

func r_hit_blunt(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(130.0 + v * 20.0, 55.0, 0.2, 0.06)
	a = at(a, nzb(0.12, 0, LP, 1600, 350, 0.8, 0.03), 0.0, 0.8)
	return finish(a, 0.04)

func r_hit_shield(v: int) -> PackedFloat32Array:
	var f := 700.0 + v * 130.0
	var a: PackedFloat32Array = bell(f, 0.3, 2.41, 1.8, 0.05, 0.09)
	a = at(a, bell(f * 1.9, 0.25, 3.1, 1.0, 0.03, 0.06), 0.0, 0.5)
	a = at(a, nzb(0.025, 0, HP, 2200, 2200, 0.7, 0.006), 0.0, 0.8)
	a = at(a, thud(180.0, 90.0, 0.08, 0.03), 0.0, 0.5)
	return finish(a, 0.05)

func r_hit_dagger(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.025, 0, HP, 4200 + v * 400, 4200, 0.8, 0.005)
	a = at(a, nzb(0.025, 0, HP, 3600 - v * 300, 3600, 0.8, 0.005), 0.035, 0.8)
	a = at(a, thud(260.0, 140.0, 0.05, 0.012), 0.0, 0.4)
	return finish(a, 0.015)

func r_arrow_shot(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.pluck(130.0 + v * 12.0, 0.18, 0.99, 0.3), 0.05, 0.001)
	a = at(a, whoosh(0.2, 2400 - v * 300, 4600, 1.5, 0.4), 0.01, 0.6)
	a = at(a, nzb(0.02, 0, HP, 3500, 3500, 0.8, 0.004), 0.0, 0.5)
	return finish(a, 0.05)

func r_magic_zap(v: int) -> PackedFloat32Array:
	var f0 := 620.0 + v * 140.0
	var a: PackedFloat32Array = s.decay(s.osc(SIN, f0, f0 * 3.0, 0.2, 0.6), 0.1, 0.004)
	a = at(a, box(f0 * 4.0, 0.25, 0.08), 0.1, 0.6)
	a = at(a, nzb(0.06, 0, HP, 5500, 5500, 0.7, 0.02), 0.08, 0.2)
	return finish(s.echo(a, 0.06, 0.3, 0.6, 2), 0.05)

func r_magic_burst(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(200.0, 70.0, 0.25, 0.07)
	a = at(a, nzb(0.15, 0, BP, 2600, 900, 0.8, 0.05), 0.0, 0.7)
	for i in 4:
		a = at(a, box(rr(1400, 2600), 0.25, 0.08), 0.02 + i * 0.03, 0.35)
	return finish(s.reverb(a, 0.5, 0.65, 0.5, 0.14, 0.2), 0.06)

func r_fire_breath(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(0.45, 700, 2200, 0.7, 0.4, 1)
	a = s.drive(a, 2.5)
	a = at(a, nzb(0.4, 0, BP, 500, 300, 0.6, 0.2, 0.05, 2), 0.0, 0.5)
	a = at(a, s.crackle(0.4, 140.0), 0.0, 0.3)
	return finish(a, 0.1)

func r_holy_bolt(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(1568.0, 0.3, 0.12)
	a = at(a, box(2093.0, 0.3, 0.12), 0.04, 0.8)
	a = at(a, box(2637.0, 0.35, 0.14), 0.08, 0.7)
	a = at(a, s.decay(s.osc(SIN, 700.0, 2000.0, 0.15, 0.5), 0.06), 0.0, 0.3)
	return finish(s.echo(a, 0.07, 0.35, 0.6, 2), 0.06)

func r_cannon(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(120.0, 38.0, 0.55, 0.16)
	a = at(a, nzb(0.4, 0, LP, 3500, 200, 0.8, 0.09), 0.0, 1.0)
	a = at(a, nzb(0.03, 0, HP, 1800, 1800, 0.7, 0.006), 0.0, 0.8)
	a = s.drive(a, 1.6)
	return finish(s.reverb(a, 0.9, 0.7, 0.55, 0.2, 0.5), 0.15)

func r_thorn_lob(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(TRI, 500.0, 900.0, 0.1, 0.5), 0.04, 0.003)
	a = at(a, whoosh(0.12, 1800, 3000, 1.0, 0.4), 0.0, 0.5)
	a = at(a, s.decay(s.osc(SIN, 340.0, 120.0, 0.12, 4.0), 0.04), 0.13, 0.7)
	return finish(a, 0.04)

func r_heal_pulse(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = box(880.0, 0.35, 0.18)
	a = at(a, box(1318.5, 0.4, 0.2), 0.08, 0.8)
	return finish(s.reverb(a, 0.5, 0.7, 0.5, 0.2, 0.25), 0.1)

func r_frost_bind(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.4, 380.0, 0.5)
	a = s.filter(a, HP, 4500)
	a = s.decay(a, 0.22, 0.003)
	a = at(a, bell(2349.0, 0.5, 3.5, 1.6, 0.1, 0.22), 0.0, 0.7)
	a = at(a, bell(3136.0, 0.5, 3.5, 1.4, 0.1, 0.2), 0.05, 0.5)
	return finish(s.reverb(a, 0.6, 0.7, 0.3, 0.2, 0.3), 0.08)

func r_ballista_fire(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.pluck(95.0, 0.4, 0.998, 0.25), 0.12, 0.001)
	a = s.drive(a, 2.0)
	a = at(a, thud(110.0, 52.0, 0.3, 0.08), 0.0, 0.9)
	a = at(a, whoosh(0.35, 1200, 4200, 1.0, 0.25, 1), 0.02, 0.7)
	a = at(a, nzb(0.03, 0, HP, 2500, 2500, 0.8, 0.006), 0.0, 0.8)
	return finish(a, 0.08)

func _boom(dur: float, f0: float, f1: float, tau: float, grit: float, room: float, wet: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(f0, f1, dur, tau)
	a = at(a, nzb(dur * 0.8, 0, LP, 3600, 180, 0.8, tau * 0.55), 0.0, 1.0)
	a = at(a, nzb(0.025, 0, HP, 1500, 1500, 0.7, 0.007), 0.0, 0.6)
	a = at(a, s.crackle(dur * 0.8, 160.0), dur * 0.1, grit)
	a = s.drive(a, 1.8)
	return s.reverb(a, room, 0.72, 0.5, wet, 0.4)

func r_explode_pop(_v: int) -> PackedFloat32Array:
	return finish(_boom(0.35, 170.0, 60.0, 0.09, 0.25, 0.4, 0.12), 0.1)

func r_explode_small(_v: int) -> PackedFloat32Array:
	return finish(_boom(0.55, 140.0, 48.0, 0.13, 0.3, 0.7, 0.18), 0.15)

func r_explode_big(_v: int) -> PackedFloat32Array:
	return finish(_boom(1.1, 110.0, 34.0, 0.3, 0.45, 1.1, 0.28), 0.3)

# ================================================================================================ deaths and structures
func r_death_foe(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.22, 420.0, 0.9)
	a = s.filter(a, BP, 2400 - v * 400, 0.6)
	a = s.decay(a, 0.09, 0.002)
	a = at(a, s.decay(s.osc(TRI, 460.0 - v * 60.0, 150.0, 0.2, 1.5), 0.08, 0.004), 0.0, 0.55)
	return finish(a, 0.05)

func r_death_ally(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.2, 380.0, 0.9)
	a = s.decay(s.filter(a, BP, 1800, 0.6), 0.08, 0.002)
	a = at(a, box(523.3 - v * 40.0, 0.3, 0.12), 0.0, 0.5)
	a = at(a, box(392.0 - v * 30.0, 0.4, 0.15), 0.1, 0.5)
	return finish(a, 0.08)

func r_death_heavy(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(120.0, 40.0, 0.5, 0.13)
	a = at(a, nzb(0.5, 0, LP, 2200, 200, 0.8, 0.12), 0.0, 0.8)
	a = at(a, s.crackle(0.5, 240.0), 0.05, 0.5)
	return finish(s.reverb(a, 0.7, 0.65, 0.5, 0.15, 0.3), 0.15)

func r_death_air(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(TRI, 900.0, 240.0, 0.4, 0.8, 0.5, 14.0, 0.04), 0.2, 0.01)
	a = at(a, nzb(0.3, 0, BP, 2200, 800, 1.0, 0.1), 0.0, 0.4)
	a = at(a, nzb(0.09, 0, LP, 1200, 400, 0.8, 0.03), 0.38, 0.5)
	return finish(a, 0.08)

func r_structure_break(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.8, 100.0, 40.0, 0.2, 0.7, 0.8, 0.14)
	for i in 5:
		a = at(a, thud(rr(180, 380), rr(90, 160), 0.06, 0.015), 0.12 + i * rr(0.05, 0.1), rr(0.3, 0.6))
	return finish(a, 0.2)

func r_pylon_break(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.6, 900.0, 0.4)
	a = s.decay(s.filter(a, HP, 3000), 0.2, 0.002)
	for i in 7:
		a = at(a, bell(rr(1800, 4200), 0.4, 3.3, 1.5, 0.06, 0.14), rr(0.0, 0.25), rr(0.3, 0.7))
	a = at(a, thud(180.0, 70.0, 0.25, 0.07), 0.0, 0.7)
	return finish(s.reverb(a, 0.8, 0.7, 0.3, 0.2, 0.4), 0.15)

# ================================================================================================ keeps
func r_keep_hit(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(95.0 - v * 10.0, 42.0, 0.3, 0.09)
	a = at(a, nzb(0.08, 0, BP, 1400, 500, 1.0, 0.02), 0.0, 0.9)
	a = at(a, thud(210.0, 100.0, 0.08, 0.02), 0.0, 0.5)
	a = s.drive(a, 1.5)
	return finish(s.reverb(a, 0.5, 0.65, 0.5, 0.12, 0.2), 0.08)

func r_keep_hit_big(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(0.55, 85.0, 36.0, 0.15, 0.4, 0.8, 0.16)
	a = at(a, thud(160.0, 70.0, 0.25, 0.06), 0.08, 0.6)
	return finish(a, 0.14)

func r_keep_alarm(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.9)
	for i in 3:
		var p: PackedFloat32Array = s.osc(TRI, 740.0, 740.0, 0.16, 1.0)
		a = at(a, s.decay(p, 0.1, 0.004), i * 0.26, 0.8)
		var q: PackedFloat32Array = s.osc(TRI, 554.0, 554.0, 0.16, 1.0)
		a = at(a, s.decay(q, 0.1, 0.004), i * 0.26 + 0.13, 0.8)
	return finish(s.echo(a, 0.12, 0.25, 0.7, 2), 0.1)

func r_keep_fall(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(1.6, 90.0, 30.0, 0.4, 0.8, 1.3, 0.3)
	for i in 8:
		a = at(a, thud(rr(120, 300), rr(50, 120), 0.1, 0.03), 0.25 + i * rr(0.08, 0.16), rr(0.3, 0.7))
		a = at(a, nzb(0.2, 0, LP, 1500, 300, 0.8, 0.06), 0.3 + i * 0.1, 0.3)
	a = at(a, brass(98.0, 1.4, 0.3, 200, 500, 0.6), 0.2, 0.15)
	return finish(a, 0.4)

func r_enemy_keep_hit(v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = thud(150.0 + v * 25.0, 70.0, 0.15, 0.04)
	a = at(a, nzb(0.05, 0, BP, 1800, 900, 1.0, 0.012), 0.0, 0.7)
	return finish(a, 0.05)

func r_enemy_keep_fall(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = _boom(1.3, 100.0, 34.0, 0.32, 0.7, 1.1, 0.25)
	for i in 6:
		a = at(a, thud(rr(140, 340), rr(60, 130), 0.1, 0.03), 0.2 + i * rr(0.08, 0.15), rr(0.3, 0.6))
	return finish(a, 0.3)

# ================================================================================================ spells
func r_spell_meteor(_v: int) -> PackedFloat32Array:
	var fall: PackedFloat32Array = s.shape(s.osc(SAW, 1800.0, 260.0, 0.7, 0.8), [[0.0, 0.001], [0.65, 0.6], [0.7, 0.001]])
	fall = s.filter_sweep(fall, LP, 4000, 700, 0.8)
	var a: PackedFloat32Array = at(whoosh(0.7, 3500, 500, 0.8, 0.8, 1), fall, 0.0, 0.5)
	a = at(a, _boom(0.9, 100.0, 36.0, 0.25, 0.6, 1.0, 0.22), 0.66, 1.0)
	return finish(a, 0.25)

func r_spell_comet(_v: int) -> PackedFloat32Array:
	var rise: PackedFloat32Array = s.shape(s.osc(SAW, 120.0, 900.0, 1.0, 0.5), [[0.0, 0.001], [0.95, 0.5], [1.0, 0.001]])
	rise = s.filter_sweep(rise, LP, 400, 3500, 0.9)
	var a: PackedFloat32Array = at(whoosh(1.0, 400, 5000, 0.8, 0.9, 1), rise, 0.0, 0.7)
	a = at(a, _boom(1.2, 90.0, 30.0, 0.35, 0.7, 1.2, 0.3), 0.96, 1.0)
	a = at(a, box(1046.5, 1.0, 0.5), 1.0, 0.3)
	return finish(a, 0.3)

func r_spell_heal(_v: int) -> PackedFloat32Array:
	var a := s.zeros(1.0)
	var notes := [523.3, 659.3, 784.0, 1046.5]
	for i in 4:
		a = at(a, box(notes[i], 0.7, 0.3), i * 0.09, 0.8)
	return finish(s.reverb(a, 0.8, 0.78, 0.4, 0.3, 0.4), 0.2)

func r_spell_repair(_v: int) -> PackedFloat32Array:
	var a := s.zeros(1.0)
	for i in 3:
		a = at(a, thud(420.0, 300.0, 0.06, 0.02, 2.0, TRI), i * 0.13, 0.7)
		a = at(a, bell(1100.0 + i * 120, 0.2, 3.0, 1.2, 0.03, 0.08), i * 0.13, 0.4)
	a = at(a, box(784.0, 0.6, 0.3), 0.4, 0.6)
	a = at(a, box(1046.5, 0.6, 0.3), 0.48, 0.6)
	return finish(s.reverb(a, 0.6, 0.7, 0.4, 0.2, 0.3), 0.15)

func r_spell_revive(_v: int) -> PackedFloat32Array:
	var a := s.zeros(1.4)
	for f in [196.0, 247.0, 294.0, 392.0]:
		a = at(a, s.adsr(s.filter(s.osc(SAW, f, f, 1.2, 1.0, 0.5, 5.0, 0.004), LP, 1200), 0.4, 0.2, 0.7, 0.5), 0.0, 0.35)
	a = at(a, box(784.0, 0.9, 0.4), 0.55, 0.7)
	a = at(a, box(1174.7, 0.9, 0.4), 0.7, 0.6)
	a = at(a, box(1568.0, 0.9, 0.4), 0.85, 0.5)
	return finish(s.reverb(a, 1.0, 0.8, 0.4, 0.3, 0.6), 0.3)

func r_spell_frost(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.crackle(0.9, 300.0, 0.6)
	a = s.decay(s.filter(a, HP, 4200), 0.45, 0.01)
	a = at(a, whoosh(0.8, 5200, 1800, 1.2, 0.2), 0.0, 0.4)
	for i in 5:
		a = at(a, bell(rr(2000, 4000), 0.6, 3.5, 1.4, 0.1, 0.25), 0.05 + i * 0.09, rr(0.3, 0.6))
	return finish(s.reverb(a, 0.9, 0.75, 0.3, 0.25, 0.5), 0.2)

func r_spell_stasis(_v: int) -> PackedFloat32Array:
	var rev: PackedFloat32Array = s.shape(s.osc(SIN, 1500.0, 180.0, 0.7, 0.6), [[0.0, 0.001], [0.62, 1.0], [0.7, 0.001]])
	var a: PackedFloat32Array = at(rev, thud(70.0, 45.0, 0.6, 0.25), 0.62, 1.0)
	a = at(a, bell(440.0, 1.0, 5.1, 2.0, 0.3, 0.5), 0.65, 0.4)
	a = at(a, whoosh(0.6, 800, 4000, 1.0, 0.95), 0.0, 0.3)
	return finish(s.reverb(a, 1.0, 0.8, 0.5, 0.25, 0.6), 0.25)

func r_spell_buff(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 220.0, 440.0, 0.6, 0.6, 0.5, 6.0, 0.01), [[0.0, 0.001], [0.35, 0.8], [0.6, 0.001]])
	a = s.filter(a, LP, 2200)
	a = at(a, box(880.0, 0.5, 0.2), 0.2, 0.6)
	a = at(a, box(1318.5, 0.5, 0.2), 0.3, 0.5)
	a = at(a, nzb(0.3, 0, HP, 6000, 6000, 0.7, 0.1), 0.2, 0.1)
	return finish(s.reverb(a, 0.6, 0.7, 0.4, 0.2, 0.3), 0.15)

func r_spell_guard(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.filter(s.osc(SAW, 147.0, 147.0, 0.7, 1.0, 0.5, 4.0, 0.005), LP, 900), 0.4, 0.05)
	a = at(a, bell(587.3, 0.7, 1.5, 1.2, 0.2, 0.35), 0.0, 0.6)
	a = at(a, bell(880.0, 0.6, 2.4, 1.4, 0.1, 0.25), 0.05, 0.5)
	a = at(a, thud(110.0, 70.0, 0.2, 0.06), 0.0, 0.6)
	return finish(s.reverb(a, 0.7, 0.7, 0.4, 0.2, 0.3), 0.15)

func r_spell_overcharge(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(s.osc(SQR, 200.0, 1600.0, 0.5, 0.7, 0.3), [[0.0, 0.001], [0.45, 0.6], [0.5, 0.001]])
	a = s.filter(a, LP, 3500)
	a = at(a, nzb(0.12, 0, HP, 3000, 3000, 0.8, 0.04), 0.47, 0.9)
	a = at(a, bell(2093.0, 0.4, 3.0, 2.0, 0.08, 0.15), 0.47, 0.6)
	a = at(a, thud(180.0, 80.0, 0.15, 0.05), 0.47, 0.6)
	return finish(s.echo(a, 0.08, 0.3, 0.5, 2), 0.1)

func r_spell_lightning(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(0.35, 0, HP, 2600, 2600, 0.7, 0.07)
	a = s.drive(a, 3.0)
	for i in 5:
		a = at(a, nzb(0.06, 0, HP, rr(3000, 6000), 3000, 0.7, 0.015), 0.0 + i * 0.045, 0.7)
	a = at(a, thud(150.0, 45.0, 0.5, 0.14), 0.02, 1.0)
	a = at(a, s.decay(s.osc(SAW, 2200.0, 400.0, 0.25, 3.0), 0.06), 0.0, 0.4)
	return finish(s.reverb(a, 0.8, 0.7, 0.4, 0.2, 0.4), 0.2)

func r_spell_gale(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = whoosh(1.1, 400, 1800, 1.0, 0.45, 1)
	a = at(a, whoosh(1.1, 900, 400, 0.8, 0.6, 1), 0.1, 0.6)
	return finish(a, 0.25)

func r_spell_summon(_v: int) -> PackedFloat32Array:
	var a := s.zeros(0.9)
	for i in 3:
		a = at(a, thud(420.0, 160.0, 0.08, 0.025), i * 0.17, 0.8)
		a = at(a, box(523.3 * pow(1.26, i), 0.3, 0.1), i * 0.17, 0.5)
		a = at(a, whoosh(0.12, 3000, 1500, 1.0, 0.3, 1), i * 0.17 - 0.05 if i > 0 else 0.0, 0.4)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.15, 0.3), 0.15)

func r_spell_sunbeam(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 392.0, 392.0, 1.0, 1.0, 0.5, 5.0, 0.005), [[0.0, 0.001], [0.2, 0.7], [0.8, 0.6], [1.0, 0.001]])
	a = s.filter_sweep(a, LP, 600, 3800, 0.9)
	a = at(a, s.shape(s.osc(SIN, 1568.0, 1568.0, 1.0), [[0.0, 0.001], [0.3, 0.5], [1.0, 0.001]]), 0.0, 0.4)
	a = at(a, box(2093.0, 0.8, 0.4), 0.15, 0.4)
	a = at(a, nzb(0.8, 0, HP, 7000, 7000, 0.7, 0.3), 0.0, 0.08)
	return finish(s.reverb(a, 0.9, 0.78, 0.4, 0.25, 0.5), 0.25)

func r_spell_quake(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = nzb(1.3, 0, LP, 260, 90, 0.8, 0.45, 0.02, 2)
	a = s.mul(a, s.osc(SIN, 14.0, 9.0, 1.3))
	a = s.scaled(a, 3.0)
	a = at(a, thud(60.0, 32.0, 1.2, 0.4), 0.0, 1.0)
	for i in 7:
		a = at(a, thud(rr(150, 280), rr(60, 120), 0.08, 0.02), 0.1 + i * rr(0.1, 0.16), rr(0.3, 0.6))
	return finish(s.drive(a, 1.4), 0.3)

func r_spell_drain(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 1100.0, 220.0, 0.9, 0.5, 0.5, 8.0, 0.03), 0.6, 0.02)
	a = at(a, whoosh(0.9, 3000, 500, 1.2, 0.7), 0.0, 0.4)
	a = at(a, box(660.0, 0.5, 0.2), 0.7, 0.4)
	return finish(s.reverb(a, 0.6, 0.65, 0.4, 0.15, 0.3), 0.15)

func r_spell_venom(_v: int) -> PackedFloat32Array:
	var a := s.zeros(1.0)
	for i in 9:
		var f := rr(180, 420)
		a = at(a, s.decay(s.osc(SIN, f, f * 2.2, 0.08, 0.5), 0.03, 0.004), rr(0.0, 0.8), rr(0.4, 0.9))
	a = at(a, nzb(0.9, 0, BP, 1400, 700, 1.5, 0.4, 0.03), 0.0, 0.3)
	return finish(a, 0.2)

func r_spell_mana(_v: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = s.decay(s.osc(SIN, 260.0, 780.0, 0.5, 0.7, 0.5, 10.0, 0.03), 0.3, 0.02)
	for i in 6:
		a = at(a, s.decay(s.osc(SIN, rr(500, 800), rr(800, 1400), 0.06, 0.5), 0.025), 0.03 + i * 0.06, 0.4)
	a = at(a, box(1046.5, 0.5, 0.25), 0.35, 0.6)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.15, 0.3), 0.15)

# ---- hero skills (campaign Ability and Ink Trial skill release share these) ----
func r_skill_hero0(_v: int) -> PackedFloat32Array:  # ASH whirlwind: three spinning slashes
	var a := s.zeros(1.0)
	for i in 3:
		a = at(a, whoosh(0.3, 1200 + i * 500, 3600, 0.9, 0.5), i * 0.25, 0.9)
		a = at(a, thud(170.0, 90.0, 0.1, 0.03), i * 0.25 + 0.14, 0.5)
	a = at(a, box(784.0, 0.6, 0.3), 0.0, 0.3)
	return finish(s.reverb(a, 0.5, 0.65, 0.4, 0.15, 0.3), 0.15)

func r_skill_hero1(_v: int) -> PackedFloat32Array:  # WREN arrow storm: whistling volley
	var a := s.zeros(1.2)
	for i in 14:
		var t := rr(0.0, 0.9)
		a = at(a, s.decay(s.osc(SIN, rr(2800, 3600), rr(900, 1300), 0.16, 0.7), 0.08, 0.002), t, rr(0.15, 0.35))
		a = at(a, nzb(0.04, 0, HP, 2500, 2500, 0.8, 0.01), t + 0.15, rr(0.3, 0.6))
	a = at(a, s.decay(s.pluck(120.0, 0.3, 0.99, 0.3), 0.1, 0.001), 0.0, 0.9)
	a = at(a, whoosh(0.6, 1500, 5000, 1.0, 0.3), 0.0, 0.4)
	return finish(a, 0.2)

func r_skill_hero2(_v: int) -> PackedFloat32Array:  # EMBER nova: charged fireball detonation
	var a: PackedFloat32Array = s.shape(s.osc(SAW, 150.0, 900.0, 0.3, 0.7), [[0.0, 0.001], [0.28, 0.6], [0.3, 0.001]])
	a = s.filter(a, LP, 2500)
	a = at(a, _boom(0.9, 130.0, 40.0, 0.22, 0.5, 1.0, 0.22), 0.28, 1.0)
	a = at(a, whoosh(0.8, 800, 3000, 0.7, 0.2, 1), 0.28, 0.7)
	return finish(a, 0.25)

func r_skill_hero3(_v: int) -> PackedFloat32Array:  # FLINT: bulwark / rally
	var a: PackedFloat32Array = thud(120.0, 60.0, 0.3, 0.1)
	a = at(a, bell(587.3, 0.9, 1.5, 1.5, 0.25, 0.4), 0.0, 0.7)
	a = at(a, bell(880.0, 0.9, 2.0, 1.4, 0.2, 0.35), 0.04, 0.6)
	a = at(a, brass(196.0, 0.6, 0.06, 500, 1800), 0.05, 0.5)
	a = at(a, box(1318.5, 0.7, 0.35), 0.25, 0.4)
	return finish(s.reverb(a, 0.8, 0.75, 0.4, 0.25, 0.5), 0.2)

func r_skill_hero4(_v: int) -> PackedFloat32Array:  # NYX shadow dance: rapid blink-stabs
	var a := s.zeros(1.0)
	for i in 6:
		var t := i * 0.1
		a = at(a, whoosh(0.1, 4000 - i * 300, 1500, 1.0, 0.3), t, 0.8)
		a = at(a, nzb(0.03, 0, HP, 4200, 4200, 0.8, 0.007), t + 0.07, 0.9)
		a = at(a, bell(1400.0 + i * 130, 0.15, 3.0, 1.0, 0.03, 0.06), t + 0.07, 0.3)
	a = at(a, thud(110.0, 50.0, 0.3, 0.1), 0.6, 0.6)
	return finish(s.echo(a, 0.1, 0.3, 0.5, 2), 0.15)

func r_skill_hero5(_v: int) -> PackedFloat32Array:  # SOL daybreak: a rising radiant chord
	var a := s.zeros(1.4)
	var i := 0
	for f in [261.6, 329.6, 392.0, 523.3]:
		a = at(a, s.adsr(s.filter(s.osc(SAW, f, f, 1.3, 1.0, 0.5, 5.0, 0.004), LP, 1800), 0.5, 0.2, 0.7, 0.5), i * 0.04, 0.3)
		i += 1
	a = at(a, box(1046.5, 1.0, 0.5), 0.35, 0.6)
	a = at(a, box(1318.5, 1.0, 0.5), 0.5, 0.5)
	a = at(a, box(1568.0, 1.0, 0.5), 0.65, 0.5)
	a = at(a, nzb(1.0, 0, HP, 6000, 6000, 0.7, 0.4, 0.1), 0.3, 0.07)
	return finish(s.reverb(a, 1.0, 0.8, 0.4, 0.3, 0.6), 0.3)
