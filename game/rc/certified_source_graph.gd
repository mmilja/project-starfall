extends RefCounted
## Versioned, data-only RC7 certified source graph. The generated index must
## authenticate bytes BEFORE decode. Never load a user-provided resource or
## deserialize Object/Script/Callable values. Build-time tests verify the
## complete independent graph and every external/container alias.
const VERSION:=1
const MAX_WIRE_BYTES:=4*1024*1024
const MAX_FILE_BYTES:=1024*1024
const MAX_NODES:=16000
const MAX_EDGES:=120000
const MAX_ITEMS:=20000
const MAX_STEPS:=32
const MAX_DEPTH:=128
const MAX_EXPANSION:=2000000
const MAX_STRING:=4096
const SCRIPTS:=[
 "res://combat/encounters/combat_encounter.gd","res://combat/encounters/enemy_definition.gd","res://combat/encounters/flight_route.gd","res://combat/encounters/encounter_reward.gd","res://combat/encounters/wave_clear.gd","res://combat/encounters/wave_definition.gd","res://combat/encounters/spawn_event.gd","res://combat/encounters/timed_drop.gd","res://combat/encounters/rail_pulse.gd","res://combat/encounters/ambush_event.gd","res://combat/encounters/conductor_group.gd","res://combat/encounters/curve_event.gd","res://combat/encounters/tether_sweep.gd","res://combat/encounters/escort_release.gd","res://combat/strategy/evasive_route.gd","res://combat/strategy/class_action_plan.gd"]
const OWNERS:=[
 "res://combat/encounters/opening_waves.tres","res://combat/encounters/dead_colony.tres","res://combat/encounters/crimson_nebula.tres","res://combat/encounters/hive.tres","res://combat/encounters/event_horizon.tres","res://combat/encounters/final_armada.tres","res://combat/encounters/core_guard.tres","res://combat/encounters/core_courier.tres",
 "res://combat/warden_encounter.tscn","res://combat/foundry_sentinel.tscn","res://combat/veil_frigate.tscn","res://combat/brood_regent.tscn","res://combat/gravity_custodian.tscn","res://combat/command_bastion.tscn","res://combat/expert_orbital_command.tscn","res://combat/expert_foundry_overseer.tscn","res://combat/expert_veil_marshal.tscn","res://combat/expert_hive_sovereign.tscn","res://combat/expert_horizon_warden.tscn","res://combat/expert_armada_admiral.tscn",
 "res://art/enemies/bastion.png","res://art/enemies/needle.png","res://art/enemies/relay.png","res://art/enemies/rook.png","res://art/enemies/wraith.png","res://art/event_horizon/emitter.svg"]
const SCALARS:=[TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME,TYPE_VECTOR2,TYPE_VECTOR2I,TYPE_RECT2,TYPE_RECT2I,TYPE_COLOR,TYPE_PACKED_BYTE_ARRAY,TYPE_PACKED_INT32_ARRAY,TYPE_PACKED_INT64_ARRAY,TYPE_PACKED_FLOAT32_ARRAY,TYPE_PACKED_FLOAT64_ARRAY,TYPE_PACKED_STRING_ARRAY,TYPE_PACKED_VECTOR2_ARRAY,TYPE_PACKED_COLOR_ARRAY]
const TYPED_BUILTINS:=[TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME,TYPE_VECTOR2,TYPE_VECTOR2I,TYPE_RECT2,TYPE_RECT2I,TYPE_COLOR,TYPE_OBJECT,TYPE_DICTIONARY,TYPE_ARRAY]
var error:=""
var _objects:Dictionary={}
var _containers:Dictionary={}
var _nodes:Array=[]
var _external_resources:Dictionary={}
var _external_containers:Dictionary={}
var _owners:Dictionary={}
var _scanned:Dictionary={}
var _walked:Dictionary={}
var _decoded:Array=[]
var _scripts:Dictionary={}
var _properties:Dictionary={}
var _property_types:Dictionary={}
var _edges:=0

func _bad(reason:String)->bool:
 if error.is_empty():error=reason
 return false

func _find_container(buckets:Dictionary,value:Variant)->Array:
 var bucket:Array=buckets.get(Vector2i(typeof(value),value.size()),[])
 for row in bucket:
  if is_same(row[0],value):return row
 return []

func _remember_container(buckets:Dictionary,value:Variant,metadata:Variant)->void:
 var key:=Vector2i(typeof(value),value.size())
 var bucket:Array=buckets.get(key,[])
 bucket.append([value,metadata]);buckets[key]=bucket

