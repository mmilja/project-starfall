extends "r32_integrated_candidate_smoke.gd"

const TerminalChecks:=preload("q07_terminal_part_checks.gd")
const Moved:=preload("res://combat/core_sector_rewards.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Isolated actual Core entry")
	check(TerminalChecks.new().verify(self),"Actual terminal component recovery preserves origin, one-shot admission, and low-rank-only aid")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var source_count:=0
	for route in Session.CHAIN:
		for seed_index in range(1,13):
			var candidate:=Dynamic.compile(route,"%016x"%seed_index,Dynamic.NormalRecipes[route])
			var bound:=Moved.bind(route,candidate.encounter,[])
			check(candidate.ok and bound.ok,"All named recovery actors exist in real verified source "+route)
			if not bound.ok:quit(1);return
			source_count+=Moved.SOURCES[route].size()
			var owned:Array=Moved.SOURCES[route].map(func(row):return String(row[2]))
			check(Moved.bind(route,candidate.encounter,owned).rows.is_empty(),"Owned gear never re-drops "+route)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	prefer_moved_recovery=true
	var count:=0
	var banked:=0
	var upgrade_offers:=0
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		session._diagnostic_seed=Seed.derive("%032x"%(i+101),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie
		if scene==null:quit(1);return
		await quiet(scene)
		var positions:Dictionary={}
		var ids:Array=Moved.SOURCES[route].map(func(source):return source[2])
		scene._range.equipment_collected.connect(func(id:StringName,_label:String):
			if id in ids:
				check(scene.run.pending_unlocks.has(id) and not id in store.profile.owned_modules,"Collection alone never banks gear"))
		scene._waves.authored_enemy_defeated.connect(func(_index:int,id:StringName,at:Vector2):positions[id]=at)
		var row:=await actual(scene,i%2==1)
		var moved_ids:Array=Moved.SOURCES[route].map(func(source):return source[2])
		for ev in scene._range.capsule_trace:
			if not ev.id in moved_ids:continue
			print("R43 capsule ",route," ",ev)
			if ev.outcome=="spawned":
				var source:Array=Moved.SOURCES[route].filter(func(s):return s[2]==ev.id)[0]
				check(ev.proof==&"kill" and positions.get(source[1],Vector2.INF)==ev.position,"Moved recovery born at exact accepted kill")
				count+=1
			elif ev.outcome=="collected":
				check(scene.run.pending_unlocks.has(ev.id) and ev.id in store.profile.owned_modules,"Actual collected item banked by victory")
				banked+=1
		upgrade_offers+=row.offers
		check(row.clear and row.seconds>=120 and scene._victory_saved,"Actual complete route "+route)
		if not scene._victory_saved:quit(1);return
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit();await scene_changed
	for style in ["ceramic_patrol", "carbon_circuit", "heatbloom_titanium", "glacier_stencil"]:
		check(store.profile.owned_styles.count(style)==1,"Compatible style from actual authorized Core clear "+style)
	check(store.has_livery(store.profile,store.BELT_LIVERY) and not store.has_livery(store.profile,"trial_first"),"Moved Anchor livery is earnable, retired trial reward never fabricated")
	check(count==8 and banked==8,"All eight actual migrated drops collected and banked")
	check(upgrade_offers>=12 and live.profile==untouched,"Adaptive tier rolls remain numerous, ordinary profile isolated")
	await close_scene(current_scene)
	var snapshot:Dictionary=store.profile.duplicate(true)
	store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and store.profile==snapshot,"All moved recovery IDs survive a real cold reopen")
	store.free()
	# Deliberate miss: actual ordinary pilot doesn't seek the Orbital
	# capsule until near the ship. No pending unlock or bank on Lab clear.
	var lab:=Lab.fresh()
	var test:=Lab.mount_current(lab,"Normal",Fit.ROUTE,3,Fit.current_draft(lab)) as Sortie
	if test==null:quit(1);return
	test._normal_campaign._diagnostic_seed=Seed.derive("%032x"%101,Seed.NORMAL)
	var lab_before:Dictionary=lab.profile.duplicate(true)
	root.add_child(test);await quiet(test)
	prefer_moved_recovery=false
	var negative:=play_row(test,false,3,"careful",26000)
	var misses:=test._range.capsule_trace.filter(func(event):return event.id==&"crossline_cannon" and event.outcome=="missed").size()
	check(negative.clear and misses==1 and not test.run.pending_unlocks.has(&"crossline_cannon") and not test._victory_saved and lab.profile==lab_before,"Actual miss never grants recovery and Lab never banks")
	await close_scene(test);lab.free()
	print("R43 Core sector recovery sources=%d spawned=%d banked=%d upgrade_offers=%d lab_misses=%d failures=%d"%[source_count,count,banked,upgrade_offers,misses,failures])
	quit(1 if failures>0 else 0)
