extends "r32_integrated_candidate_smoke.gd"

const Carry:=preload("res://profile/campaign_rank_carry.gd")

func set_current(store:Node)->void:
	set_integrated(store)
	store.set_meta("starfall_rc2_paced_expert",true)
	store.set_meta("starfall_rc3_rank_carry",true)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private editor scope")
	var ordinary:Dictionary=root.get_node("LocalProfile").profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_current(store)
	Route.open_normal_title(self,store);await scene_changed
	var menu:=current_scene
	if not menu.options.has_node("StartNormalRouteQualification"):
		menu.options.get_node("Campaign").pressed.emit();await process_frame
	menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	session._diagnostic_seed=Seed.derive("%032x"%1501,Seed.NORMAL)
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
	var scene:=current_scene as Sortie;await quiet(scene)
	check(scene.run.primary_tier==3 and scene.run.primary_tier_cap==20,"Current Normal entry")
	var frozen_before:Dictionary=store.profile.duplicate(true)
	store.save_path=BLOCKED
	var row:=await actual(scene,false)
	check(row.clear and not scene._victory_saved and row.end_tier>6 and store.profile==frozen_before and session.next_route(store).is_empty(),"Actual earned high rank, failed save cannot advance")
	var frozen:Dictionary=session._rank_evidence
	check(frozen.is_read_only() and frozen.entry==3 and frozen.end==row.end_tier and frozen.prior=="","Actual frozen terminal rank")
	store.save_path=Scope.campaign_path()
	scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and session._rank_evidence==frozen,"Retry Save banks identical proof")
	var stored:Dictionary=store.profile[Records.KEY].access_prefix_evidence[0]
	check(stored.rank_carry==frozen,"Same atomic rank evidence")
	var fit:=choose(store,Fit.COLONY)
	var standalone:=Session.from_title(store,Fit.COLONY,false,false,true,"",false,{},true) as Session
	var other:=Fit.scene_for(fit).instantiate() as Sortie
	other.sector_id=Fit.COLONY;other.encounter=store.catalog.sectors[Fit.COLONY].encounter
	check(other.configure_core_campaign_sortie(store,"",{},standalone,fit),"Standalone launch")
	root.add_child(other);await quiet(other)
	check(other.run.primary_tier==6 and other.run.passive_shields==0,"Standalone does not import rank")
	await close_scene(other)
	scene.get_node("%NextSector").pressed.emit();await scene_changed
	session._diagnostic_seed=Seed.derive("%032x"%1502,Seed.NORMAL)
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	check(scene.run.primary_tier==row.end_tier and scene.run.passive_shields==0 and scene.run.missile_charges==session.attempt().entry.recovery.secondary_stock,"Actual next entry carries rank only")
	var first_receipt:String=scene.qualification_attempt().receipt
	session._diagnostic_seed=Seed.derive("%032x"%1503,Seed.NORMAL)
	scene.retry();await quiet(scene)
	check(scene.run.primary_tier==row.end_tier and scene.qualification_attempt().receipt!=first_receipt and scene._waves.budget!=null,"Retry rerolls but keeps authentic incoming rank")
	if scene._waves.budget==null:printerr(scene._wave_label.text);quit(1);return
	var second:=await actual(scene,true)
	check(second.clear and scene._victory_saved,"Second live stage banks")
	var chain:Array=store.profile[Records.KEY].access_prefix_evidence
	check(chain.size()==2 and chain[1].rank_carry.entry==row.end_tier and chain[1].rank_carry.end==second.end_tier and chain[1].rank_carry.prior==chain[0].receipt,"Exact contiguous prior receipt")
	var bad:Dictionary=store.profile.duplicate(true)
	bad[Records.KEY].access_prefix_evidence[1].rank_carry.prior="f".repeat(32)
	check(not Records.valid(bad[Records.KEY],bad),"Forged predecessor rejected")
	var low:=Carry.capture(3,2,20,"",3)
	var next:=Carry.capture(6,7,20,"a".repeat(32),6)
	check(Carry.linked(next,6,20,low,"a".repeat(32)),"Authored floor when prior rank is lower")
	var old:Dictionary=store.profile.duplicate(true)
	for element in old[Records.KEY].access_prefix_evidence:element.erase("rank_carry")
	for element in old[Records.KEY].modes.normal.campaign.values():element.erase("rank_carry")
	check(Records.valid(old[Records.KEY],old),"Historical pre-carry record shape retained")
	var actual_profile:Dictionary=store.profile.duplicate(true)
	await close_scene(scene);store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==actual_profile and root.get_node("LocalProfile").profile==ordinary,"Exact cold rank receipts and ordinary isolation")
	store.free()
	print("S09d1 actual Normal rank carry stages=2 retry_save=1 standalone=1 failures=%d"%failures)
	quit(1 if failures>0 else 0)
