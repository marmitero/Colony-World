"""Two real Godot processes, one service, two test accounts, movement and disconnect."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve(); godot=sys.argv[2] if len(sys.argv)>2 else "godot"
base="http://127.0.0.1:3000"
def req(path,body=None,token=""):
    headers={"Content-Type":"application/json"}
    if token:headers["Authorization"]="Bearer "+token
    data=None if body is None else json.dumps(body).encode()
    with urllib.request.urlopen(urllib.request.Request(base+path,data,headers),timeout=5) as r:
        return json.load(r) if r.status!=204 else None
with tempfile.TemporaryDirectory() as d:
    env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000")
    p=subprocess.Popen([str(server)],env=env)
    clients=[]
    try:
        for i in range(100):
            try:
                assert req("/healthz")["phase"]=="P1.7.5";break
            except OSError:time.sleep(.1)
        else:raise RuntimeError("server")
        configs=[]
        for name,outfit in [("PilotAlice","forest"),("PilotBeto","ocean")]:
            credential={"email":name.lower()+"@example.test","password":"fixture-only-password-123"}
            req("/v1/auth/register",credential)
            token=req("/v1/auth/login",credential)["token"]
            roster=req("/v1/characters",{"slot":1,"name":name,"appearance":{"body":"standard","outfit":outfit,"face":"oval","skin":"natural","hair":"classic","hair_color":"brown"}},token)
            ch=roster["slots"][0]
            req("/v1/characters/"+ch["id"]+"/select",{},token)
            configs.append({"token":token,"character":ch})
        # Enter both, obtain initial state independently.
        for config in configs:config["state"]=req("/v1/world/state",None,config["token"])
        for i,config in enumerate(configs):
            other=configs[1-i]["character"]
            config.update(other=other["id"],other_name=other["name"],other_outfit=other["appearance"]["outfit"],moving=i==0)
            path=pathlib.Path(d)/f"peer{i}.json";path.write_text(json.dumps(config))
            clients.append(subprocess.Popen([godot,"--headless","--path",str(root/"client"),"--script","res://multiplayer_smoke.gd"],env=dict(os.environ,CW_PEER_FIXTURE=str(path)),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True))
        outputs=[]
        for client in clients:
            output,_=client.communicate(timeout=45);print(output,flush=True);outputs.append(output)
            assert client.returncode==0 and "CW_P12_PEER_VISIBLE" in output and "ERROR:" not in output
        assert "CW_P12_DRIVER_MOVED" in outputs[0] and "CW_P12_REMOTE_MOVEMENT_OK" in outputs[1] and "CW_P12_REMOTE_DESPAWN_OK" in outputs[1]
        print("CW_P12_TWO_GODOT_CLIENTS_OK")
    finally:
        for client in clients:
            if client.poll() is None:client.kill();client.wait()
        p.terminate();p.wait(timeout=10)
