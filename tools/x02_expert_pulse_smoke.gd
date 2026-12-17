extends "x01_expert_foundation_smoke.gd"

const ExpertPulse := preload("res://shared/expert_pulse_profile.gd")
const Deep := preload("res://shared/deep_weapon_profiles.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const MUZZLE := Transform2D(0.0,Vector2(360,800))
const BOUNDS := Rect2(-2000,-2000,4000,4000)
var micro_rows:Array[Dictionary]=[]
var flight_rows:Array[Dictionary]=[]

func stream_sample(tier:int,release_after_first:=false,hold_ticks:=300,idle_ticks:=13)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.expert_pulse_enabled=tier>10
	gun.module_id="pulse_cannon"
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var last_count:=0
	for tick in hold_ticks:
		if release_after_first and tick>=1 and tick<idle_ticks+1:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if not seen.has(shot):
				seen[shot]=true
				emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,"x":snappedf(shot.position.x,0.001),"speed":shot.profile_speed,"pierce":shot.profile_pierces,"range":shot.profile_range,"tier":shot.launch_tier,"payload":shot.profile_payload})
		last_count=gun._profile_index
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":last_count}

func select_shot(sample:Dictionary,index:int,x:float,speed:float)->Dictionary:
	for row in sample.rows:
		if row.volley==index and row.x==x and row.speed==speed:return row
	return {}

## Controlled contact geometry uses actual authored Needle/Rook definitions,
## real WaveDirector live actors and WeaponRange hit resolution; not a new
## encounter or a claim of how long real enemies wait in play.
func contact_probe(row:Dictionary,required:=false,broad:=false)->Dictionary:
	if row.is_empty():return {}
	var source:=CombatEncounter.new()
	source.id=&"x02_contact_probe"
	var wave:=WaveDefinition.new()
	wave.id=&"contact"
	wave.clear_id=&"clear"
	var clear:=WaveClear.new()
	clear.id=&"clear"
	if required:clear.required_carriers=[&"near"]
	source.clear_conditions=[clear]
	for definition in Library.Source.enemies:
		if definition.id in [&"needle",&"rook"]:source.enemies.append(definition)
	for i in 2:
		var route:=FlightRoute.new()
		route.id=&"near_path" if i==0 else &"far_path"
		route.points=PackedVector2Array([Vector2(row.x,[500.0,380.0][i])])
		route.travel_seconds=0.0
		source.routes.append(route)
		var actor:=SpawnEvent.new()
		actor.id=&"near" if i==0 else &"far"
		actor.enemy_id=&"rook" if broad and i==0 else &"needle"
		actor.route_id=route.id
		actor.attack_at_seconds=1.6
		actor.dive_seconds=2.0
		wave.spawns.append(actor)
	source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC)
	check(director.validation_errors.is_empty(),"Actual controlled contact source validates: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return {}
	director.reset()
	director.advance(0.0)
	var state:=Run.new()
	state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3)
	state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var original:Stream.Shot=row.shot
	# Copy immutable launch attributes from the actual emitted projectile
	# to the controlled contact start, not a synthetic damage callback.
	var shot:=Stream.Shot.new(Vector2(row.x,800),original.direction)
	shot.profile_speed=original.profile_speed
	shot.profile_range=row.range+row.speed*STEP
	shot.profile_payload=original.profile_payload
	shot.profile_pierces=original.profile_pierces
	shot.launch_tier=original.launch_tier
	var shots:Array[Stream.Shot]=[shot]
	var hits:=[]
	var tick_ref:=[0]
	var on_hit:=func(id:StringName):hits.append([String(id),tick_ref[0]])
	range_node.primary_enemy_damage.connect(on_hit)
	for tick in 80:
		tick_ref[0]=tick+row.tick
		Stream.advance_profiled(shots,STEP,BOUNDS,range_node.hit_profiled)
		if shots.is_empty():break
	range_node.primary_enemy_damage.disconnect(on_hit)
	return {"tier":row.tier,"hit":hits,"required":required,"broad":broad,"remaining_pierce":shot.profile_pierces}

