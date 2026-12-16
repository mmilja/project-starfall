extends SceneTree
const Modules:=preload("res://profile/module_catalog.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Receipts:=preload("res://combat/strategy/equipment_demo_receipt.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Moved:=preload("res://combat/core_sector_rewards.gd")
const Utility:=preload("res://combat/utility_progression.gd")
const State:=preload("res://combat/run_state.gd")
const STARTERS:=["pulse_cannon","missile_burst","standard_shield"]
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr(label)
func _initialize()->void:
	call_deferred("verify")
func verify()->void:
	var inventory:Array=[]
	var weapons:Array=[]
	for slot in Modules.SLOT_MODULES:
		for id in Modules.SLOT_MODULES[slot]:
			check(id not in inventory and Modules.EFFECTS.has(id) and Modules.TRADE_OFFS.has(id) and Modules.ACQUISITION.has(id),"Unique described module "+id)
			inventory.append(id)
			if slot!="utility" and id not in STARTERS:weapons.append(id)
	var equipped:Array=Receipts.Targets.keys()+Receipts.TerminalTargets.keys()
	for id in inventory:
		check((id in Modules.RECOVERIES)==(id not in STARTERS),"Recovery classification "+id)
		check((Demo.count(StringName(id))>0)==(id in weapons),"Only unfamiliar offensive signatures "+id)
		check((StringName(id) in equipped)==(id in weapons),"Exact receipt coverage "+id)
	check(inventory.size()==22 and Modules.RECOVERIES.size()==19 and equipped.size()==12,"Complete catalog")
	var sources:Dictionary={}
	for route in Dynamic.NormalRecipes:
		var candidate:=Dynamic.compile(route,"0000000000000001",Dynamic.NormalRecipes[route])
		check(candidate.ok,"Valid compiled source "+route)
		if not candidate.ok:continue
		var enc:CombatEncounter=candidate.encounter
		var moved:=Moved.bind(route,enc,[])
		check(moved.ok,"Actual moved sources "+route)
		if not moved.ok:continue
		for wave in enc.waves:
			for actor in wave.spawns:
				for reward in enc.rewards:
					if reward.id==actor.reward_id and not reward.unlock_id.is_empty():
						add_source(sources,String(reward.unlock_id),[route,wave.id,actor.id])
				var row:Dictionary=moved.rows.get(wave.id,{}).get(actor.id,{})
				if not row.is_empty():add_source(sources,String(row.id),[route,wave.id,actor.id])
			if wave.terminal_encounter!=null:
				var terminal:=wave.terminal_encounter.instantiate()
				for id in terminal.salvage_ids().values():add_source(sources,String(id),[route,wave.id,"intact part"])
				terminal.free()
	check(sources.size()==19,"Exactly 19 real recovery sources: "+str(sources))
	for id in Modules.RECOVERIES:
		check(sources.has(id),"Missing real source "+id)
	var utility_count:=0
	for id in Modules.SLOT_MODULES.utility:
		for path in ["A","B"]:
			var u:=Utility.new()
			if id==Utility.SHIELD and path=="A":
				check(not u.configure(id,path),"Unsupported Shield Carrier A must stay unavailable")
				continue
			check(u.configure(id,path) and u.rank==1,"Actual utility rank stock "+id)
			var run:=State.new();run.reset(3)
			for wave in Utility.WAVE_PROOFS:u.wing_clear(wave)
			for wave in Utility.PRIORITY_PROOFS:u.priority_defeat(wave,Utility.PRIORITY_PROOFS[wave],true)
			check(u.settle(run) and u.rank==5,"Actual earned rank "+id+path)
			match id:
				Utility.RIG:check(u.reach_bonus(State.Pickup.WEAPON if path=="A" else State.Pickup.MISSILE)==8 and u.reach_bonus(State.Pickup.SHIELD)==0,"Rig reach only")
				Utility.ENGINE:check(is_equal_approx(u.steering(false),1.35 if path=="A" else 1.32) and is_equal_approx(u.steering(true),1.35 if path=="A" else 1.10),"Engine movement")
				Utility.Focus.ID:check(is_equal_approx(u.primary_width(),.80 if path=="A" else 1.15) and not Utility.Focus.supports("threadbeam"),"Focus not reflection")
				Utility.Vector.ID:check(is_zero_approx(u.moving_heading(0)) and is_equal_approx(u.moving_heading(1),deg_to_rad(6 if path=="A" else -6)),"Vector directional bias")
				Utility.SHIELD:check(u.reach_bonus(State.Pickup.SHIELD)==8 and u.reach_bonus(State.Pickup.WEAPON)==0,"Shield reach not charges")
				Utility.Induction.ID:check(not u.secondary_travel("missile_burst").is_empty() and u.secondary_travel("sweep_disc").is_empty(),"Limited paid travel")
				Utility.FLUX:check(u.fall_speed(State.Pickup.WEAPON,190)==(140 if path=="A" else 245) and u.fall_speed(State.Pickup.MISSILE,190)==190,"Flux fall speed")
				Utility.SUPPLY:check(u.fall_speed(State.Pickup.MISSILE,190)==(135 if path=="A" else 245) and u.freeze_missile_reach(State.Pickup.MISSILE) and not u.freeze_missile_reach(State.Pickup.WEAPON),"Supply missile-only")
			utility_count+=1
	print("S09c11 actual equipment catalog modules=%d recovery_sources=%d weapon_signatures=%d utility_paths=%d failures=%d"%[inventory.size(),sources.size(),equipped.size(),utility_count,failures])
	quit(1 if failures>0 else 0)
func add_source(sources:Dictionary,id:String,source:Array)->void:
	check(not sources.has(id),"Duplicate gear source "+id+" "+str(source))
	sources[id]=source
