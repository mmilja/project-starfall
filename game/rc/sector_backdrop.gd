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

func _draw() -> void:
	for i in density:
		var at:=particle_position(i)
		var ink:=Color(TINTS[index],0.46 if i%3==0 else 0.32)
		# Subpixel-to-1px dim distant stars. Never resemble 5px hostile bolts.
		draw_circle(at,1.1 if i%3==0 else 0.6,ink,true,-1,true)
