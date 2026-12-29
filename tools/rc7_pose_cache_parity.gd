extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
var checks:=0;var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("POSE CACHE FAIL ",label)
func path()->FlightRoute:
	var p:=FlightRoute.new();p.points=PackedVector2Array([Vector2(100,-45),Vector2(105,300),Vector2(200,40)]);p.travel_seconds=2.3;return p
func _initialize()->void:
	var p:=path();var start:=0.137
	var reference:=D._ingress_pose_samples_uncached(p,start)
	var first:=D._ingress_pose_samples(p,start)
	check(first==reference,"cold exact")
	var other:=path();other.id=&"different_id";check(D._ingress_pose_samples(other,start)==reference,"equal values distinct resource")
	first.positions[0]=Vector2(999,999);first.visible[0]=1-first.visible[0];first.min_x=-500
	check(D._ingress_pose_samples(p,start)==reference,"caller mutation detached")
	var second:=D._ingress_pose_samples(p,start);second.positions[0]=Vector2(-1,-1);second.visible[0]=1-second.visible[0]
	check(D._ingress_pose_samples(p,start)==reference,"hit mutation detached")
	p.points[1]=Vector2(105.0001,300)
	check(D._ingress_pose_samples(p,start)==D._ingress_pose_samples_uncached(p,start),"tiny coordinate mutation")
	p.travel_seconds=2.30000001;check(D._ingress_pose_samples(p,start)==D._ingress_pose_samples_uncached(p,start),"duration precision")
	check(D._ingress_pose_samples(p,start+0.000000001)==D._ingress_pose_samples_uncached(p,start+0.000000001),"start precision")
	var base:=D._ingress_sample_cache.size()
	p.travel_seconds=20.0;check(D._ingress_pose_samples(p,start)==D._ingress_pose_samples_uncached(p,start),"oversize uncached")
	check(D._ingress_sample_cache.size()==base,"oversize not stored")
	p=path()
	for i in 300:
		p.points[0]=Vector2(100+i,100)
		check(D._ingress_pose_samples(p,start)==D._ingress_pose_samples_uncached(p,start),"eviction pose %d"%i)
	check(D._ingress_sample_cache.size()<=D.MAX_INGRESS_SAMPLE_CACHE,"bounded count")
	print("RC7 POSE CACHE checks=",checks," failures=",failures)
	quit(int(failures>0))
