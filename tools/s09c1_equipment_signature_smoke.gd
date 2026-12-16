extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Run:=preload("res://combat/run_state.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	Dynamic._rook(enc,wave,"demo","base",0.0,right)
	enc.waves.append(wave)
	return enc
func drive(result:Dictionary,module:StringName,right:bool,hit_player:bool)->void:
	var d:=Director.new(result.encounter)
	check(d.validation_errors.is_empty(),"Valid actual source")
	var scene:=Sortie.new()
	scene._waves=d
	scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var committed:Array=[]
	var actual_bolts:Array=[]
	var lanes:Array=[]
	scene.hostile_bolt_committed.connect(func(b):actual_bolts.append(b))
	scene.equipment_demonstration_committed.connect(func(m,source,index,bolts):committed.append([m,source,index,bolts]))
	scene._threats.lane_fired.connect(func(at):lanes.append(at))
	d.reset()
	var blocked:=false
	var killed:=false
	var serial:=-1
	var safe:Vector2=Vector2(72 if right else 648,864)
	var moving:=false
	var ship:=safe
	var positioned:=false
	scene._previous_ship_position=safe
	for tick in range(1,901):
		var now:=tick/60.0
		scene.run.advance(1.0/60.0)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id!=&"demo":continue
			serial=a.serial
			if not blocked and a.position.y>50 and d.field_shield_active(a):
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true),"Actual protected source collision")
				check(a.health==hp and a.field_shield_hit_at==now,"Actual shield blocks premature removal")
				blocked=true
			if blocked and not d.field_shield_active(a) and not killed:
				d.damage(a,a.health);killed=a.health==0
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if hit_player and not positioned and not actual_bolts.is_empty():
			var b=actual_bolts[0]
			var flight:float=(864.0-b.position.y)/b.velocity.y
			ship=Vector2(b.position.x+b.velocity.x*flight,864)
			check(ship.x>=72 and ship.x<=648,"Actual target line lies within Classic ship reach")
			positioned=true
		for b in scene._bolts:
			if b.age>0 and b.position.distance_to(b.threat_source.launch_anchor)>5:moving=true
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene._previous_ship_position=ship
		scene.run.settle_core_contacts()
		if killed and scene._bolts.is_empty():break
	check(blocked and killed and moving and scene.run.is_alive() and scene.run.core_unshielded_contacts==(1 if hit_player else 0),"Real shield, flight, actual contact or dodge, and vulnerable interval")
	check(scene.run.primary_tier==(2 if hit_player else 3),"Actual Core tier settlement")
	check(committed.size()==Demo.count(module) and lanes.is_empty(),"Finite signature not extra generic Rook volleys")
	var total:=0
	for i in committed.size():
		var entry:Array=committed[i]
		var rays:=Demo.shots(module,i)
		check(entry[0]==module and entry[1].authored_id==&"demo" and entry[1].instance_serial==serial and entry[2]==i and entry[3].size()==rays.size(),"Actual typed emission and parent serial")
		for j in entry[3].size():
			var b=entry[3][j]
			check(b in actual_bolts and b.serial==total and b.threat_source.instance_serial==serial and b.threat_source.launch_anchor.is_equal_approx(entry[1].launch_anchor+rays[j].offset) and b.velocity.is_equal_approx(rays[j].velocity),"Proof backed by actual live bolt identity and geometry")
			total+=1
	check(total==actual_bolts.size(),"All actual bolt commits accounted")
	if module==Demo.CROSSLINE and actual_bolts.size()==2:check(actual_bolts[0].velocity.x*actual_bolts[1].velocity.x<0,"Alternating angles from same physical source")
	if module==Demo.SPREADER and actual_bolts.size()==3:check(actual_bolts[0].velocity.x<0 and actual_bolts[1].velocity.x==0 and actual_bolts[2].velocity.x>0,"Three true fan rays")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		for module in [Demo.SPREADER,Demo.CROSSLINE]:
			var enc:=fixture(right)
			var before:=Pacing.signature(enc)
			var result:=Variants.equipment_demo(enc,&"intro",&"demo",module,4096)
			check(result.ok,"Paid actual demo "+str(module)+": "+str(result.get("reason","")))
			if not result.ok:continue
			check(Pacing.signature(enc)==before and result.signature!=before,"No original source mutation")
			check(not Variants.equipment_demo(enc,&"intro",&"demo",module,result.debit_q-1).ok,"Underpaid actual source rejected")
			check(not Variants.equipment_demo(enc,&"intro",&"demo",&"not_real_equipment",4096).ok,"Unsupported signature refused")
			check(result.proof.hazards.size()==Demo.count(module),"All actual commitment envelopes")
			for hit_player in [false,true]:drive(result,module,right,hit_player);cases+=1
	print("S09c1 actual primary signature cases=%d failures=%d"%[cases,failures])
	quit(failures)
