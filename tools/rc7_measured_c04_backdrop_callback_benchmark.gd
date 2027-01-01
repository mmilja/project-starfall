extends SceneTree
const Backdrop:=preload("res://rc/sector_backdrop.gd")
class Baseline extends Backdrop:
	var draw_usec:=0
	var draws:=0
	func _draw()->void:
		var t:=Time.get_ticks_usec()
		super._draw()
		draw_usec+=Time.get_ticks_usec()-t;draws+=1
class Candidate extends Backdrop:
	var x:PackedFloat64Array
	var base_y:PackedFloat64Array
	var fast:PackedByteArray
	var prior_index:=-1
	var prior_extent:=Vector2.ZERO
	var draw_usec:=0
	var draws:=0
	func prepare()->void:
		if prior_index==index and prior_extent==extent:return
		prior_index=index;prior_extent=extent;x.resize(48);base_y.resize(48);fast.resize(48)
		for i in 48:
			x[i]=fposmod(float(i*173+index*29),extent.x)
			base_y[i]=float(i*211+index*43)
			fast[i]=1 if i%3==0 else 0
	func position(i:int)->Vector2:
		return Vector2(x[i],fposmod(base_y[i]+scroll_clock*(3.2 if fast[i] else 1.1),extent.y))
	func _draw()->void:
		var t:=Time.get_ticks_usec()
		if index==0: _draw_orbital_trusses()
		elif index==1: _draw_depth_detail(_detail,180.0,Vector2(45,96),.55,27.0,colony_conveyor_offset)
		elif index==2: _draw_depth_detail(_detail,360.0,Vector2(94,106),.45,22.0,crimson_filament_offset,43.0)
		elif index==3: _draw_depth_detail(_detail,300.0,Vector2(60,120),.45,18.0,hive_rib_offset,46.0)
		elif index==4: _draw_depth_detail(_detail,420.0,Vector2(78,150),.37,25.0,horizon_echo_offset)
		elif index==5: _draw_depth_detail(_detail,320.0,Vector2(48,74),.56,31.0,armada_fleet_offset,108.0,110.0)
		prepare()
		for i in density:
			var at:=position(i)
			var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
			draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)
		draw_usec+=Time.get_ticks_usec()-t;draws+=1
func _initialize()->void:call_deferred("verify")
func verify()->void:
	var rows:Array=[]
	for order in [[false,true,true,false],[true,false,false,true]]:
		var times:Array=[];var counts:Array=[]
		for variant in order:
			var layer=Candidate.new() if variant else Baseline.new();root.add_child(layer)
			await process_frame
			layer.draw_usec=0;layer.draws=0
			for route in Backdrop.SECTORS:
				layer.configure(route,Vector2(720,960))
				for frame in 600:
					layer.compose(float(frame+1)/60.0,{"Background Motion":true,"Gameplay Effects":"Standard"})
					await process_frame
			times.append(layer.draw_usec);counts.append(layer.draws)
			layer.queue_free();await process_frame
		rows.append({"order":order,"usec":times,"draws":counts})
	print("ACTUAL BACKDROP CALLBACK ",JSON.stringify(rows));quit()
