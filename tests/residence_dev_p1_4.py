"""Fresh local save: normal disabled server, opt-in development server, real UI."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request,urllib.error
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve()
godot=sys.argv[2] if len(sys.argv)>2 else "godot"
base="http://127.0.0.1:3000"
cred={"email":"residence-command@example.test","password":"fixture-only-password-123"}
def req(path,body=None,token="",status=200):
 headers={"Content-Type":"application/json"}
 if token:headers["Authorization"]="Bearer "+token
 request=urllib.request.Request(base+path,None if body is None else json.dumps(body).encode(),headers)
 try:
  with urllib.request.urlopen(request,timeout=5) as r:
   assert r.status==status
   return json.load(r)
 except urllib.error.HTTPError as e:
  assert e.code==status,(path,e.code,status)
  return json.load(e)
def start(env,enabled):
 p=subprocess.Popen([str(server)],env=dict(env,CW_RESIDENCE_TEST="1" if enabled else "0"))
 for _ in range(100):
  try:
   assert req("/healthz")["phase"]=="P1.4.1";return p
  except OSError:time.sleep(.1)
 p.kill();p.wait();raise RuntimeError("server unavailable")
def stop(p):p.terminate();p.wait(timeout=10)
def login():
 t=req("/v1/auth/login",cred)["token"]
 ch=req("/v1/characters",token=t)["slots"][0]
 req("/v1/characters/"+ch["id"]+"/select",{},t)
 return t
with tempfile.TemporaryDirectory() as d:
 env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000",XDG_DATA_HOME=d,XDG_CONFIG_HOME=d)
 p=start(env,False)
 try:
  req("/v1/auth/register",cred,status=201)
  t=req("/v1/auth/login",cred)["token"]
  ch=req("/v1/characters",{"slot":1,"name":"Comando","appearance":{"body":"standard","outfit":"earth"}},t,201)["slots"][0]
  req("/v1/characters/"+ch["id"]+"/select",{},t)
  assert req("/v1/world/dev/creative",{},t,409)["error"]=="development_disabled"
  assert req("/v1/world/dev/residence",{},t,409)["error"]=="development_disabled"
  assert req("/v1/world/residence",{"op":"inspect","name":""},t)["residence"]["gold"]==0
  stop(p);p=start(env,True)
  r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://residence_dev_smoke.gd"],env=env,capture_output=True,text=True,timeout=70)
  print(r.stdout,r.stderr,flush=True)
  assert r.returncode==0 and "CW_RESIDENCE_DEV_UI_OK" in r.stdout and "ERROR:" not in r.stderr
  t=login()
  assert req("/v1/world/dev/residence",{},t)["inventory"]["gold"]==0
  assert req("/v1/world/residence",{"op":"inspect","name":""},t)["residence"]["owned"]
  print("CW_RESIDENCE_DEV_OPT_IN_AND_PERSISTENCE_OK")
 finally:
  if p.poll() is None:stop(p)

