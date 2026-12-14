extends "x06_expert_threadbeam_smoke.gd"

const ExpertCrossline := preload("res://shared/expert_crossline_profile.gd")
const OrbitalRemixPilot := preload("k02_remix_smoke.gd")

func earn_legacy_crossline(path:String)->Node:
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var previous_path:String=live.save_path
	var context:=root.get_node("LaunchContext")
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	for file in [path,path+".bak"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	live.save_path=path
	check(live.load_profile()==OK and live.profile.sector_records.is_empty() and not context.available("orbital_defense_remix"),"Fresh isolated legacy profile has locked Orbital Remix")
	context.clear_field_choices()
	context.launch("orbital_defense");await scene_changed
	var scene:=current_scene as Sortie
	await quiet(scene)
	check(not scene.fixture_results and not scene.run.uses_core_rules() and legacy_orbital(scene),"Actual original Legacy Orbital bank")
	check(scene._victory_saved and context.available("orbital_defense_remix") and not "crossline_cannon" in live.profile.owned_modules,"Actual original bank opens Remix, but not Crossline")
	var original:={"route":"orbital_defense","banked":scene._victory_saved,"lives":scene.run.lives,"score":scene.run.score}
	if not scene._victory_saved:
		live.save_path=previous_path;live.profile=untouched
		return null
	context.launch("orbital_defense_remix");await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	var before:Dictionary=live.profile.duplicate(true)
	live.save_path=path+"/missing"
	var pilot:=OrbitalRemixPilot.new()
	await pilot.fly(scene,true,0,false,false)
	check(pilot.failures==0 and scene.run.pending_unlocks.has(&"crossline_cannon") and live.profile==before and not scene._victory_saved and scene.get_node("%SaveRetry").visible,"Actual marked Courier carrier and failed victory bank freeze pending Crossline")
	live.save_path=path;scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and live.profile.remix_records.has("orbital_defense_remix") and live.profile.owned_modules.count("crossline_cannon")==1,"Actual atomic Retry Save banks Crossline once")
	acquisition={"original":original,"remix":"orbital_defense_remix","banked":scene._victory_saved,"save_retry":scene._victory_saved,"carrier":scene.run.pending_unlocks.has(&"crossline_cannon"),"owned":live.profile.owned_modules.count("crossline_cannon"),"lives":scene.run.lives,"score":scene.run.score}
	var earned:Dictionary=live.profile.duplicate(true);pilot.free()
	live.save_path=previous_path;live.profile=untouched;root.get_node("Access").apply()
	var store:=Store.new();store.save_path=path
	check(store.load_profile()==OK and store.profile==earned and Session.isolated(store),"Cold-open exact actual acquired profile for new Normal origin")
	return store

func cross_sample(tier:int, release_at:=-1,release_ticks:=12,total:=300,width:=1.0,bias:=0.0)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true;gun.crossline_profile_enabled=true;gun.expert_crossline_enabled=tier>10;gun.module_id=ExpertCrossline.MODULE
	if width!=1.0:gun.own_pattern_width=func():return width
	if bias!=0.0:gun.own_motion_heading=func():return bias
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var last_count:=0
	var previews:=0
	var prev_side:=1
	for tick in total:
		if release_at>=0 and tick>=release_at and tick<release_at+release_ticks:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		var preview:=gun.expert_crossline_preview(tier)
		var heading:=gun.next_motion_axis(tier)
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if not seen.has(shot):
				seen[shot]=true
				var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
				var angle:=Vector2.UP.angle_to(shot.direction)
				var side:=int(signf(origin.x-MUZZLE.origin.x))
				check(side==-prev_side and gun.next_side==-side,"Actual single Crossline shot strictly alternates, next cue updates only on launch")
				prev_side=side
				if tier>10:
					check(preview.side==side and is_equal_approx(preview.angle,angle) and absf(preview.offset-(origin.x-MUZZLE.origin.x))<0.001 and is_equal_approx(heading,angle),"Actual exact upcoming lane preview matches launch including current transforms")
					previews+=1
				emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,"origin":origin,"heading":snappedf(rad_to_deg(angle),0.001),"split":-1.0,"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload,"side":side,"interval":preview.get("interval",0.110)})
		last_count=gun._profile_index
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":last_count,"previews":previews}

func cross_shot(sample:Dictionary,index:int)->Dictionary:
	for row in sample.rows:
		if row.volley==index:return row
	return {}

