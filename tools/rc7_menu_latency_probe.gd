extends SceneTree
## Run with the isolated exported RC7 pack and the generated historical
## profile fixture. Measures main-thread work, not presentation/display lag.
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var failures:=0
func check(ok:bool, detail:String)->void:
	if not ok:
		failures+=1
		printerr("MENU PROFILE FAIL ",detail)
func _initialize()->void:
	call_deferred("measure")
func press(menu:Node, name:String)->float:
	var button:=menu.options.find_child(name,true,false) as Button
	if button==null or button.disabled:
		printerr("Missing or disabled ",name); quit(1);return -1
	var t:=Time.get_ticks_usec()
	button.pressed.emit()
	return (Time.get_ticks_usec()-t)/1000.0
func measure()->void:
	print("MENU PROFILE scope=",Scope.cyclic_active()," engine=",Engine.get_version_info().string," headless=",DisplayServer.get_name())
	if not Scope.cyclic_active():quit(1);return
	var rows:=Bank.rows()
	var domains:={"normal":Seed.NORMAL,"expert":Seed.EXPERT,"bullet":Seed.BULLET_CAMPAIGN,"expert_bullet":Seed.EXPERT_BULLET_CAMPAIGN}
	var count:=0
	for route in Route.CHAIN:
		for mode in domains:
			var chosen:=rows.filter(func(r):return r.route==route and r.director==String(domains[mode]))
			var expected:=int(chosen[0].total_q) if chosen.size()>=2 else 0
			check(expected>0 and chosen.all(func(r):return int(r.total_q)==expected) and Bank.price(route,mode)==expected,"Exact bank price "+route+"/"+mode)
			count+=1
	check(Bank.price("unknown","normal")==0 and Bank.price(Route.CHAIN[0],"unknown")==0,"Unknown price not admitted")
	# Mutating the caller's independent array must not change cached authority.
	rows.clear()
	check(Bank.rows().size()>=48 and Bank.price(Route.CHAIN[0],"normal")>0,"Public rows independent")
	print("MENU PROFILE exact_price_cases=",count)
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var fixture:=OS.get_environment("PERF_FIXTURE")
	var t:=Time.get_ticks_usec()
	store.profile=store._read_valid(fixture)
	print("MENU PROFILE validation_ms=",(Time.get_ticks_usec()-t)/1000.0," keys=",store.profile.size())
	if store.profile.is_empty():quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	Route.open_normal_title(self,store);await scene_changed;await process_frame
	var menu:=current_scene
	for i in 3:
		var cost:=press(menu,"Campaign")
		await process_frame
		print("MENU PROFILE campaign_ms=",cost," actions=",menu.options.get_child_count())
		for name in ["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]:
			check(menu.options.has_node(name) and not menu.options.get_node(name).disabled,"Known mode unlocked "+name)
		press(menu,"Back");await process_frame
	var settings_cost:=press(menu,"Settings");await process_frame
	print("MENU PROFILE settings_ms=",settings_cost)
	for tab in ["OptionsPageControls","OptionsPageAccessibility","OptionsPageAudio","OptionsPageDisplay"]:
		var cost:=press(menu,tab);await process_frame;print("MENU PROFILE ",tab,"_ms=",cost)
	press(menu,"Back");await process_frame
	press(menu,"Campaign");await process_frame
	t=Time.get_ticks_usec();press(menu,"StartNormalRouteQualification");await scene_changed;await process_frame
	print("MENU PROFILE normal_hangar_ms=",(Time.get_ticks_usec()-t)/1000.0)
	current_scene.queue_free();await process_frame;await process_frame
	check(store.profile==before,"Menu inspection does not bank or modify campaign profile")
	store.free();print("MENU PROFILE failures=",failures);quit(int(failures>0))
