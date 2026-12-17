extends Node2D
## Decorative private layer only. No game RNG or collision objects.
const Catalog := preload("res://profile/sector_catalog.gd")
const TEXTURES := [
	preload("res://rc/art/sectors/orbital.webp"),
	preload("res://rc/art/sectors/colony.webp"),
	preload("res://rc/art/sectors/crimson.webp"),
	preload("res://rc/art/sectors/hive.webp"),
	preload("res://rc/art/sectors/horizon.webp"),
	preload("res://rc/art/sectors/armada.webp")
]
const SECTORS := [Catalog.ORBITAL.id,Catalog.DEAD_COLONY.id,Catalog.CRIMSON.id,Catalog.HIVE.id,Catalog.HORIZON.id,Catalog.ARMADA.id]
const TINTS := [Color("365367"),Color("464b46"),Color("574253"),Color("54463d"),Color("48425c"),Color("3c5066")]
var index := 0
var extent := Vector2(720,960)
var scroll_clock := 0.0
var density := 48

static func texture_for(sector: String) -> Texture2D:
	return TEXTURES[maxi(0,SECTORS.find(sector))]

func configure(sector: String, size: Vector2) -> void:
	index=maxi(0,SECTORS.find(sector));extent=size
	queue_redraw()

func compose(time: float, settings: Dictionary) -> void:
	scroll_clock=time if settings.get("Background Motion",true) else 0.0
	density=24 if settings.get("Gameplay Effects","Standard")=="Low" else 48
	queue_redraw()

func particle_position(i: int) -> Vector2:
	# Two independent slow depth speeds. No shared random stream.
	var x := fposmod(float(i*173+index*29),extent.x)
	var speed := 3.2 if i%3==0 else 1.1
	var y := fposmod(float(i*211+index*43)+scroll_clock*speed,extent.y)
	return Vector2(x,y)

func orbital_truss_offset(index_in_depth: int) -> float:
	var speed := 1.8 if index_in_depth==0 else 4.1
	return fposmod(scroll_clock*speed,240.0)

func _draw_orbital_trusses() -> void:
	# Quiet moving structure at the edges only. Keep the lanes and all
	# warning luminance untouched, and omit the near layer in Low effects.
	for depth in (1 if density==24 else 2):
		var ink := Color("182834") if depth==0 else Color("202f3b")
		var edge := 38.0 if depth==0 else 25.0
		for side in [-1,1]:
			var x := edge if side==1 else extent.x-edge
			for i in range(-1,int(extent.y/240.0)+1):
				var top := float(i*240)+orbital_truss_offset(depth)
				for gap in [0.0,8.0]:
					draw_line(Vector2(x+gap*side,top+36),Vector2(x+gap*side,top+112),ink,1,true)
				draw_line(Vector2(x,top+36),Vector2(x+15.0*side,top+54),ink,1,true)
				draw_line(Vector2(x+15.0*side,top+54),Vector2(x+8.0*side,top+79),ink,1,true)

func colony_conveyor_offset(index_in_depth: int) -> float:
	return fposmod(scroll_clock*(1.15 if index_in_depth==0 else 3.15),180.0)

func _draw_colony_conveyors() -> void:
	# Quiet riveted rails and moving slag-carriage beds, never on a live
	# lane. No amber charge color, flash, or connection to hazard state.
	for depth in (1 if density==24 else 2):
		var ink := Color("262726") if depth==0 else Color("30302b")
		var edge := 41.0 if depth==0 else 19.0
		for side in [-1,1]:
			var x := edge if side==1 else extent.x-edge
			for i in range(-1,int(extent.y/180.0)+1):
				var y := 180.0*i+colony_conveyor_offset(depth)
				for gap in [0.0,6.0]:
					draw_line(Vector2(x+gap*side,y),Vector2(x+gap*side,y+63),ink,1,true)
				draw_line(Vector2(x-3.0*side,y+20),Vector2(x+10.0*side,y+20),ink,2,true)
				draw_line(Vector2(x-3.0*side,y+48),Vector2(x+10.0*side,y+48),ink,2,true)

func crimson_filament_offset(depth: int) -> float:
	return fposmod(scroll_clock*(.8 if depth==0 else 2.6),360.0)