func _script(path:String)->Script:
 if path not in SCRIPTS:_bad("Unlisted resource script");return null
 if not _scripts.has(path):_scripts[path]=load(path)
 return _scripts[path]

func _fields(resource:Resource)->Array:
 var script:Script=resource.get_script()
 if script==null or script.resource_path not in SCRIPTS:return []
 var path:String=script.resource_path
 if not _properties.has(path):
  var names:Array=[]
  var descriptions:Dictionary={}
  for property in resource.get_property_list():
   if int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:
    names.append(property.name)
    descriptions[property.name]=[int(property.type),String(property.class_name)]
  _properties[path]=names;_property_types[path]=descriptions
 return _properties[path]

func _scalar(v:Variant)->bool:
 var kind:=typeof(v)
 if kind not in SCALARS:return false
 if kind in [TYPE_STRING,TYPE_STRING_NAME]:return String(v).length()<=MAX_STRING
 if kind==TYPE_FLOAT:return is_finite(v)
 if kind==TYPE_VECTOR2:return v.is_finite()
 if kind==TYPE_RECT2:return v.position.is_finite() and v.size.is_finite()
 if kind==TYPE_COLOR:return is_finite(v.r) and is_finite(v.g) and is_finite(v.b) and is_finite(v.a)
 if kind>=TYPE_PACKED_BYTE_ARRAY:
  if v.size()>MAX_ITEMS:return false
  if kind in [TYPE_PACKED_FLOAT32_ARRAY,TYPE_PACKED_FLOAT64_ARRAY]:return _finite_packed(v)
  if kind==TYPE_PACKED_VECTOR2_ARRAY:
   for x in v:
    if not x.is_finite():return false
  if kind==TYPE_PACKED_COLOR_ARRAY:
   for x in v:
    if not _scalar(x):return false
  if kind==TYPE_PACKED_STRING_ARRAY:
   for x in v:
    if String(x).length()>MAX_STRING:return false
 return true

func _finite_packed(v:Variant)->bool:
 for x in v:
  if not is_finite(x):return false
 return true

# Build-only discovery of the actual canonical resource graph. Shared arrays
# within an authored source are canonical references, not independent copies.
func _discover(v:Variant)->void:
 if not error.is_empty():return
 if v is Resource:
  if _scanned.has(v.get_instance_id()):return
  _scanned[v.get_instance_id()]=true
  if v.resource_path.begins_with("res://"):
   var owner:String=v.resource_path.get_slice("::",0)
   if owner not in OWNERS:_bad("Unlisted authored owner: "+owner);return
   if not _owners.has(owner):_owners[owner]=load(owner)
  if v.get_script()!=null:
   if v.get_script().resource_path not in SCRIPTS:_bad("Unlisted resource class: "+v.get_script().resource_path);return
   for p in _fields(v):_discover(v.get(p))
 elif v is Dictionary or v is Array:
  if not _find_container(_walked,v).is_empty():return
  _remember_container(_walked,v,0)
  if v is Dictionary:
   for key in v:_discover(key);_discover(v[key])
  else:
   for x in v:_discover(x)
 elif not _scalar(v):_bad("Unsupported scalar in source")

func _map_external(v:Variant,owner:String,steps:Array)->void:
 if steps.size()>MAX_STEPS:_bad("Authored locator depth");return
 if v is Resource:
  var key:int=v.get_instance_id()
  if _external_resources.has(key):return
  _external_resources[key]=[owner,steps]
  for p in _fields(v):_map_external(v.get(p),owner,steps+[["prop",p]])
 elif v is Dictionary or v is Array:
  if not _find_container(_external_containers,v).is_empty():return
  _remember_container(_external_containers,v,[owner,steps])
  if v is Dictionary:
   for key in v:_map_external(v[key],owner,steps+[["index",key]])
  else:
   for i in v.size():_map_external(v[i],owner,steps+[["index",i]])

func _descriptor(kind:int,klass:StringName,script:Script)->Array:
 return [kind,String(klass),script.resource_path if script!=null else ""]

