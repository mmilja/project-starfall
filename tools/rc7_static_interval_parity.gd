extends SceneTree
## Compare exact diagnostics with the earlier validator in separate packs.
const Proof:=preload("res://combat/pressure/static_legality.gd")
const Facts:=preload("res://combat/pressure/hardening_pacing.gd")
const FIELD:=Vector2(72,648)
const SPEED:=400.0
const RADIUS:=12.0
const DURATION:=1200
func hazard(id:StringName,start:int,finish:int,band:Vector2,channel:StringName,closure:bool,independent:bool)->Dictionary:
	return {"id":id,"kind":&"rail","span":Vector2i(start,finish),"band":band,"cue":start-30,"channel":channel,"closure":closure,"independent":independent}
func packet(rows:Array,witnesses:Array,introduces:Array=[])->Dictionary:
	return {"duration":DURATION,"envelopes_complete":true,"introduces":introduces,"carriers":0,"groups":0,"meaningful":[Vector2i(0,DURATION)],"hazards":rows,"witnesses":witnesses,"ingress":[&"left",&"right"]}
func stationary(x:float)->Dictionary:
	return {"ingress":&"left" if x==72.0 else &"right","start_band":Vector2(x,x),"end_band":Vector2(x,x),"points":[Vector2(0,x),Vector2(DURATION,x)]}
func _initialize()->void:
	var rng:=RandomNumberGenerator.new();rng.seed=562814
	var cases:Array=[]
	var still:=[stationary(72.0),stationary(648.0)]
	var rows:=[hazard(&"one",600,900,Vector2(300,400),&"same",false,true),hazard(&"two",100,800,Vector2(200,280),&"same",false,true),hazard(&"three",200,1100,Vector2(400,470),&"other",false,true)]
	cases.append(packet(rows,still))
	var conflict:=rows.duplicate(true);conflict.append(hazard(&"four",150,1000,Vector2(200,300),&"third",true,true));conflict.append(hazard(&"five",200,1000,Vector2(200,300),&"fourth",true,true));cases.append(packet(conflict,still))
	var repeated:=rows.duplicate(true);repeated.append(hazard(&"one",899,1000,Vector2(300,400),&"same",false,true));cases.append(packet(repeated,still));repeated=repeated.duplicate(true);repeated[-1].span.x=900;cases.append(packet(repeated,still))
	var touching:=rows.duplicate(true);touching[0].band=Vector2(92,100);cases.append(packet(touching,still))
	var motion:=[{"ingress":&"left","start_band":Vector2(72,72),"end_band":Vector2(648,648),"points":[Vector2(0,72),Vector2(15,72),Vector2(120,648),Vector2(DURATION,648)]},still[1]]
	cases.append(packet(rows,motion));var bad_motion:=motion.duplicate(true);bad_motion[0].points[1].x=0;cases.append(packet(rows,bad_motion))
	# Explicit diagnostic identities and ordering (the earlier validator's
	# first unsafe tick is in author insertion order, not time order).
	var reversed:=rows.duplicate(true);reversed[0].span=Vector2i(700,600);cases.append(packet(reversed,still))
	var empty:=rows.duplicate(true);empty[0].span=Vector2i(600,600);cases.append(packet(empty,still))
	var malformed:=rows.duplicate(true);malformed[0].erase("span");cases.append(packet(malformed,still))
	var bad_band:=rows.duplicate(true);bad_band[0].band=Vector2(400,300);cases.append(packet(bad_band,still))
	bad_band=rows.duplicate(true);bad_band[0].band=Vector2(INF,INF);cases.append(packet(bad_band,still))
	var early:=rows.duplicate(true);early[0].cue=586;cases.append(packet(early,still));early=early.duplicate(true);early[0].cue=585;cases.append(packet(early,still))
	var near:=rows.duplicate(true);near[0].band=Vector2(92.001,100);cases.append(packet(near,still));near=near.duplicate(true);near[0].band=Vector2(91.999,100);cases.append(packet(near,still))
	var order:=[hazard(&"late",700,950,Vector2(300,400),&"a",true,true),hazard(&"early",100,950,Vector2(300,400),&"b",true,true),hazard(&"third",200,500,Vector2(300,400),&"c",true,true)]
	cases.append(packet(order,still));order=order.duplicate(true);order.reverse();cases.append(packet(order,still))
	var tie:=[hazard(&"first",100,600,Vector2(92,100),&"a",false,true),hazard(&"second",100,600,Vector2(90,110),&"b",false,true)]
	cases.append(packet(tie,still));tie=tie.duplicate(true);tie.reverse();cases.append(packet(tie,still))
	var trans:=motion.duplicate(true);trans[0].points=[Vector2(0,72),Vector2(15,72),Vector2(120,648),Vector2(200,648),Vector2(300,72),Vector2(DURATION,72)];trans[0].end_band=Vector2(72,72)
	cases.append(packet(rows,trans))
	for i in 300:
		var random:Array=[]
		for j in rng.randi_range(0,12):
			var start:=rng.randi_range(30,1100);var finish:=rng.randi_range(start+1,DURATION);var x:=rng.randf_range(70,600)
			random.append(hazard(StringName("h%d"%(j if i%7 else j%3)),start,finish,Vector2(x,x+rng.randf_range(0,90)),StringName("c%d"%rng.randi_range(0,4)),rng.randf()<0.17,rng.randf()<0.86))
		cases.append(packet(random,still if i%3 else motion,[&"teaching"] if i%5==0 else []))
	var before:=Time.get_ticks_usec();var results:Array=[];var valid:=0
	for p in cases:
		var result:=Proof.validate(p,FIELD,SPEED,RADIUS);results.append(result);valid+=int(result.ok)
		if results.size()<=21:print("STATIC EXACT ",results.size()," ",result)
	var elapsed:=float(Time.get_ticks_usec()-before)/1000.0
	var digest:=Facts.signature(results)
	print("STATIC INTERVAL PARITY cases=",cases.size()," valid=",valid," digest=",digest," ms=",elapsed)
	quit(int(cases.size()!=321 or valid!=142 or digest!="c490ecbbe4455b2df03232f388ec1511e5236fc3e561c045b9ee9a53d598dc61"))
