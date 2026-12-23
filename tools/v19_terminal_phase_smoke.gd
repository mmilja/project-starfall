extends SceneTree
const Calibration:=preload("res://combat/terminal_calibration.gd")
const REGENT:=preload("res://combat/brood_regent.tscn")
const CUSTODIAN:=preload("res://combat/gravity_custodian.tscn")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func frames(boss:Node,n:int)->void:
	for _i in range(n):boss.run.advance(1.0/60);boss.advance_pattern(1.0/60)
func _initialize()->void:verify.call_deferred()
func verify()->void:
	var hive=REGENT.instantiate();var hsource:={"ok":true,"route":"the_hive","mode":"normal"}
	hive.configure_core_campaign_organ_window(hsource);require(Calibration.apply(hive,hsource),"Exact calibrated Regent fixture")
	hive.rc2_redesign=true;root.add_child(hive);hive.set_physics_process(false)
	var origins:Array=[]
	hive.bolt_launched.connect(func(origin,_direction):origins.append({"origin":origin,"source":String(hive.emitting_bolt_source.authored_id)}))
	hive.damage_part(2,hive.hp[2]);frames(hive,110)
	require(origins.size()==1 and origins[0].source.ends_with("/assembly") and origins[0].origin==hive.target_center(1),"Destroy organ cancels its own bolt, real surviving assembly still fires")
	hive.damage_part(1,hive.hp[1]);frames(hive,300);require(origins.size()==1,"Both destroyed physical hardpoints stop emitting")
	# Re-enter a full next open interval from opposite side. The current
	# physical hull must finish moving while a useful aim window remains.
	while hive.beat!=hive.Beat.OPEN:frames(hive,1)
	frames(hive,68);var pos:Vector2=hive.target_center(0);frames(hive,24)
	require(hive.exposed(0) and hive.target_center(0).is_equal_approx(pos),"Regent settles before exposure ends")
	hive.queue_free();await process_frame
	var cases:=0
	for after_commit in [false,true]:
		var horizon=CUSTODIAN.instantiate();var source:={"ok":true,"route":"event_horizon","mode":"normal"}
		horizon.configure_core_campaign_hull(source);require(Calibration.apply(horizon,source),"Exact calibrated Custodian fixture")
		horizon.rc2_redesign=true;root.add_child(horizon);horizon.set_physics_process(false)
		var curves:Array=[];horizon.curve_launched.connect(func(curve):curves.append(curve))
		if after_commit:
			frames(horizon,80);require(curves.size()==1,"Physical regulator launches exactly once")
			var anchor:Vector2=curves[0].threat_source.launch_anchor if curves.size()==1 else Vector2.ZERO
			horizon.damage_part(1,horizon.hp[1]);require(is_equal_approx(horizon.opening_at(),horizon.OPEN_AT),"Committed curve retains original sealed window")
			if curves.size()==1:require(curves[0].threat_source.launch_anchor==anchor,"Committed physical anchor immutable")
			while horizon.cycle==0:frames(horizon,1)
			require(is_equal_approx(horizon.opening_at(),horizon.LEAD),"Next cycle after disarm opens earlier")
			frames(horizon,80);require(horizon.exposed(0) and curves.size()==1,"Disarmed next cycle has no new curve")
		else:
			frames(horizon,25);horizon.damage_part(1,horizon.hp[1]);frames(horizon,55)
			require(horizon.exposed(0) and curves.is_empty(),"Before commitment destruction cancels curve and exposes core early")
		cases+=1;horizon.queue_free();await process_frame
	print("V19 physical flagship phases regent=1 horizon=%d failures=%d"%[cases,failures]);quit(int(failures>0))
