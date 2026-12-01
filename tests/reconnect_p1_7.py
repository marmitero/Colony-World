"""Hard stop and restart Go while a real Godot client stays open."""
import json,os,pathlib,subprocess,sys,tempfile,time,urllib.request
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve();godot=sys.argv[2] if len(sys.argv)>2 else "godot"
base="http://127.0.0.1:3000"
def req(path,body=None,token=""):
    headers={"Content-Type":"application/json"}
    if token:headers["Authorization"]="Bearer "+token
    data=None if body is None else json.dumps(body).encode()
    with urllib.request.urlopen(urllib.request.Request(base+path,data,headers),timeout=5) as r:return json.load(r)
def start(env):
    p=subprocess.Popen([str(server)],env=env)
    for _ in range(100):
        try:
            assert req("/healthz")["phase"]=="P1.7.4";return p
        except OSError:time.sleep(.1)
    p.kill();p.wait();raise RuntimeError("server unavailable")
with tempfile.TemporaryDirectory() as d:
    env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3000")
    p=start(env);client=None
    try:
        cred={"email":"reconnect@example.test","password":"fixture-only-password-123"}
        req("/v1/auth/register",cred)
        token=req("/v1/auth/login",cred)["token"]
        ch=req("/v1/characters",{"slot":1,"name":"Reconnect","appearance":{"body":"standard","outfit":"forest"}},token)["slots"][0]
        req("/v1/characters/"+ch["id"]+"/select",{},token)
        st=req("/v1/world/state",None,token)
        path=pathlib.Path(d)/"fixture.json";path.write_text(json.dumps({"character":ch,"token":token,"state":st}))
        client=subprocess.Popen([godot,"--headless","--path",str(root/"client"),"--script","res://reconnect_smoke.gd"],env=dict(os.environ,CW_RECONNECT_FIXTURE=str(path)),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
        ready=pathlib.Path(str(path)+".ready")
        for _ in range(200):
            if ready.exists() and ready.stat().st_size>0:break
            if client.poll() is not None:raise RuntimeError(client.communicate()[0])
            time.sleep(.1)
        else:raise RuntimeError("client not ready")
        p.kill();p.wait(timeout=5)
        time.sleep(4)
        p=start(env)
        out,_=client.communicate(timeout=35);print(out)
        assert client.returncode==0 and "CW_P13_OUTAGE_DETECTED" in out and "CW_P13_RECONNECTED_POSITION_OK" in out and "SCRIPT ERROR" not in out
        print("CW_P13_HARD_RESTART_OK")
    finally:
        if client is not None and client.poll() is None:client.kill();client.wait()
        if p.poll() is None:p.terminate();p.wait(timeout=10)
