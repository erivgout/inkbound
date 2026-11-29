extends Node
## Inkbound's audio director: the whole soundscape's runtime. main.gd owns one of these (a child node) and forwards a few
## calls; everything else is derived by READING the simulation (scripts/battle.gd, scripts/hero_battle.gd), never writing it.
##
##   SOUND DERIVATION   Each frame observe() compares the battle against the previous frame: new units (deploys, bosses),
##                      attack timestamps (atk_t), deaths (corpses), keep health, fresh render effects (spells, strikes,
##                      hero swings/dodges/parries), hazards (vents, blizzard, tide, raids, rifts), boss state machines and the
##                      Ink Trial's stats. The old string events (battle.events) still arrive through on_event().
##   MIXER              Four buses (Music, SFX, Alert, UI) + an ambience bus; a compressor on SFX and a limiter on Master.
##                      play() applies per-sound rate limits, per-sound voice caps, priorities with voice stealing,
##                      random pitch/volume variation (own RNG, never the simulation's), off-screen attenuation and
##                      crowding attenuation, and ducks the music under important cues.
##   MUSIC              Five seamless loops, two players, equal-power crossfades between contexts (menu / battle /
##                      late battle / boss / Ink Trial), silence over the victory and defeat stingers.
##   HAPTICS            buzz(): short vibrations, capped to ~3 per second, never continuous, honouring the setting.
##
## Nothing here touches battle.rng or any state the simulation reads, so seeded balance results are unchanged.

const SFX_DIR = "res://assets/audio/sfx/"
const MUSIC_DIR = "res://assets/audio/music/"
const POOL_SIZE = 24
const DENSITY_LIMIT = [14, 12]    # per second: filler (priority <= 4) and mid-priority (5-6) sounds; important cues are never counted
const MUSIC_TRACKS = ["menu", "battle", "battle_late", "boss", "trial"]
const MUSIC_DB = -12.0         # Music bus level: the score sits well under the effects
const SFX_BUS = "SFX"
const ALERT_BUS = "Alert"
const UI_BUS = "UI"
const AMB_BUS = "Amb"
const MUSIC_BUS = "Music"

