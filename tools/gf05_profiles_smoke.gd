extends SceneTree

const STEP := 1.0/60
const Cannon := preload("res://shared/pulse_cannon.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const Profiles := preload("res://shared/deep_weapon_profiles.gd")
const Scene := preload("res://combat/gf05_weapon_profiles_fixture.tscn")
const State := preload("res://combat/run_state.gd")
const Sortie := preload("res://combat/sortie.gd")
const Director := preload("res://combat/wave_director.gd")
const Warden := preload("res://combat/warden_victory.gd")
const BOUNDS := Rect2(-2000,-2000,4000,4000)
const MUZZLE := Transform2D(0.0,Vector2(360,800))
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		printerr(msg)

func geometry(c: Cannon) -> Array:
	var result := []
	for p in c.pulses:
		result.append([p.position,p.direction,p.split_remaining,p.split_angle])
	return result

func calibration() -> void:
	for module in ["pulse_cannon","plasma_spreader"]:
		for rank in range(1,4):
			var control := Cannon.new()
			var pilot := Cannon.new()
			control.module_id = module
			pilot.module_id = module
			pilot.deep_profile_enabled = true
			for i in 180:
				if i < 80 or i > 100:
					Input.action_press("primary_fire")
				else:
					Input.action_release("primary_fire")
				control.advance(STEP,MUZZLE,Rect2(0,0,720,960),Callable(),rank)
				pilot.advance(STEP,MUZZLE,Rect2(0,0,720,960),Callable(),rank)
				check(geometry(control) == geometry(pilot),"Exact rank 1–3 calibration %s %d tick %d" % [module,rank,i])
			Input.action_release("primary_fire")

func feature_checks() -> void:
	for module in ["pulse_cannon","plasma_spreader"]:
		var previous := ""
		for tier in range(4,11):
			var pattern := []
			for volley_index in range(1,13):
				pattern.append(Profiles.volley(module,tier,volley_index,false))
			pattern.append(Profiles.volley(module,tier,1,true))
			var signature := JSON.stringify([Profiles.interval(module,tier),pattern], "",true)
			check(signature != previous,"Adjacent profile differs "+module+" "+str(tier))
			previous = signature
			var c := Cannon.new()
			c.deep_profile_enabled = true
			c.module_id = module
			var max_live := 0
			var max_width := 0.0
			var launches := 0
			var splits := 0
			var seen := {}
			for tick in 300:
				Input.action_press("primary_fire")
				c.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
				max_live = maxi(max_live,c.pulses.size())
				for shot in c.pulses:
					if absf(shot.position.y-400) < 20:
						max_width = maxf(max_width,absf(shot.position.x-360))
				for p in c.pulses:
					if seen.has(p): continue
					seen[p] = true
					if p.split_remaining >= 0: splits += 1
					launches += 1
					check(p.launch_tier == tier and p.profile_speed > 0 and p.profile_payload == 1 and p.profile_range > 0,"Every launch has bounded immutable profile")
			Input.action_release("primary_fire")
			for tick in 300:
				c.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
			check(c.pulses.is_empty() and c._profile_pending.is_empty(),"Range expiry and release clear stream")
			check(max_live <= 110,"Bounded on-screen game projectile count")
			check(max_width < 25.0 if module == "pulse_cannon" else max_width > 100.0,"Actual center-versus-formation spatial job at same screen height")
			print("GF05 trace module=",module," tier=",tier," five_sec_shots_including_children=",launches," split_parents=",splits," peak=",max_live," half_width=",snappedf(max_width,.1))
	check(Profiles.volley("pulse_cannon",8,4,false)[0].pierce == 1 and Profiles.volley("pulse_cannon",8,3,false)[0].pierce == 0,"Pulse periodic small-target pierce")
	check(Profiles.volley("pulse_cannon",9,1,true).size() == Profiles.volley("pulse_cannon",9,1,false).size()+1,"Pulse re-entry pair")
	check(Profiles.volley("pulse_cannon",10,3,false).back().range > Profiles.volley("pulse_cannon",9,3,false).back().range,"Pulse full-field tail")
	check(Profiles.volley("plasma_spreader",4,1,false).filter(func(e):return e.split >= 0).size() == 2,"Spreader outer split only")
	check(Profiles.volley("plasma_spreader",5,3,false).size() == 7,"Spreader staggered outer pair")
	check(Profiles.volley("plasma_spreader",7,1,false).any(func(e):return e.speed == 400.0),"Spreader longer outer travel time")
	check(Profiles.volley("plasma_spreader",8,4,false).size() == 7,"Spreader shallow periodic pair")
	check(Profiles.volley("plasma_spreader",9,1,true)[1].angle != Profiles.volley("plasma_spreader",9,1,false)[1].angle,"Spreader re-entry narrowing")
	check(Profiles.volley("plasma_spreader",10,1,false).size() != Profiles.volley("plasma_spreader",10,2,false).size(),"Spreader alternating wide and dense patterns")

func snapshot_checks() -> void:
	var c := Cannon.new()
	c.deep_profile_enabled = true
	c.module_id = "plasma_spreader"
	Input.action_press("primary_fire")
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),7)
	var parent = null
	for p in c.pulses:
		if p.split_remaining >= 0:
			parent = p
			break
	check(parent != null,"Real rank7 outer parent launched")
	var start: Vector2 = parent.position
	# Lower rank on the next step; the in-flight shot retains its speed,
	# payload, tier, remaining range and upcoming split.
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),2)
	check(parent.profile_speed == 400 and parent.launch_tier == 7 and absf(parent.position.distance_to(start)-400*STEP) < .001,"Rank decrease does not mutate prior projectile")
	Input.action_release("primary_fire")
	for i in 32:
		c.advance(STEP,MUZZLE,BOUNDS,Callable(),10)
	var child_count := 0
	for p in c.pulses:
		if p.launch_tier == 7 and p.profile_speed == 400 and p.split_remaining < 0:
			check(p.profile_payload == 1 and p.profile_range < 900,"Split children inherit original launch payload/range")
			child_count += 1
	check(child_count >= 2,"Old split survives decrease then rank increase")
	# Hold-then-release cancels unlaunched staggered tail; no extra shot
	# appears while released, including after rebind/fresh-fire reset.
	c.reset()
	c.module_id = "pulse_cannon"
	Input.action_press("primary_fire")
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),4)
	check(c.pulses.size() == 2 and c._profile_pending.size() == 2,"Staggered actual first burst")
	Input.action_release("primary_fire")
	for i in 8:c.advance(STEP,MUZZLE,BOUNDS,Callable(),4)
	check(c.pulses.size() == 2 and c._profile_pending.is_empty(),"Release cancels pending, preserves in-flight pair")
	c.reset()
	Input.action_press("primary_fire")
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	Input.action_release("primary_fire")
	for i in 15:c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	var original := c.pulses.size()
	Input.action_press("primary_fire")
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	check(c.pulses.size() == original + 2,"Actual post-release Pulse opening pair")
	Input.action_release("primary_fire")
	c.reset()
	c.module_id = "plasma_spreader"
	Input.action_press("primary_fire")
	c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	Input.action_release("primary_fire")
	for i in 12:c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	Input.action_press("primary_fire")
	for i in 6:c.advance(STEP,MUZZLE,BOUNDS,Callable(),9)
	var narrowed := false
	for pulse in c.pulses:
		if absf(absf(pulse.direction.angle_to(Vector2.UP))-deg_to_rad(4.0)) < .001:
			narrowed = true
	check(narrowed,"Actual Spreader re-entry fan after release while cooldown remains")
	Input.action_release("primary_fire")

