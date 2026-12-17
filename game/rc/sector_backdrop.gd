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

func _draw() -> void:
	if index==0: _draw_orbital_trusses()
	for i in density:
		var at:=particle_position(i)
		var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
		# Subpixel-to-1px dim distant stars. Never resemble 5px hostile bolts.
		draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)