## name -> [bus, priority 0-9, max simultaneous voices, min gap ms, volume dB, pitch variation, volume variation dB,
##          music duck dB, duck hold s, file variants]
## Priority decides who survives when the pool is full: higher steals lower. 9 = gameplay cues that must never be lost.
const SPEC = {
	"ui_tap": ["UI", 6, 2, 30, 0.0, 0.03, 1.0, 0.0, 0.0, 2], "ui_tab": ["UI", 6, 2, 40, 0.0, 0.02, 0.5, 0.0, 0.0, 1],
	"ui_page": ["UI", 5, 1, 60, 0.0, 0.03, 1.0, 0.0, 0.0, 1], "ui_back": ["UI", 6, 2, 40, 0.0, 0.02, 0.5, 0.0, 0.0, 1],
	"ui_confirm": ["UI", 7, 2, 60, 0.0, 0.0, 0.0, 0.0, 0.0, 1], "ui_deny": ["UI", 7, 1, 120, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"ui_buy": ["UI", 7, 2, 80, 0.0, 0.0, 0.0, 0.0, 0.0, 1], "ui_equip": ["UI", 6, 2, 60, 0.0, 0.02, 0.5, 0.0, 0.0, 1],
	"ui_star1": ["UI", 8, 3, 50, 0.0, 0.0, 0.0, 0.0, 0.0, 1], "ui_gold": ["UI", 7, 1, 200, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"ui_pause": ["UI", 7, 1, 100, 0.0, 0.0, 0.0, 0.0, 0.0, 1], "ui_resume": ["UI", 7, 1, 100, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"chronicle_found": ["UI", 7, 1, 400, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"mana_boost": ["SFX", 7, 1, 150, 0.0, 0.02, 0.5, 0.0, 0.0, 1],
	"deploy_light": ["SFX", 7, 3, 70, -1.0, 0.04, 1.0, 0.0, 0.0, 2], "deploy_heavy": ["SFX", 7, 2, 90, 0.0, 0.03, 1.0, 0.0, 0.0, 1],
	"deploy_ranged": ["SFX", 7, 3, 70, -1.0, 0.04, 1.0, 0.0, 0.0, 1], "deploy_air": ["SFX", 7, 2, 90, -1.0, 0.04, 1.0, 0.0, 0.0, 1],
	"deploy_siege": ["SFX", 7, 2, 90, 0.0, 0.03, 1.0, 0.0, 0.0, 1], "deploy_hero": ["SFX", 8, 1, 300, 0.0, 0.0, 0.0, -3.0, 0.8, 1],
	"hit_slash": ["SFX", 3, 4, 45, -5.0, 0.07, 2.0, 0.0, 0.0, 3], "hit_pierce": ["SFX", 3, 3, 55, -5.0, 0.07, 2.0, 0.0, 0.0, 2],
	"hit_blunt": ["SFX", 4, 3, 65, -4.0, 0.06, 2.0, 0.0, 0.0, 2], "hit_shield": ["SFX", 4, 3, 70, -5.0, 0.06, 2.0, 0.0, 0.0, 2],
	"hit_dagger": ["SFX", 3, 3, 40, -6.0, 0.08, 2.0, 0.0, 0.0, 2], "arrow_shot": ["SFX", 3, 3, 55, -5.0, 0.06, 2.0, 0.0, 0.0, 2],
	"magic_zap": ["SFX", 4, 3, 70, -5.0, 0.06, 1.5, 0.0, 0.0, 2], "magic_burst": ["SFX", 4, 2, 90, -4.0, 0.05, 1.5, 0.0, 0.0, 1],
	"fire_breath": ["SFX", 4, 2, 150, -5.0, 0.05, 1.5, 0.0, 0.0, 1], "holy_bolt": ["SFX", 4, 2, 120, -5.0, 0.04, 1.5, 0.0, 0.0, 1],
	"cannon": ["SFX", 5, 2, 150, -3.0, 0.04, 1.5, -2.0, 0.3, 1], "thorn_lob": ["SFX", 3, 2, 120, -5.0, 0.05, 1.5, 0.0, 0.0, 1],
	"heal_pulse": ["SFX", 3, 2, 150, -7.0, 0.03, 1.5, 0.0, 0.0, 1], "frost_bind": ["SFX", 5, 2, 150, -3.0, 0.03, 1.0, 0.0, 0.0, 1],
	"ballista_fire": ["SFX", 7, 1, 200, 0.0, 0.03, 0.5, -3.0, 0.4, 1],
	"explode_pop": ["SFX", 5, 3, 80, -3.0, 0.06, 1.5, 0.0, 0.0, 1], "explode_small": ["SFX", 6, 2, 120, -2.0, 0.05, 1.5, -3.0, 0.4, 1],
	"explode_big": ["SFX", 7, 1, 250, 0.0, 0.03, 1.0, -5.0, 0.8, 1],
	"death_foe": ["SFX", 4, 3, 80, -5.0, 0.08, 2.0, 0.0, 0.0, 3], "death_ally": ["SFX", 5, 2, 120, -4.0, 0.06, 1.5, 0.0, 0.0, 2],
	"death_heavy": ["SFX", 5, 2, 150, -3.0, 0.05, 1.5, 0.0, 0.0, 1], "death_air": ["SFX", 4, 2, 120, -5.0, 0.05, 1.5, 0.0, 0.0, 1],
	"structure_break": ["SFX", 7, 2, 200, 0.0, 0.03, 1.0, -4.0, 0.7, 1], "pylon_break": ["SFX", 7, 2, 200, 0.0, 0.03, 1.0, -4.0, 0.7, 1],
	"keep_hit": ["SFX", 7, 2, 250, 0.0, 0.04, 1.0, 0.0, 0.0, 2], "keep_hit_big": ["SFX", 8, 1, 300, 0.0, 0.03, 0.5, -4.0, 0.6, 1],
	"keep_alarm": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -5.0, 1.0, 1], "keep_fall": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -20.0, 3.0, 1],
	"enemy_keep_hit": ["SFX", 5, 2, 250, -3.0, 0.05, 1.5, 0.0, 0.0, 2], "enemy_keep_fall": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -20.0, 3.0, 1],
	"spell_meteor": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -6.0, 1.2, 1], "spell_comet": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -6.0, 1.5, 1],
	"spell_heal": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1], "spell_repair": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"spell_revive": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -4.0, 0.9, 1], "spell_frost": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"spell_stasis": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -5.0, 1.0, 1], "spell_buff": ["SFX", 8, 2, 150, 0.0, 0.0, 0.0, -3.0, 0.5, 1],
	"spell_guard": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.5, 1], "spell_overcharge": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.5, 1],
	"spell_lightning": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -5.0, 0.7, 1], "spell_gale": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"spell_summon": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.5, 1], "spell_sunbeam": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.7, 1],
	"spell_quake": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -6.0, 1.2, 1], "spell_drain": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"spell_venom": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.6, 1], "spell_mana": ["SFX", 8, 1, 200, 0.0, 0.0, 0.0, -3.0, 0.5, 1],
	"skill_hero0": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 0.9, 1], "skill_hero1": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 1.0, 1],
	"skill_hero2": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 1.0, 1], "skill_hero3": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 1.0, 1],
	"skill_hero4": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 0.9, 1], "skill_hero5": ["SFX", 8, 1, 250, 0.0, 0.0, 0.0, -5.0, 1.2, 1],
	"wave_horn": ["Alert", 8, 1, 800, 0.0, 0.0, 0.0, -6.0, 1.2, 1], "round_start": ["Alert", 8, 1, 800, 0.0, 0.0, 0.0, -5.0, 1.0, 1],
	"raid_warn": ["Alert", 9, 1, 1500, 0.0, 0.0, 0.0, -6.0, 1.0, 1], "raid_onset": ["Alert", 8, 1, 1500, 0.0, 0.0, 0.0, -5.0, 0.8, 1],
	"rift_open": ["Alert", 8, 1, 1200, 0.0, 0.0, 0.0, -5.0, 1.0, 1], "rift_spawn": ["SFX", 4, 2, 150, -2.0, 0.05, 1.5, 0.0, 0.0, 1],
	"briar_burst": ["SFX", 7, 1, 400, 0.0, 0.03, 1.0, -3.0, 0.5, 1], "vent_warn": ["SFX", 6, 1, 700, -1.0, 0.03, 1.0, 0.0, 0.0, 1],
	"vent_burn": ["SFX", 6, 1, 700, -1.0, 0.03, 1.0, -2.0, 0.6, 1], "blizzard_warn": ["Alert", 8, 1, 2000, -1.0, 0.0, 0.0, -3.0, 1.5, 1],
	"blizzard_on": ["SFX", 7, 1, 2000, 0.0, 0.0, 0.0, -4.0, 1.2, 1], "blizzard_end": ["SFX", 6, 1, 2000, -1.0, 0.0, 0.0, 0.0, 0.0, 1],
	"tide_warn": ["Alert", 8, 1, 2000, -1.0, 0.0, 0.0, -3.0, 1.0, 1], "tide_ebb": ["SFX", 6, 1, 2000, -1.0, 0.0, 0.0, 0.0, 0.0, 1],
	"tide_flood": ["SFX", 7, 1, 2000, 0.0, 0.0, 0.0, -4.0, 1.0, 1], "pylon_rise": ["Alert", 8, 1, 1000, 0.0, 0.0, 0.0, -4.0, 0.8, 1],
	"amb_wind": ["Amb", 2, 1, 0, 0.0, 0.0, 0.0, 0.0, 0.0, 1], "amb_tide": ["Amb", 2, 1, 0, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"boss_arrive_stone": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -12.0, 2.8, 1], "boss_arrive_thorn": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -12.0, 2.8, 1],
	"boss_arrive_fire": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -12.0, 2.8, 1], "boss_arrive_frost": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -12.0, 2.8, 1],
	"boss_arrive_void": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -12.0, 2.8, 1],
	"boss_telegraph": ["Alert", 9, 1, 500, 0.0, 0.0, 0.0, -10.0, 1.1, 1], "boss_tick": ["Alert", 9, 1, 300, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"boss_strike_slam": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1], "boss_strike_thorns": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1],
	"boss_strike_flame": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1], "boss_strike_frost": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1],
	"boss_strike_blink": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1], "boss_strike_breach": ["Alert", 9, 2, 250, 0.0, 0.0, 0.0, -9.0, 1.0, 1],
	"boss_horn": ["Alert", 8, 1, 800, 0.0, 0.0, 0.0, -6.0, 1.2, 1], "boss_exposed": ["Alert", 9, 1, 600, 0.0, 0.0, 0.0, -5.0, 0.8, 1],
	"boss_phase": ["Alert", 9, 1, 1500, 0.0, 0.0, 0.0, -9.0, 1.6, 1], "boss_defeat": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -20.0, 3.0, 1],
	"wagon_roll": ["SFX", 2, 1, 900, 0.0, 0.05, 2.0, 0.0, 0.0, 2], "wagon_hit": ["SFX", 5, 2, 200, -2.0, 0.05, 1.5, 0.0, 0.0, 1],
	"wagon_arrive": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -12.0, 2.0, 1], "wagon_wreck": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -14.0, 2.0, 1],
	"swing_blade": ["SFX", 5, 3, 60, -3.0, 0.07, 1.5, 0.0, 0.0, 3], "swing_blade_heavy": ["SFX", 6, 2, 90, -2.0, 0.05, 1.0, 0.0, 0.0, 1],
	"trial_arrow": ["SFX", 5, 3, 70, -3.0, 0.06, 1.5, 0.0, 0.0, 2], "trial_arrow_full": ["SFX", 6, 2, 100, -1.0, 0.03, 1.0, -2.0, 0.3, 1],
	"trial_fire": ["SFX", 5, 3, 80, -3.0, 0.06, 1.5, 0.0, 0.0, 2], "trial_hammer": ["SFX", 6, 2, 120, -1.0, 0.04, 1.0, -2.0, 0.3, 1],
	"trial_dagger": ["SFX", 4, 3, 50, -5.0, 0.08, 2.0, 0.0, 0.0, 3], "trial_thrust": ["SFX", 5, 3, 80, -3.0, 0.05, 1.5, 0.0, 0.0, 2],
	"trial_hit": ["SFX", 5, 4, 40, -4.0, 0.08, 2.0, 0.0, 0.0, 3], "trial_hit_heavy": ["SFX", 6, 3, 70, -2.0, 0.06, 1.5, 0.0, 0.0, 2],
	"trial_hit_stab": ["SFX", 6, 3, 55, -3.0, 0.06, 1.5, 0.0, 0.0, 2], "trial_guard_break": ["SFX", 7, 1, 200, 0.0, 0.03, 1.0, -3.0, 0.4, 1],
	"trial_blocked": ["SFX", 5, 2, 90, -4.0, 0.05, 1.5, 0.0, 0.0, 1],
	"dodge_roll": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1], "dodge_flip": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1],
	"dodge_blink": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1], "dodge_guard": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1],
	"dodge_shadow": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1], "dodge_rise": ["SFX", 7, 1, 120, -2.0, 0.04, 1.0, 0.0, 0.0, 1],
	"dive_land": ["SFX", 7, 1, 200, 0.0, 0.03, 1.0, -3.0, 0.4, 1],
	"perfect_dodge": ["Alert", 9, 1, 120, 1.0, 0.0, 0.0, -9.0, 0.8, 1], "parry": ["Alert", 9, 1, 120, 1.0, 0.0, 0.0, -9.0, 0.8, 1],
	"guard_block": ["SFX", 8, 2, 90, 0.0, 0.04, 1.0, -2.0, 0.2, 1],
	"hero_hurt": ["Alert", 8, 1, 150, 0.0, 0.04, 1.0, -4.0, 0.4, 2], "hero_hurt_heavy": ["Alert", 9, 1, 250, 0.0, 0.03, 0.5, -6.0, 0.7, 1],
	"hero_down": ["Alert", 9, 1, 2000, 0.0, 0.0, 0.0, -20.0, 3.0, 1],
	"ink_full": ["Alert", 8, 1, 500, 0.0, 0.0, 0.0, -4.0, 0.7, 1], "pickup_ink": ["SFX", 7, 2, 80, 0.0, 0.03, 1.0, 0.0, 0.0, 1],
	"pickup_heart": ["SFX", 7, 2, 80, 0.0, 0.03, 1.0, 0.0, 0.0, 1], "round_clear": ["Alert", 8, 1, 1000, 0.0, 0.0, 0.0, -9.0, 1.8, 1],
	"boon_pick": ["UI", 8, 1, 300, 0.0, 0.0, 0.0, -3.0, 0.6, 1], "draft_open": ["UI", 7, 1, 300, 0.0, 0.0, 0.0, 0.0, 0.0, 1],
	"foe_swipe": ["SFX", 3, 3, 70, -5.0, 0.08, 2.0, 0.0, 0.0, 2], "foe_slam": ["SFX", 6, 2, 150, -1.0, 0.05, 1.0, -2.0, 0.3, 1],
	"foe_strike": ["SFX", 5, 2, 100, -3.0, 0.06, 1.5, 0.0, 0.0, 1], "foe_quill": ["SFX", 5, 2, 120, -3.0, 0.05, 1.0, 0.0, 0.0, 1],
	"foe_tele": ["Alert", 8, 2, 250, 0.0, 0.04, 1.0, 0.0, 0.0, 1], "fuse_hiss": ["Alert", 8, 2, 300, 0.0, 0.03, 1.0, 0.0, 0.0, 1],
	"king_spear": ["Alert", 9, 2, 140, 0.0, 0.04, 1.0, -7.0, 0.6, 1], "king_tide": ["Alert", 9, 1, 400, 0.0, 0.0, 0.0, -8.0, 1.0, 1],
	"king_rain": ["Alert", 9, 3, 110, -1.0, 0.06, 1.5, -5.0, 0.5, 3], "king_stomp": ["Alert", 9, 1, 400, 0.0, 0.0, 0.0, -9.0, 1.0, 1],
	"king_summon": ["SFX", 7, 1, 500, 0.0, 0.0, 0.0, -3.0, 0.6, 1],
	"stinger_victory": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -30.0, 4.0, 1], "stinger_defeat": ["Alert", 9, 1, 3000, 0.0, 0.0, 0.0, -30.0, 4.0, 1],
}

