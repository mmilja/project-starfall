extends SceneTree
const Present:=preload("res://combat/enemy_presentation.gd")
const SIZES:={"barge":65,"bastion":51,"broadside":60,"brood_carrier":51,"bulwark":51,"coordinator":41,"courier":51,"dreadnought":65,"escort":41,"ghostwing":33,"grappler":44,"guard":41,"lens":48,"mender":48,"mine":40,"needle":43,"picket":38,"pylon":46,"rail":59,"relay":51,"rook":38,"scout":48,"wellwright":77,"wraith":51}
func footprint(key:String,size:int,canvas:int)->Image:
	var texture:=Present.role_hull_by_key(key)
	if texture==null:return null
	var scaled:=texture.get_image()
	scaled.convert(Image.FORMAT_RGBA8);scaled.resize(size,size,Image.INTERPOLATE_LANCZOS)
	var image:=Image.create(canvas,canvas,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT);image.blit_rect(scaled,Rect2i(0,0,size,size),Vector2i((canvas-size)/2,(canvas-size)/2))
	return image

func compare(a:Image,b:Image)->Dictionary:
	var union:=0;var common:=0;var gray:float=0.0
	for y in a.get_height():
		for x in a.get_width():
			var c:=a.get_pixel(x,y);var d:=b.get_pixel(x,y)
			var m:=c.a>.4;var n:=d.a>.4
			if not m and not n:continue
			union+=1;common+=int(m and n)
			gray+=absf(c.get_luminance()*c.a-d.get_luminance()*d.a)
	return {"silhouette":float(common)/maxi(1,union),"grayscale":1.0-gray/maxi(1,union)}

func _initialize()->void:
	var keys:=SIZES.keys();keys.sort();var normalized:Dictionary={};var native:Dictionary={};var failures:=0
	for key in keys:
		normalized[key]=footprint(key,40,40);native[key]=footprint(key,SIZES[key],96)
		if normalized[key]==null or native[key]==null:failures+=1;printerr("Missing hull "+key)
	if failures>0:quit(1);return
	var rows:Array=[];var max_iou:=0.0;var max_native:=0.0
	for i in keys.size():
		for j in range(i+1,keys.size()):
			var a:String=keys[i];var b:String=keys[j]
			var n:=compare(normalized[a],normalized[b]);var p:=compare(native[a],native[b])
			max_iou=maxf(max_iou,n.silhouette);max_native=maxf(max_native,p.silhouette)
			# Heuristic duplicate-outline guard, NOT a perceptual guarantee.
			if n.silhouette>=.88 or p.silhouette>=.88:failures+=1;printerr("Nearly duplicate physical outline ",a," ",b)
			rows.append({"a":a,"b":b,"normalized":n,"minimum_source_size":p})
	rows.sort_custom(func(a,b):return maxf(a.normalized.silhouette,a.minimum_source_size.silhouette)>maxf(b.normalized.silhouette,b.minimum_source_size.silhouette))
	for i in mini(12,rows.size()):print("V23 pair "+JSON.stringify(rows[i]))
	print("V23 hull pairs=%d max_normalized=%.3f max_source=%.3f failures=%d"%[rows.size(),max_iou,max_native,failures]);quit(int(failures>0))