func verify_cross_micro()->void:
	var samples:={}
	for tier in range(10,16):
		var sample:=cross_sample(tier);samples[tier]=sample
		check(sample.launches==sample.volleys and sample.rows.all(func(r):return r.tier==tier and r.payload==1 and r.shot.profile_pierces==0 and r.heading!=0.0 and absf(r.origin.x-360)<=6.001),"One immutable alternating Crossline ray, no centered shot or pierce")
		micro_rows.append({"tier":tier,"launches":sample.launches,"peak":sample.peak,"volleys":sample.volleys,"previews":sample.previews})
		if tier>10:check(abs(sample.launches-samples[10].launches)<=1 and sample.peak<=ceili(samples[10].peak*1.1) and sample.previews==sample.launches,"Paired cadence bounded, every actual preview matched")
	var left10:=fan_contact(cross_shot(samples[10],7),Vector2(327,600))
	var left11:=fan_contact(cross_shot(samples[11],7),Vector2(327,600))
	var right10:=fan_contact(cross_shot(samples[10],8),Vector2(393,600))
	var right11:=fan_contact(cross_shot(samples[11],8),Vector2(393,600))
	check(left10.hits.is_empty() and right10.hits.is_empty() and left11.hits.size()==1 and right11.hits.size()==1,"Actual narrow pair catches both mirrored inner edges")
	var ordered11:=fan_contact(cross_shot(samples[11],8),Vector2(518,600),Vector2(-100,0))
	var ordered12:=fan_contact(cross_shot(samples[12],8),Vector2(518,600),Vector2(-100,0))
	check(ordered12.tick>ordered11.tick and ordered11.hits.is_empty() and ordered12.hits.size()==1,"Actual later ordered second ray catches moving crossing missed by T11")
	var ret12:=cross_sample(12,1,12,100)
	var ret13:=cross_sample(13,1,12,100)
	var short:=cross_sample(13,1,11,100)
	var close12:=fan_contact(cross_shot(ret12,2),Vector2(389,600))
	var close13:=fan_contact(cross_shot(ret13,2),Vector2(389,600))
	var opposite12:=fan_contact(cross_shot(ret12,3),Vector2(284,600))
	var opposite13:=fan_contact(cross_shot(ret13,3),Vector2(284,600))
	check(close12.hits.is_empty() and close13.hits.size()==1 and opposite12.hits.is_empty() and opposite13.hits.size()==1,"Actual close/wide opposite re-entry contacts")
	check(absf(cross_shot(short,2).heading)==17.0 and absf(cross_shot(ret13,2).heading)==6.0 and absf(cross_shot(ret13,3).heading)==18.0,"Eleven ticks don't qualify .20s; twelve do, opposite followup exactly once")
	var wide13:=fan_contact(cross_shot(samples[13],21),Vector2(327,600),Vector2.ZERO,300)
	var wide14:=fan_contact(cross_shot(samples[14],21),Vector2(327,600),Vector2.ZERO,300)
	var wide_right14:=fan_contact(cross_shot(samples[14],22),Vector2(393,600),Vector2.ZERO,300)
	check(wide13.hits.is_empty() and wide14.hits.size()==1 and wide_right14.hits.size()==1,"Actual every sixth wide-family pair chooses two closer flanks")
	var trained14:=fan_contact(cross_shot(samples[14],9),Vector2(327,600))
	var trained15:=fan_contact(cross_shot(samples[15],9),Vector2(327,600))
	check(trained14.hits.is_empty() and trained15.hits.size()==1 and absf(cross_shot(samples[15],10).heading)==17.0,"Actual eight preceding launches earn narrow then opposite wide once")
	var trained_fast:int=cross_shot(samples[15],10).tick-cross_shot(samples[15],9).tick
	var trained_slow:int=cross_shot(samples[15],11).tick-cross_shot(samples[15],10).tick
	check(trained_fast<trained_slow and absf(cross_shot(samples[15],9).interval+cross_shot(samples[15],10).interval-0.220)<0.000001,"Actual trained pair redistributes but does not compress total cadence")
	var interrupted:=cross_sample(15,1,12,150)
	check(absf(cross_shot(interrupted,9).heading)==17.0 and absf(cross_shot(interrupted,11).heading)==10.0,"Interrupted sequence must earn eight preceding actual launches again")
	# The entire supported angular family preserves a center gap at
	# working depth; actual matched collision against original Needle.
	var center_hits:=0
	for sample in samples.values():
		for row in sample.rows:
			if row.volley>24:break
			center_hits+=fan_contact(row,Vector2(360,600),Vector2.ZERO,350).hits.size()
	for row in ret13.rows:
		center_hits+=fan_contact(row,Vector2(360,600),Vector2.ZERO,350).hits.size()
	check(center_hits==0,"Actual fixed-muzzle center gap persists across normal and special lanes")
	var focused:=cross_sample(15,-1,12,160,0.86,0.0)
	var vectored:=cross_sample(15,-1,12,160,1.0,deg_to_rad(2.0))
	check(focused.previews==focused.launches and vectored.previews==vectored.launches and focused.launches>0 and vectored.launches>0,"Actual separately admitted Focus and Vector transformed previews match launches")
	check(absf(cross_shot(samples[12],7).interval+cross_shot(samples[12],8).interval-0.220)<0.000001,"Ordered paired cadence exactly retains two-shot time")
	var gun:=Cannon.new();gun.deep_profile_enabled=true;gun.crossline_profile_enabled=true;gun.expert_crossline_enabled=true;gun.module_id=ExpertCrossline.MODULE
	Input.action_press(&"primary_fire");gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	var shot:Stream.Shot=gun.pulses.front()
	var direction:=shot.direction
	var old_side:=gun.next_side
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	check(shot.launch_tier==15 and shot.direction==direction and gun.next_side==old_side and gun._crossline_followup.is_empty(),"Actual rank downgrade retains old ray and next side; no phase carry")
	for i in 12:
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
		if gun.next_side!=old_side:break
	check(gun.next_side==-old_side,"Next actual new-rank shot remains opposite")
	Input.action_release(&"primary_fire")
	for i in 12:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	Input.action_press(&"primary_fire")
	for i in 12:
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
		if gun._crossline_followup=="reentry":break
	check(gun._crossline_followup=="reentry","Actual physical re-entry reserves opposite followup")
	Input.action_release(&"primary_fire");gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	check(gun._crossline_followup.is_empty() and gun._crossline_streak==0,"Actual input break cancels unmatched wide followup")
	Input.action_press(&"primary_fire");gun.require_fresh_fire();gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	check(not gun._profile_has_fired and gun._crossline_followup.is_empty() and gun._crossline_streak==0,"Actual fresh focus clears phase without unintended shot")
	Input.action_release(&"primary_fire")
	gun.reset();gun.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=&"primary_fire";press.pressed=true
	var release:=InputEventAction.new();release.action=&"primary_fire";release.pressed=false
	Input.action_press(&"primary_fire");gun.observe_primary_input(press);gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	Input.action_press(&"primary_fire");gun.observe_primary_input(press)
	for i in 15:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(gun._profile_idle==0.0 and gun._crossline_streak==0 and gun._crossline_followup.is_empty(),"Held Toggle-off doesn't qualify Crossline physical release")
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	gun.reset();gun.set_fire_mode("Hold")
	var denied:=Cannon.new();denied.deep_profile_enabled=true;denied.crossline_profile_enabled=true;denied.module_id=ExpertCrossline.MODULE
	Input.action_press(&"primary_fire");denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Unarmed Crossline upper rank denied")
	denied.expert_crossline_enabled=true;denied.module_id="pulse_cannon";denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Wrong armed primary denied")
	Input.action_release(&"primary_fire")
	print("X07 micro ",JSON.stringify({"stream":micro_rows,"left10":left10,"left11":left11,"right10":right10,"right11":right11,"ordered11":ordered11,"ordered12":ordered12,"close12":close12,"close13":close13,"opposite12":opposite12,"opposite13":opposite13,"wide13":wide13,"wide14":wide14,"wide_right14":wide_right14,"trained14":trained14,"trained15":trained15,"trained_fast":trained_fast,"trained_slow":trained_slow,"center_hits":center_hits,"focused_previews":focused.previews,"vectored_previews":vectored.previews}))