# ---- classification tables (unit "kind" strings from content.gd / campaign_data.gd) ----
const ATTACK_SOUND = {"blade": "hit_slash", "dagger": "hit_dagger", "spear": "hit_pierce", "horse": "hit_pierce", "shield": "hit_shield",
	"golem": "hit_blunt", "hog": "hit_blunt", "slag": "hit_blunt", "glacier": "hit_blunt", "hknight": "hit_slash", "warbanner": "hit_slash",
	"inkling": "hit_dagger", "wings": "hit_slash", "bow": "arrow_shot", "staff": "magic_zap", "star": "magic_zap", "bomb": "magic_burst",
	"dragon": "fire_breath", "angel": "holy_bolt", "robot": "cannon", "siege": "cannon", "thorn": "thorn_lob"}
const DEPLOY_SOUND = {"blade": "deploy_light", "dagger": "deploy_light", "spear": "deploy_light", "horse": "deploy_light",
	"shield": "deploy_heavy", "golem": "deploy_heavy", "robot": "deploy_heavy", "bow": "deploy_ranged", "staff": "deploy_ranged",
	"star": "deploy_ranged", "medic": "deploy_ranged", "wings": "deploy_air", "dragon": "deploy_air", "angel": "deploy_air",
	"bomb": "deploy_siege", "siege": "deploy_siege"}
const HEAVY_KINDS = ["golem", "robot", "siege", "glacier", "slag", "hknight"]
const BOSS_FAMILY = {"gatekeeper": "stone", "thornmatron": "thorn", "pyremarshal": "fire", "rimesovereign": "frost",
	"hollowregent": "void", "inkmaw": "void", "cinderwarlord": "fire"}
const STRIKE_FX = {"slam": "boss_strike_slam", "thorns": "boss_strike_thorns", "flame": "boss_strike_flame",
	"frost": "boss_strike_frost", "blink": "boss_strike_blink", "breach": "boss_strike_breach"}
const SPELL_FX = {"meteor": "spell_meteor", "comet": "spell_comet", "freeze": "spell_frost", "rally": "spell_buff", "guard": "spell_guard",
	"haste": "spell_buff", "power": "spell_buff", "bow": "spell_overcharge", "chain": "spell_lightning", "push": "spell_gale",
	"summon": "spell_summon", "air": "spell_sunbeam", "quake": "spell_quake", "drain": "spell_drain", "poison": "spell_venom",
	"repair": "spell_repair", "stasis": "spell_stasis", "revive": "spell_revive", "mana": "spell_mana"}
const SPELL_PITCH = {"rally": 1.0, "haste": 1.32, "power": 0.82}
const DODGE_SOUND = ["dodge_roll", "dodge_flip", "dodge_blink", "dodge_guard", "dodge_shadow", "dodge_rise"]
## Event names the simulation emits that are deliberately NOT played directly (each is derived from state, with more detail).
const IGNORED_EVENTS = ["summon", "hero", "shoot", "skill"]
const TAB_TEXTS = ["UNITS", "HEROES", "FORTRESS", "SKILLS", "EQUIPMENT", "CAMP", "CAMPAIGN", "ARMORY", "PLAY MODES", "RECORDS"]
const DENY_TOASTS = ["Not enough", "Need more", "Equip up to", "already deployed", "must be full", "needs ink", "Save ink", "Deploy your hero"]

var main                                   # the Main control (profile, screen, battle, paused, camera_x, toast_*)
var streams: Dictionary = {}               # sound name -> Array[AudioStream]
var voices: Array = []                     # AudioStreamPlayer pool
var music_players: Array = []              # two players for crossfading
var amb_players: Dictionary = {}           # ambience name -> AudioStreamPlayer
var amb_gain: Dictionary = {}
var rng := RandomNumberGenerator.new()     # presentation-side randomness (pitch/volume variation): never battle.rng
var clock_ms := -1                         # tests may set this to drive time deterministically
var last_ms: Dictionary = {}
var last_variant: Dictionary = {}
var stats := {"played": 0, "gap": 0, "cap": 0, "pool": 0, "stolen": 0, "offscreen": 0, "muted": 0, "density": 0}
var density_times: Array = [[], []]       # recent start times of low-priority (0) and mid-priority (1) sounds
var played_log: Array = []                 # (tests) every sound that actually started: [name, db, pitch]
var log_played := false
var haptic_log: Array = []                 # (tests) every vibration requested: [ms, amplitude]
var log_haptics := false
var delayed: Array = []                    # [due_ms, Callable]
var duck_until := 0
var duck_hold_db := 0.0
var duck_now := 0.0
var duck_target := 0.0
var duck_events: Array = []                # [expire_ms, db]
var last_buzz_ms := -9999
var buzz_times: Array = []
var suspended := false
var active := false

# music state
var music_ctx := ""
var music_track := ["", ""]
var music_gain := [0.0, 0.0]
var music_target := [0.0, 0.0]
var music_rate := [1.0, 1.0]
var music_front := 0
var result_start_ms := 0
var music_hold_until := 0
var pause_duck := 0.0

# observation state (rebuilt for every new battle)
var _bb = null
var _t := 0.0
var _next_id := 0
var _fx_seen: Dictionary = {}
var _dead_seen: Dictionary = {}
var _acc: Dictionary = {}
var _castle := 0.0
var _enemy := 0.0
var _castle_low := false
var _keep_acc := 0.0
var _ballista_cd := 0.0
var _storm := 0
var _tide := 0
var _tide_warned := false
var _vent: Dictionary = {}
var _ttl_briars := 0
var _raid_warned := -1.0
var _next_raid := 0.0
var _wagon_hp := -1.0
var _wagon_roll_ms := 0
var _boss_id := -1
var _boss_state := ""
var _boss_phase := -1
var _boss_ticked := false
var _gk_phase := ""
var _wave_flag := false
var _alert_this_frame := false
var _end_handled := -1
var _was_paused := false
var _last_toast_time := 0.0
# Ink Trial
var _h_hits := 0
var _h_ink_full := false
var _h_round := 0
var _h_phase := ""
var _h_boons := 0
var _h_draft := false
var _h_st := ""
var _h_hp := 0.0
var _h_bst := ""
var _h_bn := 0
var _h_boss := false
var _h_dead := false
var _h_pickups: Array = []
var _h_tele: Dictionary = {}
var _h_bolts: Array = []
var _h_done: Dictionary = {}
var _h_summon_ms := 0

func _ready():
	setup()

# ================================================================================================ setup
func setup():
	if active:
		return
	active = true
	rng.randomize()
	_setup_buses()
	for name in SPEC:
		var n: int = int(SPEC[name][9])
		var list: Array = []
		for v in n:
			var file: String = name if n == 1 else "%s_%d" % [name, v + 1]
			var path: String = SFX_DIR + file + ".wav"
			if ResourceLoader.exists(path):
				var res = load(path)
				if res is AudioStream:
					list.append(res)
		if not list.is_empty():
			streams[name] = list
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		p.set_meta("end", 0)
		p.set_meta("name", "")
		p.set_meta("prio", 0)
		add_child(p)
		voices.append(p)
	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.bus = MUSIC_BUS
		mp.volume_db = -80.0
		add_child(mp)
		mp.finished.connect(_on_music_finished.bind(i))
		music_players.append(mp)
	for name in ["amb_wind", "amb_tide"]:
		var ap := AudioStreamPlayer.new()
		ap.bus = AMB_BUS
		ap.volume_db = -80.0
		if streams.has(name):
			ap.stream = streams[name][0]
		add_child(ap)
		amb_players[name] = ap
		amb_gain[name] = 0.0
	apply_settings()