func _encode(v:Variant)->Array:
 if not error.is_empty():return ["value",null]
 var ext:Variant=null
 var idx:int=-1
 if v is Resource:
  var key:int=v.get_instance_id()
  if _objects.has(key):return ["ref",_objects[key]]
  idx=_nodes.size();_objects[key]=idx;ext=_external_resources.get(key)
 elif v is Dictionary or v is Array:
  var existing:=_find_container(_containers,v)
  if not existing.is_empty():return ["ref",existing[1]]
  idx=_nodes.size();_remember_container(_containers,v,idx)
  var e:=_find_container(_external_containers,v)
  if not e.is_empty():ext=e[1]
 elif _scalar(v):return ["value",v]
 else:_bad("Unsupported value");return ["value",null]
 if idx>=MAX_NODES:_bad("Graph size");return ["value",null]
 _nodes.append({})
 if ext!=null:_nodes[idx]={"kind":"external","owner":ext[0],"steps":ext[1]}
 elif v is Resource:
  var script:Script=v.get_script()
  if script==null or script.resource_path not in SCRIPTS or not v.resource_path.is_empty():_bad("Unbound resource identity");return ["ref",idx]
  var props:Array=[]
  for p in _fields(v):props.append([p,_encode(v.get(p))])
  _nodes[idx]={"kind":"resource","script":script.resource_path,"props":props}
 else:
  var template:Array
  var entries:Array=[]
  if v is Dictionary:
   template=[_descriptor(v.get_typed_key_builtin(),v.get_typed_key_class_name(),v.get_typed_key_script()),_descriptor(v.get_typed_value_builtin(),v.get_typed_value_class_name(),v.get_typed_value_script())]
   for key in v:entries.append([_encode(key),_encode(v[key])])
  else:
   template=[_descriptor(v.get_typed_builtin(),v.get_typed_class_name(),v.get_typed_script())]
   for x in v:entries.append(_encode(x))
  _nodes[idx]={"kind":"dict" if v is Dictionary else "array","template":template,"items":entries,"frozen":v.is_read_only()}
 return ["ref",idx]

func encode(value:Dictionary)->PackedByteArray:
 _discover(value)
 for owner in _owners:
  if _owners[owner]==null:_bad("Authored owner unavailable");return []
  _map_external(_owners[owner],owner,[])
 var root:=_encode(value)
 if not error.is_empty():return []
 var wire:PackedByteArray=var_to_bytes({"version":VERSION,"root":root,"nodes":_nodes})
 if wire.is_empty() or wire.size()>MAX_WIRE_BYTES:_bad("Wire size");return []
 var result:=PackedByteArray();result.resize(4);result.encode_u32(0,wire.size());result.append_array(wire.compress(FileAccess.COMPRESSION_ZSTD))
 if result.size()>MAX_FILE_BYTES:_bad("Compressed size");return []
 return result

# Runtime: exact shape/limits checked before dereferencing; external owner and
# script IDs are compile-time allowlists. No arbitrary Resource/class loading.
func _shape(value:Variant,keys:Array)->bool:
 return value is Dictionary and value.size()==keys.size() and keys.all(func(k):return value.has(k))

func _ref(v:Variant)->bool:
 _edges+=1
 if _edges>MAX_EDGES or not v is Array or v.size()!=2:return false
 if v[0]=="ref":return v[1] is int and v[1]>=0 and v[1]<_nodes.size()
 return v[0]=="value" and _scalar(v[1])

func _type_desc(value:Variant)->bool:
 if not value is Array or value.size()!=3 or not value[0] is int or value[0] not in TYPED_BUILTINS or not value[1] is String or not value[2] is String:return false
 if value[0]!=TYPE_OBJECT:return value[1].is_empty() and value[2].is_empty()
 return value[1] in ["Resource","Texture2D","PackedScene","Object"] and (value[2].is_empty() or value[2] in SCRIPTS)

func _type_script(desc:Array)->Script:return null if desc[2].is_empty() else _script(desc[2])

func _value_fits(value:Variant,desc:Array)->bool:
 if desc[0]==TYPE_NIL:return true
 if desc[0]==TYPE_OBJECT:
  if value==null:return true
  if not value is Resource:return false
  if not desc[2].is_empty():return is_instance_of(value,_script(desc[2]))
  return value.is_class(desc[1])
 return typeof(value)==desc[0]

func _get_ref(v:Array)->Variant:return _decoded[v[1]] if v[0]=="ref" else v[1]

