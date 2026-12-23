extends SceneTree
const Present:=preload("res://combat/enemy_presentation.gd")
func _initialize()->void:
	var failures:=0
	var keys:Array=["scout","needle","rook","relay","bastion","wraith","mender","mine","broadside","rail","pylon","guard","courier","grappler","barge","coordinator","escort","lens","picket","bulwark","ghostwing","brood_carrier","dreadnought","wellwright"]
	var paths:Dictionary={};var hashes:Dictionary={}
	for key in keys:
		var texture:=Present.role_hull_by_key(key)
		if texture==null or paths.has(texture.resource_path):
			failures+=1;printerr("Missing or repeated texture ",key);continue
		paths[texture.resource_path]=true
		var art:=texture.get_image()
		if art==null or art.get_size()!=Vector2i(100,100) or not art.get_used_rect().has_area() or art.get_pixel(0,0).a>.01:
			failures+=1;printerr("Invalid transparent sprite ",key);continue
		var hash:=art.get_data().hex_encode().sha256_text()
		if hashes.has(hash):failures+=1;printerr("Duplicate pixels ",key)
		hashes[hash]=key
	if paths.size()!=24 or hashes.size()!=24:failures+=1
	print("V09 Roster distinct_hulls=%d unique_pixels=%d failures=%d"%[paths.size(),hashes.size(),failures]);quit(int(failures>0))