func _setup_buses():
	for name in [MUSIC_BUS, SFX_BUS, ALERT_BUS, UI_BUS, AMB_BUS]:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS), MUSIC_DB)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(SFX_BUS), -2.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(ALERT_BUS), 0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(UI_BUS), -2.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(AMB_BUS), -8.0)
	var sfx := AudioServer.get_bus_index(SFX_BUS)
	if AudioServer.get_bus_effect_count(sfx) == 0:
		var comp := AudioEffectCompressor.new()   # glues a 90-unit fight together so the sum cannot spike
		comp.threshold = -16.0
		comp.ratio = 3.0
		comp.attack_us = 8000.0
		comp.release_ms = 140.0
		comp.gain = 2.0
		AudioServer.add_bus_effect(sfx, comp)
	var master := AudioServer.get_bus_index("Master")
	# Not on web: adding the limiter there makes Godot 4.7.2 run out of memory during startup in WebKit (the engine behind iPhone browsers).
	if AudioServer.get_bus_effect_count(master) == 0 and not OS.has_feature("web"):
		for cls in ["AudioEffectHardLimiter", "AudioEffectLimiter"]:
			if ClassDB.class_exists(cls):
				var lim = ClassDB.instantiate(cls)
				if "ceiling_db" in lim:
					lim.ceiling_db = -1.0
				AudioServer.add_bus_effect(master, lim)
				break

func shutdown():
	active = false
	for p in voices:
		p.stop()
	for p in music_players:
		p.stop()
	for k in amb_players:
		amb_players[k].stop()

func now() -> int:
	return clock_ms if clock_ms >= 0 else Time.get_ticks_msec()

func _settings() -> Dictionary:
	if main != null and main.get("profile") != null:
		var d = main.profile.data
		if d is Dictionary and d.get("settings") is Dictionary:
			return d.settings
	return {"sound": true, "music": true, "haptics": true}

func sound_on() -> bool:
	return bool(_settings().get("sound", true)) and not suspended

func music_on() -> bool:
	return bool(_settings().get("music", true)) and not suspended