func _external(node:Dictionary)->Variant:
 if not node.owner is String or node.owner not in OWNERS or not node.steps is Array or node.steps.size()>MAX_STEPS:_bad("External locator");return null
 if not _owners.has(node.owner):_owners[node.owner]=load(node.owner)
 var value:Variant=_owners[node.owner]
 for step in node.steps:
  if not step is Array or step.size()!=2:_bad("Locator shape");return null
  if step[0]=="prop":
   if not value is Resource or step[1] not in _fields(value):_bad("Locator property");return null
   value=value.get(step[1])
  elif step[0]=="index":
   if value is Array:
    if not step[1] is int or step[1]<0 or step[1]>=value.size():_bad("Locator index");return null
   elif value is Dictionary:
    if not _scalar(step[1]) or not value.has(step[1]):_bad("Locator key");return null
   else:_bad("Locator container");return null
   value=value[step[1]]
  else:_bad("Locator operation");return null
 if not (value is Resource or value is Dictionary or value is Array):_bad("Locator value");return null
 return value

func _validate_nodes()->bool:
 for n in _nodes:
  if not n is Dictionary or not n.get("kind") is String:return _bad("Node type")
  match n.kind:
   "external":
    if not _shape(n,["kind","owner","steps"]) or not n.owner is String or n.owner not in OWNERS or not n.steps is Array or n.steps.size()>MAX_STEPS:return _bad("External node")
   "resource":
    if not _shape(n,["kind","script","props"]) or not n.script is String or n.script not in SCRIPTS or not n.props is Array or n.props.size()>128:return _bad("Resource node")
    for p in n.props:
     if not p is Array or p.size()!=2 or not (p[0] is StringName or p[0] is String) or not _ref(p[1]):return _bad("Resource property shape")
   "dict","array":
    if not _shape(n,["kind","template","items","frozen"]) or not n.template is Array or n.template.size()!=(2 if n.kind=="dict" else 1) or not n.items is Array or n.items.size()>MAX_ITEMS or not n.frozen is bool:return _bad("Container node")
    for desc in n.template:
     if not _type_desc(desc):return _bad("Container descriptor")
    for item in n.items:
     if n.kind=="dict":
      if not item is Array or item.size()!=2 or not _ref(item[0]) or not _ref(item[1]) or item[0][0]!="value":return _bad("Dictionary item")
     elif not _ref(item):return _bad("Array item")
   _:return _bad("Unknown node")
 return true

# All internal nodes are reachable, and no encoded container/resource cycle
# can reach the recursive signature walker. Check depth iteratively.
func _children(node:Dictionary)->Array[int]:
 var out:Array[int]=[]
 var entries:Array=[]
 match node.kind:
  "resource":
   for p in node.props:entries.append(p[1])
  "array":entries=node.items
  "dict":
   for item in node.items:entries.append(item[1])
 for edge in entries:
  if edge[0]=="ref":out.append(edge[1])
 return out

func _acyclic(root:int)->bool:
 var colors:=PackedByteArray();colors.resize(_nodes.size())
 var weights:=PackedInt64Array();weights.resize(_nodes.size())
 var depths:=PackedInt32Array();depths.resize(_nodes.size())
 var stack:Array=[{"id":root,"children":_children(_nodes[root]),"index":0}]
 colors[root]=1;var visited:=0
 while not stack.is_empty():
  if stack.size()>MAX_DEPTH:return _bad("Graph nesting")
  var current:Dictionary=stack.back()
  if current.index==current.children.size():
   var weight:int=1;var depth:int=1
   for child in current.children:
    weight+=weights[child];depth=maxi(depth,1+depths[child])
    if weight>MAX_EXPANSION or depth>MAX_DEPTH:return _bad("Graph expanded size or depth")
   weights[current.id]=weight;depths[current.id]=depth
   colors[current.id]=2;visited+=1;stack.pop_back();continue
  var child:int=current.children[current.index];current.index+=1
  if colors[child]==1:return _bad("Graph cycle")
  if colors[child]==2:continue
  colors[child]=1;stack.append({"id":child,"children":_children(_nodes[child]),"index":0})
 return visited==_nodes.size() or _bad("Unreachable graph node")

