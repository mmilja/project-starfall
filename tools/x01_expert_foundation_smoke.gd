extends "c30r_armada_qualification_smoke.gd"

const Expert := preload("res://profile/expert_foundation_session.gd")
const ExpertRecords := preload("res://profile/expert_foundation_records.gd")
const Profile := preload("res://combat/recovery_profile.gd")
const PickupRange := preload("res://combat/weapon_range.gd")
const Director := preload("res://combat/wave_director.gd")
const Field := preload("res://combat/combat_field.gd")
var mechanism:= {}

func verify_mechanism()->void:
	var root_id:="0123456789abcdef0123456789abcdef"
	var normal:=Seed.derive(root_id,Seed.NORMAL)
	var expert:=Seed.derive(root_id,Seed.EXPERT)
	check(normal.enemy==Seed._stream(root_id,"attack") and normal.loot==Seed._stream(root_id,"recovery") and expert.enemy!=normal.enemy and expert.loot!=normal.loot and expert.enemy!=expert.loot and Seed.reproduce(expert)==expert,"Actual mode-specific immutable streams preserve preexisting Normal vectors")
	var copied:=normal.duplicate()
	copied.director=Seed.EXPERT
	check(Seed.reproduce(copied).is_empty(),"Copied Normal stream cannot become Expert")
	var tokens:Array[Dictionary]=[{"id":&"control","source":&"control","branch":&"comparison","progress_quarters":1}]
	var anchors:=[Vector2i(0,800),Vector2i(1,800)]
	var ordinary:Profile=Profile.create(Profile.VERSION,10,anchors,tokens)
	var prospective:Profile=Profile.create(Profile.VERSION,15,anchors,tokens)
	check(ordinary!=null and prospective!=null and ordinary.rank_cap()==10 and prospective.rank_cap()==15,"Separate configured rank caps, equal-deficit prospective comparison only")
	var future:Profile=Expert.prospective_recovery_profile()
	check(future!=null and future.rank_cap()==15 and future.expected_rank_centi(0)==300 and future.expected_rank_centi(358)==800 and not future.opportunity(&"orbital.scout.lead").is_empty(),"Versioned prospective unselected profile uses exact authored comparison anchors/tokens")
	for tier in range(1,10):
		for dry in 4:
			check(Drop.base_chance(800,tier,10)==Drop.base_chance(800,tier,15) and Drop.threshold(800,tier,10,dry)==Drop.threshold(800,tier,15,dry),"Exact unchanged same-deficit rates and pity")
		var n:=Drop.new(ordinary,456).evaluate(&"control",tier,0)
		var x:=Drop.new(prospective,456).evaluate(&"control",tier,0)
		check(n==x,"Exact same sample parity where both modes eligible")
	check(Drop.new(ordinary,456).evaluate(&"control",10,0).outcome==Drop.Outcome.CAPPED and Drop.new(prospective,456).evaluate(&"control",15,0).outcome==Drop.Outcome.CAPPED and Drop.new(prospective,456).evaluate(&"control",10,0).chance>0,"Cap-specific suppression, no invented Expert multiplier")
	# Upper rank is an isolated no-fire mechanism. There is deliberately no
	# live cannon or unsupported rank11–15 shot in this proof.
	var run:=Run.new()
	run.primary_tier_cap=Expert.PROSPECTIVE_CAP
	run.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3)
	run.missile_capacity=1
	run.reset(14)
	var director:=Director.new(Library.Source,Field.CLASSIC)
	var pickup_range:=PickupRange.new(run,director)
	var ship_position:=Vector2(360,864)
	pickup_range.add_adaptive_offer(&"physical_probe",ship_position,0)
	pickup_range.advance_pickups(STEP,Field.CLASSIC,ship_position,ship_position)
	check(run.primary_tier==15 and not pickup_range.has_adaptive_offer() and run.passive_shields==0 and run.missile_charges==1 and not run.has_method("queue_protected_floor"),"Actual falling pickup reaches cap15, finite stock, zero starting shield and no floor")
	for i in 4:run.collect_pickup(Run.Pickup.SHIELD)
	check(run.passive_shields==3,"Cap3, no prospective fourth slot")
	run.advance(1.0);run.queue_core_contact(Run.ContactSource.BOLT,1,&"shield_probe",&"mechanical");run.settle_core_contacts()
	check(run.primary_tier==15 and run.passive_shields==2,"Actual accepted shield consumption protects rank once")
	run.reset(15)
	run.advance(STEP);run.queue_core_contact(Run.ContactSource.BOLT,2,&"rank_probe",&"mechanical");run.settle_core_contacts()
	check(run.primary_tier==14 and run.is_alive() and not run.has_method("queue_protected_floor"),"Actual rank15 loss can fall below entry")
	pickup_range.add_adaptive_offer(&"recover_probe",ship_position,0)
	pickup_range.advance_pickups(STEP,Field.CLASSIC,ship_position,ship_position)
	check(run.primary_tier==15 and not pickup_range.has_adaptive_offer(),"Actual physical recovery to cap15")
	run.reset(1);run.advance(STEP);run.queue_core_contact(Run.ContactSource.BOLT,3,&"fatal_probe",&"mechanical");run.settle_core_contacts()
	check(not run.is_alive() and run.primary_tier==1 and not "lives" in run,"Actual T1 fatal, no extra life/floor")
	mechanism={"prospective_cap":15,"effective_control_cap":10,"normal_enemy":normal.enemy,"normal_loot":normal.loot,"expert_enemy":expert.enemy,"expert_loot":expert.loot,"upper_rank_pickup":15,"post_hit":14,"recovered":15,"shield_cap":3,"fatal_at_1":true,"weapon_fired_above10":false,"same_deficit":true}
	print("X01 mechanism ",JSON.stringify(mechanism))

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_mechanism()
	var empty:=fresh("user://c16-probe/x01-empty.save")
	var empty_normal:=Session.from_title(empty,Fit.ROUTE,true,false,true)
	var empty_fit:=Fit.inspect(empty,Fit.ROUTE,Fit.current_draft(empty),true)
	check(empty_fit.ok and Expert.from_completed_normal(empty,empty_normal,empty_fit.fit)==null,"Incomplete real origin cannot admit Expert control")
	empty.free()
	var auth_store:=fresh("user://c16-probe/x01-auth.save")
	Route.open_normal_title(self,auth_store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth:Session=current_scene._normal_campaign
	var scene:Sortie
	for i in Session.CHAIN.size():
		check(current_scene.options.has_node("LaunchLiveRoute") and current_scene._normal_campaign==auth,"Actual same-origin candidate briefing")
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
		await scene_changed
		scene=current_scene as Sortie
		await quiet(scene)
		var row:Dictionary
		match i:
			0:row=guide(scene,false,3,false,false)
			1:row=fly_colony(scene,true,6,false,false)
			2:row=fly_crimson(scene,true,8,false,false,false)
			3:row=fly_hive(scene,true,8,0,false,false,false)
			4:row=fly_horizon(scene,true,9,false,"interrupt","",false,false)
			5:row=fly_armada(scene,true,9,"signal","interrupt","natural",false,false)
		check(row.banked,"Actual complete bank "+Session.CHAIN[i])
		if not row.banked:quit(1);return
		if i<Session.CHAIN.size()-1:
			check(not Records.live_candidate_completed(auth_store.profile),"Partial actual Normal not eligible")
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
	check(Records.live_candidate_completed(auth_store.profile) and not Records.publicly_eligible(auth_store.profile),"Actual fully live six-sector witness technically valid; no public certificate")
	var original:Dictionary=auth_store.profile.duplicate(true)
	var draft:=Fit.current_draft(auth_store)
	draft.gear.utility="engine_accelerator"
	draft.secondary_path="A"
	draft.utility_path="A"
	var selected:=Fit.inspect(auth_store,Fit.ROUTE,draft,true)
	check(selected.ok,"Actual owned selected compatible Expert control")
	var copy:=Store.new()
	copy.save_path=auth_store.save_path
	check(copy.load_profile()==OK and Records.live_candidate_completed(copy.profile) and Expert.from_completed_normal(copy,auth,selected.fit)==null,"Cold persisted correct witness alone and wrong store cannot mint admission")
	copy.free()
	var session:Expert=Expert.from_completed_normal(auth_store,auth,selected.fit)
	check(session!=null and session.origin().mode=="expert" and not session.origin().public_eligible and session.origin().normal_final_receipt==original[Records.KEY].internal_completion.ordered_receipts[-1].receipt,"Actual accepted same-store live session admits private Expert control only")
	if session==null:quit(1);return
	# Prior scene must leave before the control owns bindings. Admission has
	# already been attested from the actual bank, not copied from a file.
	scene.queue_free()
	await process_frame
	var control:=Fit.scene_for(selected.fit).instantiate() as Sortie
	control.sector_id=Fit.ROUTE
	control.encounter=Library.Source
	check(control.configure_expert_foundation_control(auth_store,session,selected.fit),"Actual existing-route Expert control bound")
	for audio in control.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(control)
	await quiet(control)
	var first:=control.expert_foundation_attempt()
	check(first.seed.director==Seed.EXPERT and first.entry.recovery.effective_cap==10 and first.entry.recovery.prospective_cap==15 and first.entry.gear.utility=="engine_accelerator" and control.run.primary_tier==8 and control.run.primary_tier_cap==10 and control.run.passive_shields==0 and control.run.missile_charges==2 and control.normal_campaign_attempt().is_empty(),"Actual independent Expert context with effective supported firing cap")
	control.run.primary_tier=1
	control._launch_terminal_bolt(control._ship.position,Vector2.DOWN)
	control._physics_process(STEP)
	check(not control.run.is_alive() and control._waves.budget.failed and not auth_store.profile.has(Expert.KEY),"Actual control fatal does not bank or grant access")
	control.get_node("%RetryButton").pressed.emit()
	await quiet(control)
	var attempt:=control.expert_foundation_attempt()
	check(attempt.origin==first.origin and attempt.entry==first.entry and attempt.seed.root!=first.seed.root and attempt.seed.enemy!=first.seed.enemy and attempt.seed.loot!=first.seed.loot and control.run.primary_tier==8 and control.run.passive_shields==0,"Actual new Expert attempt/reset and same frozen control fit")
	check(not control.reproduce_internal_attempt(control.internal_attempt_seed()),"Private live Expert control denies caller replay/bank")
	var keyboard:=guide(control,false,8,true,false,true)
	check(keyboard.banked and keyboard.save_retry_exercised and keyboard.complete and keyboard.paid_secondary==1 and control.run.primary_tier<=10,"Actual keyboard supported-rank existing-route live control plus failed bank/Retry Save and paid secondary")
	check(auth_store.profile.has(Expert.KEY) and auth_store.profile[Expert.KEY].revision==1 and auth_store.profile[Expert.KEY].campaign.size()==1 and auth_store.profile[Expert.KEY].standalone.is_empty() and not control.get_node("%NextSector").visible,"Separate actual Expert control record, no stage grant")
	var old_record:Dictionary=auth_store.profile[Expert.KEY].campaign[0]
	check(auth_store.bank_expert_foundation(control._core_record_probe_snapshot,session)==OK and auth_store.profile[Expert.KEY].revision==1,"Idempotent exact Expert bank; no double revision")
	var forged:Dictionary=control._core_record_probe_snapshot.duplicate(true);forged.make_read_only()
	check(auth_store.bank_expert_foundation(forged,session)==ERR_INVALID_DATA,"Copied receipt without actual authority denied")
	control.get_node("%RetryButton").pressed.emit()
	await quiet(control)
	var second:=control.expert_foundation_attempt()
	check(second.origin==attempt.origin and second.entry==attempt.entry and second.seed.root!=attempt.seed.root and second.revision==1 and control.run.primary_tier==8,"Actual subsequent Expert control reroll separate revision")
	var mouse_row:=guide(control,true,8,false,false,true)
	check(mouse_row.banked and mouse_row.complete and mouse_row.paid_secondary==1 and control.run.primary_tier<=10,"Actual mouse supported-rank live control and paid secondary")
	var after:Dictionary=auth_store.profile.duplicate(true)
	check(after[Expert.KEY].revision==2 and after[Expert.KEY].campaign[0]==old_record and after[Expert.KEY].standalone.is_empty() and ExpertRecords.valid(after[Expert.KEY],after,auth_store),"Two separate actual control receipts in Expert sidecar")
	after.erase(Expert.KEY)
	check(after==original and not Records.publicly_eligible(auth_store.profile),"Normal records, witness, ownership, equipment and public access unchanged")
	var cold:=Store.new()
	cold.save_path=auth_store.save_path
	check(cold.load_profile()==OK and cold.profile==auth_store.profile,"Actual cold Expert control sidecar and untouched Normal witness")
	var invalid:Dictionary=cold.profile.duplicate(true)
	invalid[Expert.KEY].campaign[0].origin.public_eligible=true
	check(cold.save_profile(invalid)==ERR_INVALID_DATA and cold.profile==auth_store.profile,"Forged public Expert qualification rejected at save")
	invalid=cold.profile.duplicate(true)
	invalid[Expert.KEY].campaign[0].seed.director=Seed.NORMAL
	check(cold.save_profile(invalid)==ERR_INVALID_DATA,"Wrong seed namespace cannot enter Expert record")
	invalid=cold.profile.duplicate(true)
	invalid[Expert.KEY].campaign[0].normal_witness.ordered_receipts[0].qualification=Session.RECORD_CLASS
	check(cold.save_profile(invalid)==ERR_INVALID_DATA,"Mixed terminal and actual Normal provenance rejected")
	invalid=cold.profile.duplicate(true)
	invalid[Expert.KEY].campaign[1].fit.secondary_path="B"
	check(cold.save_profile(invalid)==ERR_INVALID_DATA,"Same private origin cannot rewrite frozen fit between attempts")
	invalid=cold.profile.duplicate(true)
	invalid[Expert.KEY].standalone.append(invalid[Expert.KEY].campaign[0])
	check(cold.save_profile(invalid)==ERR_INVALID_DATA,"Foundation cannot fabricate standalone Expert access or mode records")
	cold.free()
	print("X01 sidecar ",JSON.stringify(auth_store.profile[Expert.KEY]))
	print("X01 actual control ",JSON.stringify({"keyboard":keyboard,"mouse":mouse_row,"mode":session.origin().mode,"public_eligible":false,"revision":auth_store.profile[Expert.KEY].revision,"effective_cap":10,"prospective_cap":15,"normal_witness_live":Records.live_candidate_completed(auth_store.profile),"normal_unchanged":after==original}))
	check(live.profile==untouched,"Public profile untouched")
	control.queue_free()
	await process_frame
	auth_store.free()
	print("X01 Expert foundation controls=2 prospective_cap=15 effective_cap=10 failures=",failures)
	quit(int(failures>0))
