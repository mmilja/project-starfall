extends RefCounted
## A single right-flank physical screen, attached to the visible Bulwark.
## It intercepts actual swept shots rather than granting ally invulnerability.
const NORMAL:=Vector2(.6,.8)
const EDGE_EXTRA:=18.0
const CENTER_EXTRA:=6.0

static func relative_endpoints(radius:float)->PackedVector2Array:
	var center:=NORMAL*(radius+CENTER_EXTRA)
	var edge:=NORMAL.orthogonal()*(radius+EDGE_EXTRA)
	return PackedVector2Array([center-edge,center+edge])

static func covers(owner:Vector2,owner_radius:float,ally:Vector2,ally_radius:float)->bool:
	if ally.x<=owner.x+owner_radius or owner.distance_to(ally)<owner_radius+ally_radius:return false
	var points:=relative_endpoints(owner_radius)
	var a:=owner+points[0];var b:=owner+points[1]
	# Screen must physically intercept the center ray before the ally's body,
	# but leave an alternate approach to its far-right exposed edge.
	var front:=ally+Vector2(0,ally_radius)
	var center_hit=Geometry2D.segment_intersects_segment(front+Vector2(0,200),front,a,b)
	var flank:=front+Vector2(ally_radius*.85,0)
	var flank_hit=Geometry2D.segment_intersects_segment(flank+Vector2(0,200),flank,a,b)
	return center_hit!=null and flank_hit==null
