extends "x04_expert_warden_smoke.gd"

const ExpertFlare := preload("res://shared/expert_flare_profile.gd")

func flare_sample(tier:int,release_at:=-1,release_ticks:=12,total:=300,x:=360.0)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true;gun.flare_profile_enabled=true;gun.expert_flare_enabled=tier>10;gun.module_id=ExpertFlare.MODULE
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var last_count:=0
	for tick in total:
		if release_at>=0 and tick>=release_at and tick<release_at+release_ticks:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,Transform2D(0.0,Vector2(x,800)),BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if not seen.has(shot):
				seen[shot]=true
				var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
				var split:=shot.split_remaining+shot.profile_speed*STEP if shot.split_remaining>=0 else -1.0
				emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,"origin":origin,"heading":snappedf(rad_to_deg(Vector2.UP.angle_to(shot.direction)),0.001),"split":split,"split_angle":snappedf(rad_to_deg(shot.split_angle),0.001),"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload})
		last_count=gun._profile_index
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":last_count}

func parent_shot(sample:Dictionary,index:int)->Dictionary:
	for row in sample.rows:
		if row.volley==index and row.split>=0:return row
	return {}

## Matched original Needle body sizes; both flanks really move and
## each child is tested through the same actual collision callback.
func fork_pair(row:Dictionary,blocker:=false)->Dictionary:
	if row.is_empty():return {}
	var source:=CombatEncounter.new();source.id=&"x05_pair_contact"
	var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear]
	for definition in Library.Source.enemies:
		if definition.id==&"needle":source.enemies.append(definition)
	for i in (3 if blocker else 2):
		var route:=FlightRoute.new();route.id=StringName("path_%d"%i)
		var origin:=Vector2([337.0,383.0,360.0][i],560 if i<2 else 740)
		var velocity:=Vector2([-20.0,20.0,0.0][i],0)
		route.points=PackedVector2Array([origin,origin+velocity*3])
		route.travel_seconds=3.0
		source.routes.append(route)
		var actor:=SpawnEvent.new();actor.id=StringName(["left","right","blocker"][i])
		actor.enemy_id=&"needle";actor.route_id=route.id;actor.attack_at_seconds=4.0;actor.dive_seconds=2.0
		wave.spawns.append(actor)
	source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC)
	check(director.validation_errors.is_empty(),"Matched moving pair real source validates")
	director.reset();director.advance(0.0)
	var state:=Run.new();state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3);state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var original:Stream.Shot=row.shot
	var shot:=Stream.Shot.new(row.origin,original.direction)
	shot.profile_speed=row.speed;shot.profile_range=row.range;shot.profile_payload=original.profile_payload;shot.profile_pierces=original.profile_pierces;shot.split_remaining=row.split;shot.split_angle=original.split_angle;shot.launch_tier=row.tier
	var shots:Array[Stream.Shot]=[shot]
	var hits:=[]
	var tick_ref:=[0]
	var hit_child:=[false]
	var max_live:=1
	var on_hit:=func(id:StringName):hits.append([String(id),tick_ref[0],hit_child[0]])
	range_node.primary_enemy_damage.connect(on_hit)
	var callback:=func(current:Stream.Shot,from:Vector2,to:Vector2):
		hit_child[0]=current!=shot
		return range_node.hit_profiled(current,from,to)
	for tick in range(row.tick,150):
		tick_ref[0]=tick;director.advance(float(tick)*STEP)
		Stream.advance_profiled(shots,STEP,BOUNDS,callback)
		max_live=maxi(max_live,shots.size())
		if shots.is_empty():break
	range_node.primary_enemy_damage.disconnect(on_hit)
	return {"tier":row.tier,"split":snappedf(row.split,0.001),"angle":row.split_angle,"hits":hits,"peak_live":max_live,"blocker":blocker}

