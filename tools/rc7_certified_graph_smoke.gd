extends SceneTree
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
var checks:=0;var failures:=0
func _initialize()->void:call_deferred("measure")
func require(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("GRAPH FAIL ",label)
func _wrap_wire(wire:Dictionary)->PackedByteArray:
 var raw:=var_to_bytes(wire);var bytes:=PackedByteArray();bytes.resize(4);bytes.encode_u32(0,raw.size());bytes.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD));return bytes
func _unwrap_wire(bytes:PackedByteArray)->Dictionary:return bytes_to_var(bytes.slice(4).decompress(bytes.decode_u32(0),FileAccess.COMPRESSION_ZSTD))
func reject(wire:Dictionary,label:String)->void:
 var bytes:=_wrap_wire(wire);var decoder:=Codec.new()
 require(decoder.decode(bytes,Codec._digest(bytes)).is_empty() and not decoder.error.is_empty(),label)
func measure()->void:
 var source:CombatEncounter=load("res://combat/encounters/opening_waves.tres")
 var typed:Array[EnemyDefinition]=[];var enemy:=EnemyDefinition.new();enemy.id=&"probe";enemy.health=4;typed.append(enemy);typed.make_read_only()
 var shared:Dictionary={"typed":typed,"enemy":enemy,"source":source,"canonical_routes":source.routes};shared.make_read_only()
 var manifest:Dictionary={"first":shared,"second":shared};manifest.make_read_only()
 var codec:=Codec.new();var bytes:=codec.encode(manifest)
 require(not bytes.is_empty(),"Encode strict graph "+codec.error)
 if bytes.is_empty():quit(1);return
 var digest:=Codec._digest(bytes);var decoder:=Codec.new();var graph:=decoder.decode(bytes,digest)
 require(not graph.is_empty(),"Decode valid graph "+decoder.error)
 if graph.is_empty():quit(1);return
 require(graph.is_read_only() and graph.first.is_read_only() and graph.first.typed.is_read_only(),"Frozen container flags")
 require(is_same(graph.first,graph.second) and is_same(graph.first.typed[0],graph.first.enemy),"Container/resource aliases")
 require(is_same(graph.first.source,source) and is_same(graph.first.canonical_routes,source.routes),"Exact canonical external aliases")
 require(graph.first.typed.get_typed_script()==typed.get_typed_script(),"Typed resource array")
 require(Sig.signature(graph)==Sig.signature(manifest),"Complete signature")
 require(Codec.new().encode(graph)==bytes,"Canonical deterministic bytes")
 var corrupted:=bytes.duplicate();corrupted[corrupted.size()-1]^=1
 require(Codec.new().decode(corrupted,digest).is_empty(),"Corrupted bytes digest mismatch")
 require(Codec.new().decode(bytes,"0".repeat(64)).is_empty(),"Wrong digest")
 var oversized:=bytes.duplicate();oversized.encode_u32(0,Codec.MAX_WIRE_BYTES+1)
 require(Codec.new().decode(oversized,Codec._digest(oversized)).is_empty(),"Oversized length")
 var original:=_unwrap_wire(bytes);var wire:=original.duplicate(true);wire.version=99;reject(wire,"Wrong schema")
 wire=original.duplicate(true);wire.root=["ref",wire.nodes.size()];reject(wire,"Bad root reference")
 wire=original.duplicate(true);wire.nodes.append({"kind":"dict","template":[[0,"",""],[0,"",""]],"items":[],"frozen":true});reject(wire,"Unreachable node")
 wire=original.duplicate(true);wire.nodes[wire.root[1]].items.append([["value","cycle"],["ref",wire.root[1]]]);reject(wire,"Cycle")
 wire=original.duplicate(true);wire.nodes[wire.root[1]].items.append(wire.nodes[wire.root[1]].items[0]);reject(wire,"Duplicate key")
 for i in original.nodes.size():
  var n:Dictionary=original.nodes[i]
  if n.kind=="external":
   wire=original.duplicate(true);wire.nodes[i].owner="user://untrusted.tres";reject(wire,"Disallowed external owner")
   wire=original.duplicate(true);wire.nodes[i].steps.append(["prop","not_a_property"]);reject(wire,"Disallowed external field")
   break
 for i in original.nodes.size():
  var n:Dictionary=original.nodes[i]
  if n.kind=="resource":
   wire=original.duplicate(true);wire.nodes[i].script="res://combat/sortie.gd";reject(wire,"Disallowed resource script")
   wire=original.duplicate(true);wire.nodes[i].props[0][0]=&"not_a_property";reject(wire,"Disallowed resource field")
   wire=original.duplicate(true);wire.nodes[i].props[0][1]=["value",Vector2(1,2)];reject(wire,"Invalid resource property type")
   break
 for i in original.nodes.size():
  var n:Dictionary=original.nodes[i]
  if n.kind=="array":
   wire=original.duplicate(true);wire.nodes[i].template[0]=[TYPE_OBJECT,"Resource","res://combat/sortie.gd"];reject(wire,"Disallowed typed array script")
   wire=original.duplicate(true);wire.nodes[i].items[0]=["value",17];reject(wire,"Invalid typed array member")
   break
 print("CERTIFIED GRAPH checks=",checks," failures=",failures)
 quit(int(failures>0))
