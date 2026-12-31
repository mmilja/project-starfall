extends SceneTree
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
class FastCodec:
	extends "res://rc/certified_source_graph.gd"
	func _shape(value:Variant,keys:Array)->bool:
		if not value is Dictionary or value.size()!=keys.size():return false
		for k in keys:
			if not value.has(k):return false
		return true
	func _scalar(v:Variant)->bool:
		match typeof(v):
			TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_VECTOR2I,TYPE_RECT2I:return true
			TYPE_STRING,TYPE_STRING_NAME:return String(v).length()<=MAX_STRING
			TYPE_FLOAT:return is_finite(v)
			TYPE_VECTOR2:return v.is_finite()
			TYPE_RECT2:return v.position.is_finite() and v.size.is_finite()
			TYPE_COLOR:return is_finite(v.r) and is_finite(v.g) and is_finite(v.b) and is_finite(v.a)
			TYPE_PACKED_BYTE_ARRAY,TYPE_PACKED_INT32_ARRAY,TYPE_PACKED_INT64_ARRAY:return v.size()<=MAX_ITEMS
			TYPE_PACKED_FLOAT32_ARRAY,TYPE_PACKED_FLOAT64_ARRAY:return v.size()<=MAX_ITEMS and _finite_packed(v)
			TYPE_PACKED_VECTOR2_ARRAY:
				if v.size()>MAX_ITEMS:return false
				for x in v:
					if not x.is_finite():return false
				return true
			TYPE_PACKED_COLOR_ARRAY:
				if v.size()>MAX_ITEMS:return false
				for x in v:
					if not _scalar(x):return false
				return true
			TYPE_PACKED_STRING_ARRAY:
				if v.size()>MAX_ITEMS:return false
				for x in v:
					if String(x).length()>MAX_STRING:return false
				return true
			_:return false
	func _acyclic(root:int)->bool:
		var colors:=PackedByteArray();colors.resize(_nodes.size())
		var weights:=PackedInt64Array();weights.resize(_nodes.size())
		var depths:=PackedInt32Array();depths.resize(_nodes.size())
		var ids:Array[int]=[root]
		var indices:Array[int]=[0]
		var children:Array=[_children(_nodes[root])]
		colors[root]=1;var visited:=0
		while not ids.is_empty():
			if ids.size()>MAX_DEPTH:return _bad("Graph nesting")
			var pos:=ids.size()-1
			var current:int=ids[pos]
			var current_children:Array[int]=children[pos]
			var next:int=indices[pos]
			if next==current_children.size():
				var weight:int=1;var depth:int=1
				for child in current_children:
					weight+=weights[child];depth=maxi(depth,1+depths[child])
					if weight>MAX_EXPANSION or depth>MAX_DEPTH:return _bad("Graph expanded size or depth")
				weights[current]=weight;depths[current]=depth
				colors[current]=2;visited+=1
				ids.pop_back();indices.pop_back();children.pop_back();continue
			var child:int=current_children[next];indices[pos]+=1
			if colors[child]==1:return _bad("Graph cycle")
			if colors[child]==2:continue
			colors[child]=1;ids.append(child);indices.append(0);children.append(_children(_nodes[child]))
		return visited==_nodes.size() or _bad("Unreachable graph node")
func _initialize()->void:call_deferred("measure")
func measure()->void:
	var args:=OS.get_cmdline_user_args()
	var log_path:String=args[0];var out:String=args[1]
	for line in FileAccess.get_file_as_string(log_path).split("\n"):
		if not line.begins_with("CERTIFIED ROW "):continue
		var row:Dictionary=JSON.parse_string(line.substr(14));var data:=FileAccess.get_file_as_bytes(out.path_join(row.file))
		var timings:Array=[]
		for variant in [false,true,true,false,true,false,false,true]:
			var codec:RefCounted=FastCodec.new() if variant else Codec.new()
			var t:=Time.get_ticks_usec()
			var graph:Dictionary=codec.decode(data,row.sha256)
			var elapsed:=Time.get_ticks_usec()-t
			codec=null
			if graph.is_empty() or Sig.signature(graph)!=row.manifest_signature:printerr("PROFILE FAIL",row.root);quit(1);return
			graph={}
			timings.append([variant,elapsed])
		print("CODEC MATCHED ",JSON.stringify({"root":row.root,"director":row.director,"timings":timings}))
	quit()