func _property_fits(resource:Resource,name:Variant,value:Variant)->bool:
 var desc:Array=_property_types[resource.get_script().resource_path][name]
 if desc[0]==TYPE_NIL:return true
 if desc[0]==TYPE_OBJECT:
  if value==null:return true
  return value is Resource and (desc[1].is_empty() or value.is_class(desc[1]))
 if typeof(value)!=desc[0]:return false
 var current:Variant=resource.get(name)
 if value is Array:return current is Array and _descriptor(current.get_typed_builtin(),current.get_typed_class_name(),current.get_typed_script())==_descriptor(value.get_typed_builtin(),value.get_typed_class_name(),value.get_typed_script())
 if value is Dictionary:return current is Dictionary and _descriptor(current.get_typed_key_builtin(),current.get_typed_key_class_name(),current.get_typed_key_script())==_descriptor(value.get_typed_key_builtin(),value.get_typed_key_class_name(),value.get_typed_key_script()) and _descriptor(current.get_typed_value_builtin(),current.get_typed_value_class_name(),current.get_typed_value_script())==_descriptor(value.get_typed_value_builtin(),value.get_typed_value_class_name(),value.get_typed_value_script())
 return true

func decode(data:PackedByteArray,expected_sha:String)->Dictionary:
 # Digest must come from the trusted exact-build index, not the artifact or
 # user profile. Check before any binary Variant decoding or decompression.
 if data.size()<5 or data.size()>MAX_FILE_BYTES or expected_sha.length()!=64 or _digest(data)!=expected_sha:_bad("Artifact bytes");return {}
 var size:int=data.decode_u32(0)
 if size<=0 or size>MAX_WIRE_BYTES:_bad("Wire length");return {}
 var wire_bytes:=data.slice(4).decompress(size,FileAccess.COMPRESSION_ZSTD)
 if wire_bytes.size()!=size:_bad("Decompression length");return {}
 var wire:Variant=bytes_to_var(wire_bytes) # explicitly no objects
 if not _shape(wire,["version","root","nodes"]) or wire.version!=VERSION or not wire.nodes is Array or wire.nodes.is_empty() or wire.nodes.size()>MAX_NODES:_bad("Graph header");return {}
 _nodes=wire.nodes
 if not _ref(wire.root) or wire.root[0]!="ref":_bad("Root reference");return {}
 if not _validate_nodes() or not _acyclic(wire.root[1]):return {}
 _decoded.resize(_nodes.size())
 for i in _nodes.size():
  var n:Dictionary=_nodes[i]
  match n.kind:
   "external":_decoded[i]=_external(n)
   "resource":
    var script:=_script(n.script)
    if script==null:return {}
    var value:Resource=script.new()
    if value==null:_bad("Resource factory");return {}
    var fields:=_fields(value)
    if fields.size()!=n.props.size():_bad("Resource property count");return {}
    for j in fields.size():
     if fields[j]!=n.props[j][0]:_bad("Resource property order");return {}
    _decoded[i]=value
   "dict":
    var a:Array=n.template[0];var b:Array=n.template[1]
    _decoded[i]=Dictionary({},a[0],StringName(a[1]),_type_script(a),b[0],StringName(b[1]),_type_script(b))
   "array":
    var a:Array=n.template[0]
    _decoded[i]=Array([],a[0],StringName(a[1]),_type_script(a))
  if not error.is_empty():return {}
 # Populate all owned containers before resource properties. Canonical
 # external nodes are bound but never modified.
 for i in _nodes.size():
  var n:Dictionary=_nodes[i];var value:Variant=_decoded[i]
  if n.kind=="dict":
   for item in n.items:
    var key:Variant=_get_ref(item[0]);var v:Variant=_get_ref(item[1])
    if value.has(key) or not _value_fits(key,n.template[0]) or not _value_fits(v,n.template[1]):_bad("Dictionary type or duplicate");return {}
    value[key]=v
  elif n.kind=="array":
   for item in n.items:
    var v:Variant=_get_ref(item)
    if not _value_fits(v,n.template[0]):_bad("Array type");return {}
    value.append(v)
 for i in _nodes.size():
  var n:Dictionary=_nodes[i]
  if n.kind=="resource":
   var value:Resource=_decoded[i]
   for p in n.props:
    var v:Variant=_get_ref(p[1])
    if not _property_fits(value,p[0],v):_bad("Resource property type");return {}
    value.set(p[0],v)
    # Detect a converted typed array, lost alias or rejected assignment.
    if not is_same(value.get(p[0]),v):_bad("Resource assignment identity");return {}
 for i in _nodes.size():
  var n:Dictionary=_nodes[i]
  if n.kind in ["dict","array"] and n.frozen:_decoded[i].make_read_only()
 var root:Variant=_get_ref(wire.root)
 if not root is Dictionary or not root.is_read_only():_bad("Manifest root");return {}
 return root

static func _digest(data:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(data);return h.finish().hex_encode()
