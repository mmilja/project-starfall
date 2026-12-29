extends RefCounted
# Nonbanking experiment only. Does not authorize or install any manifest.
# NOT an untrusted-data decoder or shipping wire contract. The companion
# runner reads only its own freshly generated local artifact.
var objs:Dictionary={}
var conts:Array=[]
var nodes:Array=[]
var external_resources:Dictionary={}
var external_containers:Array=[]
var owners:Dictionary={}
var scanned:Dictionary={}
var walked_containers:Array=[]
var shells:Array=[]
var decoded:Array=[]
var error:=""
func find_container(list:Array,value:Variant)->int:
 for i in list.size():
  if is_same(list[i][0],value):return i
 return -1
func discover(v:Variant)->void:
 if v is Resource:
  if scanned.has(v.get_instance_id()):return
  scanned[v.get_instance_id()]=true
  if v.resource_path.begins_with("res://"):
   var owner:String=v.resource_path.get_slice("::",0)
   if not owners.has(owner):owners[owner]=load(owner)
  if v.get_script()!=null:
   for p in v.get_property_list():
    if int(p.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:discover(v.get(p.name))
 elif v is Dictionary or v is Array:
  if find_container(walked_containers,v)>=0:return
  walked_containers.append([v,0])
  if v is Dictionary:
   for key in v:discover(v[key])
  else:
   for x in v:discover(x)
func map_external(v:Variant,owner:String,steps:Array)->void:
 if v is Resource:
  var k:int=v.get_instance_id()
  if external_resources.has(k):return
  external_resources[k]=[owner,steps]
  if v.get_script()!=null:
   for p in v.get_property_list():
    if int(p.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:map_external(v.get(p.name),owner,steps+[["prop",p.name]])
 elif v is Dictionary or v is Array:
  if find_container(external_containers,v)>=0:return
  external_containers.append([v,[owner,steps]])
  if v is Dictionary:
   for key in v:map_external(v[key],owner,steps+[["index",key]])
  else:
   for i in v.size():map_external(v[i],owner,steps+[["index",i]])
func encode(v:Variant)->Array:
 var ext:Variant=null
 var idx:int=-1
 if v is Resource:
  var k:int=v.get_instance_id()
  if objs.has(k):return ["ref",objs[k]]
  idx=nodes.size();objs[k]=idx;ext=external_resources.get(k)
 elif v is Dictionary or v is Array:
  var existing:=find_container(conts,v)
  if existing>=0:return ["ref",conts[existing][1]]
  idx=nodes.size();conts.append([v,idx])
  var e:=find_container(external_containers,v)
  if e>=0:ext=external_containers[e][1]
 elif v is Object or v is Callable or v is Signal:
  error="unsupported object";return ["value",null]
 else:return ["value",v]
 nodes.append({})
 if ext!=null:nodes[idx]={"kind":"external","owner":ext[0],"steps":ext[1]}
 elif v is Resource:
  if v.get_script()==null:error="unbound native resource";return ["ref",idx]
  var shell:Resource=v.get_script().new()
  if shell==null:error="script factory";return ["ref",idx]
  var n:int=shells.size();shells.append(shell)
  var props:Array=[]
  for p in v.get_property_list():
   if int(p.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:props.append([p.name,encode(v.get(p.name))])
  nodes[idx]={"kind":"resource","shell":n,"props":props,"resource_path":v.resource_path}
 else:
  var template:Array
  if v is Array:template=[v.get_typed_builtin(),v.get_typed_class_name(),v.get_typed_script()]
  else:template=[v.get_typed_key_builtin(),v.get_typed_key_class_name(),v.get_typed_key_script(),v.get_typed_value_builtin(),v.get_typed_value_class_name(),v.get_typed_value_script()]
  var entries:Array=[]
  if v is Dictionary:
   for key in v:entries.append([encode(key),encode(v[key])])
  else:
   for x in v:entries.append(encode(x))
  nodes[idx]={"kind":"dict" if v is Dictionary else "array","template":template,"items":entries,"frozen":v.is_read_only()}
 return ["ref",idx]
func pack(value:Variant)->Resource:
 discover(value)
 for owner in owners:
  if owners[owner]==null:error="owner unavailable";return null
  map_external(owners[owner],owner,[])
 var root:=encode(value)
 if not error.is_empty():return null
 var envelope:=Resource.new();envelope.set_meta("graph",{"root":root,"nodes":nodes,"shells":shells})
 return envelope
func deref(v:Array)->Variant:return decoded[int(v[1])] if v[0]=="ref" else v[1]
func unpack(envelope:Resource)->Variant:
 var wire:Dictionary=envelope.get_meta("graph")
 nodes=wire.nodes;shells=wire.shells;decoded.resize(nodes.size())
 for i in nodes.size():
  var node:Dictionary=nodes[i]
  match node.kind:
   "external":
    var v:Variant=load(node.owner)
    for step in node.steps:v=v.get(step[1]) if step[0]=="prop" else v[step[1]]
    decoded[i]=v
   "resource":
    var v:Resource=shells[node.shell]
    if not String(node.resource_path).is_empty():error="unexpected internal authored path";return null
    v.resource_path=""
    decoded[i]=v
   "dict":decoded[i]=Dictionary({},int(node.template[0]),StringName(node.template[1]),node.template[2],int(node.template[3]),StringName(node.template[4]),node.template[5])
   "array":decoded[i]=Array([],int(node.template[0]),StringName(node.template[1]),node.template[2])
   _:error="bad node";return null
 # All refs allocated before writes. Canonical external bindings unchanged.
 for i in nodes.size():
  var node:Dictionary=nodes[i]
  var v:Variant=decoded[i]
  match node.kind:
   "dict":
    for entry in node.items:v[deref(entry[0])]=deref(entry[1])
   "array":
    for entry in node.items:v.append(deref(entry))
 for i in nodes.size():
  var node:Dictionary=nodes[i]
  if node.kind=="resource":
   var v:Resource=decoded[i]
   for entry in node.props:v.set(entry[0],deref(entry[1]))
 for i in nodes.size():
  var node:Dictionary=nodes[i]
  if node.kind in ["dict","array"] and node.frozen:decoded[i].make_read_only()
 return deref(wire.root)
