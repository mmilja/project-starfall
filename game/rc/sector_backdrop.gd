extends Node2D
## Decorative private layer only. No game RNG or collision objects.
const Catalog := preload("res://profile/sector_catalog.gd")
const TEXTURES := [
	preload("res://rc/art/sectors/orbital.svg"),
	preload("res://rc/art/sectors/colony.svg"),
	preload("res://rc/art/sectors/crimson.svg"),
	preload("res://rc/art/sectors/hive.svg"),
	preload("res://rc/art/sectors/horizon.svg"),
	preload("res://rc/art/sectors/armada.svg")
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

func _draw() -> void:
	for i in density:
		var at:=particle_position(i)
		var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
		# Subpixel-to-1px dim distant stars. Never resemble 5px hostile bolts.
		draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)

	# Slow sector-specific scenery at the margins, behind every combat cue.
	# Nothing is bright, pointed into the player lane, or attack-timed.
	for i in range(3):
		for side in [-1,1]:
			var x := 38.0 if side==-1 else extent.x-38.0
			var y := fposmod(90.0+float(i)*310.0+scroll_clock*(2.5+float(index)*.24),extent.y)
			var at:=Vector2(x,y)
			var ink:=Color(TINTS[index],.42)
			match index:
				1: # conveyor ribs
					draw_rect(Rect2(at-Vector2(12,2),Vector2(24,4)),ink)
				2: # wispy nebula filaments
					draw_line(at-Vector2(22,9),at+Vector2(18,-7),ink,2,true)
				3: # slow spore drift
					draw_circle(at+Vector2(sin(scroll_clock*.12+i)*6,0),3,ink,true,-1,true)
				4: # small distant lens arc
					draw_arc(at,18,-.9,.9,12,ink,1.5,true)
				5: # distant fleet running lights
					draw_line(at-Vector2(16,3),at+Vector2(15,3),ink,2,true)
				_: # orbital station trail
					draw_line(at-Vector2(11,16),at+Vector2(11,-16),ink,1,true)