func verify_micro()->void:
	var rank9:=stream_sample(9)
	var added:=select_shot(rank9,4,363.0,920.0)
	var contact:=contact_probe(added)
	check(not added.is_empty() and not contact.get("hit",[]).is_empty() and select_shot(rank9,3,363.0,920.0).is_empty() and select_shot(rank9,4,367.0,800.0).is_empty(),"Tier 9 held aim repositions one inner shot into the center pair only on the fourth volley")
	var samples:={}
	for tier in range(10,16):
		var sample:=stream_sample(tier)
		samples[tier]=sample
		check(sample.launches>0 and sample.rows.all(func(r):return r.tier==tier and r.payload==1),"Actual high-rank launch snapshots")
		var result:={"tier":tier,"launches":sample.launches,"peak":sample.peak,"volleys":sample.volleys}
		micro_rows.append(result)
		if tier>10:
			check(sample.launches==samples[10].launches and sample.peak<=ceili(samples[10].peak*1.1) and sample.volleys==samples[10].volleys,"Bounded same cadence/count and live engineering budget")
	var t10:=select_shot(samples[10],3,360.0,800.0)
	var t11:=select_shot(samples[11],3,360.0,880.0)
	var tail10:=contact_probe(t10)
	var tail11:=contact_probe(t11)
	check(not tail10.is_empty() and not tail11.is_empty() and tail11.hit[0][1]<tail10.hit[0][1],"T11 actual same tail arrives sooner on real narrow contact")
	var lead11:=contact_probe(select_shot(samples[11],4,360.0,920.0))
	var lead12_row:=select_shot(samples[12],4,360.0,1000.0)
	var lead12:=contact_probe(lead12_row)
	var required:=contact_probe(lead12_row,true)
	var broad:=contact_probe(lead12_row,false,true)
	check(lead11.hit.size()==2 and lead12.hit.size()==2 and lead12.hit[0][1]<lead11.hit[0][1] and required.hit.size()==1 and broad.hit.size()==1,"T12 actual faster one-pierce lead remains restricted to eligible slender targets")
	var reopen12:=stream_sample(12,true,45)
	var reopen13:=stream_sample(13,true,45)
	var short:=stream_sample(13,true,45,10)
	var edge:=stream_sample(13,true,45,11)
	check(select_shot(short,2,363.0,920.0).is_empty() and not select_shot(edge,2,363.0,920.0).is_empty(),"Physical release shorter than .18s does not rearm; eleven 60Hz ticks do")
	var pair12:=select_shot(reopen12,2,363.0,920.0)
	var pair13:=select_shot(reopen13,2,363.0,920.0)
	var pair12_contact:=contact_probe(pair12)
	var pair13_contact:=contact_probe(pair13)
	check(not pair13.is_empty() and pair13.tick>pair12.tick and pair13_contact.hit[0][1]>pair12_contact.hit[0][1],"T13 actual physical-release pair follow-up contacts at distinct later window")
	var follow13:=select_shot(samples[13],6,367.0,800.0)
	var follow14:=select_shot(samples[14],6,367.0,800.0)
	var follow13_contact:=contact_probe(follow13)
	var follow14_contact:=contact_probe(follow14)
	check(follow14.tick>follow13.tick and follow14_contact.hit[0][1]>follow13_contact.hit[0][1],"T14 actual existing narrow follow-up later contact, no extra shot")
	var tail14:=contact_probe(select_shot(samples[14],6,360.0,880.0))
	var tail15:=contact_probe(select_shot(samples[15],6,360.0,880.0))
	check(tail15.hit[0][1]<tail14.hit[0][1],"T15 actual uninterrupted-cycle existing tail reaches target sooner")
	var interrupted14:=stream_sample(14,true,160)
	var interrupted15:=stream_sample(15,true,160)
	check(select_shot(interrupted14,6,360.0,880.0).tick==select_shot(interrupted15,6,360.0,880.0).tick and select_shot(interrupted15,9,360.0,880.0).tick<select_shot(interrupted14,9,360.0,880.0).tick,"Actual interrupted pattern cannot earn trained tail before six fresh volleys")
	check(select_shot(samples[14],12,353.0,800.0).tick>select_shot(samples[13],12,353.0,800.0).tick,"Actual alternate T14 narrow side")
	var denied:=Cannon.new()
	denied.deep_profile_enabled=true
	Input.action_press(&"primary_fire")
	denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Unarmed Pulse upper-rank fire fails closed")
	denied.expert_pulse_enabled=true
	denied.module_id="plasma_spreader"
	denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Pulse-only capability cannot fire unsupported wide upper rank")
	Input.action_release(&"primary_fire")
	# Snapshots, physical release qualification, fresh input and downgrade.
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.expert_pulse_enabled=true
	Input.action_press(&"primary_fire")
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	var shot:=gun.pulses[0]
	var speed:float=shot.profile_speed
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	check(shot.launch_tier==15 and shot.profile_speed==speed and gun._profile_pending.is_empty(),"Real new rank cancels pending, retains existing immutable launch")
	gun.require_fresh_fire()
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
	check(gun._expert_streak==0 and gun._profile_pending.is_empty(),"Fresh-input/focus resets trained cycle and pending")
	Input.action_release(&"primary_fire")
	# A physical held Toggle-off press is not a qualifying release.
	gun.reset();gun.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=&"primary_fire";press.pressed=true
	Input.action_press(&"primary_fire");gun.observe_primary_input(press);gun.advance(STEP,MUZZLE,BOUNDS,Callable(),13)
	Input.action_release(&"primary_fire")
	var release:=InputEventAction.new();release.action=&"primary_fire";release.pressed=false
	gun.observe_primary_input(release)
	Input.action_press(&"primary_fire");gun.observe_primary_input(press)
	for i in 15:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),13)
	check(gun._profile_idle==0.0 and gun._expert_streak==0,"Held Toggle-off doesn't qualify physical release")
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	gun.reset();gun.set_fire_mode("Hold")
	print("X02 micro ",JSON.stringify({"stream":micro_rows,"tail10":tail10,"tail11":tail11,"lead11":lead11,"lead12":lead12,"required":required,"broad":broad,"pair12":pair12_contact,"pair13":pair13_contact,"follow13":follow13_contact,"follow14":follow14_contact,"tail14":tail14,"tail15":tail15}))

