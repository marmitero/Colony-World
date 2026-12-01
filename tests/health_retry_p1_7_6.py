"""Start Godot before the server; confirm automatic recovery and login."""
import os, pathlib, subprocess, sys, tempfile, time, socket
root=pathlib.Path(__file__).resolve().parents[1]
server=pathlib.Path(sys.argv[1]).resolve()
godot=sys.argv[2] if len(sys.argv)>2 else "godot"
with socket.socket() as sock:
    sock.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
    sock.bind(("127.0.0.1",3000))
with tempfile.TemporaryDirectory() as d:
    env=dict(os.environ,CW_ADDR="127.0.0.1:3000",CW_DATA_DIR=d,XDG_DATA_HOME=d,XDG_CONFIG_HOME=d)
    with open(pathlib.Path(d)/"client.log","w+") as log:
        client=subprocess.Popen([godot,"--headless","--path",str(root/"client"),"--script","res://health_retry_smoke.gd"],env=env,stdout=log,stderr=subprocess.STDOUT)
        p=None
        try:
            for _ in range(100):
                log.seek(0)
                if "CW_HEALTH_FAIL" in log.read():break
                if client.poll() is not None:raise RuntimeError("client closed")
                time.sleep(.1)
            else:raise RuntimeError("offline not observed")
            p=subprocess.Popen([str(server)],env=env)
            assert client.wait(timeout=40)==0
            log.seek(0); output=log.read(); print(output)
            assert "CW_HEALTH_FAIL" in output and "CW_HEALTH_RECOVERED" in output and "CW_HEALTH_RETRY_OK" in output and "CW_HEALTH_LOGIN_OK" in output and "SCRIPT ERROR" not in output
        finally:
            if client.poll() is None:client.kill();client.wait()
            if p is not None and p.poll() is None:p.terminate();p.wait(timeout=10)
