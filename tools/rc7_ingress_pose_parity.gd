extends SceneTree
## Game fixture only: compare optimized sampling to original, including exact
## tick threshold, overlap boundary, invisible position, reveal and fallback.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Ambush:=preload("res://combat/encounters/ambush_event.gd")
var checks:=0
var failures:=0
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("INGRESS PARITY FAIL ",what)
func fixture(seconds:float,positions:Array,offset:=0.0,reveal:=0.0,counted:=true)->Dictionary:
	var cat:=Catalog.new(null)
	var wave:=WaveDefinition.new();wave.id=&"probe"
	for i in 2:
		var enemy:=EnemyDefinition.new();enemy.id=StringName("enemy_%d"%i);enemy.radius=10.0
		var route:=FlightRoute.new();route.id=StringName("route_%d"%i);route.travel_seconds=seconds;route.points=PackedVector2Array(positions[i])
		var actor:=SpawnEvent.new();actor.id=&"probe_count_0" if i==0 and counted else StringName("probe_%d"%i);actor.enemy_id=enemy.id;actor.route_id=route.id;actor.at_seconds=offset if i==1 else 0.0
		cat.enemies[enemy.id]=enemy;cat.routes[route.id]=route;wave.spawns.append(actor)
	if reveal!=0.0:
		var ambush:=Ambush.new();ambush.spawn_id=wave.spawns[1].id;ambush.reveal_start=reveal;wave.ambushes.append(ambush)
	return {"wave":wave,"cat":cat}
func verify(f:Dictionary,expected:bool,what:String)->void:
	check(Dynamic._clean_count_ingress_reference(f.wave,f.cat)==expected,"reference "+what)
	check(Dynamic.clean_count_ingress(f.wave,f.cat)==expected,"optimized "+what)
func _initialize()->void:
	var shared:=[[Vector2(100,100)],[Vector2(100,100)]]
	verify(fixture(14.5/60,shared),true,"14 consecutive ticks")
	verify(fixture(15.5/60,shared),false,"15 consecutive ticks")
	verify(fixture(30.5/60,[[Vector2(100,100)],[Vector2(120,100)]]),true,"exact radius sum is not overlap")
	verify(fixture(30.5/60,[[Vector2(100,100)],[Vector2(119.9,100)]]),false,"strictly inside radius sum")
	verify(fixture(30.5/60,[[Vector2(-50,-50)],[Vector2(-50,-50)]]),true,"invisible overlapping routes")
	verify(fixture(30.5/60,shared,0.0,17.0/60),true,"ambush delays overlap to 13 ticks")
	verify(fixture(30.5/60,shared,0.0,15.0/60),false,"ambush delays overlap to 15 ticks")
	verify(fixture(30.5/60,shared,0.0,0.0,false),true,"non-count actors")
	var f:=fixture(30.5/60,shared)
	verify(f,false,"first live geometry")
	f.cat.routes[&"route_1"].points=PackedVector2Array([Vector2(999,999)])
	verify(f,true,"mutated live geometry recalculated")
	# Out-of-range author inputs use the exact legacy fallback, not an
	# unbounded precomputed array. Here the windows do not overlap.
	verify(fixture(121.0,shared,1000.0),true,"bounded fallback")
	print("RC7 INGRESS PARITY checks=",checks," failures=",failures)
	quit(int(failures>0))