func normal_chain(store:Node)->Session:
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
			2:row=fly_crimson(scene,true,8,false,false,false)
			3:row=fly_hive(scene,true,8,0,false,false,false)
			4:row=fly_horizon(scene,true,9,false,"interrupt","",false,false)
			5:row=fly_armada(scene,true,9,"signal","interrupt","natural",false,false)
		check(row.banked,"Actual Normal source "+Session.CHAIN[i])
		if not row.banked:return null
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
	return auth

func roots_for_control()->Array[String]:
	# Intentionally select a diagnostic root with an eligible original
	# physical source token at T10, not a production seed selection rule.
	var result:Array[String]=[]
	var expected:=Expert.prospective_recovery_profile() as Profile
	for i in 65536:
		var root_id:="%032x"%i
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var matches:=false
		for slot in Recovery.SLOTS:
			if slot[1]==0:
				var token:=expected.opportunity(slot[0])
				var chance:=Drop.base_chance(token.expected_rank_centi,10,15)
				if Drop.sample_uint32(seed.loot,slot[0])*Drop.SCALE<chance*Drop.UINT32_RANGE:matches=true
		if matches and result.size()<2:result.append(root_id)
		if result.size()==2:return result
	return result

func mount_armed(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,true,root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Pulse-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE
	scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Pulse control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	await quiet(scene)
	check(scene._cannon.expert_pulse_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.PULSE_DIAGNOSTIC,"Actual cap15 paired live control and distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_micro()
	var store:=fresh("user://c16-probe/x02-auth.save")
	var auth:=await normal_chain(store)
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator"
	draft.secondary_path="A"
	draft.utility_path="A"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and draft.gear.primary=="pulse_cannon","Actual owned approved Pulse fit")
	var other:=draft.duplicate(true)
	other.gear.primary="plasma_spreader"
	var other_fit:=Fit.inspect(store,Fit.ROUTE,other,true)
	check(other_fit.ok and Expert.from_completed_normal(store,auth,other_fit.fit,true)==null,"Unimplemented Spreader cap15 denied")
	check(Expert.from_completed_normal(store,auth,selected.fit,false,"%032x"%0)==null,"Selected banked X01 control cannot accept diagnostic root")
	# Keep the real Normal scene alive but disable processing and release its
	# bindings for each private unbanked armed control. No duplicate Normal
	# authority from cold saved data.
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
			var scene:=await mount_armed(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier
			scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertPulse.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true)
			row["unbanked"]=scene.expert_diagnostic_completed()
			row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and scene.get_node("%SaveRetry").visible==false and not scene.get_node("%NextSector").visible,"Real armed control victory is never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:
				check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free()
			await process_frame
	# Actual accepted downgrade in the real armed scene, old live projectile
	# remains immutable and subsequent new shots use the lower rank.
	var scene:=await mount_armed(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15
	Input.action_press(scene.control_action(&"primary_fire"))
	scene._physics_process(STEP)
	var shot:Stream.Shot=scene._cannon.pulses.front()
	var speed:float=shot.profile_speed
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and shot.launch_tier==15 and shot.profile_speed==speed,"Actual accepted rank loss retains old physical shot")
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
	print("X02 actual flights ",JSON.stringify(flight_rows))
	print("X02 Expert Pulse ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
