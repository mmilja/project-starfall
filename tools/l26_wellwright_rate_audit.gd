extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
const Well:=preload("res://combat/strategy/wellwright_pattern.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for right in [false,true]:
		for rate in [1,2]:
			for cancel in [false,true]:
				var enc:=CombatEncounter.new();enc.id=&"well_rate_fixture"
				var wave:=Dynamic.add_packet(enc,"well_rate","horizon_wellwright","base",right);enc.waves.append(wave)
				Dynamic.apply_pressure_revision(enc,wave,"event_horizon",5,right)
				if rate==2:Density.apply_double_rate(enc,wave)
				var source:SpawnEvent=wave.spawns.filter(func(a):return String(a.id).ends_with("_well"))[0]
				var director:=Director.new(enc)
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				director.reset()
				var warnings:Dictionary={};var seen:Dictionary={};var got:Array[float]=[];var expected:Array[float]=[]
				var cancellation:=source.at_seconds+source.attack_at_seconds+.15
				for i in Well.count(rate):
					var clock:=source.at_seconds+Well.clock(source.attack_at_seconds,i,rate)
					if not cancel or clock<cancellation:expected.append(clock)
				for tick in range(1,481):
					var time:=tick/60.0;director.advance(time)
					var actor:=director._member(source.id,time)
					if cancel and is_equal_approx(time,cancellation) and actor!=null:director.damage(actor,actor.health);actor=null
					director.resolve_specials()
					if actor!=null:
						if rate==1 and actor.lane_locked and not warnings.has(actor.next_attack_at):warnings[actor.next_attack_at]=time
						if rate==2:
							for cue in actor.well_pending:
								if not warnings.has(cue.at):warnings[cue.at]=time
					for pulse in director.mines:
						if pulse.deploying_enemy_id!=source.id or seen.has(pulse):continue
						seen[pulse]=true
						if pulse.threat_source==null or pulse.threat_source.authored_id!=source.id or pulse.threat_source.launch_anchor!=pulse.origin:failures+=1
						var first_warn:=INF
						for clock in warnings:
							if absf(float(clock)-pulse.active_at)<.0001:first_warn=warnings[clock];break
						if not is_finite(first_warn) or pulse.active_at-first_warn<Well.WARNING-.0001:failures+=1
						if not is_equal_approx(pulse.ends_at-pulse.active_at,Well.DURATION):failures+=1
						got.append(pulse.active_at)
				var ok:=got.size()==expected.size()
				if ok:
					for i in expected.size():
						if absf(got[i]-expected[i])>.0001:ok=false
				if not ok:failures+=1
				checked+=1
				print("L26 Wellwright "+JSON.stringify({"right":right,"rate":rate,"cancel":cancel,"actual":got,"expected":expected,"warnings":warnings.size(),"ok":ok}))
	print("L26 Wellwright checked=",checked," failures=",failures);quit(int(failures!=0))