func _draw_crimson_filaments() -> void:
	# Atmosphere only: broad, low contrast fragments stay out of aim lanes.
	for depth in (1 if density==24 else 2):
		var ink := Color(.16,.095,.15,.25) if depth==0 else Color(.20,.11,.17,.22)
		for side in [-1,1]:
			var x := 0.0 if side==1 else extent.x
			for i in range(-1,int(extent.y/360.0)+1):
				var y := 360.0*i+crimson_filament_offset(depth)+43.0*float(side)
				draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+side*22.0,y+10.0),Vector2(x+side*75.0,y+69.0),Vector2(x+side*47.0,y+77.0),Vector2(x,y+47.0)]),ink)

func hive_rib_offset(depth: int) -> float:
	return fposmod(scroll_clock*(1.0 if depth==0 else 2.2),300.0)

func _draw_hive_ribs() -> void:
	# Quiet shadows under the shell. Organic ribs stay peripheral and
	# never contain eyes, emitters, or moving marks resembling actors.
	for depth in (1 if density==24 else 2):
		var ink := Color(.16,.109,.115,.24) if depth==0 else Color(.20,.122,.129,.19)
		for side in [-1,1]:
			var x := 0.0 if side==1 else extent.x
			var flank := float(side)*(53.0 if depth==0 else 28.0)
			for i in range(-1,int(extent.y/300.0)+1):
				var y := 300.0*i+hive_rib_offset(depth)+23.0*float(side)
				draw_colored_polygon(PackedVector2Array([Vector2(x,y-20),Vector2(x+flank*.6,y),Vector2(x+flank,y+44),Vector2(x+flank*.8,y+65),Vector2(x+flank*.38,y+34),Vector2(x,y+21)]),ink)

func horizon_echo_offset(depth: int) -> float:
	return fposmod(scroll_clock*(.70 if depth==0 else 1.65),420.0)

func _draw_horizon_echoes() -> void:
	# Quiet lensing ribbons at the very edge, not the trajectory grammar
	# of the real amber curves. No actor, pulse, or contact in this layer.
	for depth in (1 if density==24 else 2):
		var ink := Color(.16,.127,.23,.22) if depth==0 else Color(.18,.15,.25,.19)
		for side in [-1,1]:
			var x := 0.0 if side==1 else extent.x
			var flank := float(side)*(65.0 if depth==0 else 37.0)
			for i in range(-1,int(extent.y/420.0)+1):
				var y := 420.0*i+horizon_echo_offset(depth)
				draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+flank*.51,y+27),Vector2(x+flank,y+96),Vector2(x+flank*.87,y+132),Vector2(x+flank*.48,y+67),Vector2(x,y+47)]),ink)

func armada_fleet_offset(depth: int) -> float:
	return fposmod(scroll_clock*(1.3 if depth==0 else 3.25),320.0)

func _draw_armada_fleet() -> void:
	# Distant ships read as larger silhouettes, not shot-sized particles.
	# They remain in the outer lanes and never convert into combat actors.
	for depth in (1 if density==24 else 2):
		var ink := Color(.16,.218,.28,.35) if depth==0 else Color(.20,.26,.32,.32)
		var scale_factor := .72 if depth==0 else 1.0
		for side in [-1,1]:
			var x := 31.0 if side==1 else extent.x-31.0
			for i in range(-1,int(extent.y/320.0)+1):
				var y := 320.0*i+armada_fleet_offset(depth)+54.0*float(side)+110.0*depth
				var at := Vector2(x,y)
				var starboard := float(side)*scale_factor
				draw_colored_polygon(PackedVector2Array([at+Vector2(-12.0*starboard,-27.0*scale_factor),at+Vector2(7.0*starboard,-20.0*scale_factor),at+Vector2(24.0*starboard,-1.0*scale_factor),at+Vector2(6.0*starboard,19.0*scale_factor),at+Vector2(-9.0*starboard,30.0*scale_factor),at+Vector2(-22.0*starboard,6.0*scale_factor)]),ink)

func _draw() -> void:
	if index==0: _draw_orbital_trusses()
	elif index==1: _draw_colony_conveyors()
	elif index==2: _draw_crimson_filaments()
	elif index==3: _draw_hive_ribs()
	elif index==4: _draw_horizon_echoes()
	elif index==5: _draw_armada_fleet()
	for i in density:
		var at:=particle_position(i)
		var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
		# Subpixel-to-1px dim distant stars. Never resemble 5px hostile bolts.
		draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)
