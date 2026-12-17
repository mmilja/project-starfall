extends RefCounted

const Rule:=preload("res://combat/terminal_recovery.gd")
const Terminal:=preload("res://combat/terminal_encounter.gd")
const Director:=preload("res://combat/wave_director.gd")
const PickupRange:=preload("res://combat/weapon_range.gd")
const Drop:=preload("res://combat/adaptive_recovery.gd")
const State:=preload("res://combat/run_state.gd")
const Field:=preload("res://combat/combat_field.gd")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Ship:=preload("res://prototype/vanguard.tscn")
const BOSSES:=["command_bastion","foundry_sentinel","veil_frigate","brood_regent","gravity_custodian","warden_encounter",
	"expert_orbital_command","expert_foundry_overseer","expert_veil_marshal","expert_hive_sovereign","expert_horizon_warden","expert_armada_admiral"]
var failures:=0
var rows:=0

var _tree:SceneTree

func check(assertion:bool,message:String)->void:
	if not assertion:
		failures+=1
		printerr(message)

func accepted_geometry(boss:Terminal)->Dictionary:
	for _tick in 800:
		for part in range(1,boss.hp.size()):
			if not boss.exposed(part):continue
			var point:=boss.target_center(part)
			if not Field.CLASSIC.has_point(point):continue
			for axis:Vector2 in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
				var start:=point+axis*(boss.target_radius(part)+6)
				if int(boss.first_contact(start,point).x)==part:
					return {"part":part,"from":start,"to":point}
		boss.advance_pattern(1.0/60)
	return {}

func admitted_seed(boss:Terminal,part:int,expected:int,cap:int)->int:
	var id:=StringName("%s%s/%d" % [Rule.PREFIX,boss.scene_file_path.get_file().get_basename(),part])
	var chance:=Drop.base_chance(expected,1,cap)
	for seed in 512:
		if Drop.sample_uint32(seed,id)*Drop.SCALE<chance*Drop.UINT32_RANGE:return seed
	return -1

func verify_case(path:String,rank:int,fatal:bool,cap:int)->void:
	var stage:=Node2D.new()
	_tree.root.add_child(stage)
	var ship:=Ship.instantiate()
	stage.add_child(ship)
	ship.set_physics_process(false)
	ship.set_process_input(false)
	ship.position=Vector2(360,850)
	var boss:=load("res://combat/"+path+".tscn").instantiate() as Terminal
	check(boss!=null,"Missing terminal "+path)
	if boss==null:stage.free();return
	var run:=State.new()
	run.configure_rules(State.Rules.CORE_V1,State.TerminalTie.FATAL_CONTACT,3)
	run.primary_tier_cap=cap
	run.reset(rank)
	boss.run=run
	boss.ship=ship
	boss.field_rect=Field.CLASSIC
	boss.rc2_redesign=cap==20
	stage.add_child(boss)
	boss.set_physics_process(false)
	var director:=Director.new(Opening)
	var pickup_range:=PickupRange.new(run,director)
	pickup_range.physical_drop_origins=true
	var geometry:=accepted_geometry(boss)
	check(not geometry.is_empty(),"No actual exposed component geometry: "+path)
	if geometry.is_empty():stage.free();return
	var expected:=900 if cap==20 else 1500
	var seed:=admitted_seed(boss,geometry.part,expected,cap)
	check(seed>=0,"No deterministic low recovery seed for "+path)
	var recovery:=Rule.new(boss,stage,seed,expected)
	pickup_range.adaptive_offer_removed.connect(recovery.removed)
	var position:=stage.to_local(boss.to_global(geometry.to))
	check(boss.hit_target(geometry.from,geometry.to,1000) and boss.hp[geometry.part]==0 and not boss.core_destroyed(),"Actual component contact, core still live: "+path)
	check(not pickup_range.has_adaptive_offer(),"No drop is spawned before accepted damage settlement")
	if fatal:
		run.advance(1.0/60)
		run.queue_core_contact(State.ContactSource.BOSS,43,&"terminal-micro-fixture-contact","Boss contact",0.5)
		run.settle_core_contacts(false)
		check(not run.is_alive(),"Real Core fatal settlement at rank one")
	recovery.settle(run,pickup_range,0)
	if rank==1 and not fatal:
		check(pickup_range._pickups.size()==1,"Actual unique terminal pickup: "+path)
		if pickup_range._pickups.size()==1:
			var item=pickup_range._pickups[0]
			check(item.position==position and item.provenance==&"terminal_part_destroyed" and item.physical and run.primary_tier==1,"Actual part coordinates before physical collection: "+path)
			boss.actual_part_damage.emit(geometry.part,true)
			recovery.settle(run,pickup_range,0)
			check(pickup_range._pickups.size()==1,"Duplicate damage signal cannot create another offer")
			pickup_range.advance_pickups(1.0/60,Field.CLASSIC,position,position)
			check(run.primary_tier==2 and not pickup_range.has_adaptive_offer() and run.pending_unlocks.is_empty(),"Only physical collection raises rank, never career ownership")
			if boss.hp.size()>2:
				var followup:=accepted_geometry(boss)
				check(not followup.is_empty() and followup.part!=geometry.part,"A different real component remains available: "+path)
				if not followup.is_empty():
					check(boss.hit_target(followup.from,followup.to,1000) and boss.hp[followup.part]==0,"Actual second component death: "+path)
					recovery.settle(run,pickup_range,0)
					check(not pickup_range.has_adaptive_offer() and run.primary_tier==2,"A second part cannot pay after the first pickup is spent")

	else:
		check(not pickup_range.has_adaptive_offer() and run.primary_tier==rank,"No at-target, capped or fatal offer: "+path)
	recovery.finish(pickup_range,&"retry")
	check(not pickup_range.has_adaptive_offer(),"Attempt cleanup clears offers")
	rows+=1
	stage.free()

func verify(tree:SceneTree)->bool:
	_tree=tree
	for i in BOSSES.size():
		var path:String=BOSSES[i]
		var cap:=20 if i<6 else 30
		var target_rank:=9 if cap==20 else 15
		for spec in [[1,false],[1,true],[target_rank,false],[cap,false]]:
			verify_case(path,spec[0],spec[1],cap)
	print("Q07 actual terminal component cases=%d failures=%d" % [rows,failures])
	return rows==48 and failures==0