func verify() -> void:
	root.size = Vector2i(720,960)
	calibration()
	feature_checks()
	snapshot_checks()
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings["Music"] = 0
	store.profile.settings["Effects"] = 0
	store.profile.settings["Gameplay Effects"] = "Low"
	store.profile.settings["Reduced flash"] = true
	store.profile.settings["Reduced shake"] = true
	store.profile.settings["High contrast"] = true
	store.profile.settings["Warning outlines"] = true
	store.profile.settings["UI scale"] = 175
	store.profile.owned_modules.append_array(["plasma_spreader","flare_cannon","threadbeam"])
	root.get_node("Access").apply()
	var scene := Scene.instantiate() as Sortie
	for player in scene.find_children("*","AudioStreamPlayer",true,false): player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	for gear in ["pulse_cannon","plasma_spreader"]:
		store.profile.equipment.primary = gear
		for tier in range(4,11):
			scene.retry()
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			check(scene._cannon.deep_profile_enabled and scene.run.primary_tier_cap == 10 and scene.run.primary_tier == 1,"Internal pilot launch resets to tier 1")
			for i in range(1,tier):
				scene.run.collect_pickup(State.Pickup.WEAPON)
			check(scene.run.primary_tier == tier and "tier %d / 10" % tier in scene._loadout_label.text and Profiles.feature_label(gear,tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% fixture rank/HUD")
			Input.action_press("primary_fire")
			for tick in 65:
				scene._physics_process(STEP)
			if tier >= 9:
				Input.action_release("primary_fire")
				for tick in 15: scene._physics_process(STEP)
				Input.action_press("primary_fire")
				for tick in 6: scene._physics_process(STEP)
			check(not scene._cannon.pulses.is_empty() and scene._cannon.pulses.any(func(p):return p.launch_tier == tier),"Actual live sortie fires authored rank")
			if "--capture" in OS.get_cmdline_user_args():
				scene.queue_redraw()
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://gf05-%s-%02d.png" % [gear,tier]) == OK,"Native tier cue capture")
			Input.action_release("primary_fire")
			if tier == 10:
				var prior: int = scene.run.score
				scene.run.collect_pickup(State.Pickup.WEAPON)
				check(scene.run.primary_tier == 10 and scene.run.score == prior + State.WEAPON_CAP_POINTS,"Internal cap preserves ordinary pickup score")
				var live = scene._cannon.pulses.front()
				var speed: float = live.profile_speed
				scene.run.try_take_hit()
				check(scene.run.primary_tier == 9 and live.launch_tier == 10 and live.profile_speed == speed,"Real accepted hit leaves old payload unchanged")
				scene.run.collect_pickup(State.Pickup.WEAPON)
				scene._physics_process(STEP)
				check(scene.run.primary_tier == 10 and live.profile_speed == speed,"Actual award leaves old launch snapshot unchanged")
		pierce_contacts(scene)
	# Non-pilot gear even in the fixture uses the original cap and path.
	for gear in ["flare_cannon","threadbeam"]:
		store.profile.equipment.primary = gear
		scene.retry()
		check(scene.run.primary_tier_cap == 3 and not scene._cannon.deep_profile_enabled,"Unchanged non-pilot gear "+gear)
		for index in 5: scene.run.collect_pickup(State.Pickup.WEAPON)
		check(scene.run.primary_tier == 3,"Legacy cap remains three")
	for player in scene.find_children("*","AudioStreamPlayer",true,false): player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in scene.find_children("*","AudioStreamPlayer",true,false): player.stream = null
	var context := root.get_node("LaunchContext")
	store.profile.equipment.primary = "plasma_spreader"
	context.launch("orbital_defense")
	await scene_changed
	var live := current_scene as Sortie
	check(live.run.primary_tier == 1 and live.run.primary_tier_cap == 3 and not live._cannon.deep_profile_enabled,"Public launch unaffected")
	for player in live.find_children("*","AudioStreamPlayer",true,false): player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in live.find_children("*","AudioStreamPlayer",true,false): player.stream = null
	live.queue_free()
	await process_frame
	await create_timer(.1).timeout
	print("GF05 checks: ",failures," failures")
	quit(int(failures > 0))

func pierce_contacts(scene: Sortie) -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for tick in 90: scene._physics_process(STEP)
	var enemies := scene._waves.live_enemies
	check(enemies.size() >= 2,"Actual ordinary Needle targets")
	if enemies.size() < 2: return
	var first = enemies[0]
	var second = enemies[1]
	first.previous_position = Vector2(360,510)
	first.position = first.previous_position
	second.previous_position = Vector2(360,475)
	second.position = second.previous_position
	first.health = 2
	second.health = 2
	var p := Stream.Shot.new(Vector2(360,540),Vector2.UP)
	p.profile_payload = 1
	p.profile_pierces = 1
	check(scene._range.hit_profiled(p,p.position,Vector2(360,450)),"Second eligible contact stops exact swept shot")
	check(first.health == 1 and second.health == 1 and p.profile_pierces == 0 and p.pierced_serials == [first.serial],"One pierce hits each actual target at most once")
	# A pierced but still living actor cannot be hit again by this shot.
	check(not scene._range.hit_profiled(p,Vector2(360,530),Vector2(360,495)) and first.health == 1,"Prior pierced serial skipped")
	var carrier := Stream.Shot.new(Vector2(360,540),Vector2.UP)
	carrier.profile_pierces = 1
	first.required = true
	first.health = 2
	second.health = 2
	check(scene._range.hit_profiled(carrier,carrier.position,Vector2(360,450)) and carrier.profile_pierces == 1 and second.health == 2,"Required carrier stops without spending pierce")
	first.required = false
	var mine := Director.Mine.new()
	mine.origin = Vector2(360,550)
	mine.active_at = scene.run.elapsed_time + 1
	mine.ends_at = mine.active_at + 1
	mine.spawn = first.spawn
	scene._waves.mines.append(mine)
	var mine_shot := Stream.Shot.new(Vector2(360,570),Vector2.UP)
	mine_shot.profile_pierces = 1
	check(scene._range.hit_profiled(mine_shot,mine_shot.position,Vector2(360,450)) and mine not in scene._waves.mines and mine_shot.profile_pierces == 1 and second.health == 2,"Arming mine stops profiled pierce")
	# Controlled nondefault payload proves dispatch uses the actual shot,
	# not the currently fitted module's damage. Authored profiles stay 1.
	var payload := Stream.Shot.new(Vector2(360,540),Vector2.UP)
	payload.profile_payload = 2
	first.health = 3
	check(scene._range.hit_profiled(payload,payload.position,Vector2(360,490)) and first.health == 1,"Contact uses per-launch payload")
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._waves.wave_index = 9
	scene._waves._begin_wave()
	for tick in 180:
		scene._physics_process(STEP)
		if scene._terminal != null: break
	var boss := scene._terminal
	check(boss != null,"Real Warden terminal exists")
	if boss == null:return
	boss.beat = Warden.Beat.OPEN
	boss.elapsed = 0
	var hp: int = boss.hp[Warden.Part.CORE]
	var core := boss.target_center(Warden.Part.CORE)
	var core_shot := Stream.Shot.new(core+Vector2.DOWN*40,Vector2.UP)
	core_shot.profile_pierces = 1
	check(scene._range.hit_profiled(core_shot,core_shot.position,core,boss) and boss.hp[Warden.Part.CORE] == hp-1 and core_shot.profile_pierces == 1,"Boss contact stops without piercing")
