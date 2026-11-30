"""Construction UI, persistent economy and guest view in disposable store."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request,urllib.error
root=pathlib.Path(__file__).resolve().parents[1];server=pathlib.Path(sys.argv[1]).resolve();godot=sys.argv[2] if len(sys.argv)>2 else "godot"
base="http://127.0.0.1:3000"
def req(path,body=None,token="",status=200):
 headers={"Content-Type":"application/json"}
 if token:headers["Authorization"]="Bearer "+token
 request=urllib.request.Request(base+path,None if body is None else json.dumps(body).encode(),headers)
 try:
  with urllib.request.urlopen(request,timeout=5) as r:
   assert r.status==status,(path,r.status,status)
   return json.load(r) if r.status!=204 else None
 except urllib.error.HTTPError as e:
  assert e.code==status,(path,e.code,status,e.read())
  return json.load(e)
def start(env):
 p=subprocess.Popen([str(server)],env=env)
 for i in range(100):
  try:assert req("/healthz")["phase"]=="P1.4.2";return p
  except OSError:time.sleep(.1)
 p.kill();p.wait();raise RuntimeError("server unavailable")
def stop(p):p.terminate();p.wait(timeout=10)
def creds(role):return {"email":f"builder-{role}@example.test","password":"fixture-only-password-123"}
def login(role):
 t=req("/v1/auth/login",creds(role))["token"];ch=req("/v1/characters",token=t)["slots"][0]
 req("/v1/characters/"+ch["id"]+"/select",{},t);return t,ch
def action(t,op,name="",status=200):return req("/v1/world/residence",{"op":op,"name":name},t,status)
def build(t,recipe,x,z,rot=0,status=200):return req("/v1/world/building",{"op":"place","building":{"recipe":recipe,"x":x,"z":z,"rotation":rot}},t,status)
with tempfile.TemporaryDirectory() as d:
 env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000",CW_RESIDENCE_TEST="1",XDG_DATA_HOME=d,XDG_CONFIG_HOME=d)
 p=start(env)
 try:
  ids={}
  for role,name in [("owner","Construtor"),("guest","Visitante")]:
   req("/v1/auth/register",creds(role),status=201);t=req("/v1/auth/login",creds(role))["token"]
   c=req("/v1/characters",{"slot":1,"name":name,"appearance":{"body":"standard","outfit":"earth"}},t,201)["slots"][0]
   req("/v1/characters/"+c["id"]+"/select",{},t);req("/v1/world/state",token=t);ids[role]=c["id"]
  stop(p)
  f=pathlib.Path(d)/"characters-v1.json";data=json.loads(f.read_text())
  for roster in data["rosters"].values():
   c=roster["slots"][0];c["gold"]=10000;c["tutorial"]={"phase":"orientation_offer","visits":[],"land_deed_unlocked":True}
   if c["id"]==ids["owner"]:c["inventory"] += [{"item_id":"pine_log","quantity":10}]
   data["world"]["players"][c["id"]]["position"].update(x=13,z=-13.5,map="bravamar",zone="safe")
  f.write_text(json.dumps(data));p=start(env)
  o,_=login("owner");action(o,"buy");action(o,"invite","Visitante")
  r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://building_smoke.gd"],env=env,capture_output=True,text=True,timeout=60)
  print(r.stdout,r.stderr,flush=True)
  assert r.returncode==0 and "CW_P14_BUILD_UI_OK" in r.stdout and "ERROR:" not in r.stderr
  o,_=login("owner");g,_=login("guest")
  a=action(o,"enter");assert len(a["buildings"])==1 and a["buildings"][0]["rotation"]==90
  b=action(g,"enter","Construtor");assert b["buildings"]==a["buildings"]
  build(g,"fence",5,0,status=409)
  build(o,"fence",-5,0,status=409)
  build(o,"fence",0,11,status=409)
  build(o,"reinforced_house",7,-5,status=409)
  build(o,"bench",5,-5,status=409)
  build(o,"fence",5,-5,90)
  time.sleep(.55)
  b=req("/v1/world/move",{"dx":0,"dz":0,"steps":[],"compact":True},g)
  assert len(b["buildings"])==2
  selected=b["buildings"][1]["id"]
  def edit(t,x,z,rotation,status=200):
   return req("/v1/world/building",{"op":"edit","building":{"id":selected,"x":x,"z":z,"rotation":rotation}},t,status)
  edit(g,6,-5,0,409)
  edit(o,-5,0,90,409)
  edited=edit(o,7,-5,0)
  assert edited["buildings"][1]["id"]==selected and edited["buildings"][1]["x"]==7
  assert edited["buildings"][1]["rotation"]==0
  assert sum(x["quantity"] for x in edited["inventory"]["items"] if x["item_id"]=="pine_log")==5
  print("CW_P142_EDITOR_SYNC_OK",flush=True)
  print("CW_P14_BUILD_GUEST_SYNC_OK",flush=True)
  assert req("/v1/world/dev/creative",{},o)["creative"]
  build(o,"fence",-5,3,90)
  build(o,"fence",-3,4,0)
  build(o,"wood_floor",-5,0)
  build(o,"wood_floor",-3,0)
  build(o,"wood_floor",-4,0,status=409)
  assert not req("/v1/world/dev/creative",{},o)["creative"]
  print("CW_P14_CONNECTED_PIECES_OK",flush=True)
  stop(p);p=start(env);o,_=login("owner")
  a=action(o,"enter");assert len(a["buildings"])==6 and a["careers"]["builder"]["level"]==2
  assert any(x["id"]==selected and x["x"]==7 and x["rotation"]==0 for x in a["buildings"])
  assert sum(x["quantity"] for x in a["inventory"]["items"] if x["item_id"]=="pine_log")==5
  print("CW_P14_BUILD_PERSISTENCE_OK")
 finally:
  if p.poll() is None:stop(p)
