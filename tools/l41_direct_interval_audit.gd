extends SceneTree
## Actual production EnemyThreats emission path for every ordinary direct
## firing role, with the same finite body path and warning in both modes.
## This does not claim whole-sortie survival or linked/special coverage.
const Direct:=preload("res://combat/strategy/direct_cadence.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Director:=preload("res://combat/wave_director.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Calibration:=preload("res://combat/pressure/base_increment.gd")
const Field:=preload("res://combat/combat_field.gd")
var failures:=0
func _initialize()->void:
	for behavior:int in Direct.TYPES:
		for rate in [1,2]:
			var route:=FlightRoute.new();route.id=&"fixture_path";route.exits_on_completion=true
			route.points=PackedVector2Array([Vector2(350,240),Vector2(350,240)])
			route.travel_seconds=9.0 if behavior in [Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.BASTION] else 5.8
			var event:=SpawnEvent.new();event.id=&"fixture_actor";event.attack_at_seconds=2.0
			event.firing_rate_multiplier=rate
			event.attack_interval_seconds=2.4
			Calibration.apply_actor(event,behavior,19)
			event.broadside_lanes=PackedVector2Array([Vector2(-16,24),Vector2(16,24)])
			if behavior!=Enemy.Behavior.BASTION:event.attack_interval_seconds=2.4*event.firing_interval_scale
			var hull:=EnemyDefinition.new();hull.behavior=behavior;hull.radius=36.0;hull.health=100
			if rate==2 and not Direct.valid(event,route,behavior,Field.CLASSIC,hull.radius):
				failures+=1;printerr("Invalid fixture ",behavior);continue
			var live:=Director.LiveEnemy.new(7,event,hull,route,false,0.0)
			var active:Array[Director.LiveEnemy]=[live]
			var threats:=Threat.new();var commits:Array[float]=[];var rays:Array[Vector2]=[]
			var record:=func(at:Vector2):
				var source=threats.emitting_source
				if source==null or source.authored_id!=event.id or source.instance_serial!=7 or source.launch_anchor!=at:failures+=1
				else:
					if commits.is_empty() or not is_equal_approx(commits.back(),source.committed_at):commits.append(source.committed_at)
					rays.append(at)
			threats.lane_fired.connect(record);threats.picket_fired.connect(func(at,d):record.call(at));threats.ghostwing_fired.connect(record)
			threats.dreadnought_fired.connect(func(at,d):record.call(at));threats.broadside_fired.connect(func(at,w):record.call(at));threats.heavy_fired.connect(record)
			var expected:=Direct.clocks(event,route,behavior,rate)
			for tick in range(ceili(route.travel_seconds*60)):
				var t:=tick/60.0;live.position=route.position_at(t)
				threats.advance(active,t,Vector2(360,864),Vector2(360,864))
			if commits.size()!=expected.size():failures+=1
			else:
				for i in expected.size():
					if absf(expected[i]-commits[i])>1.0/60+.0001:failures+=1
			print("L41 direct "+JSON.stringify({"behavior":Enemy.Behavior.keys()[behavior],"rate":rate,"expected":expected,"actual":commits,"rays":rays.size()}))
			for signal_name in [&"lane_fired",&"picket_fired",&"ghostwing_fired",&"dreadnought_fired",&"broadside_fired",&"heavy_fired"]:
				for connection in threats.get_signal_connection_list(signal_name):threats.disconnect(signal_name,connection.callable)
	print("L41 actual direct failures=",failures);quit(int(failures!=0))