func terminal_fork(row:Dictionary,age_ticks:int)->Dictionary:
	var boss:=BastionScene.instantiate()
	var source:=CombatEncounter.new();source.id=&"x05_bastion_contact"
	var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear];source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC);director.reset()
	var state:=Run.new();state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3);state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var original:Stream.Shot=row.shot
	var shot:=Stream.Shot.new(row.origin,original.direction)
	shot.profile_speed=row.speed;shot.profile_range=row.range;shot.profile_payload=original.profile_payload;shot.profile_pierces=original.profile_pierces
	shot.split_remaining=row.split;shot.split_angle=original.split_angle;shot.launch_tier=row.tier
	var shots:Array[Stream.Shot]=[shot]
	var hits:=[]
	var tick_ref:=[0]
	var hit_child:=[false]
	var on_hit:=func(part:int,_destroyed:bool):hits.append([part,tick_ref[0],hit_child[0]])
	boss.actual_part_damage.connect(on_hit)
	var callback:=func(current:Stream.Shot,from:Vector2,to:Vector2):
		hit_child[0]=current!=shot
		return range_node.hit_profiled(current,from,to,boss)
	for i in age_ticks:boss.advance_pattern(STEP)
	for tick in range(row.tick+150):
		tick_ref[0]=tick;boss.advance_pattern(STEP)
		if tick<row.tick:continue
		Stream.advance_profiled(shots,STEP,BOUNDS,callback)
		if shots.is_empty():break
	var result:={"tier":row.tier,"age_ticks":age_ticks,"x":row.origin.x,"hits":hits,"hp":boss.hp.duplicate()}
	boss.actual_part_damage.disconnect(on_hit);boss.free()
	return result

func fork_substep_contacts()->void:
	for case in [0,1,2,3]:
		var offset:float=[0.0,-2.0,2.0,0.0][case]
		var source:=CombatEncounter.new();source.id=&"x05_substep_contact"
		var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
		var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear]
		for definition in Library.Source.enemies:
			if definition.id==&"needle":source.enemies.append(definition)
		var route:=FlightRoute.new();route.id=&"path"
		var origin:=Vector2(360.0+14.5+offset+45.0,596.0)
		if case==3:route.points=PackedVector2Array([Vector2(374,588)])
		else:route.points=PackedVector2Array([origin,origin+Vector2(-360,0)])
		route.travel_seconds=2.0;source.routes=[route]
		var spawn:=SpawnEvent.new();spawn.id=&"crossing";spawn.enemy_id=&"needle";spawn.route_id=route.id;spawn.attack_at_seconds=4.0;spawn.dive_seconds=2.0
		wave.spawns=[spawn];source.waves=[wave]
		var director:=Director.new(source,Field.CLASSIC)
		check(director.validation_errors.is_empty(),"Real Needle source validates")
		director.reset();director.advance(0.0)
		var state:=Run.new();state.reset(4)
		var range_node:=PickupRange.new(state,director)
		var gun:=Cannon.new();gun.deep_profile_enabled=true;gun.flare_profile_enabled=true;gun.module_id=ExpertFlare.MODULE
		var actor=director.live_enemies[0];var hp:int=actor.health
		Input.action_press(&"primary_fire")
		for tick in range(1,16):
			director.advance(tick*STEP)
			gun.advance(STEP,MUZZLE,BOUNDS,Callable(),4,range_node.hit_profiled)
			Input.action_release(&"primary_fire")
		check(gun.pulses.size()==1 and absf(gun.pulses[0].split_remaining-8.0)<0.001 and actor.health==hp and actor.radius==13.0,"Actual single parent advances 200px to 8px before fork")
		if gun.pulses.size()!=1:continue
		director.advance(16*STEP)
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),4,range_node.hit_profiled)
		var wanted_hp:=hp-(1 if case in [1,3] else 0)
		var wanted_children:=0 if case==1 else (1 if case==3 else 2)
		print("FLARE FORK CONTACT case=",case," hp=",actor.health," expected=",wanted_hp," children=",gun.pulses.size()," expected_children=",wanted_children)
		check(actor.health==wanted_hp and gun.pulses.size()==wanted_children,"Actual timed fork body contact case %d, HP %d vs %d, children %d vs %d"%[case,actor.health,wanted_hp,gun.pulses.size(),wanted_children])

