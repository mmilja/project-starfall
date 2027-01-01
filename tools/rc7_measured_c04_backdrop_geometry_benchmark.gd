extends SceneTree
const Backdrop:=preload("res://rc/sector_backdrop.gd")
class DrawCheck extends Node2D:
	var draws:=0
	func _draw()->void:
		draws+=1;draw_circle(Vector2.ZERO,1.0,Color.WHITE)
class Sample:
	var x:PackedFloat64Array
	var base_y:PackedFloat64Array
	var fast:PackedByteArray
	var extent:Vector2
	func setup(index:int,size:Vector2)->void:
		extent=size;x.resize(48);base_y.resize(48);fast.resize(48)
		for i in 48:
			x[i]=fposmod(float(i*173+index*29),extent.x)
			base_y[i]=float(i*211+index*43)
			fast[i]=1 if i%3==0 else 0
	func position(i:int,clock:float)->Vector2:
		return Vector2(x[i],fposmod(base_y[i]+clock*(3.2 if fast[i] else 1.1),extent.y))
func _initialize()->void:call_deferred("verify")
func verify()->void:
	var drawcheck:=DrawCheck.new();root.add_child(drawcheck)
	for i in 10:drawcheck.queue_redraw();await process_frame
	print("HEADLESS DRAW CHECK ",drawcheck.draws)
	var layer:=Backdrop.new();var s:=Sample.new()
	var mismatch:=0;var calls:=0;var results:Array=[]
	for route in Backdrop.SECTORS:
		for extent:Vector2 in [Vector2(720,960),Vector2(540,720),Vector2(713.25,901.75)]:
			layer.configure(route,extent);s.setup(layer.index,extent)
			for t in [0.0,1.0/60,0.12,12.0,1e6,-123456.78]:
				layer.scroll_clock=t
				for i in 48:
					calls+=1
					if layer.particle_position(i)!=s.position(i,t):mismatch+=1
	for order in [[false,true,true,false],[true,false,false,true]]:
		var times:Array=[];var sums:Array=[]
		for variant in order:
			var sum:=Vector2.ZERO;var start:=Time.get_ticks_usec()
			for route in Backdrop.SECTORS:
				layer.configure(route,Vector2(720,960));s.setup(layer.index,layer.extent)
				for frame in 1200:
					layer.scroll_clock=float(frame)/60.0
					for i in 48:
						sum+=s.position(i,layer.scroll_clock) if variant else layer.particle_position(i)
			times.append(Time.get_ticks_usec()-start);sums.append(str(sum))
		results.append({"order":order,"usec":times,"sums":sums})
	print("BACKDROP GEOMETRY ",JSON.stringify({"calls":calls,"mismatch":mismatch,"stats":results}))
	layer.free();drawcheck.queue_free();quit(mismatch)
