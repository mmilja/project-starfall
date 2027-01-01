extends "rc7_measured_c08_dense_frame_budget.gd"
## Actual dense replay fixed-step callback budget, optional local observer.
## Source, contact, reward, pose and HUD witnesses remain original.
const OBSERVER_PATH:="res://rc/c14_local_frame_observer.gd"
var observer:Script
func richer_state(scene:Sortie)->Dictionary:
	var s:=state(scene);var actors:Array=[];var mines:Array=[]
	for actor in scene._waves.live_enemies:
		actors.append([actor.serial,actor.spawn.id,actor.health,actor.max_health,actor.previous_position,actor.position,actor.plate_normal,actor.picket_direction,actor.cycle_index,actor.cyclic,actor.cycle_period_ticks,actor.return_started_at,actor.next_attack_at,actor.lane_origin,actor.lane_index,actor.lane_locked,actor.withdraw_at,actor.core_open_until,actor.visibility])
	for mine in scene._waves.mines:mines.append([mine.spawn.id if mine.spawn!=null else &"",mine.origin,mine.active,mine.active_at,mine.ends_at,mine.field_pulse_index])
	s.merge({"actor_pose_damage":actors,"mines":mines,"ship_transform":scene._ship.global_transform,"ship_rotation":scene._ship.rotation,"fittings_transform":scene._fittings.global_transform,"contact_ids":scene.run._accepted_sources.keys(),"grace":scene.run.invulnerability_remaining,"unshielded":scene.run.core_unshielded_contacts,"clear_hint":scene._clear_hint.duplicate(true),"hud":[scene.get_node("%ClearFact").visible,scene.get_node("%ClearFact").text,scene.get_node("%ContactFact").visible,scene.get_node("%ContactFact").text,scene.get_node("%PickupFact").visible,scene.get_node("%PickupFact").text]})
	return s
func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE");var args:=OS.get_cmdline_user_args()
	if not check(Scope.cyclic_active() and not OS.has_feature("starfall_rc7_certified_sources") and FileAccess.get_sha256(fixture)==FIXTURE_SHA and args.size()==1 and args[0] in ["BulletCampaign","ExpertBulletCampaign"],"Exact local fallback export and mode"):quit(2);return
	var expected:=OS.get_environment("C14_OBSERVER")=="1"
	if ResourceLoader.exists(OBSERVER_PATH):observer=load(OBSERVER_PATH) as Script
	if not check((observer!=null)==expected,"Explicit local observer arm"):quit(2);return
	root.size=Vector2i(720,960);live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	if not check(not profile_before.is_empty(),"Actual generated profile"):await finish();quit(2);return
	var scene:=await open_dense(args[0])
	if scene==null:await finish();quit(1);return
	var accepted:Array=[];var pickups:Array=[]
	scene.run.core_damage_accepted.connect(func(event:Dictionary):accepted.append(event.duplicate(true)))
	scene.run.pickup_applied.connect(func(kind:int,before:Dictionary,after:Dictionary):pickups.append([kind,before.duplicate(true),after.duplicate(true)]))
	var times:Array=[];var sortie_times:Array=[];var ship_times:Array=[];var fitting_times:Array=[]
	var samples:Array=[];var sample_digests:Array=[];var slow:Array=[]
	var raw_prefix:=OS.get_environment("C14_RAW_PREFIX")=="1";var peak_enemies:=0;var peak_friendly:=0;var peak_hostile:=0;var peak_combined:=0
	var density_bands:Dictionary={}
	if observer!=null:observer.start()
	for i in (1920 if raw_prefix else 36000):
		if not scene.run.is_alive() or scene._terminal!=null:break
		var d:=timed_pilot(scene,false);var total:int=d[0]+d[1]+d[2]
		times.append(total);ship_times.append(d[0]);sortie_times.append(d[1]);fitting_times.append(d[2])
		var fr:=scene._cannon.pulses.size();var ho:=scene._bolts.size();var en:=scene._waves.live_enemies.size()
		peak_friendly=maxi(peak_friendly,fr);peak_hostile=maxi(peak_hostile,ho);peak_combined=maxi(peak_combined,fr+ho);peak_enemies=maxi(peak_enemies,en)
		var band:=str((fr+ho)/10*10) # integer division intentional: real total projectile bands
		var values:Array=density_bands.get(band,[]);values.append(total);density_bands[band]=values
		if total>=4000:slow.append([i,total,d,scene._waves.wave_index,en,fr,ho,scene._terminal!=null])
		if i%120==119:
			var sample:=richer_state(scene)
			samples.append(sample)
			var fact:Dictionary={}
			for key in sample:fact[key]=JSON.stringify(sample[key]).sha256_text()
			sample_digests.append(fact)
	var measured:Dictionary=observer.take() if observer!=null else {}
	if observer!=null:
		check(measured.balanced,"Nested actual frame scopes balanced")
		var sum:=0
		for row:Dictionary in measured.rows.values():
			sum+=int(row.self_us)
			check(int(row.calls)>0 and int(row.inclusive_us)>=int(row.self_us),"Valid original timed callback scope")
		var frame_sum:=0
		for duration:int in times:frame_sum+=duration
		check(sum<=frame_sum,"Disjoint measured callback self scope within actual timed fixed steps")
		measured.tracked_self_us=sum
	release_controls(scene)
	check(not times.is_empty() and scene._waves.validation_errors.is_empty() and not scene._victory_saved,"Real valid nonbanking trajectory")
	var source:Dictionary=sources.back().duplicate()
	source.receipts_sha256=JSON.stringify(scene._waves.budget._receipts).sha256_text()
	var last:=richer_state(scene)
	var bands:Dictionary={}
	for key in density_bands:bands[key]={"count":density_bands[key].size(),"timing":stats(density_bands[key])}
	var row:Dictionary={"mode":args[0],"observed":expected,"ticks":times.size(),"seconds":scene.run.elapsed_time,"wave":scene._waves.wave_index,"alive":scene.run.is_alive(),"terminal_mounted":scene._terminal!=null,"peak_enemies":peak_enemies,"peak_friendly":peak_friendly,"peak_hostile":peak_hostile,"peak_combined":peak_combined,"combined":stats(times),"sortie":stats(sortie_times),"ship":stats(ship_times),"fittings":stats(fitting_times),"density_bands":bands,"slow_over_4ms":slow,"state_sha":JSON.stringify(samples).sha256_text(),"samples":samples.size(),"sample_digests":sample_digests,"raw_prefix_samples":samples if raw_prefix else [],"last_state_sha":JSON.stringify(last).sha256_text(),"accepted_contacts":accepted,"pickup_events":pickups,"source":source,"phases":measured}
	await leave(scene)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Actual generated and live profile unchanged")
	row.profile_unchanged=unchanged;row.failures=failures
	print("C14 FRAME "+JSON.stringify(row));await finish();quit(int(not failures.is_empty()))
