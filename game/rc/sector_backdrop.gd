extends Node2D
## Decorative private layer only. No game RNG or collision objects.
const Catalog := preload("res://profile/sector_catalog.gd")
# Keep only the actual route’s art resident. ResourceLoader retains shared
# texture identity while an active scene references it; unused routes do not
# enter the script’s eager dependency graph.
const TEXTURE_PATHS := [
	"res://rc/art/sectors/orbital.webp",
	"res://rc/art/sectors/colony.webp",
	"res://rc/art/sectors/crimson.webp",
	"res://rc/art/sectors/hive.webp",
	"res://rc/art/sectors/horizon.webp",
	"res://rc/art/sectors/armada.webp",
]
const DETAIL_PATHS := [
	"res://rc/art/sectors/orbital_truss.svg",
	"res://rc/art/sectors/colony_edge.svg",
	"res://rc/art/sectors/crimson_edge.svg",
	"res://rc/art/sectors/hive_edge.svg",
	"res://rc/art/sectors/horizon_edge.svg",
	"res://rc/art/sectors/armada_edge.svg",
]
var _detail: Texture2D
const SECTORS := [Catalog.ORBITAL.id,Catalog.DEAD_COLONY.id,Catalog.CRIMSON.id,Catalog.HIVE.id,Catalog.HORIZON.id,Catalog.ARMADA.id]
const TINTS := [Color("365367"),Color("464b46"),Color("574253"),Color("54463d"),Color("48425c"),Color("3c5066")]
var index := 0
var extent := Vector2(720,960)
var scroll_clock := 0.0
var density := 48

static func texture_for(sector: String) -> Texture2D:
	return load(TEXTURE_PATHS[maxi(0,SECTORS.find(sector))]) as Texture2D

func _ready() -> void:
	_detail=load(DETAIL_PATHS[index]) as Texture2D

func configure(sector: String, size: Vector2) -> void:
	index=maxi(0,SECTORS.find(sector));extent=size
	if is_node_ready():
		_detail=load(DETAIL_PATHS[index]) as Texture2D
	queue_redraw()

func compose(time: float, settings: Dictionary) -> void:
	var next_clock:float = time if settings.get("Background Motion",true) else 0.0
	var next_density:int = 24 if settings.get("Gameplay Effects","Standard")=="Low" else 48
	if next_clock==scroll_clock and next_density==density:return
	scroll_clock=next_clock
	density=next_density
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
		var gain := .50 if depth==0 else .78
		var edge := 38.0 if depth==0 else 21.0
		var size := Vector2(26.0,72.0) if depth==0 else Vector2(36.0,96.0)
		var offset:=orbital_truss_offset(depth)
		for side in [-1,1]:
			var x := edge if side==1 else extent.x-edge
			for i in range(-1,int(extent.y/240.0)+1):
				var top := float(i*240)+offset
				var bounds := Rect2(Vector2(x-size.x*.5,top+36.0),size)
				draw_texture_rect(_detail,bounds,false,Color(1,1,1,gain))


func _draw_depth_detail(art: Texture2D, period: float, base_size: Vector2, gain: float, inset: float, offset: Callable, side_phase: float = 0.0, depth_phase: float = 0.0) -> void:
	for depth in (1 if density==24 else 2):
		var size := base_size*(.72 if depth==0 else 1.0)
		var ink := Color(1,1,1,gain*(.72 if depth==0 else 1.0))
		var phase:=float(offset.call(depth))
		for edge in [0,1]:
			var x := inset if edge==0 else extent.x-inset
			for i in range(-1,int(extent.y/period)+1):
				var y := period*i+phase+side_phase*float(edge)+depth_phase*depth
				var bounds := Rect2(Vector2(x-size.x*.5,y),size)
				if edge==1:
					draw_set_transform(Vector2(2.0*x,0),0,Vector2(-1,1))
				draw_texture_rect(art,bounds,false,ink)
				if edge==1: draw_set_transform(Vector2.ZERO)

func colony_conveyor_offset(index_in_depth: int) -> float:
	return fposmod(scroll_clock*(1.15 if index_in_depth==0 else 3.15),180.0)

func crimson_filament_offset(depth: int) -> float:
	return fposmod(scroll_clock*(.8 if depth==0 else 2.6),360.0)

func hive_rib_offset(depth: int) -> float:
	return fposmod(scroll_clock*(1.0 if depth==0 else 2.2),300.0)

func horizon_echo_offset(depth: int) -> float:
	return fposmod(scroll_clock*(.70 if depth==0 else 1.65),420.0)

func armada_fleet_offset(depth: int) -> float:
	return fposmod(scroll_clock*(1.3 if depth==0 else 3.25),320.0)

func _draw() -> void:
	if index==0: _draw_orbital_trusses()
	elif index==1: _draw_depth_detail(_detail,180.0,Vector2(45,96),.55,27.0,colony_conveyor_offset)
	elif index==2: _draw_depth_detail(_detail,360.0,Vector2(94,106),.45,22.0,crimson_filament_offset,43.0)
	elif index==3: _draw_depth_detail(_detail,300.0,Vector2(60,120),.45,18.0,hive_rib_offset,46.0)
	elif index==4: _draw_depth_detail(_detail,420.0,Vector2(78,150),.37,25.0,horizon_echo_offset)
	elif index==5: _draw_depth_detail(_detail,320.0,Vector2(48,74),.56,31.0,armada_fleet_offset,108.0,110.0)
	for i in density:
		var at:=particle_position(i)
		var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
		# Subpixel-to-1px dim distant stars. Never resemble 5px hostile bolts.
		draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)
