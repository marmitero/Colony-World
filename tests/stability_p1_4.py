"""Local development server and actual Godot client with controlled response delay."""
import json, os, pathlib, subprocess, sys, tempfile, time, urllib.request, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve()
godot=sys.argv[2] if len(sys.argv)>2 else "godot"
backend="http://127.0.0.1:3001"
count=0
class Proxy(BaseHTTPRequestHandler):
    def do_POST(self): self.forward()
    def do_GET(self): self.forward()
    def log_message(self,*args): pass
    def forward(self):
        global count
        body=self.rfile.read(int(self.headers.get("Content-Length",0))) if self.command=="POST" else None
        headers={k:v for k,v in self.headers.items() if k.lower() in ("authorization","content-type")}
        with urllib.request.urlopen(urllib.request.Request(backend+self.path,body,headers,method=self.command),timeout=10) as response:
            data=response.read(); status=response.status
        if self.path=="/v1/world/move":
            count+=1
            time.sleep(2.4 if count==3 else (.18 if count%2 else .28))
        self.send_response(status); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(data))); self.end_headers()
        self.wfile.write(data)
def req(path,body=None,token=""):
    headers={"Content-Type":"application/json"}
    if token: headers["Authorization"]="Bearer "+token
    with urllib.request.urlopen(urllib.request.Request(backend+path,None if body is None else json.dumps(body).encode(),headers), timeout=5) as r:
        return json.load(r)
with tempfile.TemporaryDirectory() as d:
    p=subprocess.Popen([str(server)],env=dict(os.environ,CW_DATA_DIR=d,CW_ADDR="127.0.0.1:3001"))
    proxy=None
    try:
        for i in range(100):
            try: assert req("/healthz")["phase"]=="P1.4.1"; break
            except OSError: time.sleep(.1)
        else: raise RuntimeError("backend unavailable")
        cred={"email":"stability@example.test","password":"fixture-only-password-123"}
        req("/v1/auth/register",cred); token=req("/v1/auth/login",cred)["token"]
        ch=req("/v1/characters",{"slot":1,"name":"Stability","appearance":{"body":"standard","outfit":"forest","face":"oval","skin":"natural","hair":"classic","hair_color":"brown"}},token)["slots"][0]
        req("/v1/characters/"+ch["id"]+"/select",{},token)
        path=pathlib.Path(d)/"fixture.json"; path.write_text(json.dumps({"character":ch,"token":token,"state":req("/v1/world/state",None,token)}))
        proxy=ThreadingHTTPServer(("127.0.0.1",3000),Proxy)
        threading.Thread(target=proxy.serve_forever,daemon=True).start()
        r=subprocess.run([godot,"--headless","--path",str(root/"client"),"--script","res://stability_smoke.gd"],env=dict(os.environ,CW_STABILITY_FIXTURE=str(path)),capture_output=True,text=True,timeout=30)
        print(r.stdout,r.stderr,flush=True)
        assert r.returncode==0 and "CW_P121_STABILITY" in r.stdout and "ERROR:" not in r.stderr
    finally:
        if proxy: proxy.shutdown(); proxy.server_close()
        p.terminate();p.wait(timeout=10)
