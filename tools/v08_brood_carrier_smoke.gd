extends "s09b_physical_source_smoke.gd"
const Present:=preload("res://combat/enemy_presentation.gd")
const Brood:=preload("res://combat/strategy/brood_carrier_pattern.gd")

func run_brood(result:Dictionary,early:bool)->void:
	var d:=Director.new(result.encounter)
	var range_tool:=RangeTool.new(Run.new(),d)
	var calls:Array=[];var children:Array=[]
	d.convoy_deployed.connect(func(source,serial,bay,ids):calls.append([source,serial,bay,ids]))
	d.convoy_child_entered.connect(func(serial,child_serial,child,origin):children.append([serial,child_serial,child,origin]))
	d.reset()
	var owner_id:StringName=result.detail.owner
	var serial:=-1;var blocked:=false;var killed:=false;var commit:float=result.detail.call
	for tick in range(1,901):
		var now:=tick/60.0;d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id!=owner_id:continue
			serial=a.serial
			check(a.definition.model_id==&"brood_carrier" and Present.role_hull(a.definition).resource_path.ends_with("brood_carrier.png"),"Actual distinct Brood Carrier hull")
			if not blocked and d.field_shield_active(a) and a.position.y>50:
				var hp:int=a.health
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,100,null,true) and a.health==hp and a.field_shield_hit_at==now,"Actual finite shield blocks real shot")
				blocked=true
			if blocked and not killed and not d.field_shield_active(a) and ((early and now<commit-.12) or (not early and now>commit and now<commit+.04)):
				d.damage(a,a.health);killed=a.health==0
		d.resolve_specials();d.resolve_groups()
		if now>commit+2.0 and killed:break
	check(blocked and killed and serial>=0,"Visible shield then exposed choice")
	check(d.validation_errors.is_empty(),"Actual bay source integrity "+str(d.validation_errors))
	check(calls.size()==(0 if early else 1) and children.size()==(0 if early else 2),"Precommit interruption or committed pair persists")
	if not early and children.size()==2:
		check(calls[0][1]==serial and calls[0][2].is_equal_approx(result.detail.bay),"Actual carrier commitment")
		for child in children:
			var index:int=result.detail.children.find(child[2])
			check(index>=0 and child[0]==serial and child[1]!=serial and child[3].is_equal_approx(result.detail.origins[index]),"Real separately fitted port/starboard source")
		check(not children[0][3].is_equal_approx(children[1][3]),"Two distinct physical bays, no center teleport")

func _run()->void:
	var cases:=0;var prices:Array[int]=[]
	for right in [false,true]:
		var enc:=fixture(right,true);var before:=Pacing.signature(enc)
		var result:=Variants.brood_carrier(enc,&"fleet",&"fleet_courier",4096)
		check(result.ok,"Actual paired source admission: "+str(result.get("reason","")))
		if not result.ok:continue
		prices.append(result.debit_q)
		check(not Variants.brood_carrier(enc,&"fleet",&"fleet_courier",result.debit_q-1).ok,"Underpaid children/bays rejected")
		check(Pacing.signature(enc)==before and result.source_signature==before,"Original Courier source immutable")
		var forged:=result.encounter.duplicate(true) as CombatEncounter
		var port:FlightRoute=forged.routes.filter(func(r):return r.id==&"fleet_port_brood_bay_path")[0]
		port.points[0]=result.detail.bay
		check(not Catalog.new(forged).errors.is_empty(),"Center substitution cannot forge physical fitted bay")
		for early in [true,false]:run_brood(result,early);cases+=1
	check(cases==4,"Both exact orientations and target priorities")
	print("V08 Brood Carrier cases=%d prices=%s failures=%d"%[cases,prices,failures]);quit(int(failures>0))