## Called by main.apply_audio_settings() whenever a toggle changes.
func apply_settings():
	if not sound_on():
		for p in voices:
			p.stop()
			p.set_meta("end", 0)
		for k in amb_players:
			amb_players[k].stop()
			amb_gain[k] = 0.0
	AudioServer.set_bus_mute(AudioServer.get_bus_index(SFX_BUS), not bool(_settings().get("sound", true)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(ALERT_BUS), not bool(_settings().get("sound", true)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(UI_BUS), not bool(_settings().get("sound", true)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AMB_BUS), not bool(_settings().get("sound", true)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS), not bool(_settings().get("music", true)))
	_music_apply()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_suspend(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_suspend(false)

## App backgrounded / window unfocused: silence everything and freeze the players so nothing plays (or queues) meanwhile.
func _suspend(on: bool):
	suspended = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), on)
	for p in voices:
		p.stream_paused = on
	for p in music_players:
		p.stream_paused = on
	for k in amb_players:
		amb_players[k].stream_paused = on
	if on:
		delayed.clear()

# ================================================================================================ per frame
func _process(delta: float):
	if not active or main == null:
		return
	var t := now()
	_run_delayed(t)
	var b = main.get("battle")
	var in_battle: bool = main.get("screen") == "battle" and b != null
	if in_battle:
		observe(b)
	_poll_ui(in_battle)
	_update_duck(delta, t)
	_update_music(delta, t, in_battle)
	_update_ambience(delta, in_battle)

func _run_delayed(t: int):
	var keep: Array = []
	for d in delayed:
		if t >= d[0]:
			d[1].call()
		else:
			keep.append(d)
	delayed = keep

func later(sec: float, fn: Callable):
	delayed.append([now() + int(sec * 1000.0), fn])

func _poll_ui(in_battle: bool):
	var paused_now: bool = bool(main.get("paused")) and in_battle
	if paused_now != _was_paused:
		_was_paused = paused_now
		if in_battle and _bb != null and not _bb.ended:
			play("ui_pause" if paused_now else "ui_resume")
	pause_duck = -9.0 if paused_now else 0.0
	var tt = main.get("toast_time")
	if tt != null:
		if float(tt) > _last_toast_time + 0.5:
			var label = main.get("toast_label")
			if label != null:
				var text: String = label.text
				for key in DENY_TOASTS:
					if key in text:
						play("ui_deny")
						break
		_last_toast_time = float(tt)

## Button press from main.button(): classify by label so each kind of tap has its own sound.
func ui_tap(button):
	# Interface-kit buttons name their own sound ("tab", "page", "back", "confirm", "equip", "tap", or "none" when a purchase / action
	# plays its own); anything without the tag is classified by its label below, as before.
	if button.has_meta("snd"):
		var snd: String = str(button.get_meta("snd"))
		if snd != "none": play("ui_" + snd)
		return
	var text: String = str(button.text).strip_edges().to_upper()
	if main != null and main.get("screen") == "battle":
		for dict_name in ["unit_buttons", "skill_buttons"]:
			var d = main.get(dict_name)
			if d is Dictionary and button in d.values():
				return
		var bl = main.get("battle_labels")
		if bl is Dictionary and button in bl.values():
			return
		if text == "" or text.begins_with("TAKE") or text == "Ⅱ":
			return
	if text in TAB_TEXTS:
		play("ui_tab")
	elif text in ["←", "→", "‹", "›"]:
		play("ui_page")
	elif text.begins_with("BACK") or text.begins_with("GOT IT") or text.begins_with("CLOSE") or text.begins_with("RETURN") or text.begins_with("RESUME"):
		play("ui_back")
	elif "EQUIP" in text or text.begins_with("LEAD WITH") or text.begins_with("REMOVE FROM"):
		play("ui_equip")
	elif text.begins_with("RECRUIT") or text.begins_with("EVOLVE") or text.begins_with("UPGRADE") or text.begins_with("BUY") or text.begins_with("LEARN") or "●" in text or "MAX" in text:
		return   # purchases get their own success sound from purchase(); a tap on top of it would muddy it
	elif "→" in text or text.begins_with("PLAY") or text.begins_with("MARCH") or text.begins_with("ENTER") or text.begins_with("BEGIN") or text.begins_with("START"):
		play("ui_confirm")
	else:
		play("ui_tap")

# ================================================================================================ events from the simulation
## Events the simulation appends to battle.events, forwarded by main._process. Most are deliberately ignored here because the
## same moment is derived from state with more detail (see IGNORED_EVENTS): "summon"/"hero" -> new units by kind, "shoot" ->
## ballista / strikes / dodges / explosions, "skill" -> the render effect of the exact spell or hero skill, and
## "upgrade" in the Ink Trial -> perfect dodge / parry effects. "wave" is a generic alert: played as the war horn unless a more
## specific boss / raid / round cue fired in the same frame. "victory"/"defeat" with the battle over start the end sequence;
## "victory" mid Ink Trial is a cleared round (polled from the phase instead).
func on_sim_event(name: String):
	if not active or main == null:
		return
	var b = main.get("battle")
	match name:
		"upgrade":
			if b != null and b.get("mode") != "Hero":
				play("mana_boost")
		"wave":
			_wave_flag = true
		"chronicle":
			play("chronicle_found")   # the Chronicle recorded something new (one event per discovery)
		"victory", "defeat":
			if b != null and bool(b.ended):
				_on_end(b, name == "victory")
		_:
			pass

## UI-side names from main.play_sound(): "click" (unused: buttons go through ui_tap), "upgrade" = a purchase succeeded,
## "victory"/"defeat" = the result card (a duplicate of the end sequence, so ignored if that already ran), and the Boss Rush cues.
func on_event(name: String):
	if not active:
		return
	var b = main.get("battle") if main != null else null
	match name:
		"click":
			play("ui_tap")
		"upgrade":
			if not (b != null and main.get("screen") == "battle"):   # armory purchase (a boon pick in the Ink Trial is polled instead)
				play("ui_buy")
		"victory", "defeat":
			if b != null and main.get("screen") == "battle" and bool(b.ended):
				_on_end(b, name == "victory")   # no-op if the end sequence already ran for this battle
			else:
				play("stinger_" + name)         # a Boss Rush run ending mid-fight (cash out / abandon)
		"rush_rest":
			play("round_clear")
		"rush_cleared", "rush_over":
			later(1.6, func(): play("ui_gold"))
		_:
			pass

func _on_end(b, victory: bool):
	if _end_handled == b.get_instance_id():
		return
	_end_handled = b.get_instance_id()
	result_start_ms = now()
	var hero: bool = b.get("mode") == "Hero"
	var lead := 0.9
	if victory:
		if hero:
			lead = 1.4
		elif b.get("goal_x") != null and float(b.goal_x) > 0.0:
			play("wagon_arrive")
			lead = 1.5
		elif b.get("enemy_hp") != null and not is_inf(float(b.enemy_hp)) and float(b.enemy_hp) <= 0.0:
			play("enemy_keep_fall")
			lead = 1.3
		later(lead, func(): play("stinger_victory"))
		var stars := 0
		if b.has_method("star_count"):
			stars = int(b.star_count())
		if b.get("mode") != "Rush":
			for i in stars:
				later(lead + 1.5 + i * 0.4, func(): play("ui_star1", 0.0, [1.0, 1.26, 1.5][i]))
			later(lead + 1.6 + stars * 0.4, func(): play("ui_gold"))
	else:
		if hero:
			play("hero_down")
			lead = 1.2
		elif float(b.castle_hp) <= 0.0:
			play("keep_fall")
			lead = 1.4
		elif b.get("wagon_id") != null and int(b.wagon_id) >= 0:
			play("wagon_wreck")
			lead = 1.2
		later(lead, func(): play("stinger_defeat"))

# ================================================================================================ the mixer
func _view_ok(x: float) -> bool:
	if is_nan(x):
		return true
	var cam := 0.0
	if main != null and main.get("camera_x") != null:
		cam = float(main.camera_x)
	return x >= cam - 80.0 and x <= cam + 1360.0

func _busy(p) -> bool:
	return now() < int(p.get_meta("end"))

## Play a sound through the pool. Returns true if it actually started. `x` (world position) enables off-screen handling.
func play(name: String, vol_db: float = 0.0, pitch: float = 1.0, x: float = NAN) -> bool:
	if not active or not SPEC.has(name):
		return false
	if not sound_on():
		stats.muted += 1
		return false
	if not streams.has(name):
		return false
	var sp: Array = SPEC[name]
	var t := now()
	if t - int(last_ms.get(name, -999999)) < int(sp[3]):
		stats.gap += 1
		return false
	var prio: int = sp[1]
	# density: a 90-unit brawl may not start more than a few filler voices per second, however many units strike
	var bucket := 0 if prio <= 4 else (1 if prio <= 6 else -1)
	if bucket >= 0:
		var recent: Array = []
		for ts in density_times[bucket]:
			if t - int(ts) < 1000:
				recent.append(ts)
		density_times[bucket] = recent
		if recent.size() >= int(DENSITY_LIMIT[bucket]):
			stats.density += 1
			return false
	if not _view_ok(x):
		if prio < 6:
			stats.offscreen += 1
			return false
		vol_db -= 9.0
	# per-sound voice cap: important sounds replace their own oldest voice, filler is dropped
	var same := 0
	var oldest = null
	for p in voices:
		if _busy(p) and p.get_meta("name") == name:
			same += 1
			if oldest == null or int(p.get_meta("end")) < int(oldest.get_meta("end")):
				oldest = p
	var slot = null
	if same >= int(sp[2]):
		if prio >= 7 and oldest != null:
			slot = oldest
			stats.stolen += 1
		else:
			stats.cap += 1
			return false
	var busy_n := 0
	if slot == null:
		var victim = null
		for p in voices:
			if not _busy(p):
				slot = p
				break
			busy_n += 1
			if int(p.get_meta("prio")) < prio and (victim == null or int(p.get_meta("prio")) < int(victim.get_meta("prio")) or (int(p.get_meta("prio")) == int(victim.get_meta("prio")) and int(p.get_meta("end")) < int(victim.get_meta("end")))):
				victim = p
		if slot == null:
			if victim == null:
				stats.pool += 1
				return false
			slot = victim
			stats.stolen += 1
	else:
		for p in voices:
			if _busy(p):
				busy_n += 1
	# crowding: the more voices already sounding, the quieter new low-priority ones are (keeps 90-unit fights from stacking up)
	var crowd := 0.0
	if prio < 7 and busy_n > 8:
		crowd = -minf(6.0, float(busy_n - 8) * 0.6)
	var list: Array = streams[name]
	var vi := 0
	if list.size() > 1:
		vi = rng.randi() % list.size()
		if vi == int(last_variant.get(name, -1)):
			vi = (vi + 1) % list.size()
		last_variant[name] = vi
	var stream: AudioStream = list[vi]
	var pv: float = sp[5]
	var db: float = float(sp[4]) + vol_db + crowd + (rng.randf_range(-1.0, 1.0) * float(sp[6]))
	var pit: float = pitch * (1.0 + rng.randf_range(-pv, pv))
	slot.stop()
	slot.stream = stream
	slot.bus = sp[0]
	slot.volume_db = db
	slot.pitch_scale = pit
	slot.play()
	var length := stream.get_length() if stream.has_method("get_length") else 1.0
	slot.set_meta("end", t + int(length * 1000.0 / maxf(0.1, pit)))
	slot.set_meta("name", name)
	slot.set_meta("prio", prio)
	last_ms[name] = t
	if bucket >= 0:
		density_times[bucket].append(t)
	stats.played += 1
	if log_played:
		played_log.append([name, db, pit])
	if float(sp[7]) < 0.0:
		duck(float(sp[7]), float(sp[8]))
	return true

## Lower the music by `db` for `hold` seconds (then it swells back). Overlapping ducks take the deepest one.
func duck(db: float, hold: float):
	duck_events.append([now() + int(hold * 1000.0), db])

func _update_duck(delta: float, t: int):
	var target := 0.0
	var keep: Array = []
	for e in duck_events:
		if t < e[0]:
			keep.append(e)
			target = minf(target, e[1])
	duck_events = keep
	target += pause_duck
	duck_target = target
	var rate := 160.0 if target < duck_now else 14.0   # dB per second: dives fast, recovers smoothly
	duck_now = move_toward(duck_now, target, rate * delta)
	if AudioServer.get_bus_index(MUSIC_BUS) >= 0:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS), MUSIC_DB + duck_now)

# ================================================================================================ haptics
## Short vibration. Capped at 3 per second and 60 ms apart so it can never turn into a continuous buzz.
func buzz(ms: int, amplitude: float = -1.0):
	if not bool(_settings().get("haptics", true)) or suspended:
		return
	var t := now()
	var keep: Array = []
	for b in buzz_times:
		if t - b < 1000:
			keep.append(b)
	buzz_times = keep
	if buzz_times.size() >= 3 or t - last_buzz_ms < 60:
		return
	buzz_times.append(t)
	last_buzz_ms = t
	ms = clampi(ms, 10, 120)
	if log_haptics:
		haptic_log.append([ms, amplitude])
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)

# ================================================================================================ music
func _track_path(track: String) -> String:
	return MUSIC_DIR + track + ".wav"

func _music_context(in_battle: bool) -> String:
	if not in_battle or main == null:
		return "menu"
	var b = _bb if _bb != null else main.get("battle")
	if b == null:
		return "menu"
	if bool(b.ended):
		return "result"
	var mode: String = str(b.get("mode"))
	if mode == "Hero":
		var g = b.hero_game
		if g != null and not g.boss.is_empty() and g.boss.hp > 0:
			return "boss"
		return "trial"
	for u in b.units:
		if u.team == 1 and u.hp > 0 and (u.get("boss", false) or u.has("bkey")):
			return "boss"
	var late := false
	match mode:
		"Campaign", "Rush":
			late = int(b.stage_index) >= 25
		"Hell":
			late = int(b.wave) >= 6
		"Special":
			late = true
		"Quick":
			late = int(b.gi) >= 20
	return "battle_late" if late else "battle"

