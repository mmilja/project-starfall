extends "b01_bullet_pressure_smoke.gd"

const BJ:=preload("res://profile/bullet_hell_journey.gd")
const BR:=preload("res://profile/bullet_hell_records.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/b02-auth.save")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var normal_scene:=current_scene as Sortie
	var baseline:Dictionary=store.profile.duplicate(true)
	var roots:=roots_bullet()
	var stock:=Fit.inspect(store,Fit.ARMADA,Fit.current_draft(store),true)
	check(not store.profile.has(ExpandedRecords.KEY) and BJ.replay(store,stock.fit)==null,"No Expert dependency or replay without own record")
	var wrong:=fresh("user://c16-probe/b02-wrong.save")
	check(BJ.start(wrong,auth,stock.fit)==null,"Wrong store cannot reuse Normal witness")
	wrong.free()
	var button:=BJ.offer_from_normal(normal_scene,store,auth,roots.original)
	check(button!=null,"Actual independent mode offer")
	if button==null:quit(1);return
	button.pressed.emit()
	var panel:=normal_scene.get_node_or_null("BulletHellBriefing")
	check(panel!=null,"Actual fitting briefing")
	if panel==null:quit(1);return
	panel.find_child("LaunchBulletHell",true,false).pressed.emit()
	var scene:=await wait_new_scene(normal_scene)
	if scene==null:quit(1);return
	var journey:=scene._expert_journey as BJ
	check(journey!=null and scene.run.primary_tier==9 and scene.run.primary_tier_cap==10 and scene.run.passive_shields==0 and scene.run.passive_shield_cap==3 and scene.expert_stage_manifest().total_q==196,"Actual independent qualified mode")
	if journey==null:quit(1);return
	var before:=scene.expert_foundation_attempt()
	scene.run.primary_tier=1;scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN);scene._physics_process(STEP)
	check(not scene.run.is_alive() and journey.frozen_record().is_empty(),"Actual fatal no record")
	scene.get_node("%RetryButton").pressed.emit();await quiet(scene)
	var after:=scene.expert_foundation_attempt()
	var retry_fresh:bool=before.origin==after.origin and before.seed.root!=after.seed.root and before.seed.enemy!=after.seed.enemy and before.seed.loot!=after.seed.loot and after.seed.director==Seed.BULLET and scene.run.primary_tier==9
	check(retry_fresh,"Fresh actual mode retry")
	store.save_path=BLOCKED
	var row:=guide_bullet(scene,false,9,"fast")
	var frozen:=journey.frozen_record()
	check(row.complete and row.accepted and not frozen.is_empty() and not journey.settled() and store.profile==baseline and scene.get_node("%SaveRetry").visible,"Actual result frozen on failure")
	if frozen.is_empty():quit(1);return
	check(store.bank_bullet_hell(ExpandedRecords.deep_freeze(frozen),journey)!=OK,"Copied snapshot cannot authorize bank")
	scene.retry();check(is_same(frozen,journey.frozen_record()),"Retry cannot recapture")
	store.save_path="user://c16-probe/b02-auth.save"
	scene.get_node("%SaveRetry").pressed.emit()
	var bank:bool=journey.settled() and scene._victory_saved and store.profile.get(BR.KEY,{}).get("runs",[])==[frozen]
	check(bank,"Exact bank")
	check("196q settled" in scene._final_score.text and "unshielded contacts" in scene._final_score.text,"Actual banked result telemetry visible")
	check(store.bank_bullet_hell(frozen,journey)==OK and store.profile[BR.KEY].runs.size()==1,"Exact bank idempotent")
	if not bank:quit(1);return
	var draft:=Fit.current_draft(store);draft.gear.primary="warden_plasma_cannon";draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
	var selected:=Fit.inspect(store,Fit.ARMADA,draft,true)
	check(selected.ok,"Actually acquired secondary fit")
	var replay:=BJ.replay(store,selected.fit,roots.mirror)
	if replay==null:quit(1);return
	var other:=replay.first_scene() as Sortie
	if other==null:quit(1);return
	scene._normal_transition=true;scene.queue_free();await process_frame
	root.add_child(other);await quiet(other)
	store.save_path=BLOCKED
	var second:=guide_bullet(other,true,9,"fast")
	check(second.complete and second.accepted and not replay.frozen_record().is_empty(),"Actual qualified replay")
	store.save_path="user://c16-probe/b02-auth.save";other.get_node("%SaveRetry").pressed.emit()
	var exact_records:bool=replay.settled() and store.profile[BR.KEY].runs.size()==2
	check(exact_records,"Two independent bounded records")
	var result:Dictionary=store.profile.duplicate(true);result.erase(BR.KEY)
	check(result==baseline and live.profile==untouched and not Records.publicly_eligible(store.profile),"Normal/Expert/Legacy unchanged")
	var cold:=Store.new();cold.save_path=store.save_path
	check(cold.load_profile()==OK and cold.profile==store.profile,"Actual cold records");cold.free()
	var invalid:Dictionary=store.profile.duplicate(true);invalid[BR.KEY].runs[1].resolved_q=195
	check(store.save_profile(invalid)==ERR_INVALID_DATA,"Corrupt private record refused")
	var f:=FileAccess.open(store.save_path,FileAccess.WRITE);f.store_string("invalid");f.close()
	cold=Store.new();cold.save_path=store.save_path
	var backup:bool=cold.load_profile()==OK and cold.profile.get(BR.KEY,{}).get("runs",[]).size()==1
	check(backup,"Actual prior valid bank recovers from corrupt primary");cold.free()
	var proof:={"backup":backup,"records":2,"retry_fresh":retry_fresh,"frozen_bank":bank,"separate":result==baseline,"actual_replay":exact_records}
	print("B02 mode authority ",JSON.stringify(proof))
	print("B02 qualified Bullet Hell records=2 failures=",failures)
	other.queue_free();await process_frame;store.free();quit(int(failures>0))
