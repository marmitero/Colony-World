"""P1.3 normal residence flows with disposable accounts and the real Godot UI."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request,urllib.error
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve()
godot=sys.argv[2] if len(sys.argv)>2 else "godot"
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
  try:
   assert req("/healthz")["phase"]=="P1.7.5";return p
  except OSError:time.sleep(.1)
 p.kill();p.wait();raise RuntimeError("server unavailable")
def stop(p):
 p.terminate();p.wait(timeout=10)
def creds(role):return {"email":f"residence-{role}@example.test","password":"fixture-only-password-123"}
def login(role):
 token=req("/v1/auth/login",creds(role))["token"]
 roster=req("/v1/characters",token=token)
 ch=roster["slots"][0]
 req("/v1/characters/"+ch["id"]+"/select",{},token)
 return token,ch
def action(t,op,name="",status=200):return req("/v1/world/residence",{"op":op,"name":name},t,status)
def move(t):return req("/v1/world/move",{"dx":0,"dz":0,"steps":[],"compact":True},t)
with tempfile.TemporaryDirectory() as d:
 env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000",XDG_DATA_HOME=d,XDG_CONFIG_HOME=d)
 p=start(env)
 try:
  chars={}
  for role,name in [("owner","Terranova"),("guest","Visitante"),("other","OutraTerra"),("poor","SemOuro"),("new","Iniciante")]:
   req("/v1/auth/register",creds(role),status=201)
   t=req("/v1/auth/login",creds(role))["token"]
   ch=req("/v1/characters",{"slot":1,"name":name,"appearance":{"body":"standard","outfit":"earth"}},t,201)["slots"][0]
   req("/v1/characters/"+ch["id"]+"/select",{},t)
   req("/v1/world/state",token=t)
   chars[role]=ch["id"]
  stop(p)
  f=pathlib.Path(d)/"characters-v1.json"
  data=json.loads(f.read_text())
  # Seed only disposable test characters, retaining the production 10,000-gold price.
  roles={v:k for k,v in chars.items()}
  for roster in data["rosters"].values():
   c=roster["slots"][0]; role=roles[c["id"]]
   c["gold"]=9999 if role=="poor" else 12000
   if role!="new":c["tutorial"]={"phase":"orientation_offer","visits":[],"land_deed_unlocked":True}
   pos=data["world"]["players"][c["id"]]["position"]
   pos.update(x=13,z=-13.5,map="bravamar",zone="safe")
  f.write_text(json.dumps(data))
  p=start(env)
  r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://residence_smoke.gd"],env=env,capture_output=True,text=True,timeout=60)
  print(r.stdout,r.stderr,flush=True)
  assert r.returncode==0 and "CW_P13_RESIDENCE_UI_OK" in r.stdout and "ERROR:" not in r.stderr
  tokens={role:login(role)[0] for role in chars}
  o,g,b,poor,new=(tokens[k] for k in ["owner","guest","other","poor","new"])
  view=action(o,"inspect")["residence"];assert view["owned"] and view["gold"]==2000
  assert action(poor,"inspect")["residence"]["gold"]==9999
  assert action(new,"inspect")["residence"]["eligible"]==False
  assert action(poor,"buy",status=409)["residence"]["gold"]==9999
  assert not action(new,"buy",status=409)["residence"]["owned"]
  assert action(o,"buy",status=409)["residence"]["gold"]==2000
  assert action(b,"buy")["residence"]["owned"]
  action(g,"enter","Terranova",status=409)
  action(g,"request","Terranova")
  assert action(o,"inspect")["residence"]["requests"][0]["name"]=="Visitante"
  action(o,"approve","Visitante")
  st=action(o,"enter");assert st["instance"]==chars["owner"] and not st["combat"].get("mobs") and not st["gather"].get("nodes")
  st=action(g,"enter","Terranova");assert st["instance"]==chars["owner"] and any(x["character_id"]==chars["owner"] for x in st["peers"])
  st=action(b,"enter");assert st["instance"]==chars["other"] and not st["peers"]
  action(o,"revoke","Visitante")
  assert not move(g).get("instance")
  action(o,"invite","Visitante")
  assert action(g,"enter","Terranova")["instance"]==chars["owner"]
  assert action(g,"exit")["map"]=="bravamar"
  print("CW_P13_RESIDENCE_PERMISSIONS_OK",flush=True)
  stop(p);p=start(env)
  o,_=login("owner");g,_=login("guest")
  v=action(o,"inspect")["residence"]
  assert v["owned"] and v["gold"]==2000 and v["guests"][0]["name"]=="Visitante"
  assert action(g,"enter","Terranova")["instance"]==chars["owner"]
  print("CW_P13_RESIDENCE_PERSISTENCE_OK")
 finally:
  if p.poll() is None:stop(p)
