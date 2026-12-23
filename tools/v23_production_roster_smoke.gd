extends "s19_strategy_rank_matrix_smoke.gd"
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const MODELS:=["scout","needle","rook","relay","bastion","wraith","mender","mine","broadside","rail","pylon","guard","courier","grappler","barge","coordinator","escort","lens","picket","bulwark","ghostwing","brood_carrier","dreadnought","wellwright"]
const SECTOR_MODELS:=[["bastion","coordinator","escort","needle","picket","relay","rook","wraith"],["barge","bastion","coordinator","escort","mender","mine","needle","rail","relay","rook","wraith"],["bastion","coordinator","escort","ghostwing","needle","relay","rook","wraith"],["bastion","brood_carrier","coordinator","escort","needle","relay","rook","wraith"],["bastion","escort","grappler","lens","needle","pylon","rook","scout","wellwright","wraith"],["bastion","broadside","bulwark","coordinator","courier","dreadnought","escort","guard","lens","needle","relay","rook","wraith"]]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var chosen:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v23-sector="):chosen=int(arg.get_slice("=",1))
	check(chosen in [-1,0,1,2,3,4,5],"Valid production roster shard")
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	check(store!=null,"Private editor scope")
	if store==null:quit(1);return
	store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var all_visible:Dictionary={};var all_planned:Dictionary={};var modes:=0;var clears:=0
	for mode in 4:
		for i in 6:
			if chosen>=0 and chosen!=i:continue
			var route:String=Session.CHAIN[i];var expert:=mode in [1,3]
			var rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
			var seed:=Seed.derive("%032x"%(19001+mode*100+i),Domains[mode])
			var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
			check(scene!=null,"Authenticated actual route")
			if scene==null:quit(1);return
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene);await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==Evidence.expected(Evidence.MODES[mode],i,Evidence.current_version(Evidence.MODES[mode],i)),"Exact live source manifest")
			if not manifest.get("ok",false):quit(1);return
			var catalog:=Catalog.new(manifest.encounter)
			var planned:Dictionary={};var planned_model:Dictionary={}
			for wave in manifest.encounter.waves:
				for spawn in wave.spawns:
					var def:EnemyDefinition=catalog.enemies[spawn.enemy_id]
					var model:String=Present.role_key(def)
					check(def.model_compatible() and model in MODELS,"Real authored model "+model)
					planned[String(wave.id)+"/"+String(spawn.id)]=model
					planned_model[model]=int(planned_model.get(model,0))+1;all_planned[model]=true
			var actors:Dictionary={};var bolts:Dictionary={};var hits:Dictionary={};var kills:Dictionary={};var keys:Dictionary={}
			var hit:=func(_wave:int,_id:StringName,serial:int):hits[serial]=true
			var killed:=func(wave:int,id:StringName,_pos:Vector2):
				var tag:="%d/%s"%[wave,id]
				if keys.has(tag):kills[keys[tag]]=true
			var shot:=func(b):
				if b.threat_source!=null and scene._terminal==null:
					var serial:int=b.threat_source.instance_serial
					bolts[serial]=int(bolts.get(serial,0))+1
			var observe:=func(s:Sortie,_tick:int):
				if s._terminal!=null:return
				for e in s._waves.live_enemies:
					var serial:int=e.serial
					if not actors.has(serial):
						var tag:=String(s.encounter.waves[s._waves.wave_index].id)+"/"+String(e.spawn.id)
						var model:=Present.role_key(e.definition);var art:=Present.role_hull(e.definition)
						var linked:String=planned.get(tag,"")
						check(model in MODELS and e.definition.model_compatible() and art!=null and art.resource_path.ends_with("/"+model+".png"),"Actual model selects distinct production hull "+model)
						check(linked==model or (linked=="" and (e.return_source_serial>=0 or e.convoy_source_serial>=0)),"Actual source/model provenance "+tag+" "+model+" expected "+linked)
						actors[serial]={"model":model,"behavior":EnemyDefinition.Behavior.keys()[e.definition.behavior],"visible":false,"size":Present.hull_draw_size(e.definition,art),"source":tag}
						keys["%d/%s"%[s._waves.wave_index,e.spawn.id]]=serial
					if e.visibility>=1.0 and e.position.y>=0.0:actors[serial].visible=true
			scene._waves.authored_enemy_hit.connect(hit);scene._waves.authored_enemy_defeated.connect(killed);scene.hostile_bolt_committed.connect(shot)
			var outcome:=play_row(scene,(mode+i)%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
			scene._waves.authored_enemy_hit.disconnect(hit);scene._waves.authored_enemy_defeated.disconnect(killed);scene.hostile_bolt_committed.disconnect(shot)
			var by_model:Dictionary={}
			for serial in actors:
				var a:Dictionary=actors[serial];var key:String=a.model
				if not by_model.has(key):by_model[key]={"seen":0,"visible":0,"hit":0,"defeated":0,"bolts":0,"sizes":[],"behaviors":[]}
				var r:Dictionary=by_model[key]
				r.seen+=1;r.visible+=int(a.visible);r.hit+=int(hits.has(serial));r.defeated+=int(kills.has(serial));r.bolts+=int(bolts.get(serial,0))
				if a.size not in r.sizes:r.sizes.append(a.size)
				if a.behavior not in r.behaviors:r.behaviors.append(a.behavior)
				if a.visible:all_visible[key]=true
			check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and scene._waves.return_reserve_completed(manifest.return_certificate),"Actual production clear and settled reserve")
			check(store.profile==before and ordinary.profile==untouched and not scene._victory_saved,"No test banking")
			clears+=int(outcome.clear);modes+=1
			print("V23 row "+JSON.stringify({"mode":mode,"route":route,"planned":planned_model,"actors":by_model,"seconds":outcome.seconds,"clear":outcome.clear,"signature":manifest.source_signature}))
			await close_scene(scene)
	check(modes==(24 if chosen<0 else 4),"All requested mode/sector cells covered")
	if chosen<0:check(all_planned.size()==24 and all_visible.size()==24,"Every actual roster model visible in production")
	else:
		for model in SECTOR_MODELS[chosen]:check(all_planned.has(model) and all_visible.has(model),"Every expected actual sector model visible "+model)
	print("V23 roster rows=%d planned=%d visible=%d clears=%d failures=%d"%[modes,all_planned.size(),all_visible.size(),clears,failures])
	store.free();quit(int(failures>0))
