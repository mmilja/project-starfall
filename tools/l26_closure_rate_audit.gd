extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Director:=preload("res://combat/wave_director.gd")
var failures:=0
var checked:=0
func _initialize()->void:
	for template in ["colony_mine","colony_tender","horizon_grappler"]:
		var route:="event_horizon" if template=="horizon_grappler" else "dead_colony"
		for right in [false,true]:
			for rate in [1,2]:
				for cancel in [false,true]:
					var enc:=CombatEncounter.new();enc.id=&"closure_rate_fixture"
					var wave:=Dynamic.add_packet(enc,"closure_rate",template,"base",right);enc.waves.append(wave)
					Dynamic.apply_pressure_revision(enc,wave,route,5,right)
					if rate==2:Density.apply_double_rate(enc,wave)
					var director:=Director.new(enc)
					if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
					var owner_id:=&"closure_rate_grappler" if template=="horizon_grappler" else &"closure_rate_lead"
					var expected:Array[float]=[]
					var cues:Dictionary={};var seen:Dictionary={};var actual:Array[float]=[];var sources:Array[StringName]=[]
					if template=="colony_mine":
						var actor:SpawnEvent=wave.spawns.filter(func(a):return a.id==owner_id)[0]
						expected.append(actor.attack_at_seconds)
						if rate==2 and not cancel:expected.append(actor.second_mine_clock())
					elif template=="colony_tender":
						for rail in wave.rails:
							if not cancel or rail.cadence_parent_id.is_empty():expected.append(rail.warning_at)
					else:
						for event in wave.tethers:
							if not cancel or event.cadence_parent_id.is_empty():expected.append(event.active_at())
					var cancel_time:=float(expected[0])+.15
					var on_rail:=func(owner,id,committed,at):
						if owner!=owner_id:failures+=1
						if committed:
							actual.append(at)
							var rail:WaveDefinition.Rail=wave.rails.filter(func(r):return r.attack_id==id)[0]
							var projector=director.rail_projector(rail)
							if projector==null or not cues.has(id) or at-cues[id]<.6-.0001:failures+=1
							else:sources.append(projector.id)
					var on_tether:=func(id,committed,at):
						if committed:
							actual.append(at)
							var event:TetherSweep=wave.tethers.filter(func(t):return t.id==id)[0]
							if director._member(event.owner_id,at)==null or director._member(event.anchor_id,at)==null:failures+=1
					director.controller_resolved.connect(on_rail);director.belt.resolved.connect(on_tether);director.reset()
					var tails:Dictionary={}
					for tick in range(1,481):
						var time:=tick/60.0;director.advance(time)
						var live:=director._member(owner_id,time)
						if cancel and is_equal_approx(time,cancel_time) and live!=null:
							director.damage(live,live.health);live=null
						director.resolve_specials();director.resolve_controllers();director.resolve_belt()
						if template=="colony_mine":
							if live!=null and is_finite(live.warned_attack_at) and not cues.has(live.warned_attack_at):cues[live.warned_attack_at]=time
							for mine in director.mines:
								if mine.deploying_enemy_id!=owner_id or seen.has(mine):continue
								seen[mine]=true
								var source=mine.threat_source
								var first_warn:=INF
								for clock in cues:
									if absf(float(clock)-source.committed_at)<.0001:first_warn=cues[clock];break
								if source==null or source.launch_anchor!=mine.origin or source.committed_at-first_warn<.6-.0001:failures+=1
								actual.append(source.committed_at);sources.append(source.authored_id)
						elif template=="colony_tender":
							for id in director.activations:
								var a=director.activations[id]
								if a.charging and not cues.has(id):cues[id]=time
							var rail=director.current_rail()
							if rail!=null and director.rail_active(rail):tails[rail.attack_id]=true
						else:
							for event in wave.tethers:
								if time>event.active_at() and time<event.ends_at():
									var p:=Vector2(event.x_at(time),864.0)
									if event.id in director.belt.contact_sources(p,p,time-1.0/60,time,12.0):tails[event.id]=true
					var ok:=actual.size()==expected.size()
					if ok:
						for i in expected.size():
							if absf(actual[i]-expected[i])>.0001:ok=false
					if template=="colony_tender" and rate==2 and not cancel and (sources.size()!=2 or sources[0]!=sources[1]):ok=false
					if template=="colony_mine" and rate==2 and not cancel and (sources.size()!=2 or sources[0]==sources[1]):ok=false
					if template!="colony_mine" and tails.size()!=expected.size():ok=false
					if not ok:failures+=1
					checked+=1
					print("L26 closure "+JSON.stringify({"template":template,"right":right,"rate":rate,"cancel":cancel,"actual":actual,"expected":expected,"sources":sources,"tails":tails.size(),"ok":ok}))
					director.controller_resolved.disconnect(on_rail);director.belt.resolved.disconnect(on_tether)
	print("L26 closure checked=",checked," failures=",failures);quit(int(failures!=0))
