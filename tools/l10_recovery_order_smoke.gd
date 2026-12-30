extends "l02_encounter_lab_smoke.gd"
## Verify the actual integrated recovery catalogue against canonical wave IDs.
## A seed selects physical opportunities; StringName intern order must not.
const Routes:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"L10 private source scope")
	var live:=root.get_node("LocalProfile");var initial:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=lab.profile.duplicate(true)
	var count:=0
	for mode in ELab.MODES:
		for route in Routes:
			var number:=19001+ELab.MODES.find(mode)*100+Routes.find(route)
			var offer:=ELab.preview(mode,route,number)
			if offer.is_empty():check(false,"L10 missing authored offer");continue
			var spec:=ELab.choose_preview(offer,mode,route,number,offer.rows[0].wave)
			check(not spec.is_empty() and spec.signature==offer.signature and spec.seed==offer.seed and spec.row==offer.rows[0],"L10 displayed exact offer selected")
			# Preserve a direct independent wrapper comparison in every mode;
			# all 24 actual mounted scenes still recompile and match.
			if route==Routes[0]:
				check(ELab.choose(mode,route,number,offer.rows[0].wave)==spec,"L10 direct selection matches displayed exact offer")
			var scene:=Lab.mount_encounter_spec(lab,8,Fit.current_draft(lab),spec) as Sortie
			if scene==null:check(false,"L10 missing real Lab entry");continue
			prep(scene);await process_frame
			var manifest:Dictionary=scene.private_strategy_manifest()
			check(ELab.matches(manifest,spec) and scene._manifest_recovery!=null,"L10 exact live source and recovery")
			if scene._manifest_recovery!=null and manifest.get("ok",false):
				var root_source:Dictionary=manifest.base.base if manifest.base.has("mode") else manifest.base
				var names:Array[String]=[]
				for id in root_source.added.keys():names.append(String(id))
				names.sort() # String lexical, independent of StringName pointer order.
				var expected:Array[String]=[]
				for i in range(0,names.size(),2):expected.append(names[i])
				var actual:Array[String]=[]
				var tokens:Array[String]=[]
				for row in scene._manifest_recovery._slots:
					var token:=String(row[0])
					if token.begins_with("rc2.new:"):
						actual.append(token.split(":")[1]);tokens.append(token)
						check(row[1]>=0 and row[1]<manifest.encounter.waves.size()-1 and manifest.encounter.waves[row[1]].spawns.any(func(a):return a.id==row[2]),"L10 real source actor")
				check(actual==expected,"L10 canonical added-wave order "+mode+" "+route+" actual="+str(actual)+" expected="+str(expected))
				check(scene._manifest_recovery._drop._attempt_seed==spec.seed.loot,"L10 exact loot seed")
				print("L10 recovery "+JSON.stringify({"mode":mode,"route":route,"seed":number,"source":spec.signature,"expected":expected,"actual":actual,"tokens":tokens}))
				count+=1
			await close_scene(scene)
	check(lab.profile==before and live.profile==initial and not FileAccess.file_exists(lab.save_path),"L10 no save or career mutations")
	lab.free();print("L10 recovery sources=%d failures=%d"%[count,failures]);quit(int(failures!=0 or count!=24))
