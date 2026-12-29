extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
var checks:=0;var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("DISTANCE CACHE FAIL ",label)
func path(x:float)->FlightRoute:
	var p:=FlightRoute.new();p.points=PackedVector2Array([Vector2(x,-45),Vector2(x+5,300),Vector2(x+100,40)]);p.travel_seconds=2.3;return p
func expected(a:FlightRoute,sa:float,b:FlightRoute,sb:float,begin:int,end:int)->PackedFloat64Array:
	var values:=PackedFloat64Array()
	for tick in range(begin,end):
		var pa:=a.position_at(float(tick)/60-sa);var pb:=b.position_at(float(tick)/60-sb)
		values.append(pa.distance_to(pb) if D.Field.CLASSIC.has_point(pa) and D.Field.CLASSIC.has_point(pb) else INF)
	return values
func match_pose(a:FlightRoute,sa:float,b:FlightRoute,sb:float,begin:int,end:int,label:String)->void:
	check(D._ingress_pair_distances(a,sa,b,sb,begin,end)==expected(a,sa,b,sb,begin,end),label)
func _initialize()->void:
	var a:=path(100);var b:=path(118);var sa:=0.137;var sb:=0.153;var begin:=10;var end:=130
	var reference:=expected(a,sa,b,sb,begin,end)
	var first:=D._ingress_pair_distances(a,sa,b,sb,begin,end)
	check(first==reference,"cold exact distances")
	first[20]=999.0
	match_pose(a,sa,b,sb,begin,end,"miss result detached")
	var second:=D._ingress_pair_distances(a,sa,b,sb,begin,end);second[20]=999.0
	match_pose(a,sa,b,sb,begin,end,"hit result detached")
	var other:=path(100);other.id=&"other";match_pose(other,sa,b,sb,begin,end,"same live geometry different resource")
	match_pose(b,sb,a,sa,begin,end,"reversed pair")
	match_pose(a,sa,b,sb,begin+1,end-1,"different exact tick range")
	a.points[1]=Vector2(105.0001,300);match_pose(a,sa,b,sb,begin,end,"tiny coordinate mutation")
	b.travel_seconds=2.30000001;match_pose(a,sa,b,sb,begin,end,"duration precision")
	match_pose(a,sa,b,sb+0.000000001,begin,end,"start precision")
	var base:=D._ingress_distance_cache.size()
	a.travel_seconds=20.0;b.travel_seconds=20.0;match_pose(a,sa,b,sb,begin,1150,"oversize uncached")
	check(D._ingress_distance_cache.size()==base,"oversize not stored")
	a=path(100);b=path(118)
	for i in 550:
		b.points[0]=Vector2(100+i,100)
		match_pose(a,sa,b,sb,begin,end,"eviction distance %d"%i)
	check(D._ingress_distance_cache.size()<=D.MAX_PAIR_DISTANCE_CACHE,"bounded count")
	# Reuse identical exact distance arrays across changed radii; fresh strict
	# pair comparisons must still switch between overlap and no overlap.
	var catalog:=preload("res://combat/encounters/encounter_catalog.gd").new(null)
	var wave:=WaveDefinition.new();wave.id=&"probe"
	for i in 2:
		var e:=EnemyDefinition.new();e.id=StringName("e%d"%i);e.radius=10.0
		var p:=FlightRoute.new();p.id=StringName("p%d"%i);p.points=PackedVector2Array([Vector2(100+20*i,100)]);p.travel_seconds=1.0
		var actor:=SpawnEvent.new();actor.id=&"probe_count_0" if i==0 else &"probe_other";actor.enemy_id=e.id;actor.route_id=p.id;wave.spawns.append(actor);catalog.enemies[e.id]=e;catalog.routes[p.id]=p
	check(D.clean_count_ingress(wave,catalog) and D._clean_count_ingress_reference(wave,catalog),"strict radius boundary")
	catalog.enemies[&"e0"].radius=10.01
	check(not D.clean_count_ingress(wave,catalog) and not D._clean_count_ingress_reference(wave,catalog),"radius change recalculated")
	print("RC7 DISTANCE CACHE checks=",checks," failures=",failures)
	quit(int(failures>0))
