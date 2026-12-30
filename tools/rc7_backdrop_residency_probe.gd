extends SceneTree
# Cold process only: check selected texture residency and unchanged visual art.
const ROOT := "res://rc/art/sectors/"
const ROUTES := ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const BASE := ["orbital.webp","colony.webp","crimson.webp","hive.webp","horizon.webp","armada.webp"]
const EDGE := ["orbital_truss.svg","colony_edge.svg","crimson_edge.svg","hive_edge.svg","horizon_edge.svg","armada_edge.svg"]

func _initialize()->void:
	call_deferred("_run")

func _digest(texture:Texture2D)->String:
	var image:=texture.get_image()
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(image.get_data())
	return h.finish().hex_encode()

func _run()->void:
	var requested := 0
	if OS.get_cmdline_user_args().size() > 0: requested=int(OS.get_cmdline_user_args()[0])
	var start:=Time.get_ticks_usec()
	var backdrop = load("res://rc/sector_backdrop.gd")
	var base:Texture2D=backdrop.texture_for(ROUTES[requested])
	var layer:Node2D=backdrop.new()
	layer.configure(ROUTES[requested],Vector2(720,960))
	root.add_child(layer)
	var elapsed:=Time.get_ticks_usec()-start
	var bases:=0
	var edges:=0
	for i in 6:
		bases+=int(ResourceLoader.has_cached(ROOT+BASE[i]))
		edges+=int(ResourceLoader.has_cached(ROOT+EDGE[i]))
	var detail:Texture2D=layer.get("_detail") if "_detail" in layer else (layer.get("_orbital_truss") if requested==0 else layer.get("_depth_detail")[requested-1])
	var exact:bool=base.resource_path==ROOT+BASE[requested] and detail.resource_path==ROOT+EDGE[requested] and base.get_size()==Vector2(720,960)
	var base_sha:=_digest(base)
	var edge_sha:=_digest(detail)
	var verify:= "--verify" in OS.get_cmdline_user_args()
	var fresh_ok:bool=exact and bases==1 and edges==1
	print("BACKDROP_RESIDENCY ",JSON.stringify({"route":ROUTES[requested],"load_us":elapsed,"base_count":bases,"edge_count":edges,"base_path":base.resource_path,"base_sha":base_sha,"edge_sha":edge_sha,"size":str(base.get_size())}))
	if verify:
		# Switching route while attached must update the visible detail.
		for i in 6:
			layer.configure(ROUTES[i],Vector2(720,960))
			fresh_ok=fresh_ok and layer.get("_detail").resource_path==ROOT+EDGE[i]
		layer.configure("invalid",Vector2(720,960))
		fresh_ok=fresh_ok and layer.get("_detail").resource_path==ROOT+EDGE[0] and backdrop.texture_for("invalid").resource_path==ROOT+BASE[0]
	layer.queue_free();await process_frame
	quit(0 if not verify or fresh_ok else 1)