func verify_flare_micro()->void:
	fork_substep_contacts()
	var samples:={}
	for tier in range(10,16):
		var sample:=flare_sample(tier);samples[tier]=sample
		check(sample.launches>0 and sample.rows.all(func(r):return r.tier==tier and r.payload==1 and r.shot.profile_pierces==0),"Actual one-payload immutable Flare snapshots")
		var parents:int=sample.rows.filter(func(r):return r.split>=0).size()
		check(parents==sample.volleys,"Exactly one actual parent each volley")
		micro_rows.append({"tier":tier,"parents":parents,"launches":sample.launches,"peak":sample.peak,"volleys":sample.volleys})
		if tier>10:check(sample.volleys==samples[10].volleys and sample.launches<=ceili(samples[10].launches*1.1) and sample.peak<=ceili(samples[10].peak*1.1),"Actual bounded same-cadence single parent/fork engineering load")
	var pair10:=fork_pair(parent_shot(samples[10],1))
	var pair11:=fork_pair(parent_shot(samples[11],1))
	check(pair10.hits.is_empty() and pair11.hits.size()==2 and pair11.hits.all(func(h):return h[2]),"Actual earlier fork hits both moving outer edges")
	var blocked:=fork_pair(parent_shot(samples[11],1),true)
	check(blocked.hits.size()==1 and blocked.hits[0][0]=="blocker" and not blocked.hits[0][2] and blocked.peak_live==1,"Actual early blocker stops single parent before any children")
	var far11:=fan_contact(parent_shot(samples[11],2),Vector2(460,320))
	var far12:=fan_contact(parent_shot(samples[12],2),Vector2(460,320))
	check(far11.hits.is_empty() and far12.hits.size()==1 and far12.hits[0][2],"Actual alternating far wider fork reaches edge")
	var ret12:=flare_sample(12,1,12,100)
	var ret13:=flare_sample(13,1,12,100)
	var short:=flare_sample(13,1,11,100)
	var reentry12:=fan_contact(parent_shot(ret12,2),Vector2(383,600))
	var reentry13:=fan_contact(parent_shot(ret13,2),Vector2(383,600))
	check(reentry12.hits.is_empty() and reentry13.hits.size()==1 and reentry13.hits[0][2],"Actual short re-entry fork intercepts near flank")
	check(parent_shot(short,2).split==240 and parent_shot(ret13,2).split==144 and parent_shot(ret13,3).split==160,"True .20s release re-arms only first actual parent, original phase continues")
	var narrow13:=fan_contact(parent_shot(samples[13],4),Vector2(397,400))
	var narrow14:=fan_contact(parent_shot(samples[14],4),Vector2(397,400))
	check(narrow13.hits.is_empty() and narrow14.hits.size()==1 and narrow14.hits[0][2],"Actual deeper narrower fork catches alternate inward crossing")
	var wide14:=fan_contact(parent_shot(samples[14],9),Vector2(405,540))
	var wide15:=fan_contact(parent_shot(samples[15],9),Vector2(405,540))
	check(wide14.hits.is_empty() and wide15.hits.size()==1 and wide15.hits[0][2],"Actual sustained wide short fork reaches alternate near flank")
	check(parent_shot(samples[15],9).split_angle==19 and parent_shot(samples[15],11).split_angle==12 and parent_shot(samples[15],12).split==256,"Actual one-shot commitment consumed, phase clock unchanged")
	var interrupted15:=flare_sample(15,1,12,180)
	check(parent_shot(interrupted15,7).split_angle==12 and parent_shot(interrupted15,9).split_angle==19,"Actual interrupted stream earns eight fresh accepted launches before wide signature")
	var release_late:=flare_sample(15,42,12,150)
	check(parent_shot(release_late,7).split_angle==12 and parent_shot(release_late,9).split_angle==12,"Interrupted cycle must earn eight fresh launches before wide signature")
	var off_axis:=parent_shot(flare_sample(11,-1,12,30,300),1)
	var sealed:=terminal_fork(off_axis,0)
	var open:=terminal_fork(off_axis,200)
	check(sealed.hp[0]==24 and open.hp[0]==23 and open.hits.any(func(h):return h[0]==0 and h[2]),"Actual already-forked off-axis child respects sealed core and accepts only exposed contact")
	# Shared real stream preserves original exact fork point and child
	# range/heading across an accepted rank change.
	var gun:=Cannon.new();gun.deep_profile_enabled=true;gun.flare_profile_enabled=true;gun.expert_flare_enabled=true;gun.module_id=ExpertFlare.MODULE
	for start_tier in [11,15]:
		gun.reset()
		Input.action_press(&"primary_fire");gun.advance(STEP,MUZZLE,BOUNDS,Callable(),start_tier)
		var parent:Stream.Shot=gun.pulses.front()
		var fork:=parent.position+parent.direction*parent.split_remaining
		var original_range:=parent.profile_range-parent.split_remaining
		var direction:=parent.direction
		Input.action_release(&"primary_fire")
		for i in 20:
			gun.advance(STEP,MUZZLE,BOUNDS,Callable(),start_tier-1)
			if parent not in gun.pulses:break
		check(gun.pulses.size()==2 and gun.pulses.all(func(c):return c.launch_tier==start_tier and c.split_remaining<0 and c.profile_payload==1 and c.position.distance_to(fork)<14.0 and absf(absf(rad_to_deg(direction.angle_to(c.direction)))-12.0)<0.001 and c.profile_range<=original_range+0.001 and c.profile_range>=original_range-14),"Actual old parent makes exactly two immutable children across rank loss")
	Input.action_press(&"primary_fire")
	for i in 45:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(gun._flare_streak>0,"Real continuous accepted parents count")
	gun.require_fresh_fire();gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(gun._flare_streak==0 and not gun._profile_has_fired,"Fresh focus cancels trained/re-entry state")
	Input.action_release(&"primary_fire")
	gun.reset();gun.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=&"primary_fire";press.pressed=true
	var release:=InputEventAction.new();release.action=&"primary_fire";release.pressed=false
	Input.action_press(&"primary_fire");gun.observe_primary_input(press);gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	Input.action_press(&"primary_fire");gun.observe_primary_input(press)
	for i in 15:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(gun._profile_idle==0.0 and gun._flare_streak==0,"Held Toggle-off doesn't qualify Flare physical release")
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	gun.reset();gun.set_fire_mode("Hold")
	var denied:=Cannon.new();denied.deep_profile_enabled=true;denied.flare_profile_enabled=true;denied.module_id=ExpertFlare.MODULE
	Input.action_press(&"primary_fire");denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Unarmed Flare upper rank denied")
	denied.expert_flare_enabled=true;denied.module_id="pulse_cannon";denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Wrong armed primary denied")
	Input.action_release(&"primary_fire")
	print("X05 micro ",JSON.stringify({"stream":micro_rows,"pair10":pair10,"pair11":pair11,"blocked":blocked,"far11":far11,"far12":far12,"reentry12":reentry12,"reentry13":reentry13,"narrow13":narrow13,"narrow14":narrow14,"wide14":wide14,"wide15":wide15,"sealed":sealed,"open":open}))

