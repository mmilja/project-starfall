extends SceneTree
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Variant:=preload("res://combat/strategy/physical_source_variants.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	call_deferred("verify")
func source(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var stock:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"bastion")[0]
	enc.enemies.append(stock)
	var route:=FlightRoute.new();route.id=&"armor_path";route.travel_seconds=16.0;route.exits_on_completion=true
	var x:=536.0 if right else 184.0
	route.points.append(Vector2(x,-50))
	for i in 9:route.points.append(Vector2(x,250))
	route.points.append(Vector2(x,-50))
	enc.routes.append(route)
	var a:=SpawnEvent.new();a.id=&"armor";a.enemy_id=stock.id;a.route_id=route.id;a.attack_at_seconds=3.0;a.attack_interval_seconds=4.0;a.core_open_seconds=2.8
	var clear:=WaveClear.new();clear.id=&"clear";enc.clear_conditions.append(clear)
	var w:=WaveDefinition.new();w.id=&"armor_wave";w.clear_id=clear.id;w.spawns.append(a);enc.waves.append(w)
	return enc
func drive(result:Dictionary,cycles:int,right:bool,hit:bool)->void:
	var d:=Director.new(result.encounter);check(d.validation_errors.is_empty(),"Actual variant validates")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(6)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.heavy_fired.connect(scene._launch_heavy)
	var committed:Array=[];scene.hostile_bolt_committed.connect(func(b):committed.append(b))
	var blocked:Dictionary={};var opened:Dictionary={};var final_open:=false;var killed:=false
	var ship:=Vector2((536.0 if right else 184.0) if hit else (72.0 if right else 648.0),864)
	scene._previous_ship_position=ship;d.reset()
	for tick in range(1,1100):
		var now:=tick/60.0
		scene.run.advance(1.0/60.0);d.advance(now)
		scene._threats.advance(d.live_enemies,now,ship,ship)
		for a in d.live_enemies.duplicate():
			if a.position.y<50:continue
			var n:int=a.expert_defense_commits
			var hp:int=a.health
			if d.field_shield_active(a) and not blocked.has(n):
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,1,null,true) and a.health==hp and a.field_shield_hit_at==now,"Actual closed shield intercepts and records impact")
				blocked[n]=true
			elif not d.field_shield_active(a) and n>0 and not opened.has(n):
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,1,null,true) and a.health==hp-1,"Actual firing exposure accepts hull damage")
				opened[n]=true
			if n==cycles and now>a.core_open_until+.2 and not final_open:
				check(not d.field_shield_active(a) and d.can_damage(a),"Finite final opening remains; no extra shield cycle")
				final_open=true
			if final_open and now>=14.5 and not killed:
				d.damage(a,a.health);killed=a.health==0
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene._previous_ship_position=ship;scene.run.settle_core_contacts()
		if killed and scene._bolts.is_empty():break
	check(blocked.size()==cycles and opened.size()==cycles and final_open and killed,"Every reformed shield and real opening exercised")
	check(committed.size()==cycles and scene.run.is_alive() and scene.run.core_unshielded_contacts==(cycles if hit else 0),"Exactly finite sourced bolts and actual dodge/hit")
	for b in committed:check(b.threat_source.authored_id==&"armor" and b.velocity.y>0,"Real visible armored muzzle")
	scene.free()
func verify()->void:
	var cases:=0
	for right in [false,true]:
		for cycles in [2,3]:
			var base:=source(right);var before:=Pacing.signature(base)
			var result:=Variant.expert_defense(base,&"armor_wave",&"armor",cycles,4096)
			check(result.ok,"Paid finite Expert shield branch "+str(result.get("reason","")))
			if not result.ok:continue
			check(Pacing.signature(base)==before and result.signature!=before and result.proof.hazards.size()==cycles,"Source immutable and exact finite paid attack spans")
			check(not Variant.expert_defense(base,&"armor_wave",&"armor",cycles,result.debit_q-1).ok and not Variant.expert_defense(base,&"armor_wave",&"armor",4,4096).ok,"Underpaid or endless policy rejected")
			for hit in [false,true]:drive(result,cycles,right,hit);cases+=1
	print("S09e1 actual Expert armored cases=%d failures=%d"%[cases,failures])
	quit(1 if failures>0 else 0)
