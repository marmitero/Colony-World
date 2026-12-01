"""Service contracts via two real Godot clients and persistent server."""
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
  try:assert req("/healthz")["phase"]=="P1.8";return p
  except OSError:time.sleep(.1)
 p.kill();p.wait();raise RuntimeError("server unavailable")
def stop(p):p.terminate();p.wait(timeout=10)
def creds(role):return {"email":f"contract-{role}@example.test","password":"fixture-only-password-123"}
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
  for role,name in [("owner","Contratante"),("worker","Trabalhador")]:
   req("/v1/auth/register",creds(role),status=201);t=req("/v1/auth/login",creds(role))["token"]
   c=req("/v1/characters",{"slot":1,"name":name,"appearance":{"body":"standard","outfit":"earth"}},t,201)["slots"][0]
   req("/v1/characters/"+c["id"]+"/select",{},t);req("/v1/world/state",token=t);ids[role]=c["id"]
   req("/v1/world/contracts",{"op":"inspect"},t,409)
  stop(p)
  f=pathlib.Path(d)/"characters-v1.json";data=json.loads(f.read_text())
  for roster in data["rosters"].values():
   c=roster["slots"][0];c["gold"]=100;c["tutorial"]={"phase":"orientation_offer","visits":[],"land_deed_unlocked":True}
   if c["id"]==ids["worker"]:c["inventory"] += [{"item_id":"pine_log","quantity":8}]
   data["world"]["players"][c["id"]]["position"].update(x=-20,z=5.1,map="bravamar",zone="safe")
  f.write_text(json.dumps(data));p=start(env)

  for role in ["owner","worker"]:
   r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://contracts_smoke.gd"],env=dict(env,CW_CONTRACT_ROLE=role),capture_output=True,text=True,timeout=60)
   print(r.stdout,r.stderr,flush=True)
   assert r.returncode==0 and "CW_P18_CONTRACT_UI_OK" in r.stdout and "ERROR:" not in r.stderr
  s,_=login("owner");b,_=login("worker")
  def contract(t,op,**kwargs):return req("/v1/world/contracts",dict(op=op,**kwargs),t)
  def market(t,op,**kwargs):return req("/v1/world/market",dict(op=op,**kwargs),t)
  v=contract(s,"inspect")["contracts"];assert v["wallet"]["items"]["pine_log"]==5 and v["entries"][0]["status"]=="completed"
  req("/v1/world/contracts",{"op":"deliver","id":v["entries"][0]["id"]},b,409)
  market(s,"claim",item="pine_log");v=market(b,"claim",item="gold");assert v["inventory"]["gold"]==150 and v["careers"]["merchant"]["xp"]==5
  stop(p);p=start(env);s,_=login("owner");v=contract(s,"inspect")
  assert v["inventory"]["gold"]==49 and sum(x["quantity"] for x in v["inventory"]["items"] if x["item_id"]=="pine_log")==5
  assert v["contracts"]["entries"][0]["status"]=="completed"
  print("CW_P18_CONTRACT_PERSISTENCE_OK")
 finally:
  if p.poll() is None:stop(p)
