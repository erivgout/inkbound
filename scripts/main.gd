extends Control
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const Art = preload("res://scripts/art.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const ChronicleScreen = preload("res://scripts/chronicle_screen.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const RushScreen = preload("res://scripts/rush_screen.gd")
const UI = preload("res://scripts/ui/ui.gd")          # the interface kit: tokens, factory, chrome (docs/UI_DESIGN.md)
const T = preload("res://scripts/ui/tok.gd")
const Menus = preload("res://scripts/ui/menus.gd")    # camp, map, briefing, modes, records, settings, help, Ink Trial menu
const Army = preload("res://scripts/ui/army.gd")      # the armory
const BattleHud = preload("res://scripts/ui/battle_hud.gd")  # lane and Ink Trial HUD, pause, tutorial, draft, battle results
var body_font = T.FONT_BODY
var bold_font = T.FONT_BOLD
var display_font = T.FONT_DISPLAY
var profile = Profile.new()
var art
var ui: Control
var overlay: Control          # the open modal (veil + sheet), or null
var modal_sheet: Control      # the sheet inside `overlay` that modal contents are added to
var modal_page_rect = Rect2()   # the open modal's page, in canvas coordinates
var screen = "home"
var tab = "UNITS"
var page = 0
var selected_role = 0
var selected_hero = 0
var chosen_stage = 1
var battle
var paused = false
var camera_x = 0.0
var follow_hero = false
var aim_x = 700.0
var accumulator = 0.0
var ui_timer = 0.0
var battle_labels: Dictionary = {}
var unit_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var troop_status_labels: Dictionary = {}
var troop_cooldown_bars: Dictionary = {}
var guide_step = -1
var guide_baseline: Dictionary = {}
var move_pointers: Dictionary = {}
var drag_start = Vector2.ZERO
var drag_camera = 0.0
var drag_id = -2
var result_paid = false
var hud: Dictionary = {}          # Hero Ink Trial HUD nodes (see build_hero_ui)
var draft_shown = false
var end_wait = 0.0
var hero_tier = 1
var hero_pick_pending = false
var toast_box: Control
var toast_label: Label
var toast_time = 0.0
var menus = Menus.new()                     # menu screens (scripts/ui/menus.gd)
var army = Army.new()                       # the armory (scripts/ui/army.gd)
var hud_ui = BattleHud.new()                # in-battle interface (scripts/ui/battle_hud.gd)
var chronicle_ui = ChronicleScreen.new()   # the codex screen (scripts/chronicle_screen.gd)
var rush_ui = RushScreen.new()              # Boss Rush menu / rest / result (scripts/rush_screen.gd)
var rush_run                                # the Boss Rush run in progress (scripts/boss_rush.gd), or null
var battle_speed = 1                        # 1-3: simulation steps per frame multiplier for lane battles (saved in the profile)
var auto_slow = true                        # drop to 1x while a telegraph is on screen (tests switch it off)
var speed_forced = false                    # true on frames where a telegraph held the speed at 1x
var speed_button: Button
var chronicle_timer = 0.0
var audio  # scripts/audio.gd: the whole soundscape (mixer, music, haptics); the audio functions below only forward to it

func _ready():
	if "--capture" in OS.get_cmdline_user_args():
		profile.path = "user://preview_profile.json"
		profile.data = profile.defaults()
		profile.data.tutorial_seen = true
	get_tree().auto_accept_quit = false
	# Godot quits on Android Back by default; without this the handler in _notification never gets a say.
	get_tree().quit_on_go_back = false
	UI.game = self
	var theme_data = Theme.new()
	theme_data.default_font = body_font
	theme_data.default_font_size = T.T_BODY
	theme = theme_data
	art = Art.new()
	add_child(art)
	rush_ui.g = self
	menus.g = self
	army.g = self
	hud_ui.g = self
	battle_speed = clampi(int(profile.data.get("battle_speed", 1)), 1, 3)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	toast_box = UI.box(self, Rect2(300, 640, 680, 56), "plate")
	toast_box.z_index = 50
	toast_box.hide()
	toast_label = UI.label(toast_box, "", Rect2(18, 0, 644, 56), T.T_LEAD - 2, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.clip_text = true
	setup_audio()
	show_home()
	if "--battle-preview" in OS.get_cmdline_user_args():
		start_battle("Quick", 1)
		for i in 4:
			battle.add_unit(Content.unit(i), 0, 370 + i * 92)
			battle.add_unit(Content.unit(i), 1, 910 + i * 58)
		battle.deploy_hero()
		battle.hero_unit().x = 650
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/preview.png")
		_exit_tree()
		await get_tree().create_timer(0.2).timeout
		get_tree().quit()

func preview(pos: Vector2, kind: String, scale_value: float = 1.0, hero: bool = false, parent: Control = null, hero_id: int = -1, rank: int = 0):
	var a = Art.new()
	a.screen = "portraits"
	a.portraits = [{"pos": pos, "kind": kind, "scale": scale_value, "hero": hero, "hero_id": hero_id, "rank": rank}]
	(parent if parent != null else ui).add_child(a)

func clear_screen(next_screen: String):
	var same = next_screen == screen and not is_instance_valid(overlay)
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	overlay = null
	modal_sheet = null
	screen = next_screen
	art.screen = next_screen
	art.portraits.clear()
	art.time_scale = 1.0
	speed_button = null
	move_pointers.clear()
	paused = false
	ui.modulate.a = 1.0
	ui.position = Vector2.ZERO
	if not same and next_screen != "battle" and not UI.reduced():
		# a new page settles into place; rebuilding the same screen (a tab, a purchase) does not replay it
		ui.modulate.a = 0.0
		ui.position = Vector2(0, 10)
		var tw = ui.create_tween().set_parallel(true)
		tw.tween_property(ui, "modulate:a", 1.0, 0.16)
		tw.tween_property(ui, "position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func chronicle_unseen() -> int:
	var n = 0
	for c in Chronicle.CATS:
		for id in Chronicle.ids(c):
			if profile.chronicle_seen(id) and id not in profile.data.chronicle.viewed: n += 1
	return n

# ---- navigation: each screen lives in scripts/ui/ ---------------------------------------------------------------------------------------
func show_home(): menus.camp()
func show_campaign(): menus.map()
func show_briefing(id: int): menus.briefing(id)
func show_armory(): army.build()
func show_modes(): menus.modes()
func show_special(): menus.show_special()
func show_records(): menus.records()
func show_settings(): menus.settings()
func show_help(): menus.help()
func show_hero_trial(): menus.hero_trial()

## A modal sheet over the current screen. Returns {overlay, sheet, rect, page}: add contents to `sheet` inside `rect`.
func make_modal(title: String, subtitle: String = "", size = Vector2(900, 600), icon_name: String = "") -> Dictionary:
	if is_instance_valid(overlay): overlay.queue_free()
	var m = UI.modal(self, title, subtitle, size if size is Vector2 else Vector2(900, 600), icon_name)
	overlay = m.overlay
	modal_page_rect = m.page
	modal_sheet = m.sheet
	return m

func close_modal():
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
		modal_sheet = null

func purchase(success: bool, key: String = ""):
	if success:
		play_sound("upgrade")
		army.flash_key = key
		show_armory()
		toast("Bought. Progress saved.")
	else: toast("Not enough gold. Win battles to earn more.")

func toast(message: String):
	toast_label.text = message
	toast_box.position.y = 200.0 if screen == "battle" else 640.0
	toast_box.show()
	toast_time = 3
	if not UI.reduced():
		toast_box.modulate.a = 0.0
		var tw = toast_box.create_tween()
		tw.tween_property(toast_box, "modulate:a", 1.0, 0.12)
	else:
		toast_box.modulate.a = 1.0

# ---- battle (the lane HUD and Ink Trial HUD) ----------------------------------------------------------------------------------------------
func start_battle(mode: String, stage_index: int):
	clear_screen("battle")
	if mode == "Rush":
		battle = Battle.new(profile, mode, stage_index, rush_run.fight_seed(), rush_run.fight)
		if rush_run.fight > 0: BossRush.apply(battle, rush_run.next_state(battle.mana_max + 65.0 * rush_run.carry.boost))
	else:
		battle = Battle.new(profile, mode, stage_index)
	battle_speed = clampi(int(profile.data.get("battle_speed", 1)), 1, 3)
	speed_forced = false
	art.battle = battle
	art.low_fx = profile.data.settings.low_fx
	camera_x = HeroBattle.CAM_X if mode == "Hero" else 0.0
	aim_x = 700
	follow_hero = false
	draft_shown = false
	end_wait = 0.0
	accumulator = 0
	result_paid = false
	unit_buttons.clear()
	skill_buttons.clear()
	troop_status_labels.clear()
	troop_cooldown_bars.clear()
	guide_step = -1
	battle_labels.clear()
	if mode == "Hero":
		build_hero_ui(stage_index)
		return
	hud_ui.build_lane(mode, stage_index)

func use_hero_skill():
	if not battle.hero_skill():
		if battle.mode == "Hero": toast("Your ink gauge must be full. Landing hits and perfect dodges fill it.")
		else: toast("Deploy your hero and wait for their ability to be ready.")

func use_hero_skill2():
	## The hero's extra ability (hero_kit.gd, level 7): the second hero button, or R on a keyboard.
	if not battle.hero_skill2(aim_x):
		var nm = battle.hero_game.technique_name() if battle.mode == "Hero" else (battle.hl.active_name() if battle.hl != null else "")
		if nm == "": return
		if battle.mode != "Hero" and battle.hero_unit().is_empty(): toast("Deploy your hero to use %s." % nm)
		else: toast("%s is still recovering." % nm)

func refresh_battle_ui():
	if battle == null or screen != "battle": return
	if battle.mode == "Hero":
		refresh_hero_ui()
		return
	hud_ui.refresh_lane()

const MAX_STEPS_PER_FRAME = 8

func effective_speed() -> int:
	## The speed the simulation runs at this frame: the chosen 1-3x, held at 1x while a telegraph is on screen so a marked
	## strike, a Rimecaller ring, a storm warning or a raid warning keeps its full real-time window. Never used by the Ink Trial.
	speed_forced = false
	if battle == null or battle.mode == "Hero": return 1
	if battle_speed > 1 and auto_slow and battle.telegraph_active():
		speed_forced = true
		return 1
	return battle_speed

func cycle_speed():
	battle_speed = battle_speed % 3 + 1
	profile.data.battle_speed = battle_speed
	profile.save()
	refresh_battle_ui()

func note_chronicle(found: Array):
	if found.is_empty(): return
	toast("Chronicle: %s recorded" % Chronicle.info(found[0]).name if found.size() == 1 else "Chronicle: %s and %d more recorded" % [Chronicle.info(found[0]).name, found.size() - 1])

func _process(delta):
	if toast_time > 0:
		toast_time -= delta
		if toast_time <= 0: toast_box.hide()
	if screen == "chronicle": chronicle_ui.tick(delta)
	if screen != "battle" or battle == null or paused: return
	if not battle.ended:
		var movement = 0.0
		var firing = false
		for action in move_pointers.values():
			if action == "left": movement -= 1
			if action == "right": movement += 1
			if action == "attack": firing = true
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): movement -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): movement += 1
		battle.hero_move = clampf(movement, -1, 1)
		battle.hero_fire = firing or Input.is_physical_key_pressed(KEY_SPACE)
		# Battle speed runs MORE fixed 1/30 s steps per frame, never a bigger step, so a battle plays out identically at 1x, 2x and 3x.
		var speed = effective_speed()
		art.time_scale = float(speed)
		accumulator += minf(delta, 0.15) * speed
		var steps = 0
		while accumulator >= 1.0 / 30 and steps < MAX_STEPS_PER_FRAME:
			battle.update(1.0 / 30)
			accumulator -= 1.0 / 30
			steps += 1
		if steps >= MAX_STEPS_PER_FRAME: accumulator = 0.0  # a slow frame never builds a backlog
		if battle.mode == "Hero" and battle.hero_game.draft_open and not draft_shown: show_draft()
		if follow_hero:
			var hero = battle.hero_unit()
			if not hero.is_empty(): camera_x = lerpf(camera_x, clampf(hero.x - 530, 0, 1080), minf(1, delta * 5))
		art.camera_x = camera_x
		art.aim_x = aim_x
		if audio != null:
			for event in battle.events: audio.on_sim_event(event)
		battle.events.clear()
		ui_timer += delta * maxf(1.0, art.time_scale)
		if ui_timer > 0.1:
			ui_timer = 0
			note_chronicle(Chronicle.scan(battle))
			refresh_battle_ui()
	if battle.ended and not result_paid:
		if battle.mode != "Hero": show_result()
		else:
			# let the hero's fall / the King's collapse play out before the result card covers it
			end_wait += delta
			if end_wait > (0.35 if battle.won else 1.1): show_result()

func _input(event):
	# GUI still receives emulated mouse events; gameplay handles each finger once.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		return
	if event is InputEventKey and not event.echo and screen == "battle" and battle != null and battle.mode == "Hero" and not paused and not battle.ended and not draft_shown and event.keycode in [KEY_SHIFT, KEY_E]:
		if event.pressed: battle.hero_game.dodge_down()
		else: battle.hero_game.dodge_up()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if screen == "battle":
				if paused: resume_battle()
				else: pause_battle()
			elif is_instance_valid(overlay): close_modal()
			else: show_home()
		if screen == "battle" and not paused and not battle.ended and draft_shown:
			if event.keycode >= KEY_1 and event.keycode <= KEY_3: pick_boon(event.keycode - KEY_1)
		elif screen == "battle" and not paused and not battle.ended:
			if event.keycode >= KEY_1 and event.keycode <= KEY_6:
				var slot = event.keycode - KEY_1
				if slot < profile.data.deck.size(): battle.summon(int(profile.data.deck[slot]))
			if event.keycode == KEY_H: battle.deploy_hero()
			if event.keycode == KEY_Q: use_hero_skill()
			if event.keycode == KEY_R: use_hero_skill2()
			if event.keycode == KEY_B: battle.ballista(aim_x)
	if screen != "battle" or paused or battle == null or battle.ended or draft_shown: return
	if event is InputEventScreenTouch:
		if battle.mode == "Hero": update_hold(event.index, event.position, event.pressed)
		if event.pressed and field_contains(event.position):
			drag_start = event.position
			drag_camera = camera_x
			drag_id = event.index
			aim_x = event.position.x + camera_x
		elif not event.pressed and drag_id == event.index: drag_id = -2
	elif event is InputEventScreenDrag:
		if move_pointers.has(event.index): update_hold(event.index, event.position, true)
		elif event.index == drag_id:
			camera_x = clampf(drag_camera - (event.position.x - drag_start.x), 0, 1080)
			follow_hero = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if battle.mode == "Hero": update_hold(-1, event.position, event.pressed)
		if event.pressed and field_contains(event.position):
			drag_start = event.position
			drag_camera = camera_x
			drag_id = -1
			aim_x = event.position.x + camera_x
		elif not event.pressed: drag_id = -2
	elif event is InputEventMouseMotion and drag_id == -1 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		camera_x = clampf(drag_camera - (event.position.x - drag_start.x), 0, 1080)
		follow_hero = false

func field_contains(pos: Vector2) -> bool:
	# the Hero arena is one fixed screen: no aiming, no panning
	return battle != null and battle.mode != "Hero" and Rect2(92, 100, 1096, 440).has_point(pos)

## Hero mode touch targets (logical 1280x720). Left thumb: move. Right thumb: SKILL, DODGE, ATTACK (largest, outermost).
const HERO_BUTTONS = {"left": Rect2(28, 606, 108, 106), "right": Rect2(148, 606, 108, 106), "tech": Rect2(580, 606, 128, 106), "skill": Rect2(716, 606, 150, 106), "dodge": Rect2(878, 606, 140, 106), "attack": Rect2(1030, 606, 222, 106)}

func hero_action_at(pos: Vector2) -> String:
	for key in HERO_BUTTONS:
		if key == "tech" and not battle.hero_game.technique_known(): continue  # the extra button exists only once the hero has learned it
		if HERO_BUTTONS[key].has_point(pos): return key
	return ""

func update_hold(id: int, pos: Vector2, pressed: bool):
	## Every held touch maps to one action. SKILL and DODGE fire on touch-DOWN (not on release) so they feel instant.
	var previous = move_pointers.get(id, "")
	move_pointers.erase(id)
	if previous == "dodge": release_hero_dodge()
	if not pressed:
		hud_ui.sync_held()
		return
	var action = hero_action_at(pos)
	if action == "":
		hud_ui.sync_held()
		return
	move_pointers[id] = action
	if action == "dodge" and previous != "dodge": battle.hero_game.dodge_down()
	elif action == "skill" and previous != "skill": use_hero_skill()
	elif action == "tech" and previous != "tech": use_hero_skill2()
	hud_ui.sync_held()

func release_hero_dodge():
	if battle != null and battle.mode == "Hero" and battle.hero_game != null: battle.hero_game.dodge_up()

func show_tutorial(): hud_ui.show_tutorial()

func update_guide(): hud_ui.update_guide()

func pause_battle():
	if battle == null or battle.ended: return
	paused = true
	release_hero_dodge()
	move_pointers.clear()
	profile.save()
	hud_ui.show_pause()

func resume_battle():
	close_modal()
	paused = false
	accumulator = 0
	release_hero_dodge()
	move_pointers.clear()
	draft_shown = false  # an open boon draft (if any) is shown again by _process

func show_result():
	if result_paid or battle == null or not battle.ended: return
	result_paid = true
	if battle.mode == "Hero":
		show_hero_result()
		return
	if battle.mode == "Rush":
		show_rush_result()
		return
	var reward = profile.reward(battle.mode, battle.stage_index, battle.won, battle.star_count(), battle.kills, battle.wave, battle.time)
	play_sound("victory" if battle.won else "defeat")
	if profile.data.settings.haptics and OS.has_feature("mobile"): Input.vibrate_handheld(110)
	hud_ui.result_lane(reward)

# ---- Chronicle and Boss Rush entry points (screens: scripts/chronicle_screen.gd, scripts/rush_screen.gd) -------------------
func show_chronicle(cat_in: String = "", id: String = "", from_stage: int = 0):
	chronicle_ui.open(self, cat_in, id, from_stage)

func show_rush_menu():
	rush_ui.menu()

func start_rush():
	if not BossRush.unlocked(profile): return
	rush_run = BossRush.start(profile)
	start_battle("Rush", rush_run.stage())

func rush_next_fight():
	if rush_run == null or not rush_run.more() or rush_run.outcome != "": return
	start_battle("Rush", rush_run.stage())

func show_rush_result():
	## A Rush fight ended: on a win with more bosses to come, the rest screen; otherwise the run is over and pays.
	if rush_run.finish_fight(battle):
		play_sound("rush_rest")
		rush_ui.rest()
	else:
		finish_rush()

func rush_cash_out():
	if rush_run == null or rush_run.outcome != "": return
	rush_run.end_run("cashed")
	finish_rush()

func rush_abandon():
	## Leaving a run mid-fight (pause menu): what was banked pays at the fall share; the unfinished fight does not count.
	if rush_run == null or rush_run.outcome != "": return
	if battle != null and not battle.ended:
		rush_run.seconds += battle.time
		rush_run.kills += battle.kills
	rush_run.end_run("abandoned")
	finish_rush()

func finish_rush():
	var reward = profile.rush_reward(rush_run.summary())
	var cleared = rush_run.outcome == "cleared"
	play_sound("victory" if cleared or rush_run.outcome == "cashed" else "defeat")
	play_sound("rush_cleared" if cleared else "rush_over")
	if profile.data.settings.haptics and OS.has_feature("mobile"): Input.vibrate_handheld(110)
	rush_ui.result(reward)

func setup_audio():
	audio = preload("res://scripts/audio.gd").new()
	audio.main = self
	add_child(audio)   # the director builds its own buses, voice pool and music players (scripts/audio.gd)
	apply_audio_settings()

func apply_audio_settings():
	if audio != null: audio.apply_settings()
	if is_instance_valid(art): art.low_fx = profile.data.settings.low_fx

## UI and legacy sound names ("click", "upgrade" purchases, "victory"/"defeat" result stingers, Boss Rush cues). The simulation's
## own events go to audio.on_sim_event() instead; see scripts/audio.gd.
func play_sound(name_value: String):
	if audio != null: audio.on_event(name_value)

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		profile.save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(ui) and screen == "battle" and not paused and not battle.ended:
			pause_battle()
		profile.save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "battle": pause_battle()
		elif is_instance_valid(overlay): close_modal()
		elif screen == "home":
			profile.save()
			get_tree().quit()
		else: show_home()

func _exit_tree():
	if is_instance_valid(audio): audio.shutdown()

# =============================================================================================
# INK TRIAL FORWARDS (rules live in scripts/hero_battle.gd, the HUD in scripts/ui/battle_hud.gd)
# =============================================================================================
# ---- Ink Trial HUD forwards (screens live in scripts/ui/battle_hud.gd) ----------------------------------------------------------------------
func fmt_num(n: int) -> String:
	var s = str(absi(n))
	var out = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func build_hero_ui(tier: int): hud_ui.build_hero(tier)

func refresh_hero_ui(): hud_ui.refresh_hero()

func show_draft(): hud_ui.show_draft()

func pick_boon(slot: int):
	if battle == null or battle.mode != "Hero": return
	if battle.hero_game.pick_boon(slot):
		play_sound("upgrade")
		close_modal()
		draft_shown = false

func show_hero_result():
	var g = battle.hero_game
	var reward = profile.hero_reward(battle.stage_index, battle.won, g.rounds_cleared, battle.kills, g.score, g.grade_index(), g.goals_met())
	play_sound("victory" if battle.won else "defeat")
	if profile.data.settings.haptics and OS.has_feature("mobile"): Input.vibrate_handheld(110)
	hud_ui.result_hero(reward)
