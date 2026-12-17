extends "x05_expert_flare_smoke.gd"

const ExpertBeam := preload("res://shared/expert_threadbeam_profile.gd")
const BeamFixture := preload("res://combat/c09_threadbeam_fixture.tscn")
const RecoveryPilot := preload("r16_core_balance_baseline.gd")
const RecoveryScope := preload("res://rc/private_scope.gd")
var beam_serial:=900
var acquisition:Dictionary={}
var acquired_normal:Session

## Earn equipment in the actual current campaign, on the proper route.
## A fresh genuine six-stage origin supplies the later Expert diagnostic.
## No legacy route, synthetic reward, seeded ownership or injected clear.
func earn_core_module(id:String)->Node:
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var path:=RecoveryScope.campaign_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var store:=fresh(path)
	store.set_meta("starfall_private_rc",true)
	store.set_meta("starfall_hardened_pacing",true)
	store.set_meta("starfall_rc2_integrated",true)
	check(RecoveryScope.editor_requested() and not id in store.profile.owned_modules,"Fresh isolated Core profile has no requested primary")
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	acquired_normal=current_scene._normal_campaign
	var target_route:=Fit.CRIMSON if id=="threadbeam" else Fit.ROUTE
	var pilot:=RecoveryPilot.new()
	pilot.prefer_moved_recovery=true
	var route_rows:=[]
	var retry_saved:=false
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		acquired_normal._diagnostic_seed=Seed.derive("%032x"%(i+101),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie
		if scene==null:pilot.free();store.free();return null
		await quiet(scene)
		var before:Dictionary=store.profile.duplicate(true)
		var contacts:=[0]
		scene._range.equipment_collected.connect(func(key:StringName,_label:String):
			if String(key)==id:
				check(not id in store.profile.owned_modules and scene.run.pending_unlocks.has(key),"Actual physical recovery pending, not owned")
				contacts[0]+=1)
		if route==target_route:store.save_path=path+"/missing"
		var row:Dictionary=pilot.play_row(scene,i%2==1,scene.run.primary_tier,"careful",26000,false,false,false,false)
		if route==target_route:
			check(contacts[0]==1 and scene.run.pending_unlocks.has(StringName(id)) and not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile==before,"Actual Core recovery and frozen failed bank")
			store.save_path=path
			scene.get_node("%SaveRetry").pressed.emit()
			retry_saved=scene._victory_saved and store.profile.owned_modules.count(id)==1
			check(retry_saved,"Actual atomic Retry Save banks moved recovery exactly once")
		check(row.clear and scene._victory_saved and row.seconds>=120 and pilot.failures==0,"Actual current Core route clear "+route)
		if not scene._victory_saved:pilot.free();store.free();return null
		route_rows.append({"route":route,"banked":scene._victory_saved,"seconds":row.seconds})
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit();await scene_changed
	pilot.free()
	var cold:=Store.new();cold.save_path=path
	check(cold.load_profile()==OK and cold.profile==store.profile and cold.profile.owned_modules.count(id)==1,"Cold reopen exact genuine Core ownership")
	cold.free()
	check(live.profile==untouched and not acquired_normal.attest_live_completion(store).is_empty() and retry_saved,"Actual contiguous Normal witness and isolated acquired primary")
	acquisition={"routes":route_rows,"source":target_route,"banked":true,"save_retry":retry_saved,"owned":store.profile.owned_modules.count(id)}
	return store

## Long-hold collision micro fixture: original Needle graphics, radius,
## behavior and actual WaveDirector damage path, with larger test-only
## HP to observe the fractional ramp over multiple seconds.
func beam_actor(scene:Sortie,center:Vector2,serial_override:=-1)->Director.LiveEnemy:
	var definition:EnemyDefinition
	for d in Library.Source.enemies:
		if d.id==&"needle":definition=d.duplicate();break
	definition.health=1000
	var spawn:=SpawnEvent.new();spawn.id=StringName("x06_target:%d"%beam_serial)
	var route:=FlightRoute.new();route.points=PackedVector2Array([center])
	var target:=Director.LiveEnemy.new(beam_serial if serial_override<0 else serial_override,spawn,definition,route,false,0.0)
	beam_serial+=1
	scene._waves.live_enemies.append(target)
	return target

func clear_beam(scene:Sortie)->void:
	scene._waves.live_enemies.clear()
	scene._waves.mines.clear()
	scene._reset_beam()
	scene._terminal=null

func beam_steps(scene:Sortie,tier:int,count:int,muzzle:=MUZZLE)->void:
	scene.run.primary_tier=tier
	for i in count:scene._advance_beam(STEP,muzzle,BOUNDS)

func beam_gap(scene:Sortie,tier:int,misses:int)->Dictionary:
	clear_beam(scene)
	var target:=beam_actor(scene,Vector2(360,650))
	beam_steps(scene,tier,40)
	var old_hp:=target.health
	var old_time:=scene._beam_time
	beam_steps(scene,tier,misses,Transform2D(0.0,Vector2(400,800)))
	var gap_preserved:=scene._beam_enemy==target
	var damage_free:=target.health==old_hp and scene._beam_damage==0.0
	var gap:=scene._beam_expert_gap
	beam_steps(scene,tier,1)
	var result:={"tier":tier,"misses":misses,"preserved":gap_preserved,"no_damage":damage_free,"gap_seconds":snappedf(gap,0.000001),"before_time":snappedf(old_time,0.000001),"reacquired_time":snappedf(scene._beam_time,0.000001),"reacquired":scene._beam_enemy==target,"first_return_damage":old_hp-target.health}
	check(damage_free and result.reacquired,"No gap damage or fractional bank; actual ray reacquires")
	return result

func beam_terminal_hold(scene:Sortie,tier:int,gap_at:=-1)->Dictionary:
	clear_beam(scene)
	var boss:=BastionScene.instantiate()
	boss.hp[0]=500 # isolated high-HP contact control, not a balance change
	for i in 200:boss.advance_pattern(STEP)
	scene._terminal=boss
	scene.run.primary_tier=tier
	var hit_ticks:=[]
	var prev:int=boss.hp[0]
	for tick in 84:
		boss.advance_pattern(STEP)
		var muzzle:=Transform2D(0.0,Vector2(420,800)) if tick==gap_at else MUZZLE
		scene._advance_beam(STEP,muzzle,BOUNDS)
		if boss.hp[0]!=prev:
			hit_ticks.append([tick,prev-boss.hp[0]])
			prev=boss.hp[0]
	var result:={"tier":tier,"gap_at":gap_at,"damage":500-boss.hp[0],"hp":boss.hp.duplicate(),"hits":hit_ticks,"fraction":snappedf(scene._beam_damage,0.000001),"focus_blocked":scene._beam_expert_focus_blocked}
	scene._terminal=null;boss.free()
	return result

func verify_beam_micro()->void:
	var scene:=BeamFixture.instantiate() as Sortie
	root.add_child(scene)
	await quiet(scene)
	check(scene.run.uses_core_rules() and scene._threadbeam_profile_enabled and scene.run.primary_tier_cap==10,"Actual C09 fixture")
	Input.action_press(scene.control_action(&"primary_fire"))
	scene.run.primary_tier=15
	scene._advance_beam(STEP,MUZZLE,BOUNDS)
	check(not scene._beam_visible,"Unarmed actual beam upper rank fails closed")
	scene._expert_threadbeam_enabled=true # isolated internal contact harness only
	scene.run.primary_tier_cap=15
	var stream:=[]
	for tier in range(10,16):
		clear_beam(scene)
		var target:=beam_actor(scene,Vector2(360,650));var farther:=beam_actor(scene,Vector2(360,600))
		beam_steps(scene,tier,40)
		var before:=target.health
		beam_steps(scene,tier,120)
		var sustained:=before-target.health
		check(sustained in [96,97] and farther.health==1000,"Actual bounded ordinary output and nearest target only")
		stream.append({"tier":tier,"ordinary_damage":1000-target.health,"sustained_two_seconds":sustained,"farther_damage":1000-farther.health})
	var gap10:=beam_gap(scene,10,2)
	var gap11:=beam_gap(scene,11,2)
	var gap11_expire:=beam_gap(scene,11,3)
	var gap14:=beam_gap(scene,14,3)
	var gap14_expire:=beam_gap(scene,14,4)
	check(gap10.preserved and gap10.reacquired_time < gap10.before_time and gap11.preserved and is_equal_approx(gap11.reacquired_time,0.4) and not gap11_expire.preserved and gap14.preserved and is_equal_approx(gap14.reacquired_time,0.4) and not gap14_expire.preserved,"Actual Normal partial lock, Expert two/three tick full lock and hard expiry")
	clear_beam(scene)
	var target:=beam_actor(scene,Vector2(360,800-750))
	beam_steps(scene,11,1)
	var reach11:=scene._beam_enemy==target
	beam_steps(scene,12,1)
	var reach12:=scene._beam_enemy==target
	check(not reach11 and reach12,"True ray endpoint extends from736 to740 against original radius13 disk")
	clear_beam(scene)
	target=beam_actor(scene,MUZZLE.origin+Vector2.UP.rotated(deg_to_rad(36.0))*20.0)
	beam_steps(scene,11,1)
	var angle11:=scene._beam_enemy==target
	beam_steps(scene,12,1)
	var angle12:=scene._beam_enemy==target
	check(angle11 and not angle12,"Actual disk edge within37 but outside35 degrees rejects hit, not aim assist")
	var holds:=[]
	for tier in range(10,16):holds.append(beam_terminal_hold(scene,tier))
	var gap_hold:=beam_terminal_hold(scene,15,37)
	var earlier12:=0;var earlier13:=0
	for hit in holds[2].hits:
		if hit[0]<=39:earlier12+=hit[1]
	for hit in holds[3].hits:
		if hit[0]<=39:earlier13+=hit[1]
	check(earlier12==23 and earlier13==24 and holds[3].damage==holds[2].damage and holds[5].damage>holds[4].damage and holds.all(func(row):return row.hp.slice(1,4)==[3,3,3]),"Actual bounded terminal focus changes integer contact timing, and T15 total, preserving other parts")
	check(gap_hold.focus_blocked and gap_hold.damage<holds[5].damage,"Actual aim gap cancels remaining terminal focus; no rearming from grace")
	# No identity transfer, no repeated micro-miss exploit, no non-damageable
	# target or new terminal sharing a prior ramp.
	clear_beam(scene);target=beam_actor(scene,Vector2(360,650))
	beam_steps(scene,15,40)
	beam_steps(scene,15,1,Transform2D(0.0,Vector2(400,800)))
	scene._waves.live_enemies.erase(target)
	var replacement:=beam_actor(scene,Vector2(360,650),target.serial)
	beam_steps(scene,15,1)
	check(scene._beam_enemy==replacement and scene._beam_time==STEP and replacement.health==1000,"New object with same serial cannot inherit mature lock")
	beam_steps(scene,15,40)
	beam_steps(scene,15,1,Transform2D(0.0,Vector2(400,800)))
	beam_steps(scene,15,1)
	beam_steps(scene,15,1,Transform2D(0.0,Vector2(400,800)))
	check(scene._beam_enemy==null and scene._beam_time==0.0,"One contact after grace is insufficient to rearm grace")
	clear_beam(scene);target=beam_actor(scene,Vector2(360,650))
	beam_steps(scene,15,40);target.visibility=0.5
	beam_steps(scene,15,1)
	check(scene._beam_enemy==null and scene._beam_time==0.0,"Hidden target hard-resets")
	clear_beam(scene)
	var boss:=BastionScene.instantiate();boss.hp[0]=500
	for i in 200:boss.advance_pattern(STEP)
	scene._terminal=boss;beam_steps(scene,15,40)
	beam_steps(scene,15,1,Transform2D(0.0,Vector2(452,800)))
	check(scene._beam_part==2 and scene._beam_time==STEP,"Other actual exposed part cannot inherit old core")
	scene._terminal=null;boss.free()
	clear_beam(scene)
	boss=BastionScene.instantiate();boss.hp[0]=500
	for i in 315:boss.advance_pattern(STEP)
	scene._terminal=boss;beam_steps(scene,15,10)
	for i in 30:boss.advance_pattern(STEP)
	beam_steps(scene,15,1)
	check(scene._beam_part==-1 and scene._beam_time==0.0,"Actual natural closing of terminal ends lock even under grace")
	scene._terminal=null;boss.free()
	clear_beam(scene)
	var first_boss:=BastionScene.instantiate();first_boss.hp[0]=500
	var another_boss:=BastionScene.instantiate();another_boss.hp[0]=500
	for i in 200:first_boss.advance_pattern(STEP);another_boss.advance_pattern(STEP)
	scene._terminal=first_boss;beam_steps(scene,15,40)
	scene._terminal=another_boss;beam_steps(scene,15,1)
	check(scene._beam_terminal==another_boss and scene._beam_part==0 and scene._beam_time==STEP and another_boss.hp[0]==500,"New real terminal instance sharing part index cannot inherit lock")
	scene._range.marked_target=another_boss;scene._range.marked_part=2;scene._range.mark_until=scene.run.elapsed_time+2.0
	beam_steps(scene,15,10)
	check(scene._range.marked_target==another_boss and scene._range.marked_part==2 and another_boss.hp[2]==3,"Actual core contact cannot spend or spill a different part mark")
	scene._range.clear_mark();scene._terminal=null;first_boss.free();another_boss.free()
	# Toggle release while beam stays logically active is not a break;
	# stopping the toggle and focus fresh-input clear the actual lock.
	clear_beam(scene);target=beam_actor(scene,Vector2(360,650))
	var primary:=scene.control_action(&"primary_fire")
	Input.action_release(primary);scene._cannon.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=primary;press.pressed=true
	var release:=InputEventAction.new();release.action=primary;release.pressed=false
	Input.action_press(primary);scene._cannon.observe_primary_input(press);beam_steps(scene,15,20)
	var held_time:=scene._beam_time
	Input.action_release(primary);scene._cannon.observe_primary_input(release);beam_steps(scene,15,10)
	check(scene._beam_time>held_time and scene._beam_enemy==target,"Physically released Toggle-on beam retains actual continuous contact")
	Input.action_press(primary);scene._cannon.observe_primary_input(press);beam_steps(scene,15,1)
	check(not scene._beam_visible and scene._beam_time==0.0,"Actual Toggle off stops and resets beam")
	Input.action_release(primary);scene._cannon.observe_primary_input(release);scene._cannon.set_fire_mode("Hold")
	Input.action_press(primary);beam_steps(scene,15,35)
	scene._notification(Node.NOTIFICATION_PAUSED);beam_steps(scene,15,1)
	check(not scene._beam_visible and scene._beam_time==0.0 and scene._beam_expert_continuous==0.0,"Actual fresh-input pause reset rejects held beam")
	Input.action_release(primary);beam_steps(scene,15,1);Input.action_press(primary)
	clear_beam(scene);target=beam_actor(scene,Vector2(360,650))
	var mine:=Director.Mine.new();mine.origin=Vector2(360,610);mine.spawn=target.spawn
	scene._waves.mines.append(mine);beam_steps(scene,15,40)
	check(mine in scene._waves.mines and scene._beam_enemy==target,"Farther arming mine cannot steal nearer beam target")
	mine.origin=Vector2(360,740)
	var hp:=target.health;var score:=scene.run.score
	beam_steps(scene,15,1)
	check(mine not in scene._waves.mines and target.health==hp and scene.run.score==score and scene._beam_time==0.0 and scene._beam_damage==0.0,"Nearer arming mine actually defuses, no score or same-step damage, hard reset")
	mine.active=true;mine.active_at=-1.0;mine.ends_at=100.0
	scene._waves.mines.append(mine);beam_steps(scene,15,1)
	check(mine in scene._waves.mines and scene._beam_enemy==target and scene._beam_time==STEP,"Active mine does not intercept and remains hazard")
	# Actual accepted mine hazard via normal sortie step, not synthetic
	# damage. The beam cannot clear an active source.
	mine.origin=scene._ship.position;mine.spawn.mine_width=64.0
	scene.run.primary_tier=15;scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
	scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and mine in scene._waves.mines,"Actual active mine still contacts ship under Expert beam")
	Input.action_release(scene.control_action(&"primary_fire"))
	scene._advance_beam(STEP,MUZZLE,BOUNDS)
	check(not scene._beam_visible and scene._beam_time==0.0 and scene._beam_expert_gap==0.0,"Physical beam-off resets all lock state")
	clear_beam(scene);scene._range.clear_mark()
	scene.queue_free();await process_frame
	print("X06 micro ",JSON.stringify({"stream":stream,"gap10":gap10,"gap11":gap11,"gap11_expire":gap11_expire,"gap14":gap14,"gap14_expire":gap14_expire,"reach11":reach11,"reach12":reach12,"angle11":angle11,"angle12":angle12,"holds":holds,"pulse12_through_tick39":earlier12,"pulse13_through_tick39":earlier13,"gap_hold":gap_hold}))

