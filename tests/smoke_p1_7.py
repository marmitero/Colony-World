"""P1.2: isolated store, actual Godot UI flow, and login after restart."""
import json,os,pathlib,socket,subprocess,sys,tempfile,time,urllib.request
root=pathlib.Path(__file__).resolve().parents[1];server=pathlib.Path(sys.argv[1]).resolve();godot=sys.argv[2] if len(sys.argv)>2 else "godot"
client=root/"client"
subprocess.run([godot,"--headless","--editor","--import","--path",str(client)],check=True,stdout=subprocess.DEVNULL)
fonts=subprocess.run([godot,"--headless","--path",str(client),"--script","res://font_smoke.gd"],capture_output=True,text=True,timeout=30)
print(fonts.stdout,fonts.stderr)
assert fonts.returncode==0 and "CW_FONT_OK" in fonts.stdout and "ERROR:" not in fonts.stderr
materials=subprocess.run([godot,"--headless","--path",str(client),"--script","res://material_smoke.gd"],capture_output=True,text=True,timeout=30)
print(materials.stdout,materials.stderr)
assert materials.returncode==0 and "CW_MATERIAL_LIFETIME_OK" in materials.stdout and "ERROR:" not in materials.stderr
def start(env):
 p=subprocess.Popen([str(server)],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
 for _ in range(100):
  try:
   with urllib.request.urlopen("http://127.0.0.1:3000/healthz",timeout=1) as r:h=json.load(r)
   assert h["phase"]=="P1.7.6" and h["database"]=="local_file"
   return p
  except OSError:time.sleep(.1)
 p.terminate();p.wait();raise RuntimeError("server unavailable")
def stop(p):
 p.terminate();p.wait(timeout=10)
def post(path,body):
 req=urllib.request.Request("http://127.0.0.1:3000"+path,json.dumps(body).encode(),{"Content-Type":"application/json"})
 with urllib.request.urlopen(req,timeout=5) as r:return json.load(r)
with socket.socket() as s:s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);s.bind(("127.0.0.1",3000))
with tempfile.TemporaryDirectory() as base:
 env=os.environ.copy();env["CW_DATA_DIR"]=base;env["CW_ADDR"]="127.0.0.1:3000"
 p=start(env)
 try:
  try:
   r=subprocess.run([godot,"--headless","--path",str(client),"--script","res://auth_smoke.gd"],capture_output=True,text=True,timeout=280)
  except subprocess.TimeoutExpired as ex:
   print(ex.stdout,ex.stderr,flush=True)
   raise
  print(r.stdout,r.stderr)
  assert r.returncode==0 and "CW_P07_CONTINUOUS_WORLD_OK" in r.stdout and "CW_P08_COMBAT_LEVELUP_OK" in r.stdout and "CW_P08_AUTO_COMBAT_OK" in r.stdout and "CW_LOCATION_ESC_OK" in r.stdout and "CW_P176_HOTBAR_OK" in r.stdout and "CW_P174_ORB_HUD_OK" in r.stdout and "CW_P09_CLEAN_HUD_OK" in r.stdout and "CW_P14_HUD_AUDIO_OK" in r.stdout and "CW_P14_BOSQUE_AUDIO_OK" in r.stdout and "CW_P14_REGION_AUDIO_OK" in r.stdout and "CW_P09_ITEMS_OK" in r.stdout and "CW_P10_GATHER_OK" in r.stdout and "CW_P11_RUST_WORLD_OK" in r.stdout and "CW_P11_UI_WORLD_OK" in r.stdout and "SCRIPT ERROR" not in r.stderr and "CW_ASSET_MISSING" not in r.stderr and 'Parameter "material" is null' not in r.stderr
 finally:stop(p)
 # Assert file persisted no plaintext or token, then authenticate after a new process.
 b=(pathlib.Path(base)/"accounts-v1.json").read_text()
 assert "test-only-password-123" not in b and '"token"' not in b
 p=start(env)
 try:
  a=post("/v1/auth/login",{"email":"ui-fixture@example.test","password":"test-only-password-123"})
  assert a["account"]["email"]=="ui-fixture@example.test" and a["token"]
  req=urllib.request.Request("http://127.0.0.1:3000/v1/characters",headers={"Authorization":"Bearer "+a["token"]})
  with urllib.request.urlopen(req,timeout=5) as r: roster=json.load(r)
  assert len(roster["slots"])==5 and all(roster["slots"]) and roster["selected_id"]==roster["slots"][2]["id"]
  assert roster["slots"][2]["appearance"]["hair"]=="swept"
  assert roster["slots"][2]["tutorial"]["phase"]=="arrival_visit"
  assert sum(x["quantity"] for x in roster["slots"][2]["inventory"] if x["item_id"]=="slime_essence")>=3
  assert sum(x["quantity"] for x in roster["slots"][2]["inventory"] if x["item_id"]=="potion_health")==1
  assert roster["slots"][2]["equipment"]["weapon"]=="weapon_wood_sword"
  assert roster["slots"][2]["gatherer"]["xp"]==14 and roster["slots"][2]["gatherer"]["level"]==1
  assert sum(x["quantity"] for x in roster["slots"][2]["inventory"] if x["item_id"]=="pine_log")>=2
  assert roster["slots"][2]["level"]==2 and roster["slots"][2]["progression"]["attributes"]["strength"]==11 and roster["slots"][2]["progression"]["points"]==4
 finally:stop(p)
print("CW_P14_PERSISTENCE_OK")