func _update_music(delta: float, t: int, in_battle: bool):
	if suspended:
		return   # frozen while the app is in the background
	var ctx := _music_context(in_battle)
	if ctx == "result":
		if t - result_start_ms > 4200:
			ctx = "menu"
		else:
			ctx = ""   # silence while the stinger plays
	if ctx != music_ctx:
		music_ctx = ctx
		_music_switch(ctx)
	# crossfade times: a boss arrival cuts in quickly, a finished battle falls silent quickly (the stinger follows), the rest glide
	var fade_in := 0.6 if music_ctx == "boss" else 1.3
	var fade_out := 0.5 if music_ctx == "boss" else (0.6 if music_ctx == "" else 1.1)
	for i in 2:
		var tgt: float = music_target[i]
		var fs: float = fade_in if tgt >= music_gain[i] else fade_out
		music_gain[i] = move_toward(music_gain[i], tgt, delta / maxf(0.05, fs))
	_music_apply()

func _music_switch(ctx: String):
	if ctx == "":
		music_target = [0.0, 0.0]
		return
	var track := "menu" if ctx == "menu" else ctx
	if track == "result":
		track = "menu"
	# already audible (or fading in) on a player? just re-aim the gains
	for i in 2:
		if music_track[i] == track and music_players[i].playing:
			music_target[i] = 1.0
			music_target[1 - i] = 0.0
			return
	var i := 1 - music_front
	var stream = load(_track_path(track)) if ResourceLoader.exists(_track_path(track)) else null
	if stream == null:
		music_target = [0.0, 0.0]
		return
	music_front = i
	music_track[i] = track
	music_gain[i] = 0.0
	var p: AudioStreamPlayer = music_players[i]
	p.stop()
	p.stream = stream
	p.play()
	music_target[i] = 1.0
	music_target[1 - i] = 0.0

func _music_apply():
	for i in 2:
		var p: AudioStreamPlayer = music_players[i]
		var g: float = music_gain[i]
		# equal-power fade curve
		p.volume_db = -80.0 if g <= 0.001 else linear_to_db(sin(g * PI * 0.5))
		if g <= 0.001 and music_target[i] == 0.0 and p.playing:
			p.stop()
			music_track[i] = ""

func _on_music_finished(i: int):
	# the streams loop by import settings; this is only a safety net so music can never silently end
	if active and music_target[i] > 0.0 and music_players[i].stream != null and not suspended:
		music_players[i].play()

# ================================================================================================ ambience (blizzard wind, tidal wash)
func _amb_want(name: String, on: bool):
	amb_gain[name] = amb_gain.get(name, 0.0)
	amb_players[name].set_meta("want", on)

func _update_ambience(delta: float, in_battle: bool):
	if suspended:
		return
	for name in amb_players:
		var p: AudioStreamPlayer = amb_players[name]
		var want: bool = bool(p.get_meta("want", false)) and in_battle and sound_on() and not bool(main.get("paused"))
		amb_gain[name] = move_toward(amb_gain[name], 1.0 if want else 0.0, delta / 1.6)
		var g: float = amb_gain[name]
		if g > 0.001 and not p.playing and p.stream != null:
			p.play()
		elif g <= 0.001 and p.playing:
			p.stop()
		p.volume_db = -80.0 if g <= 0.001 else linear_to_db(g)

# ================================================================================================ observing a battle
func _bind(b):
	_bb = b
	_t = float(b.time)
	_next_id = int(b.next_id)
	_fx_seen.clear()
	for e in b.effects:
		_fx_seen[_fx_key(e)] = true
	_dead_seen.clear()
	for c in b.corpses:
		_dead_seen[int(c.id)] = true
	_acc.clear()
	_castle = float(b.castle_hp)
	_enemy = float(b.enemy_hp)
	_castle_low = false
	_keep_acc = 0.0
	_ballista_cd = float(b.ballista_cd)
	_storm = b.storm_state() if b.has_method("storm_state") else 0
	_tide = b.tide_dir() if b.has_method("tide_dir") else 0
	_tide_warned = false
	_vent.clear()
	_ttl_briars = 0
	for h in b.hazards:
		if h.has("ttl"):
			_ttl_briars += 1
	_next_raid = float(b.next_raid)
	_raid_warned = -1.0
	_wagon_hp = -1.0
	_boss_id = -1
	_boss_state = ""
	_boss_phase = -1
	_boss_ticked = false
	_gk_phase = ""
	_wave_flag = false
	_h_hits = 0
	_h_ink_full = false
	_h_round = 0
	_h_phase = ""
	_h_boons = 0
	_h_draft = false
	_h_st = ""
	_h_bst = ""
	_h_bn = 0
	_h_boss = false
	_h_dead = false
	_h_pickups = []
	_h_tele.clear()
	_h_bolts = []
	_h_done.clear()
	for u in b.units:
		if u.get("boss", false) and u.team == 1:
			_boss_id = int(u.id)
			_boss_state = str(u.get("bs", ""))
			_boss_phase = int(u.get("bphase_i", -1))
	if b.get("mode") == "Hero" and b.hero_game != null:
		var g = b.hero_game
		_h_hits = int(g.stats.hits_taken)
		_h_hp = float(g.hero.hp) if not g.hero.is_empty() else 0.0
		_h_st = str(g.st)
		_h_round = 0
		for bo in g.bolts:
			_h_bolts.append(bo)
		for hz in g.hazards:
			if hz.get("done", false):
				_h_done[hz.get("id", -1)] = true
		_h_boons = _boon_total(g)
		_h_draft = bool(g.draft_open)
	for k in ["amb_wind", "amb_tide"]:
		_amb_want(k, false)

func _fx_key(e: Dictionary) -> int:
	return hash([e.get("kind", ""), int(float(e.get("x", 0.0))), int(float(e.get("y", 0.0))), float(e.get("max", 0.0))])

func _boon_total(g) -> int:
	var n := 0
	for k in g.boons:
		n += int(g.boons[k])
	return n

## Aggregated trigger: many units hitting in one frame become ONE voice that is a little louder, not 20 voices.
func _hit(name: String, x: float, vol_db: float = 0.0, pitch: float = 1.0):
	var a: Array = _acc.get(name, [0, 0.0, vol_db, pitch])
	a[0] += 1
	a[1] += x
	a[2] = maxf(a[2], vol_db)
	_acc[name] = a

func _flush():
	for name in _acc:
		var a: Array = _acc[name]
		var n: int = a[0]
		play(name, a[2] + minf(4.0, 2.0 * log(float(n)) / log(2.0)), a[3], a[1] / n)
	_acc.clear()

func observe(b):
	if b != _bb:
		_bind(b)
		return
	var t1 := float(b.time)
	if t1 == _t:
		return
	var t0 := _t
	_t = t1
	_alert_this_frame = false
	if b.get("mode") == "Hero":
		_observe_hero(b, t0, t1)
	else:
		_observe_campaign(b, t0, t1)
	_flush()
	_wave_flag = false

## Units that died since the last call. Tracked by id (not by time stamp) because the player's own actions (spells, ballista,
## hero skill) kill units BETWEEN simulation steps, stamping them with the previous step's time.
func _new_deaths(b) -> Array:
	var out: Array = []
	var present: Dictionary = {}
	for u in b.corpses:
		var id := int(u.id)
		present[id] = true
		if not _dead_seen.has(id):
			out.append(u)
	_dead_seen = present
	return out

func _new_fx(b) -> Array:
	var out: Array = []
	var present: Dictionary = {}
	for e in b.effects:
		var k := _fx_key(e)
		present[k] = true
		if not _fx_seen.has(k):
			out.append(e)
	_fx_seen = present
	return out

