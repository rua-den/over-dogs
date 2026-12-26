extends SceneTree
var fails:=0
func ck(ok:bool,msg:String)->void:
 if not ok:
  fails+=1
  printerr("FAIL "+msg)
func canonical(x:Variant)->Variant:
 if x is Resource: return {"class":x.get_class(),"resource_path":x.resource_path}
 if x is Dictionary:
  var out:={}
  for k:Variant in x:out[k]=canonical(x[k])
  return out
 if x is Array:
  var out:=[]
  for v:Variant in x:out.append(canonical(v))
  return out
 return x
func _initialize()->void:
 call_deferred("_run")
func inspect_scene(path:String,id:int)->Dictionary:
 var bytes:=FileAccess.get_file_as_bytes(path)
 ck(bytes.size()==861,"actual file size")
 var target:="user://"+path.get_file()
 var f:=FileAccess.open(target,FileAccess.WRITE)
 f.store_buffer(bytes);f.close()
 var s:=ResourceLoader.load(target,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
 ck(s!=null,"actual PackedScene decode "+path)
 if s==null:return {}
 var data:Dictionary=s.get("_bundled")
 var node_ids:Variant=data.get("node_ids")
 ck(node_ids is PackedInt32Array and node_ids==PackedInt32Array([id]),"actual typed PackedInt32Array node_ids "+path)
 ck(int(data.get("node_count",0))==1 and int(data.get("conn_count",-1))==0,"one node no connection")
 ck(data.get("node_paths",[]).is_empty() and data.get("id_paths",[]).is_empty() and data.get("editable_instances",[]).is_empty(),"no path/id override references")
 var state:=s.get_state()
 ck(state.get_node_count()==1 and state.get_node_name(0)==&"Main" and state.get_node_type(0)==&"Control","actual root semantics")
 var props:={}
 for i:int in range(state.get_node_property_count(0)):
  props[String(state.get_node_property_name(0,i))]=canonical(state.get_node_property_value(0,i))
 ck(props.get("script",{}).get("resource_path","")=="res://ui/main.gd","same script resource")
 data.erase("node_ids")
 var v=canonical(data)
 print("ACTUAL_NODE "+JSON.stringify({"path":path.get_file(),"node_id":id,"props":props,"fields":v}))
 return {"props":props,"fields":v}
func _run()->void:
 var args:=OS.get_cmdline_user_args()
 ck(args.size()==2,"two actual scenes")
 if args.size()!=2:quit(2);return
 var a:=inspect_scene(args[0],1369416945)
 var b:=inspect_scene(args[1],193529588)
 ck(not a.is_empty() and a==b,"all native decoded properties except unreferenced editor node ID identical")
 print("SCENE_EQUIVALENCE actual_packed_scene_decode failures=",fails)
 quit(0 if fails==0 else 1)
