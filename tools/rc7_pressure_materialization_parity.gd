extends SceneTree
## Compare all authored Normal packet recipes, mirrors, and representative
## historical/current pressure revisions in separate exact packs.
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
func _initialize()->void:
	var records:Array=[];var valid:=0;var start:=Time.get_ticks_usec()
	for route in D.NormalRecipes:
		for spec in D.recipe_for(route,D.NormalRecipes[route]):
			var variants:Array=spec.get("variants",[spec.get("variant","")])
			for variant in variants:
				for right in [false,true]:
					for revision in [0,5,20]:
						var enc:=CombatEncounter.new();enc.id=&"materialization_probe"
						var wave:=D.add_packet(enc,spec.id,spec.template,variant,right)
						if wave==null:printerr("Unexpected missing source ",spec.id);quit(1);return
						enc.waves.append(wave)
						var applied:=D.apply_pressure_revision(enc,wave,route,revision,right) if revision else {"ok":true}
						var catalog:=Catalog.new(enc)
						var facts:Dictionary=D.source_price_facts(wave,catalog) if applied.ok and catalog.errors.is_empty() else {}
						valid+=int(not facts.is_empty())
						records.append([route,spec.id,variant,right,revision,applied,catalog.errors,Sig.signature(enc),Sig.signature(facts)])
	var digest:=Sig.signature(records)
	print("RC7 PRESSURE MATERIALIZATION cases=",records.size()," valid=",valid," digest=",digest," ms=",float(Time.get_ticks_usec()-start)/1000.0)
	quit(int(records.size()!=1878 or valid!=1878 or digest!="acc06452490184c5215adfe73a6146f961c6ee39a53d14b91b25e58de7aec5a8"))
