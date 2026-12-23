extends "s19_strategy_rank_matrix_smoke.gd"
const Entry:=preload("v16_equipment_entry_contract.gd")
const Routes:=preload("res://profile/campaign_route_contract.gd")
const CoreDrops:=preload("res://combat/core_sector_rewards.gd")
const EXPECTED:=[7,4,2,3,2,1]
const Preview:=preload("res://rc/fit_preview.gd")
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
	var entries:Dictionary={};var provenance:Dictionary={};var count:=0;var equipped:Dictionary={}
	for i in Session.CHAIN.size():
		store.profile.owned_modules=Entry.STARTER.duplicate()
		var route:String=Session.CHAIN[i]
		var scene:=CurrentLab.mount_current(store,"Normal",route,Carry.NORMAL_BASE[i],Fit.current_draft(store)) as Sortie
		check(scene!=null,"Starter admitted in every route")
		if scene==null:quit(1);return
		var seed:=Seed.derive("%032x"%(19001+i),Seed.NORMAL);scene._normal_campaign._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest),"Actual entry source manifest")
		if not manifest.get("ok",false):quit(1);return
		var actual:=Routes.opportunities({"encounter":manifest.encounter}).duplicate(true)
		var bound:=CoreDrops.bind(route,manifest.encounter,[],manifest.get("demo_specs",[]).any(func(spec):return spec.module==&"sweep_disc"),manifest.get("demo_specs",[]).any(func(spec):return spec.module==&"signal_dart"))
		check(bound.ok,"Actual moved supplemental drop sources")
		for wave in bound.get("rows",{}):
			for actor in bound.rows[wave]:actual[String(bound.rows[wave][actor].id)]={"kind":"carrier","wave":wave,"source":actor}
		check(actual.size()==EXPECTED[i],"Exact named gear availability tally "+route+str(actual.keys()))
		for id in actual:
			check(id in Fit.Modules.RECOVERIES and not provenance.has(id),"One unique earliest source per module")
			provenance[id]=actual[id].duplicate(true);provenance[id].sector=i
		entries[route]=actual
		await close_scene(scene)
		for variant in 3:
			var fit:=Entry.row(i,variant);var owned:=Entry.owned_for(fit)
			store.profile.owned_modules=owned
			var salvage_count:=0
			for id in owned:
				if id in Entry.STARTER:continue
				check(provenance.has(id) and provenance[id].sector<i,"No item from current or later sector counted as owned "+id)
				if provenance.has(id) and provenance[id].sector==0 and provenance[id].kind=="salvage":salvage_count+=1
			check(salvage_count<=1,"At most one Orbital salvage on first pass")
			check(Fit.inspect(store,route,Entry.draft(store,fit),true).ok,"Actual entry fitting admitted "+str([route,fit]))
			for id in owned:equipped[id]=true
			count+=1
		print("V16 availability "+JSON.stringify({"sector":route,"sources":actual,"entry_candidates":Entry.CANDIDATES[i]}))
	var replay:=Entry.REPLAY;store.profile.owned_modules=Entry.owned_for(replay)
	check(provenance.has("signal_dart") and provenance.signal_dart.sector==5 and Fit.inspect(store,Session.CHAIN[5],Entry.draft(store,replay),true).ok,"Final Armada reward usable on replay, never own initial recovery")
	for id in store.profile.owned_modules:equipped[id]=true
	count+=1
	check(provenance.size()==19 and equipped.size()==22,"All 19 recoveries plus three starters accounted for and active or incorporated in test fittings "+str(equipped.keys()))
	var preview:=Preview.new();root.add_child(preview);preview.size=Vector2(260,340)
	check(preview._aim_target!=null and preview._aim_target.resource_path==Preview.AIM_TARGET_PATH,"Actual imported Ceramic target texture")
	var checks:=0
	for id in ["crossline_cannon","flare_cannon","pulse_cannon"]:
		var draft:=Entry.draft(store,Entry.BASE);draft.gear.primary=id
		for tier in [3,8,15,20,30]:
			preview.set_preview_tier(tier);preview.set_draft(draft)
			var from:=Vector2(130,130);var top:=25.0;var sample:=preview.aim_sample_position(from,top)
			if id=="pulse_cannon":check(sample.is_empty(),"Centered Pulse preview unchanged")
			else:check(not sample.is_empty() and absf(sample.position.x-from.x)>1.0 and sample.position.y<from.y and sample.position.y>0.0,"Actual off-axis target cue "+str([id,tier,sample]))
			checks+=1
	preview.queue_free()
	check(checks==15,"Actual preview checks across five tiers")
	check(ordinary.profile==untouched and not FileAccess.file_exists(store.save_path),"No ordinary or Lab save writes")
	print("V16 gear availability sectors=6 recoveries=%d fits=%d catalog=%d failures=%d"%[provenance.size(),count,equipped.size(),failures]);store.free();quit(int(failures>0))