# ---------------------------------------------------------------------------------------------- campaign / quick / hell / special / rush
func _observe_campaign(b, t0: float, t1: float):
	var eps := 1e-6
	var boss_alert := false
	var boss_unit: Dictionary = {}
	for u in b.units:
		var structure: bool = u.get("structure", false)
		if int(u.id) >= _next_id and u.hp > 0:
			if u.team == 0 and not structure:
				if u.get("wagon", false):
					pass
				elif u.hero:
					play("deploy_hero")
				else:
					var ds: String = DEPLOY_SOUND.get(str(u.kind), "")
					if ds != "":
						_hit(ds, float(u.x), 0.0)
			elif u.team == 1:
				if u.has("bkey") or u.get("gatekeeper", false) or (u.get("boss", false) and not structure):
					var fam: String = BOSS_FAMILY.get(str(u.get("bkey", "gatekeeper" if u.get("gatekeeper", false) else "")), "stone")
					play("boss_arrive_" + fam)
					boss_alert = true
				elif structure and u.get("foe_key", "") == "pylon":
					play("pylon_rise")
					boss_alert = true
				elif structure and u.get("foe_key", "") == "riftgate":
					play("rift_open")
					boss_alert = true
		if u.team == 1 and u.has("bkey") and u.hp > 0:
			boss_unit = u
		if structure or u.hp <= 0 or u.has("caster") or u.has("kamikaze") or u.get("wagon", false) or u.has("bkey") or u.get("gatekeeper", false):
			continue
		if u.atk_t > t0 + eps and u.atk_t <= t1 + eps:
			var kind: String = str(u.kind)
			var s: String = ATTACK_SOUND.get(kind, "")
			if s != "":
				_hit(s, float(u.x), 2.0 if u.hero else 0.0)
	_next_id = int(b.next_id)
	# deaths
	for u in _new_deaths(b):
		_death_sound(b, u)
	# keep health
	var ch := float(b.castle_hp)
	if ch < _castle - 0.5:
		_keep_acc += _castle - ch
	_castle = ch
	if _keep_acc > 0.0 and not bool(b.ended):
		if _keep_acc >= 60.0:
			play("keep_hit_big")
			buzz(45)
		elif _keep_acc >= 4.0:
			if play("keep_hit"):
				buzz(25)
		_keep_acc = 0.0
	var ratio := ch / maxf(1.0, float(b.castle_max))
	if ratio < 0.3 and not _castle_low and ch > 0.0:
		_castle_low = true
		play("keep_alarm")
	elif ratio > 0.45:
		_castle_low = false
	var eh := float(b.enemy_hp)
	if not is_inf(eh) and eh < _enemy - 0.5 and not bool(b.ended):
		play("enemy_keep_hit", 0.0, 1.0, 2200.0)
	_enemy = eh
	# ballista
	if float(b.ballista_cd) > _ballista_cd + 1.0:
		play("ballista_fire", 0.0)
	_ballista_cd = float(b.ballista_cd)
	# fresh render effects: spells, boss strikes, explosions, heals, spawns
	for e in _new_fx(b):
		_campaign_fx(b, e)
	_hazards(b)
	_boss_campaign(b, boss_unit, boss_alert)
	_wagon(b)
	if _wave_flag and not _alert_this_frame and not boss_alert and not bool(b.ended):
		play("wave_horn")

func _death_sound(b, u: Dictionary):
	var x := float(u.x)
	if u.has("kamikaze"):
		return   # its explosion effect carries the sound
	if u.has("bkey") or u.get("gatekeeper", false):
		play("boss_defeat")
		buzz(90)
		return
	if u.get("structure", false):
		play("pylon_break" if u.get("foe_key", "") in ["pylon", "crystal"] else "structure_break", 0.0, 1.0, x)
		return
	if u.get("wagon", false):
		return   # losing the wagon ends the stage: wagon_wreck plays from _on_end
	if u.hero and u.team == 0:
		if b.get("mode") != "Hero":
			_hit("death_heavy", x, 1.0)
		return
	var kind := str(u.kind)
	if u.get("flying", false):
		_hit("death_air", x)
	elif kind in HEAVY_KINDS or u.get("boss", false):
		_hit("death_heavy", x)
	elif u.team == 0:
		_hit("death_ally", x)
	else:
		_hit("death_foe", x)

func _campaign_fx(b, e: Dictionary):
	var kind: String = str(e.kind)
	var x := float(e.x)
	if SPELL_FX.has(kind):
		play(SPELL_FX[kind], 0.0, SPELL_PITCH.get(kind, 1.0))
		return
	match kind:
		"heal":
			if absf(float(e.y) - 435.0) < 0.01:
				play("spell_heal")
			else:
				_hit("heal_pulse", x)
		"slam", "thorns", "flame", "frost", "blink", "breach":
			if play(STRIKE_FX[kind]):
				buzz(60)
				_alert_this_frame = true
		"horn":
			play("boss_horn")
			_alert_this_frame = true
		"kaboom":
			if x < 420.0:
				play("explode_big")   # a keg-runner reached the keep
			else:
				_hit("explode_pop", x)
		"boom":
			later(0.28, func(): play("explode_small", 0.0, 1.0, x))
		"spawn":
			_hit("rift_spawn", x)
		"frostbind":
			play("frost_bind", 0.0, 1.0, x)
		_:
			if kind.begins_with("hk_"):
				_kit_fx(e)
			elif kind.begins_with("hero") and kind.length() == 5:
				var id := int(kind.substr(4))
				if id >= 0 and id <= 5:
					play("skill_hero%d" % id)

## Hero kit effects (scripts/hero_kit.gd, hero_lane.gd, hero_battle.gd) carry the name of the existing sound they map to in
## their payload (`sfx`); an empty or absent `sfx` is deliberately silent (a small mark or flicker that rides on another sound).
func _kit_fx(e: Dictionary):
	var s := str(e.get("sfx", ""))
	if s != "" and SPEC.has(s):
		play(s, 0.0, 1.0, float(e.x))

func _hazards(b):
	var view_c := 640.0
	if main != null and main.get("camera_x") != null:
		view_c = float(main.camera_x) + 640.0
	# ember vents: warning then burning (nearest to the screen only)
	var ttl := 0
	for h in b.hazards:
		if h.has("ttl"):
			ttl += 1
		if h.kind == "vent":
			var s: int = b.vent_state(h)
			var key := int(float(h.x))
			var prev: int = int(_vent.get(key, 0))
			if s != prev:
				_vent[key] = s
				if absf(float(h.x) - view_c) < 900.0:
					if s == 1:
						play("vent_warn", 0.0, 1.0, float(h.x))
					elif s == 2:
						play("vent_burn", 0.0, 1.0, float(h.x))
	if ttl > _ttl_briars:
		play("briar_burst")
	_ttl_briars = ttl
	# blizzard
	var st: int = b.storm_state()
	if st != _storm:
		if st == 1:
			play("blizzard_warn")
		elif st == 2:
			play("blizzard_on")
		elif _storm == 2:
			play("blizzard_end")
		_storm = st
	_amb_want("amb_wind", st == 2)
	# tide
	if not b.stage_data.tide.is_empty() and bool(b.authored):
		var td: int = b.tide_dir()
		if td != _tide:
			if td == 1:
				play("tide_ebb")
			elif td == -1:
				play("tide_flood")
			_tide = td
		var info: Array = b.tide_info()
		if str(info[0]).begins_with("Slack water, flood") and float(info[1]) < 2.2:
			if not _tide_warned:
				_tide_warned = true
				play("tide_warn")
		else:
			_tide_warned = false
		_amb_want("amb_tide", td != 0)
	else:
		_amb_want("amb_tide", false)
	# saboteur raid
	var nr := float(b.next_raid)
	if nr < 1.0e8:
		if nr - float(b.time) <= 4.0 and _raid_warned != nr:
			_raid_warned = nr
			play("raid_warn")
			_alert_this_frame = true
		if nr > _next_raid + 0.5:
			play("raid_onset")
			_alert_this_frame = true
	_next_raid = nr

func _boss_campaign(b, boss_unit: Dictionary, arrived: bool):
	# the Gatekeeper (stage 6 / Quick boss) runs its own little machine: shield -> windup (telegraph) -> exposed
	var gk: Dictionary = b.gatekeeper() if b.has_method("gatekeeper") else {}
	if not gk.is_empty():
		var ph := str(gk.phase)
		if ph != _gk_phase:
			if ph == "windup":
				play("boss_telegraph")
				_alert_this_frame = true
			elif ph == "exposed":
				play("boss_exposed")
				_alert_this_frame = true
			_gk_phase = ph
		if ph == "windup" and float(gk.phase_time) <= 0.65 and not _boss_ticked:
			_boss_ticked = true
			play("boss_tick")
		elif ph != "windup":
			_boss_ticked = false
	else:
		_gk_phase = ""
	if boss_unit.is_empty():
		_boss_state = ""
		_boss_id = -1
		return
	if int(boss_unit.id) != _boss_id:
		_boss_id = int(boss_unit.id)
		_boss_state = str(boss_unit.bs)
		_boss_phase = int(boss_unit.bphase_i)
		_boss_ticked = false
		return
	var phase := int(boss_unit.bphase_i)
	if phase > _boss_phase and _boss_phase >= 0:
		play("boss_phase")
		buzz(40)
		_alert_this_frame = true
	_boss_phase = phase
	var bs := str(boss_unit.bs)
	if bs != _boss_state:
		_boss_state = bs
		_boss_ticked = false
		var icon := str(boss_unit.icon)
		if icon == "warn" or icon == "dive":   # "dive" = the Inkmaw marks where it will breach
			play("boss_telegraph")
			_alert_this_frame = true
		elif icon == "open":
			play("boss_exposed")
			_alert_this_frame = true
	elif (str(boss_unit.icon) == "warn" or str(boss_unit.icon) == "dive") and float(boss_unit.bt) <= 0.65 and not _boss_ticked:
		_boss_ticked = true
		play("boss_tick")