func mount_beam(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,"threadbeam",root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Threadbeam-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE;scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Threadbeam control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	await quiet(scene)
	check(scene._expert_threadbeam_enabled and scene._threadbeam_profile_enabled and not scene._cannon.deep_profile_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.THREADBEAM_DIAGNOSTIC,"Actual beam-only cap15 with distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	await verify_beam_micro()
	if "--micro-only" in OS.get_cmdline_user_args():quit(int(failures>0));return
	var store:=await earn_core_module("threadbeam")
	print("X06 acquisition ",JSON.stringify(acquisition))
	if store==null:quit(1);return
	var auth:=acquired_normal
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
	var pulse:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(pulse.ok and Expert.from_completed_normal(store,auth,pulse.fit,"threadbeam")==null,"Threadbeam scope cannot arm Pulse")
	draft.gear.primary="threadbeam"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and Expert.from_completed_normal(store,auth,selected.fit,true)==null,"Pulse named scope cannot arm Threadbeam")
	check(Expert.from_completed_normal(store,auth,selected.fit,"crossline_cannon")==null and Expert.from_completed_normal(store,auth,selected.fit,false,"%032x"%0)==null,"Unsupported/ordinary scope cannot arm future rank or diagnostic seed")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:
		normal_scene._core_bindings.release();normal_scene._core_bindings=null
	live.profile.settings["UI scale"]=175;live.profile.settings["High contrast"]=true;live.profile.settings["Reduced flash"]=true
	root.get_node("Access").apply()
	var roots:=roots_for_control()
	check(roots.size()==2,"Two exact private T10 offer diagnostic roots")
	for tier in range(10,16):
		for mouse in [false,true]:
			var scene:=await mount_beam(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier;scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertBeam.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert beam rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true)
			row["unbanked"]=scene.expert_diagnostic_completed();row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Real armed beam victory never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free();await process_frame
	var scene:=await mount_beam(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15
	Input.action_press(scene.control_action(&"primary_fire"))
	for i in 180:
		if not scene._waves.live_enemies.is_empty():steer(scene,scene._waves.live_enemies.front().position.x,true)
		scene._physics_process(STEP)
		if scene._beam_profile_rank==15:break
	check(scene._beam_profile_rank==15,"Actual real beam acquires source before rank loss")
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN);scene._physics_process(STEP)
	check(scene.run.primary_tier==14,"Actual accepted damage loses one beam rank")
	scene._physics_process(STEP)
	check(scene._beam_profile_rank in [0,14] and scene._beam_expert_continuous<=STEP+0.000001 and scene._beam_damage<1.0,"Actual next rank step resets previous lock/fraction")
	Input.action_release(scene.control_action(&"primary_fire"))
	var attempt:=scene.expert_foundation_attempt()
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	check(scene.run.primary_tier==10 and scene.run.passive_shields==0 and scene._beam_time==0.0 and scene._beam_expert_gap==0.0 and scene.expert_foundation_attempt().receipt!=attempt.receipt and scene.expert_foundation_attempt().seed.enemy!=attempt.seed.enemy and scene.expert_foundation_attempt().seed.loot!=attempt.seed.loot and scene.expert_foundation_attempt().origin==attempt.origin,"Actual armed Retry resets lock and independently rerolls streams")
	live.profile.settings=untouched.settings.duplicate(true);root.get_node("Access").apply()
	check(store.profile==original and live.profile==untouched,"No technical diagnostic record, Normal or ordinary autoload mutation")
	scene.queue_free();await process_frame
	normal_scene.queue_free();await process_frame
	store.free()
	print("X06 actual flights ",JSON.stringify(flight_rows))
	print("X06 Expert Threadbeam ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