## Scripted preboss and boss pilot chooses the nearer of two actual
## mirrored firing lanes. No automatic aim or center shot in game.
func crossline_aim(scene:Sortie,point:Vector2)->float:
	var gun:=scene._cannon
	var tier:=scene.run.primary_tier
	var depth:=maxf(0.0,(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin.y-point.y)
	var angle_degrees:=6.0+3.0*clampi(tier,1,3)
	var offset:=6.0
	if tier>10:
		var preview:=gun.expert_crossline_preview(tier)
		if not preview.is_empty():
			angle_degrees=absf(rad_to_deg(float(preview.angle)));offset=absf(preview.offset)
	elif tier>3:
		var index:=gun._profile_index+1 if gun._profile_tier==tier else 1
		var events:=gun.DeepProfiles.Crossline.volley(tier,index,false,gun.next_side)
		if not events.is_empty():angle_degrees=absf(rad_to_deg(float(events[0].angle)))
	var shift:=offset+depth*tan(deg_to_rad(angle_degrees))
	var left:=clampf(point.x-shift,LEFT,RIGHT);var right:=clampf(point.x+shift,LEFT,RIGHT)
	return left if absf(scene._ship.position.x-left)<absf(scene._ship.position.x-right) else right

func mount_crossline(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,"crossline_cannon",root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Crossline-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE;scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Crossline control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	check(scene._cannon.expert_crossline_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.CROSSLINE_DIAGNOSTIC,"Actual Crossline-only cap15 with distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_cross_micro()
	if "--micro-only" in OS.get_cmdline_user_args():quit(int(failures>0));return
	var store:=await earn_legacy_crossline("user://c16-probe/x07-acquired.save")
	print("X07 acquisition ",JSON.stringify(acquisition))
	if store==null:quit(1);return
	var auth:=await normal_chain(store)
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
	var pulse:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(pulse.ok and Expert.from_completed_normal(store,auth,pulse.fit,"crossline_cannon")==null,"Crossline scope cannot arm Pulse")
	draft.gear.primary="crossline_cannon"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and Expert.from_completed_normal(store,auth,selected.fit,true)==null,"Pulse named scope cannot arm Crossline")
	check(Expert.from_completed_normal(store,auth,selected.fit,"future_gun")==null and Expert.from_completed_normal(store,auth,selected.fit,false,"%032x"%0)==null,"Unsupported/ordinary scope cannot arm future rank or diagnostic seed")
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
			var scene:=await mount_crossline(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier;scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertCrossline.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert Crossline rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true,false,crossline_aim)
			row["unbanked"]=scene.expert_diagnostic_completed();row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Real armed Crossline victory never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free();await process_frame
	var scene:=await mount_crossline(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15;scene.run.loadout_changed.emit()
	var cue:Sprite2D=scene._fittings.get_node("Primary/Cue")
	var preview:=scene._cannon.expert_crossline_preview(15)
	check(cue.visible and cue.flip_h==(preview.side>0),"Actual rendered side cue matches upcoming candidate lane")
	Input.action_press(scene.control_action(&"primary_fire"));scene._physics_process(STEP)
	var shot:Stream.Shot=scene._cannon.pulses.front()
	var direction:=shot.direction;var next_side:=scene._cannon.next_side
	check(cue.visible and cue.flip_h==(next_side>0) and next_side==-preview.side and absf(Vector2.UP.angle_to(direction)-float(preview.angle))<0.000001,"Actual cue and emitted angled ray match, then indicate opposite")
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN);scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and shot.launch_tier==15 and shot.direction==direction,"Actual accepted rank loss preserves old ray")
	scene._physics_process(STEP)
	check(scene._cannon._crossline_followup.is_empty() and scene._cannon._crossline_streak==0 and scene._cannon.next_side==next_side,"Actual next-rank step resets signature, not alternating side")
	Input.action_release(scene.control_action(&"primary_fire"))
	var attempt:=scene.expert_foundation_attempt()
	scene.get_node("%RetryButton").pressed.emit();await quiet(scene)
	check(scene.run.primary_tier==10 and scene.run.passive_shields==0 and scene._cannon.next_side==-1 and scene.expert_foundation_attempt().receipt!=attempt.receipt and scene.expert_foundation_attempt().seed.enemy!=attempt.seed.enemy and scene.expert_foundation_attempt().seed.loot!=attempt.seed.loot and scene.expert_foundation_attempt().origin==attempt.origin,"Actual armed Retry resets side and independently rerolls streams")
	live.profile.settings=untouched.settings.duplicate(true);root.get_node("Access").apply()
	check(store.profile==original and live.profile==untouched,"No technical diagnostic record, Normal or ordinary autoload mutation")
	scene.queue_free();await process_frame;normal_scene.queue_free();await process_frame;store.free()
	print("X07 actual flights ",JSON.stringify(flight_rows))
	print("X07 Expert Crossline ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