## The scripted pilot steers toward an actual fork lane; no in-game
## aim assistance. Use the next actual profile and source muzzle depth.
func flare_aim(scene:Sortie,point:Vector2)->float:
	var gun:=scene._cannon
	var tier:=scene.run.primary_tier
	var depth:=maxf(0.0,(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin.y-point.y)
	var index:=gun._profile_index+1 if gun._profile_tier==tier else 1
	var returning:=gun._profile_tier==tier and (gun._profile_reentry_armed or (gun._profile_has_fired and gun._profile_idle+0.000001>=ExpertFlare.REENTRY_SECONDS))
	var events:=ExpertFlare.volley(tier,index,returning,gun._flare_streak+1) if tier>10 else gun.DeepProfiles.Flare.volley(tier,index,returning)
	var shift:=0.0
	if not events.is_empty():shift=maxf(0.0,depth-float(events[0].split))*tan(float(events[0].split_angle))
	var left:=clampf(point.x-shift,LEFT,RIGHT)
	var right:=clampf(point.x+shift,LEFT,RIGHT)
	return left if absf(scene._ship.position.x-left)<absf(scene._ship.position.x-right) else right

func normal_flare_chain(store:Node)->Session:
	Route.open_normal_title(self,store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth:Session=current_scene._normal_campaign
	for i in Session.CHAIN.size():
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
		await scene_changed
		var scene:=current_scene as Sortie
		await quiet(scene)
		var row:Dictionary
		match i:
			0:row=guide(scene,false,3,false,false)
			1:row=fly_colony(scene,true,6,false,false)
			2:
				var draft:=Fit.current_draft(store);draft.gear.primary="flare_cannon"
				check(not Fit.inspect(store,Fit.ROUTE,draft,true).ok,"Unowned Flare fit denied before real S3 salvage")
				row=fly_crimson(scene,true,8,false,false,false)
				check(row.salvage=="flare_cannon" and row.boss_hp[1]>0 and "flare_cannon" in store.profile.owned_modules,"Actual preserved Veil emitter salvage bank, no inventory injection")
			3:row=fly_hive(scene,true,8,0,false,false,false)
			4:row=fly_horizon(scene,true,9,false,"interrupt","",false,false)
			5:row=fly_armada(scene,true,9,"signal","interrupt","natural",false,false)
		check(row.banked,"Actual Normal source "+Session.CHAIN[i])
		if not row.banked:return null
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
	return auth


func mount_flare(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,"flare_cannon",root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Flare-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE
	scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Flare control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	await quiet(scene)
	check(scene._cannon.expert_flare_enabled and not scene._cannon.expert_pulse_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.FLARE_DIAGNOSTIC,"Actual cap15 paired live control and distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_flare_micro()
	if "--micro-only" in OS.get_cmdline_user_args():quit(int(failures>0));return
	var store:=fresh("user://c16-probe/x05-auth.save")
	var auth:=await normal_flare_chain(store)
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator"
	draft.secondary_path="A"
	draft.utility_path="A"
	var pulse:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(pulse.ok and Expert.from_completed_normal(store,auth,pulse.fit,"flare_cannon")==null,"Flare scope cannot arm Pulse")
	draft.gear.primary="flare_cannon"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and Expert.from_completed_normal(store,auth,selected.fit,true)==null,"Pulse named scope cannot arm Flare")
	check(Expert.from_completed_normal(store,auth,selected.fit,"crossline_cannon")==null and Expert.from_completed_normal(store,auth,selected.fit,false,"%032x"%0)==null,"Unsupported/ordinary scope cannot arm future rank or diagnostic seed")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false)
	normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:
		normal_scene._core_bindings.release()
		normal_scene._core_bindings=null
	live.profile.settings["UI scale"]=175
	live.profile.settings["High contrast"]=true
	live.profile.settings["Reduced flash"]=true
	root.get_node("Access").apply()
	var roots:=roots_for_control()
	check(roots.size()==2,"Two exact private T10 offer diagnostic roots")
	for tier in range(10,16):
		for mouse in [false,true]:
			var scene:=await mount_flare(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier
			scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertFlare.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true,false,flare_aim)
			row["unbanked"]=scene.expert_diagnostic_completed()
			row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Real armed control victory is never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free()
			await process_frame
	var scene:=await mount_flare(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15
	Input.action_press(scene.control_action(&"primary_fire"))
	scene._physics_process(STEP)
	var shot:Stream.Shot=scene._cannon.pulses.front()
	var split:float=shot.split_remaining
	var direction:Vector2=shot.direction
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and shot.launch_tier==15 and shot.direction==direction and shot.split_remaining<split and shot.profile_payload==1,"Actual accepted rank loss retains old Flare parent snapshot")
	scene._physics_process(STEP)
	check(scene._cannon._profile_pending.is_empty() and scene._cannon._flare_streak==0,"Next actual rank step discards prior trained fork streak")
	Input.action_release(scene.control_action(&"primary_fire"))
	var attempt:=scene.expert_foundation_attempt()
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	check(scene.run.primary_tier==10 and scene.run.passive_shields==0 and scene.expert_foundation_attempt().receipt!=attempt.receipt and scene.expert_foundation_attempt().seed.enemy!=attempt.seed.enemy and scene.expert_foundation_attempt().seed.loot!=attempt.seed.loot and scene.expert_foundation_attempt().origin==attempt.origin,"Actual armed new Retry clears prior tier/streams")
	live.profile.settings=untouched.settings.duplicate(true)
	root.get_node("Access").apply()
	check(store.profile==original and live.profile==untouched,"No technical diagnostic record, normal or public profile mutation")
	scene.queue_free()
	await process_frame
	normal_scene.queue_free()
	await process_frame
	store.free()
	print("X05 actual flights ",JSON.stringify(flight_rows))
	print("X05 Expert Flare ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
