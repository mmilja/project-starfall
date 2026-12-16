extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Field:=preload("res://combat/combat_field.gd")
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
func drive(result:Dictionary,right:bool,hit_player:bool)->void:
	var d:=Director.new(result.encounter);var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	var actual:Array=[];var proof:Array=[];var generic:Array=[];var credited:Array=[]
	d.enemy_defeated.connect(func(serial):credited.append(serial))
	scene.hostile_bolt_committed.connect(func(b):actual.append(b))
	scene.equipment_demonstration_rail_pierced.connect(func(b,s,hp,after):proof.append([b,s,hp,after]))
	scene.equipment_demonstration_committed.connect(func(m,s,i,bs):generic.append(m))
	d.reset()
	var safe:=Vector2(72 if right else 648,864);var ship:=safe
	scene._previous_ship_position=ship
	var source_blocked:=false;var panel_blocked:=false;var killed:=false;var source_serial:=-1;var panel_serial:=-1
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==&"demo":
				source_serial=a.serial
				if not source_blocked and a.position.y>50 and d.field_shield_active(a):
					var hp:int=a.health;check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Physical shield before real penetration");source_blocked=true
				if source_blocked and not killed and d.can_damage(a):
					check(proof.size()==1,"Shield through actual small hull penetration")
					d.damage(a,a.health);killed=a.health==0
			elif a.spawn.demo_rail_panel_for==&"demo":
				panel_serial=a.serial
				if not panel_blocked and a.position.y>50 and d.field_shield_active(a):
					var hp:int=a.health;check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp,"Visible finite panel shield blocks early removal");panel_blocked=true
		scene._threats.advance(d.live_enemies,now,ship,ship)
		if hit_player and not actual.is_empty():ship=Vector2(actual[0].threat_source.launch_anchor.x,864)
		scene._advance_bolts(1.0/60.0,Field.CLASSIC,ship)
		scene.run.settle_core_contacts();scene._previous_ship_position=ship
		if killed and scene._manifest_safe_boundary():break
	check(source_blocked and panel_blocked and killed and actual.size()==1 and proof.size()==1 and generic.is_empty(),"Actual physical source, panel and piercing completion not mere launch")
	if actual.size()==1 and proof.size()==1:
		var b=actual[0];check(proof[0][0]==b and proof[0][1]==panel_serial and proof[0][2]>proof[0][3] and b.demonstration_pierced_serial==panel_serial and b.threat_source.instance_serial==source_serial and panel_serial!=source_serial,"Real small hull lost health and same real bolt continued")
	check(panel_serial not in credited and source_serial in credited,"Hostile pierced panel grants no player kill credit")
	check(scene.run.primary_tier==(2 if hit_player else 3),"Actual continuing rail reaches player or drains on dodge")
	scene.free()
func _run()->void:
	var cases:=0
	for right in [false,true]:
		var enc:=fixture(right)
		var result:=Variants.equipment_demo(enc,&"intro",&"demo",Demo.RAIL,4096)
		check(result.ok,"Paid actual rail source "+str(result.get("reason","")))
		if not result.ok:continue
		check(not Variants.equipment_demo(enc,&"intro",&"demo",Demo.RAIL,result.debit_q-1).ok,"Unpaid rail and real panel rejected")
		for hit in [false,true]:drive(result,right,hit);cases+=1
	print("S09c8 actual rail pierce cases=%d failures=%d"%[cases,failures])
	quit(failures)
