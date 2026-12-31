extends "q15_shared_hangar_visual_probe.gd"
## Real current Lab entry and the existing actual named rank proof callbacks.
## No reward/banking synthesis; this is a physical R5 pickup witness.
const LabTiming:=preload("res://rc/test_lab.gd")
const SeedTiming:=preload("res://combat/core_attempt_seed.gd")
const PickupKind:=preload("res://combat/run_state.gd")
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected actual current export");quit(2);return
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=LabTiming.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var profile:Dictionary=lab.profile.duplicate(true)
	for path in ["A","B"]:
		var fitting:=Fit.current_draft(lab);fitting.utility_path=path
		var craft:=LabTiming.mount_current(lab,"Normal",Fit.ROUTE,3,fitting,false,0) as Sortie
		check(craft!=null,"Actual current full-sector Rig Lab fitting")
		if craft==null:quit(1);return
		craft._normal_campaign._diagnostic_seed=SeedTiming.derive("%032x"%(1501 if path=="A" else 1502),SeedTiming.NORMAL)
		root.add_child(craft);await quiet(craft)
		var owned:Array=craft.qualification_attempt().entry.owned
		check(owned.is_read_only() and "flux_regulator" in owned and "quick_charge_cell" in owned and craft.is_private_lab() and craft.selected_core_fit().utility_path==path and craft._utility.rank==1 and craft._utility._rig_timing,"Actual immutable loaned components enable existing Rig timing")
		for wing in craft._utility._wave_proofs:craft._utility.wing_clear(wing)
		for wave in craft._utility._priority_proofs:craft._utility.priority_defeat(wave,craft._utility._priority_proofs[wave],true)
		craft._settle_tier_progression()
		var kind:int=PickupKind.Pickup.WEAPON if path=="A" else PickupKind.Pickup.MISSILE
		var opposite:int=PickupKind.Pickup.MISSILE if path=="A" else PickupKind.Pickup.WEAPON
		var physical=craft._range._pickup_at(kind,Vector2(360,500))
		var other=craft._range._pickup_at(PickupKind.Pickup.SHIELD,Vector2(360,500))
		check(craft._utility.rank==5 and physical.fall_speed==(140.0 if path=="A" else 245.0) and other.fall_speed==200 and craft._utility.reach_bonus(kind)==8.0 and craft._utility.reach_bonus(opposite)==2.0 and craft.run.passive_shield_cap==3,"Actual loaned Rig R5 physical pickup timing, reach and unchanged shield capacity")
		check(physical.reach_at_spawn==8.0 if path=="B" else physical.reach_at_spawn<0.0,"Actual physical spawn reach snapshot remains scoped")
		check(lab.profile==profile and not craft._victory_saved and not FileAccess.file_exists(lab.save_path) and live.profile==untouched,"Actual Lab rank proof has no career or Lab bank")
		print("RC7 LAB RIG ",path," fall=",physical.fall_speed," reach=",craft._utility.reach_bonus(kind)," opposite=",craft._utility.reach_bonus(opposite))
		await close_scene(craft)
	lab.free()
	print("RC7 LAB RIG TIMING failures=",failures)
	quit(int(failures>0))
