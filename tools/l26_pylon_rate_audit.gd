extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const GravityCurve:=preload("res://combat/encounters/gravity_curve.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for right in [false,true]:
		for rate in [1,2]:
			for cancel in ["none","pylon","lens"]:
				var enc:=CombatEncounter.new();enc.id=&"pylon_rate_fixture"
				var wave:=Dynamic.add_packet(enc,"pylon_rate","horizon_pylon","base",right);enc.waves.append(wave)
				Dynamic.apply_pressure_revision(enc,wave,"event_horizon",5,right)
				if rate==2:Density.apply_double_rate(enc,wave)
				var director:=Director.new(enc)
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				var expected:Array[float]=[3.5]
				if rate==2 and cancel=="none":expected.append(4.5)
				var actual:Array[float]=[];var cue_time:Dictionary={};var resolved:Dictionary={}
				var receive:=func(curve:GravityCurve):
					var source=curve.threat_source
					if source==null or source.authored_id!=&"pylon_rate_lens" or source.launch_anchor!=curve.position_at(0.0):failures+=1;return
					if not cue_time.has(curve.attack_id) or source.committed_at-cue_time[curve.attack_id]<1.0-.0001:failures+=1
					actual.append(source.committed_at)
				var receipt:=func(owner,id,committed,at):
					if owner!=&"pylon_rate_pylon":failures+=1
					resolved[id]=committed
				director.curve_launched.connect(receive);director.controller_resolved.connect(receipt);director.reset()
				for tick in range(1,481):
					var time:=tick/60.0;director.advance(time)
					if cancel!="none" and is_equal_approx(time,3.65):
						var actor:=director._member(StringName("pylon_rate_"+cancel),time)
						if actor!=null:director.damage(actor,actor.health)
					director.resolve_controllers()
					for id in director.activations:
						var activation=director.activations[id]
						if activation.charging and not cue_time.has(id):cue_time[id]=time
				var ok:bool=actual.size()==expected.size() and resolved.size()==rate
				if ok:
					for i in expected.size():
						if absf(actual[i]-expected[i])>.0001:ok=false
				if rate==2 and bool(resolved.get(&"pylon_rate_curve__rate2",false))!=(cancel=="none"):ok=false
				if not ok:failures+=1
				checked+=1
				print("L26 Pylon "+JSON.stringify({"right":right,"rate":rate,"cancel":cancel,"actual":actual,"expected":expected,"resolved":resolved,"ok":ok}))
				director.curve_launched.disconnect(receive);director.controller_resolved.disconnect(receipt)
	print("L26 Pylon checked=",checked," failures=",failures);quit(int(failures!=0))
