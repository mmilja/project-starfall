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
			for cancel in [false,true]:
				var enc:=CombatEncounter.new();enc.id=&"lens_rate_fixture"
				var wave:=Dynamic.add_packet(enc,"lens_rate","lens_cross","base",right);enc.waves.append(wave)
				Dynamic.apply_pressure_revision(enc,wave,"event_horizon",5,right)
				if rate==2:Density.apply_double_rate(enc,wave)
				var director:=Director.new(enc)
				if not director.validation_errors.is_empty():failures+=1;printerr(director.validation_errors);continue
				var expected:Dictionary={};var actual:Dictionary={};var warning:Dictionary={};var overlap:=0
				var first_id:=StringName("lens_rate_lens0")
				var cancel_time:=2.2
				for event in wave.curves:
					if not expected.has(event.emitter):expected[event.emitter]=[];actual[event.emitter]=[]
					var t:=event.warning_at+event.lead
					if not cancel or event.emitter!=first_id or t<cancel_time:expected[event.emitter].append(t)
				var receive:=func(curve:GravityCurve):
					var source=curve.threat_source
					if source==null or source.authored_id!=curve.emitter_id or source.launch_anchor!=curve.position_at(0.0):failures+=1;return
					if not warning.has(curve) or source.committed_at-warning[curve]<1.25-.0001:failures+=1
					actual[source.authored_id].append(source.committed_at)
				director.curve_launched.connect(receive)
				director.reset()
				for tick in range(1,541):
					var time:=tick/60.0;director.advance(time)
					var cues:=director.visible_curve_warnings()
					if cues.size()>1:overlap+=1
					for cue in cues:
						if not warning.has(cue):warning[cue]=time
					if cancel and is_equal_approx(time,cancel_time):
						var actor:=director._member(first_id,time)
						if actor!=null:director.damage(actor,actor.health)
						if director._member(first_id,time)!=null:failures+=1
				var ok:=true
				for id in expected:
					var got:Array=actual[id];var wanted:Array=expected[id]
					if got.size()!=wanted.size():ok=false;continue
					for i in wanted.size():
						if absf(got[i]-wanted[i])>.0001:ok=false
				if rate==2 and not cancel and overlap==0:ok=false
				if not ok:failures+=1
				checked+=1
				print("L26 Lens "+JSON.stringify({"right":right,"rate":rate,"cancel":cancel,"actual":actual,"expected":expected,"overlap_cue_ticks":overlap,"ok":ok}))
				director.curve_launched.disconnect(receive)
	print("L26 Lens checked=",checked," failures=",failures);quit(int(failures!=0))
