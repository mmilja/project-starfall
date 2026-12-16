extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Horizon:=preload("res://combat/encounters/event_horizon.tres")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Run:=preload("res://combat/run_state.gd")
const GravityPath:=preload("res://combat/encounters/gravity_curve.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(right:bool,convoy:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	if convoy:
		enc.waves.append(Dynamic.add_packet(enc,"fleet","fleet_orders","base",right))
	else:
		var w:=WaveDefinition.new();w.id=&"curve"
		var clear:=WaveClear.new();clear.id=&"curve_clear";enc.clear_conditions.append(clear);w.clear_id=clear.id
		Dynamic._rook(enc,w,"curve_relief","base",3.0,not right)
		for wave in Horizon.waves:
			for event in wave.curves:
				if event.emitter.is_empty() and event.warning_at==1.0 and event.attack_id.is_empty() and event.additional_mirrors.is_empty():
					var copy:=event.duplicate() as WaveDefinition.CurveEvent
					copy.mirrored=right;w.curves.append(copy);break
			if not w.curves.is_empty():break
		enc.waves.append(w)
	return enc
func run_case(result:Dictionary,convoy:bool,early:bool,right:bool)->void:
	var d:=Director.new(result.encounter)
	check(d.validation_errors.is_empty(),"Actual variant catalog")
	var range_tool:=RangeTool.new(Run.new(),d)
	var calls:Array=[]
	var children:Array=[]
	var curves:Array=[]
	d.convoy_deployed.connect(func(source,serial,bay,ids):calls.append([source,serial,bay,ids]))
	d.convoy_child_entered.connect(func(serial,child_serial,child,origin):children.append([serial,child_serial,child,origin]))
	d.curve_launched.connect(func(curve):curves.append(curve))
	d.reset()
	var owner_id:StringName=result.detail.owner
	var serial:=-1
	var blocked:=false
	var killed:=false
	var commit:float=result.detail.call if convoy else result.detail.warning+result.detail.lead
	for tick in range(1,901):
		var now:=tick/60.0
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id!=owner_id:continue
			serial=a.serial
			if not blocked and d.field_shield_active(a) and a.position.y>50:
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true),"Actual shot collided with protected source")
				check(a.health==hp and a.field_shield_hit_at==now,"Shield blocks actual shot and records impact")
				blocked=true
			if blocked and not killed and not d.field_shield_active(a) and ((early and now<commit-.12) or (not early and now>commit and now<commit+.04)):
				d.damage(a,a.health)
				killed=a.health==0
		d.resolve_specials()
		d.resolve_groups()
		# Keep the fixture wave alive until its scheduled sources drain.
		if now>commit+2.0 and killed:break
	check(blocked and killed and serial>=0,"Actual shield and vulnerable source branches")
	check(d.validation_errors.is_empty(),"No actual source runtime errors: "+str(d.validation_errors))
	if convoy:
		check(calls.size()==(0 if early else 1) and children.size()==(0 if early else 2),"Kill before/after commitment controls real finite children")
		if not early and calls.size()==1:
			check(calls[0][1]==serial and calls[0][2].distance_to(result.detail.bay)<.001,"Actual carrier bay and serial")
			for c in children:check(c[0]==serial and c[1]!=serial and c[2] in result.detail.children and c[3].distance_to(result.detail.bay)<.001,"Actual committed child provenance")
	else:
		check(curves.size()==(0 if early else 1),"Kill before/after commitment controls actual immutable curve")
		if not early and curves.size()==1:
			var curve:GravityPath=curves[0]
			check(curve.emitter_id==owner_id and curve.threat_source.instance_serial==serial and curve.threat_source.authored_id==owner_id,"Actual physical hazard provenance")
			var canonical:=GravityPath.new(right)
			for t in [0.0,.4,.8,1.5]:check(curve.position_at(t).distance_to(canonical.position_at(t))<.001,"Canonical curve remains unchanged")

func _run()->void:
	var cases:=0
	var named:=Variants.interactable_curves(Horizon,&"lens_array",[0,1],4096)
	check(named.ok,"Existing named lens variant: "+str(named.get("reason","")))
	check(not Variants.interactable_curves(Horizon,&"lens_array",[0,0],4096).ok,"Duplicate source conversion refused")
	if named.ok:
		check(named.sources.size()==2 and named.sources[0].owner==&"west_lens" and named.sources[1].owner==&"east_lens","Existing named physical emitter retained")
	for right in [false,true]:
		for convoy in [false,true]:
			var enc:=fixture(right,convoy)
			var before:=Pacing.signature(enc)
			var result:=Variants.convoy(enc,&"fleet",&"fleet_courier",4096) if convoy else Variants.interactable_curve(enc,&"curve",0,4096)
			check(result.ok,"Source variant "+str(right)+"/"+str(convoy)+": "+str(result.get("reason","")))
			if not result.ok:continue
			var unpaid:=Variants.convoy(enc,&"fleet",&"fleet_courier",result.debit_q-1) if convoy else Variants.interactable_curve(enc,&"curve",0,result.debit_q-1)
			check(not unpaid.ok,"Underpaid source refused")
			check(result.source_signature==before and Pacing.signature(enc)==before and result.source_signature!=result.signature,"Actual candidate changes source without mutating original")
			if convoy:
				var bad_route:FlightRoute=result.encounter.routes.filter(func(r):return r.id==&"fleet_port_bay_path")[0]
				var original_point:=bad_route.points[0]
				bad_route.points[0]+=Vector2(1,0)
				check(not Catalog.new(result.encounter).errors.is_empty(),"Malformed child origin refused")
				bad_route.points[0]=original_point
			for early in [true,false]:
				run_case(result,convoy,early,right);cases+=1
	print("S09b actual physical source cases=%d failures=%d"%[cases,failures])
	quit(failures)
