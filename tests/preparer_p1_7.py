"""Real Godot UI + local service on a disposable seeded fixture, no changes to real accounts."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request,math
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve();godot=sys.argv[2] if len(sys.argv)>2 else "godot"
base="http://127.0.0.1:3000"
def req(path,body=None,token=""):
 headers={"Content-Type":"application/json"}
 if token:headers["Authorization"]="Bearer "+token
 with urllib.request.urlopen(urllib.request.Request(base+path,None if body is None else json.dumps(body).encode(),headers),timeout=5) as r:return json.load(r)
def start(env):
 p=subprocess.Popen([str(server)],env=env)
 for _ in range(100):
  try:assert req("/healthz")["phase"]=="P1.7.1";return p
  except OSError:time.sleep(.1)
 p.kill();p.wait();raise RuntimeError("server")
with tempfile.TemporaryDirectory() as d:
 env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000",XDG_DATA_HOME=d,XDG_CONFIG_HOME=d)
 p=start(env)
 try:
  cred={"email":"craft-fixture@example.test","password":"fixture-only-password-123"}
  req("/v1/auth/register",cred);token=req("/v1/auth/login",cred)["token"]
  ch=req("/v1/characters",{"slot":1,"name":"Preparo","appearance":{"body":"standard","outfit":"earth"}},token)["slots"][0]
  req("/v1/characters/"+ch["id"]+"/select",{},token);req("/v1/world/state",None,token)
  p.terminate();p.wait(timeout=10)
  # Seed only the temporary fixture, never runtime or a real player. Choose walkable point inside NPC radius.
  f=pathlib.Path(d)/"characters-v1.json";store=json.loads(f.read_text())
  c=next(iter(store["rosters"].values()))["slots"][0]
  c["inventory"] += [{"item_id":id,"quantity":n} for id,n in [("dew_herb",5),("slime_essence",2),("water",5),("empty_vial",1),("wheat",2),("meat",2),("honey",3),("pumpkin",2),("truffle",2),("essence",1)]]
  c["careers"]={"preparer":{"level":10,"xp":0}}
  store["world"]["players"][ch["id"]]["hp"]=20
  geo=json.loads((root/"client/world/collision.json").read_text())
  npc=next(n for n in json.loads((root/"client/world/npcs.json").read_text()) if n["id"]=="nilo")
  def walk(x,z):
   for b in geo["boxes"]:
    a=math.radians(b["rot"]);dx=x-b["x"];dz=z-b["z"]
    lx=dx*math.cos(a)-dz*math.sin(a);lz=dx*math.sin(a)+dz*math.cos(a)
    if max(0,abs(lx)-b["hx"])**2+max(0,abs(lz)-b["hz"])**2<geo["radius"]**2:return False
   return True
  x,z=next((x,z) for a in range(360) for x,z in [(npc["x"]+2*math.cos(math.radians(a)),npc["z"]+2*math.sin(math.radians(a)))] if walk(x,z))
  store["world"]["players"][ch["id"]]["position"].update(x=x,z=z,map="bravamar",zone="safe")
  f.write_text(json.dumps(store))
  p=start(env)
  r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://preparer_smoke.gd"],env=env,capture_output=True,text=True,timeout=80)
  print(r.stdout,r.stderr)
  assert r.returncode==0 and "CW_P16_PREPARER_UI_OK" in r.stdout and "ERROR:" not in r.stderr
  print("CW_P16_PREPARER_SMOKE_OK")
 finally:
  if p.poll() is None:p.terminate();p.wait(timeout=10)