func _wagon(b):
	var w: Dictionary = {}
	if int(b.wagon_id) >= 0:
		w = b.unit_by_id(int(b.wagon_id))
	if w.is_empty():
		_wagon_hp = -1.0
		return
	var hp := float(w.hp)
	if _wagon_hp >= 0.0 and hp < _wagon_hp - 0.5:
		play("wagon_hit", 0.0, 1.0, float(w.x))
	_wagon_hp = hp
	if w.get("moving", false) and _view_ok(float(w.x)):
		var t := now()
		if t >= _wagon_roll_ms:
			_wagon_roll_ms = t + 1100
			play("wagon_roll", 0.0, 1.0, float(w.x))

# ---------------------------------------------------------------------------------------------- Ink Trial
func _observe_hero(b, t0: float, t1: float):
	var g = b.hero_game
	if g == null or g.hero.is_empty():
		return
	var eps := 1e-6
	var h: Dictionary = g.hero
	var hid := int(g.hid)
	# state transitions of the round structure
	if int(g.round_no) != _h_round:
		_h_round = int(g.round_no)
		if str(g.phase) == "intro":
			play("round_start")
	var ph := str(g.phase)
	if ph != _h_phase:
		if ph == "clear" and not bool(b.ended):
			play("round_clear")
		_h_phase = ph
	var boons := _boon_total(g)
	if boons > _h_boons:
		play("boon_pick")
	_h_boons = boons
	if bool(g.draft_open) and not _h_draft:
		play("draft_open")
	_h_draft = bool(g.draft_open)
	# hero hurt
	var hits := int(g.stats.hits_taken)
	if hits > _h_hits:
		var drop := _h_hp - float(h.hp)
		var heavy: bool = drop >= 0.16 * float(g.max_hp) or float(g.flinch) > 0.25
		if play("hero_hurt_heavy" if heavy else "hero_hurt"):
			buzz(55 if heavy else 35)
	_h_hits = hits
	_h_hp = float(h.hp)
	# ink gauge
	var full: bool = float(g.ink) >= 100.0
	if full and not _h_ink_full:
		play("ink_full")
	_h_ink_full = full
	# guard raised (FLINT has no dodge effect)
	var st := str(g.st)
	if st != _h_st:
		if st == "guard":
			play("dodge_guard")
		_h_st = st
	# fresh effects drive swings, hits, dodges, perfects, parries, skills, blasts
	for e in _new_fx(b):
		_hero_fx(b, g, e)
	# foe swings (scrib) and telegraph starts
	for u in b.units:
		if u.team != 1 or u.hp <= 0:
			continue
		if u.get("fk", "") == "scrib" and u.atk_t > t0 + eps and u.atk_t <= t1 + eps:
			_hit("foe_swipe", float(u.x))
	var seen: Dictionary = {}
	for z in g.tele_zones:
		var id = z.get("id", -1)
		seen[id] = true
		if not _h_tele.has(id):
			var f: Dictionary = g._unit_by_id(int(id))
			if not f.is_empty() and not f.get("boss", false):
				match str(f.get("fk", "")):
					"brute", "warden", "quill":
						play("foe_tele")
					"fuse":
						play("fuse_hiss")
	_h_tele = seen
	# corpses
	for u in _new_deaths(b):
		if u.team == 1:
			var fk := str(u.get("fk", ""))
			if u.get("boss", false) or fk == "fuse":
				continue   # boss_dead handles the King; the fuse imp's blast is its own sound
			_hit("death_heavy" if fk == "brute" else "death_foe", float(u.x))
	# bolts launched this frame
	var live: Array = []
	for bo in g.bolts:
		live.append(bo)
		var known := false
		for o in _h_bolts:
			if is_same(o, bo):
				known = true
				break
		if not known:
			match str(bo.kind):
				"fire":
					_hit("trial_fire", float(bo.x))
				"arrow":
					if bo.get("pierce", false):
						play("trial_arrow_full")
					else:
						_hit("trial_arrow", float(bo.x))
				"quill":
					play("foe_quill", 0.0, 1.0, float(bo.x))
				"tide":
					play("king_tide")
					buzz(30)
	_h_bolts = live
	# spears of the King landing
	for hz in g.hazards:
		if hz.get("done", false) and str(hz.kind) == "spike":
			var id2 = hz.get("id", -1)
			if not _h_done.has(id2):
				_h_done[id2] = true
				play("king_spear")
	# pickups
	var now_p: Array = []
	for p in g.pickups:
		now_p.append(p)
	for p in _h_pickups:
		if p.get("got", false):
			play("pickup_heart" if str(p.kind) == "heart" else "pickup_ink")
	_h_pickups = now_p
	# the King
	var boss: Dictionary = g.boss
	if not boss.is_empty():
		if not _h_boss:
			_h_boss = true
			_h_bn = int(boss.bn)
			_h_bst = str(boss.bst)
			play("boss_arrive_void")
		else:
			var bst := str(boss.bst)
			if bst != _h_bst:
				if bst == "tele":
					play("boss_telegraph")
				elif bst == "expose":
					play("boss_exposed")
				_h_bst = bst
			if int(boss.bn) > _h_bn:
				play("boss_phase")
				buzz(40)
			_h_bn = int(boss.bn)
	if bool(g.boss_dead) and not _h_dead:
		_h_dead = true
		play("boss_defeat")
		buzz(90)

func _same_color(a: Color, hex: String) -> bool:
	var c := Color(hex)
	return absf(a.r - c.r) < 0.02 and absf(a.g - c.g) < 0.02 and absf(a.b - c.b) < 0.02

func _hero_fx(b, g, e: Dictionary):
	var kind := str(e.kind)
	var x := float(e.x)
	var col: Color = e.get("color", Color.WHITE)
	var life := float(e.get("max", 0.0))
	match kind:
		"hs_arc":
			if e.get("ring", false):
				return
			var hid := int(e.get("hid", 0))
			if hid == 3:
				_hit("trial_hammer", x)
			elif hid == 4:
				_hit("trial_dagger", x)
			elif float(e.get("big", 0.0)) > 0.5:
				_hit("swing_blade_heavy", x)
			else:
				_hit("swing_blade", x)
		"hs_thrust":
			_hit("trial_thrust", x)
		"hs_blink":
			var hid2 := int(e.get("hid", 0))
			if str(g.st) == "skill":
				return   # NYX's dance blinks are part of her skill sound
			play(DODGE_SOUND[clampi(hid2, 0, 5)])
		"hs_perfect":
			if _same_color(col, "ffe08a"):
				play("parry")
				buzz(32)
			else:
				play("perfect_dodge")
				buzz(18)
		"hs_guard":
			play("guard_block")
		"hs_hit":
			if _same_color(col, "d76540"):
				return   # the hero being hurt: handled from stats (so heavy / light is known)
			if _same_color(col, "ffe08a") and life > 0.25:
				play("trial_guard_break")
			elif _same_color(col, "ffe08a"):
				_hit("foe_strike", x)
			elif _same_color(col, "c8c0b0"):
				_hit("trial_blocked", x)
			elif _same_color(col, "ff9a4d"):
				return
			elif float(e.get("big", 0.0)) > 0.5:
				_hit("trial_hit_heavy", x)
			else:
				_hit("trial_hit", x)
		"hs_nova":
			if _same_color(col, "382431"):
				if life > 0.37:
					var t := now()
					if t - _h_summon_ms > 400:
						_h_summon_ms = t
						play("king_summon")
				else:
					_hit("king_rain", x)
			else:
				_hit("magic_burst", x, -2.0)
		"slam":
			if _same_color(col, "5c3b4c"):
				play("foe_slam", 0.0, 1.0, x)
			elif _same_color(col, "d76540"):
				play("king_stomp")
				buzz(60)
			elif _same_color(col, "ffe08a"):
				play("dive_land")
			elif _same_color(col, "dba73f"):
				play("boss_exposed")
		"boom":
			play("explode_small", 0.0, 1.0, x)
		_:
			if kind.begins_with("hk_"):
				_kit_fx(e)
			elif kind.begins_with("hero") and kind.length() == 5:
				var id := int(kind.substr(4))
				if id >= 0 and id <= 5:
					play("skill_hero%d" % id)
